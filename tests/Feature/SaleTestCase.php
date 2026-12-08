<?php

namespace Tests\Feature;

use App\Exceptions\CreditLimitExceededException;
use App\Models\Batch;
use App\Models\ChartOfAccount;
use App\Models\Customer;
use App\Models\InventoryTransaction;
use App\Models\Journal;
use App\Models\JournalEntry;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Sale;
use App\Models\SalePayment;
use App\Models\Setting;
use App\Models\User;
use App\Models\Warehouse;
use App\Models\WarehouseStock;
use App\Services\SaleService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

abstract class SaleTestCase extends TestCase
{
    use RefreshDatabase;

    protected SaleService $service;
    protected User $user;
    protected Warehouse $warehouse;
    protected ProductVariant $variant;
    protected Batch $batch;
    protected Customer $customer;
    protected ChartOfAccount $cash;
    protected ChartOfAccount $bank;

    protected function setUp(): void
    {
        parent::setUp();

        $this->service = app(SaleService::class);
        // The activity log falls back to user #1 for system/customer actions (KNOWN-ISSUES B8),
        // so the test database needs one. Created quietly so it isn't logged itself.
        if (!User::whereKey(1)->exists()) {
            User::factory()->createQuietly(['id' => 1]);
        }
        $this->user = User::factory()->createQuietly();
        $this->actingAs($this->user);

        $this->cash = ChartOfAccount::create(['name' => 'Cash', 'type' => 'asset', 'is_payment_method' => true]);
        $this->bank = ChartOfAccount::create(['name' => 'Bank', 'type' => 'asset', 'is_payment_method' => true]);

        $this->warehouse = Warehouse::create(['name' => 'Main', 'code' => 'MAIN']);
        $product = Product::create(['name' => 'Soya', 'sku' => 'SOYA']);
        $this->variant = ProductVariant::create([
            'product_id' => $product->id,
            'name' => 'Soya 1kg',
            'sku' => 'SOYA-1KG',
            'unit_qty' => 1,
            'price' => 100,
            'dealer_price' => 90,
        ]);

        // 50 packs in stock at cost 60 each.
        $this->batch = Batch::create([
            'batch_no' => 'B-1',
            'product_id' => $product->id,
            'product_variant_id' => $this->variant->id,
            'warehouse_id' => $this->warehouse->id,
            'qty_in' => 50,
            'qty_out' => 0,
            'remaining_qty' => 50,
            'cost_per_unit' => 60,
        ]);
        InventoryTransaction::create([
            'warehouse_id' => $this->warehouse->id,
            'product_id' => $product->id,
            'product_variant_id' => $this->variant->id,
            'batch_id' => $this->batch->id,
            'type' => 'purchase',
            'qty_in' => 50,
            'qty_out' => 0,
            'cost' => 3000,
            'reference_type' => Batch::class,
            'reference_id' => $this->batch->id,
            'date' => '2026-12-01',
            'created_by' => $this->user->id,
        ]);

        $this->customer = Customer::create(['name' => 'Dealer One', 'customer_type' => 'dealer', 'phone' => '01700000000']);
    }

    // ---------------------------------------------------------------- helpers

    protected function saleData(array $overrides = []): array
    {
        return array_merge([
            'customer_id' => $this->customer->id,
            'warehouse_id' => $this->warehouse->id,
            'date' => '2026-12-08',
            'items' => [['product_variant_id' => $this->variant->id, 'qty' => 10, 'unit_price' => 100]],
            'paid_amount' => 0,
            'payment_method' => $this->cash->id,
        ], $overrides);
    }

    protected function stock(): float
    {
        return (float) WarehouseStock::where('warehouse_id', $this->warehouse->id)
            ->where('product_variant_id', $this->variant->id)
            ->value('stock');
    }

    protected function balance(string $account): float
    {
        $id = ChartOfAccount::where('name', $account)->value('id');
        $debit = (float) JournalEntry::where('account_id', $id)->where('type', 'debit')->sum('amount');
        $credit = (float) JournalEntry::where('account_id', $id)->where('type', 'credit')->sum('amount');

        return round($debit - $credit, 2);
    }

    protected function assertBooksBalance(): void
    {
        foreach (Journal::with('entries')->get() as $journal) {
            $debit = round($journal->entries->where('type', 'debit')->sum('amount'), 2);
            $credit = round($journal->entries->where('type', 'credit')->sum('amount'), 2);
            $this->assertEquals($debit, $credit, "Journal {$journal->journal_no} ({$journal->notes}) does not balance.");
        }
    }

    protected function assertCustomer(float $due, float $wallet): void
    {
        $this->customer->refresh();
        $this->assertEquals($due, (float) $this->customer->total_due, 'Customer due');
        $this->assertEquals($wallet, (float) $this->customer->wallet_balance, 'Customer wallet');

        // Stored balances must equal a fresh recalculation from the ledger.
        $this->customer->recalculateBalances();
        $this->assertEquals($due, (float) $this->customer->total_due, 'Customer due after recalculation');
        $this->assertEquals($wallet, (float) $this->customer->wallet_balance, 'Customer wallet after recalculation');
    }

}
