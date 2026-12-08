<?php

namespace App\Services;

use App\Models\Customer;
use App\Models\Sale;
use App\Models\Journal;
use App\Models\JournalEntry;
use App\Models\ChartOfAccount;
use App\Http\Controllers\CustomerController;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Carbon\Carbon;

class CustomerDueAuditService
{
    /**
     * Audit a single customer or all active customers.
     *
     * @param int|null $customerId
     * @return array
     */
    public function getDiscrepancies(?int $customerId = null): array
    {
        $controller = new CustomerController();
        $discrepancies = [];

        if ($customerId) {
            $customer = Customer::find($customerId);
            if ($customer) {
                $issue = $this->auditCustomer($customer, $controller);
                if ($issue) {
                    $discrepancies[] = $issue;
                }
            }
            return $discrepancies;
        }

        // Targeted query for speed:
        // 1. Customers with missing sales journals
        $missingSaleCustomerIds = Sale::whereNotIn('id', function ($q) {
            $q->select('reference_id')->from('journals')->where('reference_type', Sale::class);
        })->whereNotNull('customer_id')->pluck('customer_id')->unique()->toArray();

        // 2. Customers with positive due or opening balance or recent sales
        $dueCustomerIds = Customer::where('total_due', '>', 0)
            ->orWhere('opening_balance', '>', 0)
            ->pluck('id')->toArray();

        // 3. Customers who made payments or have negative ledger
        $paymentCustomerIds = Journal::where('reference_type', Customer::class)
            ->where('notes', '!=', 'Opening Balance')
            ->pluck('reference_id')->filter()->unique()->toArray();

        $allCandidateIds = array_unique(array_merge($missingSaleCustomerIds, $dueCustomerIds, $paymentCustomerIds));

        $customers = Customer::whereIn('id', $allCandidateIds)->get();

        foreach ($customers as $customer) {
            $issue = $this->auditCustomer($customer, $controller);
            if ($issue) {
                $discrepancies[] = $issue;
            }
        }

        return $discrepancies;
    }

    /**
     * Audit a specific customer and return details if there is an issue.
     */
    public function auditCustomer(Customer $customer, ?CustomerController $controller = null): ?array
    {
        $controller = $controller ?? new CustomerController();
        $stmt = $controller->getCustomerStatementData($customer);
        $closing = (float) $stmt['closing_balance'];
        $profileDue = (float) $customer->total_due;

        $missingSales = $customer->sales()->whereNotIn('id', function ($q) {
            $q->select('reference_id')->from('journals')->where('reference_type', Sale::class);
        })->get();

        $diff = round($profileDue - $closing, 2);

        // Check if there is a discrepancy:
        // Case A: Missing sales journals
        // Case B: Profile due differs from ledger closing (when closing >= 0)
        // Case C: Closing < 0 (customer has advance/credit) but profile due > 0 or wallet is missing advance
        $hasMissingSales = $missingSales->isNotEmpty();
        $hasDueMismatch = ($closing >= 0 && abs($diff) > 0.01);
        $hasAdvanceMismatch = ($closing < 0 && ($profileDue > 0 || (float)$customer->wallet_balance < abs($closing)));

        if (!$hasMissingSales && !$hasDueMismatch && !$hasAdvanceMismatch) {
            return null;
        }

        $diagnosis = [];
        if ($hasMissingSales) {
            $invoices = $missingSales->pluck('invoice_no')->toArray();
            $diagnosis[] = count($invoices) . ' sale invoice(s) missing accounting journals: ' . implode(', ', $invoices);
        }
        if ($hasDueMismatch && !$hasMissingSales) {
            $diagnosis[] = 'Profile Total Due (৳' . number_format($profileDue, 0) . ') is out of sync with Ledger Closing Due (৳' . number_format($closing, 0) . ')';
        }
        if ($hasAdvanceMismatch && !$hasMissingSales) {
            $diagnosis[] = 'Customer has overpayment/advance in ledger (৳' . number_format(abs($closing), 0) . ') not reflected in wallet balance';
        }

        return [
            'customer_id' => $customer->id,
            'customer_name' => $customer->name,
            'company' => $customer->company ?: '—',
            'phone' => $customer->phone ?: '—',
            'profile_due' => $profileDue,
            'wallet_balance' => (float) $customer->wallet_balance,
            'ledger_closing' => $closing,
            'difference' => $diff,
            'missing_sales_count' => $missingSales->count(),
            'missing_sales' => $missingSales->map(fn($s) => [
                'id' => $s->id,
                'invoice_no' => $s->invoice_no,
                'total' => (float)$s->total,
                'date' => $s->date ? Carbon::parse($s->date)->format('Y-m-d') : '—',
            ])->values()->toArray(),
            'diagnosis' => implode('; ', $diagnosis),
        ];
    }

