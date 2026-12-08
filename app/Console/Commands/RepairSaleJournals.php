<?php

namespace App\Console\Commands;

use App\Models\Customer;
use App\Models\Journal;
use App\Models\Sale;
use App\Services\SaleService;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

/**
 * Finds sale journals whose debits and credits don't match (written by the old web
 * edit code, which posted revenue and customer advance twice) and rebuilds them.
 *
 * Dry run by default: shows what would change and saves nothing. Use --apply to save.
 * Take a database backup before running with --apply.
 */
#[Signature('sales:repair-journals {--apply : Save the changes (default is a dry run)} {--details : List every affected sale}')]
class RepairSaleJournals extends Command
{
    protected $description = 'Rebuild unbalanced sale journals and refresh the affected customers\' balances';

    public function handle(SaleService $sales): int
    {
        $saleIds = $this->unbalancedSaleIds();
        if ($saleIds->isEmpty()) {
            $this->info('All sale journals balance. Nothing to repair.');
            return self::SUCCESS;
        }

        $apply = (bool) $this->option('apply');
        $this->warn(($apply ? 'APPLYING' : 'DRY RUN') . ': ' . $saleIds->count() . ' sale(s) have unbalanced journals.');

        $sales_ = Sale::whereIn('id', $saleIds)->get();
        $customerIds = $sales_->pluck('customer_id')->unique()->filter();
        $before = Customer::whereIn('id', $customerIds)->get()->keyBy('id')
            ->map(fn (Customer $c) => [(float) $c->total_due, (float) $c->wallet_balance]);
        $revenueBefore = $this->accountBalance('Sales Revenue');

        DB::beginTransaction();
        try {
            foreach ($sales_ as $sale) {
                $sales->rebuildJournals($sale);
                if ($this->option('details')) {
                    $this->line("  rebuilt {$sale->invoice_no} (sale #{$sale->id}, customer #{$sale->customer_id})");
                }
            }

            $rows = [];
            foreach (Customer::whereIn('id', $customerIds)->get() as $customer) {
                $customer->recalculateBalances();
                [$oldDue, $oldWallet] = $before[$customer->id];
                $rows[] = [
                    $customer->id,
                    $customer->name,
                    number_format($oldDue, 2), number_format((float) $customer->total_due, 2),
                    number_format($oldWallet, 2), number_format((float) $customer->wallet_balance, 2),
                ];
            }
            $revenueAfter = $this->accountBalance('Sales Revenue');
            $stillUnbalanced = $this->unbalancedSaleIds()->count();

            $this->table(['#', 'Customer', 'Due before', 'Due after', 'Wallet before', 'Wallet after'], $rows);
            $this->line('Sales Revenue (credit balance): ' . number_format($revenueBefore, 2) . ' -> ' . number_format($revenueAfter, 2));
            $this->line("Unbalanced sale journals remaining: {$stillUnbalanced}");

            if ($apply) {
                DB::commit();
                $this->info('Saved.');
            } else {
                DB::rollBack();
                $this->info('Dry run only: nothing was saved. Re-run with --apply to save (take a backup first).');
            }
        } catch (\Throwable $e) {
            DB::rollBack();
            $this->error('Repair failed, nothing was saved: ' . $e->getMessage());
            return self::FAILURE;
        }

        return self::SUCCESS;
    }

    private function unbalancedSaleIds()
    {
        $journalIds = DB::table('journal_entries')
            ->select('journal_id')
            ->groupBy('journal_id')
            ->havingRaw("ABS(SUM(CASE WHEN type = 'debit' THEN amount ELSE 0 END) - SUM(CASE WHEN type = 'credit' THEN amount ELSE 0 END)) > 0.009")
            ->pluck('journal_id');

        return Journal::whereIn('id', $journalIds)
            ->where('reference_type', Sale::class)
            ->pluck('reference_id')
            ->unique()
            ->filter(fn ($id) => Sale::whereKey($id)->exists())
            ->values();
    }

    /** Credit-minus-debit balance of an account (positive for income). */
    private function accountBalance(string $name): float
    {
        $id = DB::table('chart_of_accounts')->where('name', $name)->value('id');
        $credit = (float) DB::table('journal_entries')->where('account_id', $id)->where('type', 'credit')->sum('amount');
        $debit = (float) DB::table('journal_entries')->where('account_id', $id)->where('type', 'debit')->sum('amount');

        return round($credit - $debit, 2);
    }
}
