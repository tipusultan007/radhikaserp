<?php

namespace Tests\Feature;

use App\Exceptions\CreditLimitExceededException;
use App\Models\Sale;
use App\Models\SalePayment;
use App\Models\Setting;

class SaleServiceTest extends SaleTestCase
{
    // ------------------------------------------------------------------ tests

    public function test_partial_payment_creates_due_and_balanced_journals(): void
    {
        $sale = $this->service->create($this->saleData(['paid_amount' => 400]));

        $this->assertEquals(1000, (float) $sale->total);
        $this->assertEquals(400, (float) $sale->paid_amount);
        $this->assertEquals(600, (float) $sale->due_amount);
        $this->assertEquals('partial', $sale->payment_status);
        $this->assertEquals('pending', $sale->delivery_status);
        $this->assertEquals(50.0, $this->stock(), 'Pending sale must not touch stock');

        $this->assertBooksBalance();
        $this->assertEquals(600, $this->balance('Accounts Receivable'));
        $this->assertEquals(400, $this->balance('Cash'));
        $this->assertEquals(-1000, $this->balance('Sales Revenue'));
        $this->assertCustomer(600, 0);
    }

    public function test_overpayment_goes_to_wallet(): void
    {
        $sale = $this->service->create($this->saleData(['paid_amount' => 1200]));

        $this->assertEquals(1000, (float) $sale->paid_amount);
        $this->assertEquals(0, (float) $sale->due_amount);
        $this->assertEquals('paid', $sale->payment_status);
        $this->assertBooksBalance();
        $this->assertEquals(0, $this->balance('Accounts Receivable'));
        $this->assertEquals(-200, $this->balance('Customer Advance'));
        $this->assertCustomer(0, 200);
    }

    public function test_wallet_is_used_before_creating_due(): void
    {
        $this->service->create($this->saleData(['paid_amount' => 1300]));   // leaves 300 in wallet
        $this->assertCustomer(0, 300);

        $sale = $this->service->create($this->saleData(['paid_amount' => 500]));

        $this->assertEquals(800, (float) $sale->paid_amount);
        $this->assertEquals(200, (float) $sale->due_amount);
        $this->assertBooksBalance();
        $this->assertCustomer(200, 0);
    }

    public function test_promotional_sale_is_not_owed_by_customer(): void
    {
        $sale = $this->service->create($this->saleData(['is_promotional' => true, 'paid_amount' => 500]));

        $this->assertEquals('paid', $sale->payment_status);
        $this->assertEquals(0, (float) $sale->due_amount);
        $this->assertEquals(0, SalePayment::where('sale_id', $sale->id)->count());
        $this->assertBooksBalance();
        $this->assertEquals(1000, $this->balance('Promotional Expense'));
        $this->assertCustomer(0, 0);
    }

    public function test_delivered_now_consumes_stock_and_books_cogs(): void
    {
        $sale = $this->service->create($this->saleData(['delivered_now' => true, 'paid_amount' => 1000]));

        $this->assertEquals('delivered', $sale->delivery_status);
        $this->assertNotNull($sale->delivered_at);
        $this->assertEquals(40.0, $this->stock());
        $this->assertEquals(40.0, (float) $this->batch->fresh()->remaining_qty);
        $this->assertEquals(40.0, (float) $this->variant->fresh()->current_stock);
        $this->assertEquals(600, $this->balance('Cost of Goods Sold'));
        $this->assertBooksBalance();
    }

    public function test_editing_a_delivered_sale_takes_stock_once_and_keeps_payments(): void
    {
        $this->service->create($this->saleData(['paid_amount' => 1500]));          // wallet 500
        $sale = $this->service->create($this->saleData(['delivered_now' => true, 'paid_amount' => 0]));  // uses 500 wallet, due 500
        $this->assertCustomer(500, 0);
        $this->assertEquals(40.0, $this->stock());

        $data = $this->saleData(['items' => [['product_variant_id' => $this->variant->id, 'qty' => 12, 'unit_price' => 100]]]);
        $updated = $this->service->update($sale, $data);

        $this->assertEquals(1200, (float) $updated->total);
        $this->assertEquals(38.0, $this->stock(), 'Stock must be taken once for the new quantity');
        $this->assertEquals(38.0, (float) $this->batch->fresh()->remaining_qty, 'Batch must match warehouse stock');
        $this->assertEquals(500, (float) $updated->paid_amount, 'Wallet payment is kept, not turned into cash');
        $this->assertEquals(1, SalePayment::where('sale_id', $sale->id)->count());
        $this->assertEquals(-2200, $this->balance('Sales Revenue'), 'Revenue must not be doubled on edit');
        $this->assertEquals(720, $this->balance('Cost of Goods Sold'));
        $this->assertBooksBalance();
        $this->assertCustomer(700, 0);
    }

