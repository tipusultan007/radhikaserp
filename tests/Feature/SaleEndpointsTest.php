<?php

namespace Tests\Feature;

use App\Models\Sale;
use App\Models\SalePayment;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Notification;
use Laravel\Sanctum\Sanctum;
use Spatie\Permission\Models\Permission;
use Spatie\Permission\PermissionRegistrar;

/**
 * The web screens and both app APIs must all go through SaleService and agree on the numbers.
 */
class SaleEndpointsTest extends SaleTestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        Notification::fake();
        Http::fake();

        foreach (['view sales', 'create sales', 'edit sales', 'delete sales'] as $name) {
            Permission::firstOrCreate(['name' => $name, 'guard_name' => 'web']);
        }
        $this->user->givePermissionTo(['view sales', 'create sales', 'edit sales', 'delete sales']);
        app(PermissionRegistrar::class)->forgetCachedPermissions();
    }

    private function formItems(int $qty, float $price = 100): array
    {
        return [['product_variant_id' => $this->variant->id, 'qty' => $qty, 'unit_price' => $price]];
    }

    public function test_web_create_edit_and_delete(): void
    {
        $this->post('/sales', $this->saleData(['paid_amount' => 300, 'delivered_now' => 1]))
            ->assertRedirect(route('sales.index'))
            ->assertSessionHasNoErrors();

        $sale = Sale::latest('id')->firstOrFail();
        $this->assertEquals('delivered', $sale->delivery_status);
        $this->assertEquals(40.0, $this->stock());
        $this->assertCustomer(700, 0);

        // Edit: 12 packs, take a further 200 by bank.
        $this->put("/sales/{$sale->id}", [
            'customer_id' => $this->customer->id,
            'warehouse_id' => $this->warehouse->id,
            'date' => '2026-12-08',
            'items' => $this->formItems(12),
            'additional_payment' => 200,
            'payment_method' => $this->bank->id,
        ])->assertRedirect(route('sales.index'))->assertSessionHasNoErrors();

        $sale->refresh();
        $this->assertEquals(1200, (float) $sale->total);
        $this->assertEquals(500, (float) $sale->paid_amount);
        $this->assertEquals(38.0, $this->stock());
        $this->assertBooksBalance();
        $this->assertCustomer(700, 0);

        $this->delete("/sales/{$sale->id}")->assertRedirect(route('sales.index'));
        $this->assertEquals(50.0, $this->stock());
        $this->assertBooksBalance();
        $this->assertCustomer(0, 0);
    }

    public function test_web_status_change_moves_stock(): void
    {
        $this->post('/sales', $this->saleData())->assertSessionHasNoErrors();
        $sale = Sale::latest('id')->firstOrFail();
        $this->assertEquals(50.0, $this->stock());

        $this->postJson("/sales/{$sale->id}/update-details", ['delivery_status' => 'delivered'])
            ->assertOk()->assertJson(['delivery_status' => 'delivered']);
        $this->assertEquals(40.0, $this->stock());

        $this->postJson("/sales/{$sale->id}/update-details", ['delivery_status' => 'cancelled'])->assertOk();
        $this->assertEquals(50.0, $this->stock());
        $this->assertBooksBalance();
    }

    public function test_admin_app_create_edit_status_and_delete(): void
    {
        Sanctum::actingAs($this->user);

        $response = $this->postJson('/api/admin/sales', $this->saleData(['paid_amount' => 200]))->assertCreated();
        $saleId = $response->json('sale.id');
        $this->assertCustomer(800, 0);

        // The app re-sends the invoice's total paid amount; only the increase is a new payment.
        $this->putJson("/api/admin/sales/{$saleId}", [
            'warehouse_id' => $this->warehouse->id,
            'items' => $this->formItems(10),
            'paid_amount' => 500,
            'payment_method' => $this->cash->id,
        ])->assertOk();
        $this->assertEquals(2, SalePayment::where('sale_id', $saleId)->count());
        $this->assertCustomer(500, 0);

        // Re-sending the same total must not add another payment.
        $this->putJson("/api/admin/sales/{$saleId}", [
            'warehouse_id' => $this->warehouse->id,
            'items' => $this->formItems(10),
            'paid_amount' => 500,
        ])->assertOk();
        $this->assertEquals(2, SalePayment::where('sale_id', $saleId)->count());

        $this->patchJson("/api/admin/sales/{$saleId}/delivery-status", ['delivery_status' => 'delivered'])->assertOk();
        $this->assertEquals(40.0, $this->stock());

        $this->patchJson("/api/admin/sales/{$saleId}/delivery-status", ['delivery_status' => 'pending'])->assertOk();
        $this->assertEquals(50.0, $this->stock(), 'Stock totals must come back when the app un-dispatches');
        $this->assertEquals(50.0, (float) $this->batch->fresh()->remaining_qty);

        $this->deleteJson("/api/admin/sales/{$saleId}")->assertOk();
        $this->assertBooksBalance();
        $this->assertCustomer(0, 0);
    }

    public function test_customer_app_order_charges_catalogue_price(): void
    {
        Sanctum::actingAs($this->customer);

        $this->postJson('/api/customer/orders', [
            'items' => [['product_variant_id' => $this->variant->id, 'qty' => 3, 'unit_price' => 1]],
            'shipping_address' => 'Dhaka',
        ])->assertCreated();

        $sale = Sale::latest('id')->firstOrFail();
        $this->assertEquals('customer', $sale->source);
        $this->assertEquals(90, (float) $sale->items->first()->unit_price, 'Dealer price, not the 1 Taka sent by the app');
        $this->assertEquals(270, (float) $sale->total);
        $this->assertEquals('pending', $sale->delivery_status);
        $this->assertBooksBalance();
        $this->assertCustomer(270, 0);
    }
}