    /**
     * Fix a single customer's due discrepancy.
     */
    public function fixCustomer(int|Customer $customer): array
    {
        if (is_int($customer)) {
            $customer = Customer::findOrFail($customer);
        }

        return DB::transaction(function () use ($customer) {
            $missingSales = $customer->sales()->whereNotIn('id', function ($q) {
                $q->select('reference_id')->from('journals')->where('reference_type', Sale::class);
            })->get();

            $arAcc = ChartOfAccount::firstOrCreate(['name' => 'Accounts Receivable', 'type' => 'asset']);
            $salesRevAcc = ChartOfAccount::firstOrCreate(['name' => 'Sales Revenue', 'type' => 'income']);
            $cogsAcc = ChartOfAccount::firstOrCreate(['name' => 'Cost of Goods Sold', 'type' => 'expense']);
            $inventoryFinAcc = ChartOfAccount::firstOrCreate(['name' => 'Inventory (Finished)', 'type' => 'asset']);

            $fixedSalesCount = 0;
            $fixedInvoices = [];

            foreach ($missingSales as $sale) {
                $saleDate = $sale->date ? Carbon::parse($sale->date)->format('Y-m-d') : date('Y-m-d');

                $journal = Journal::create([
                    'journal_no' => 'JNL-' . strtoupper(Str::random(6)),
                    'date' => $saleDate,
                    'reference_type' => Sale::class,
                    'reference_id' => $sale->id,
                    'notes' => 'POS Sale ' . $sale->invoice_no,
                    'created_by' => auth()->id() ?? 1,
                ]);

                JournalEntry::create([
                    'journal_id' => $journal->id,
                    'account_id' => $arAcc->id,
                    'type' => 'debit',
                    'amount' => $sale->total,
                ]);

                JournalEntry::create([
                    'journal_id' => $journal->id,
                    'account_id' => $salesRevAcc->id,
                    'type' => 'credit',
                    'amount' => $sale->total,
                ]);

                // Calculate COGS if item variants/products have cost price
                $cogs = 0;
                foreach ($sale->items as $item) {
                    $cost = $item->variant ? ($item->variant->cost_price ?? 0) : ($item->product->cost_price ?? 0);
                    $cogs += ($cost * $item->quantity);
                }

                if ($cogs > 0) {
                    JournalEntry::create([
                        'journal_id' => $journal->id,
                        'account_id' => $cogsAcc->id,
                        'type' => 'debit',
                        'amount' => $cogs,
                    ]);
                    JournalEntry::create([
                        'journal_id' => $journal->id,
                        'account_id' => $inventoryFinAcc->id,
                        'type' => 'credit',
                        'amount' => $cogs,
                    ]);
                }

                $fixedSalesCount++;
                $fixedInvoices[] = $sale->invoice_no;
            }

            // Recalculate customer balances
            $customer->recalculateBalances();
            $customer->refresh();

            // Re-verify against ledger statement
            $controller = new CustomerController();
            $stmt = $controller->getCustomerStatementData($customer);
            $closing = (float) $stmt['closing_balance'];

            if ($closing >= 0) {
                if (abs((float)$customer->total_due - $closing) > 0.01) {
                    $customer->total_due = $closing;
                    $customer->save();
                }
            } else {
                // Negative closing balance = Customer Advance
                $advance = abs($closing);
                $customer->total_due = 0;
                if ((float)$customer->wallet_balance < $advance) {
                    $customer->wallet_balance = $advance;
                }
                $customer->save();
            }

            return [
                'success' => true,
                'customer_id' => $customer->id,
                'customer_name' => $customer->name,
                'fixed_sales_count' => $fixedSalesCount,
                'fixed_invoices' => $fixedInvoices,
                'new_total_due' => (float)$customer->total_due,
                'new_wallet_balance' => (float)$customer->wallet_balance,
                'new_ledger_closing' => $closing,
                'message' => "Customer '{$customer->name}' balances successfully synchronized. Total Due: ৳" . number_format($customer->total_due, 0) . ", Ledger Closing Due: ৳" . number_format($closing, 0) . ".",
            ];
        });
    }

    /**
     * Fix all customers with discrepancies.
     */
    public function fixAll(): array
    {
        $discrepancies = $this->getDiscrepancies();
        $results = [];

        foreach ($discrepancies as $issue) {
            $res = $this->fixCustomer($issue['customer_id']);
            $results[] = $res;
        }

        return [
            'success' => true,
            'total_fixed' => count($results),
            'details' => $results,
            'message' => "Successfully resolved discrepancies for " . count($results) . " customer(s).",
        ];
    }
}