    public function test_additional_payment_while_editing(): void
    {
        $sale = $this->service->create($this->saleData(['paid_amount' => 200]));

        $updated = $this->service->update($sale, $this->saleData([
            'additional_payment' => 300,
            'payment_method' => $this->bank->id,
        ]));

        $this->assertEquals(500, (float) $updated->paid_amount);
        $this->assertEquals(500, (float) $updated->due_amount);
        $this->assertEquals(200, $this->balance('Cash'));
        $this->assertEquals(300, $this->balance('Bank'));
        $this->assertBooksBalance();
        $this->assertCustomer(500, 0);
    }

    public function test_lowering_total_below_payments_moves_excess_to_wallet(): void
    {
        $sale = $this->service->create($this->saleData(['paid_amount' => 1000]));

        $this->service->update($sale, $this->saleData([
            'items' => [['product_variant_id' => $this->variant->id, 'qty' => 7, 'unit_price' => 100]],
        ]));

        $this->assertBooksBalance();
        $this->assertCustomer(0, 300);
    }

    public function test_deleting_a_delivered_sale_restores_stock_and_balances(): void
    {
        $sale = $this->service->create($this->saleData(['delivered_now' => true, 'paid_amount' => 300]));
        $this->assertEquals(40.0, $this->stock());

        $this->service->delete($sale);

        $this->assertNull(Sale::find($sale->id));
        $this->assertEquals(50.0, $this->stock());
        $this->assertEquals(50.0, (float) $this->batch->fresh()->remaining_qty);
        $this->assertEquals(0, SalePayment::where('sale_id', $sale->id)->count());
        $this->assertEquals(0, $this->balance('Sales Revenue'));
        $this->assertEquals(0, $this->balance('Cash'));
        $this->assertBooksBalance();
        $this->assertCustomer(0, 0);
    }

    public function test_status_changes_move_stock_in_and_out(): void
    {
        $sale = $this->service->create($this->saleData());

        $this->service->changeDeliveryStatus($sale, 'dispatched');
        $this->assertEquals(40.0, $this->stock());

        $this->service->changeDeliveryStatus($sale, 'delivered');
        $this->assertEquals(40.0, $this->stock(), 'Dispatched -> delivered must not take stock twice');

        $this->service->changeDeliveryStatus($sale, 'pending');
        $this->assertEquals(50.0, $this->stock());
        $this->assertEquals(50.0, (float) $this->batch->fresh()->remaining_qty);
        $this->assertEquals(0, $this->balance('Cost of Goods Sold'));
        $this->assertBooksBalance();
    }

    public function test_catalog_price_mode_ignores_client_prices(): void
    {
        $sale = $this->service->create(
            $this->saleData(['items' => [['product_variant_id' => $this->variant->id, 'qty' => 2, 'unit_price' => 1]], 'source' => 'customer']),
            ['price_mode' => 'catalog', 'use_wallet' => false]
        );

        $this->assertEquals(90, (float) $sale->items->first()->unit_price, 'Dealer price from the catalogue');
        $this->assertEquals(180, (float) $sale->total);
        $this->assertEquals('customer', $sale->source);
    }

    public function test_rebuild_repairs_journals_from_the_old_edit_bug(): void
    {
        $sale = $this->service->create($this->saleData(['delivered_now' => true, 'paid_amount' => 400]));

        // Reproduce what the old web edit wrote: revenue and an advance credited a second time.
        $journal = \App\Models\Journal::where('reference_type', Sale::class)->where('reference_id', $sale->id)->first();
        $revenue = \App\Models\ChartOfAccount::where('name', 'Sales Revenue')->first();
        $advance = \App\Models\ChartOfAccount::firstOrCreate(['name' => 'Customer Advance'], ['type' => 'liability']);
        \App\Models\JournalEntry::create(['journal_id' => $journal->id, 'account_id' => $revenue->id, 'type' => 'credit', 'amount' => 1000]);
        \App\Models\JournalEntry::create(['journal_id' => $journal->id, 'account_id' => $advance->id, 'type' => 'credit', 'amount' => 250]);
        $this->customer->recalculateBalances();
        $this->assertEquals(250, (float) $this->customer->fresh()->wallet_balance, 'Phantom advance shows up before repair');

        $this->artisan('sales:repair-journals', ['--apply' => true])->assertSuccessful();

        $this->assertBooksBalance();
        $this->assertEquals(-1000, $this->balance('Sales Revenue'));
        $this->assertEquals(600, $this->balance('Cost of Goods Sold'), 'COGS is kept');
        $this->assertCustomer(600, 0);
    }

    public function test_credit_limit_blocks_sale(): void
    {
        Setting::set('enable_customer_credit_limit', '1', 'boolean');
        $this->customer->update(['credit_limit' => 500]);

        $this->expectException(CreditLimitExceededException::class);

        try {
            $this->service->create($this->saleData(['paid_amount' => 100]));
        } finally {
            $this->assertEquals(0, Sale::count(), 'Nothing is saved when the limit blocks the sale');
        }
    }
}
