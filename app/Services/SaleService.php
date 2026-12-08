<?php

namespace App\Services;

use App\Exceptions\CreditLimitExceededException;
use App\Models\ActivityLog;
use App\Models\Batch;
use App\Models\ChartOfAccount;
use App\Models\Customer;
use App\Models\InventoryTransaction;
use App\Models\Journal;
use App\Models\JournalEntry;
use App\Models\ProductVariant;
use App\Models\Sale;
use App\Models\SaleItem;
use App\Models\SalePayment;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use InvalidArgumentException;

/**
 * The one place that creates, edits, deletes and fulfils sales.
 *
 * Used by the web POS/sales screens, the admin app API, the customer app API,
 * the AI assistant, the Steadfast webhook and the Steadfast sync command.
 *
 * Accounting model (all journals balance):
 *  - Sale journal (reference = Sale):            Dr Accounts Receivable (or Promotional Expense) / Cr Sales Revenue,
 *                                                plus Dr COGS / Cr Inventory (Finished) once stock is consumed.
 *  - Payment journal (reference = Customer):     Dr Cash/Bank (paid) + Dr Customer Advance (wallet used) / Cr Accounts Receivable.
 *  - Overpayment journal (reference = Customer): Dr Accounts Receivable / Cr Customer Advance for anything paid above the
 *                                                invoice total. Rebuilt on every create/edit.
 *
 * Customer total_due / wallet_balance are always refreshed from the ledger with
 * Customer::recalculateBalances() rather than adjusted by hand.
 */
class SaleService
{
    /** Statuses where the goods have left the warehouse ('shipped' comes from Steadfast). */
    public const DISPATCHED_STATUSES = ['dispatched', 'shipped', 'delivered'];

    public const DELIVERY_STATUSES = ['pending', 'accepted', 'processing', 'dispatched', 'shipped', 'delivered', 'cancelled'];

    /** Journal note prefixes. Customer::recalculateBalances() and older code look for these, so keep them stable. */
    private const NOTE_SALE = 'POS Sale ';
    private const NOTE_POS_PAYMENT = 'Payment for POS Sale ';
    private const NOTE_INVOICE_PAYMENT = 'Payment for Sale ';
    private const NOTE_OVERPAYMENT = 'Overpayment moved to advance for Sale ';

    // =========================================================================
    // Public API
    // =========================================================================

    /**
     * Create a sale.
     *
     * $data keys:
     *   customer_id, warehouse_id, date, items[] (product_variant_id, qty, unit_price?),
     *   discount?, delivery_charge?, is_promotional?, paid_amount?, payment_method? (chart_of_accounts id),
     *   payment_details?, delivery_method?, delivery_type?, delivery_status?, delivered_now?,
     *   shipping_address?, estimate_delivery_date?, source? ('admin'|'customer')
     *
     * $options keys:
     *   user_id            who is acting (defaults to the signed-in user, then 1)
     *   price_mode         'given' (default) | 'catalog' (ignore client prices) | 'given_or_catalog'
     *   use_wallet         apply the customer's advance balance automatically (default true)
     *   check_credit_limit enforce the credit limit on any unpaid amount (default true)
     *   label              short tag added to the sale journal note, e.g. 'Mobile'
     *   send_to_courier    book Steadfast orders with the courier right away (default true)
     *
     * @throws CreditLimitExceededException
     */
    public function create(array $data, array $options = []): Sale
    {
        return DB::transaction(function () use ($data, $options) {
            $userId = $this->userId($options);
            $customer = Customer::findOrFail($data['customer_id']);

            // Start from ledger-accurate balances so wallet use and the credit check are correct.
            $customer->recalculateBalances();

            $isPromotional = !empty($data['is_promotional']);
            $items = $this->prepareItems($data['items'] ?? [], $customer, $options['price_mode'] ?? 'given');
            [$subtotal, $totalWeight] = $this->itemTotals($items);

            $deliveryMethod = $data['delivery_method'] ?? null;
            $deliveryType = (int) ($data['delivery_type'] ?? 1);
            $deliveryCharge = $this->deliveryCharge($deliveryMethod, $deliveryType, $totalWeight, $data['delivery_charge'] ?? 0);
            $discount = round(max(0, (float) ($data['discount'] ?? 0)), 2);
            $total = round(max(0, $subtotal + $deliveryCharge - $discount), 2);

            $paid = $isPromotional ? 0.0 : round(max(0, (float) ($data['paid_amount'] ?? 0)), 2);
            $walletUsed = 0.0;
            if (!$isPromotional && ($options['use_wallet'] ?? true) && $paid < $total) {
                $walletUsed = round(max(0, min((float) $customer->wallet_balance, $total - $paid)), 2);
            }
            $due = $isPromotional ? 0.0 : round(max(0, $total - $paid - $walletUsed), 2);

            if ($due > 0 && ($options['check_credit_limit'] ?? true)) {
                $check = $customer->checkCreditLimit($due);
                if (!$check['allowed']) {
                    throw new CreditLimitExceededException($check);
                }
            }

            $cashAccount = $this->paymentAccount($data['payment_method'] ?? null);

            $sale = Sale::create([
                'invoice_no' => Sale::generateInvoiceNo($data['date'] ?? null),
                'customer_id' => $customer->id,
                'warehouse_id' => $data['warehouse_id'],
                'date' => $data['date'],
                'subtotal' => $subtotal,
                'discount' => $discount,
                'delivery_charge' => $deliveryCharge,
                'is_promotional' => $isPromotional,
                'total' => $total,
                'paid_amount' => 0,
                'due_amount' => $total,
                'payment_status' => 'due',
                'payment_method' => $isPromotional ? null : ($data['payment_method'] ?? null),
                'payment_details' => $data['payment_details'] ?? null,
                'delivery_method' => $deliveryMethod,
                'delivery_type' => $deliveryType,
                'delivery_status' => 'pending',
                'estimate_delivery_date' => $data['estimate_delivery_date'] ?? null,
                'shipping_address' => $data['shipping_address'] ?? null,
                'total_weight' => $totalWeight,
                'source' => $data['source'] ?? 'admin',
                'created_by' => $userId,
            ]);

            $this->writeItems($sale, $items);

            if ($paid > 0) {
                SalePayment::create([
                    'sale_id' => $sale->id,
                    'amount' => $paid,
                    'method' => $cashAccount->name,
                    'date' => $data['date'],
                    'reference' => 'POS Payment',
                ]);
            }
            if ($walletUsed > 0) {
                SalePayment::create([
                    'sale_id' => $sale->id,
                    'amount' => $walletUsed,
                    'method' => 'wallet',
                    'date' => $data['date'],
                    'reference' => 'Wallet Payment',
                ]);
            }

            $this->postSaleJournal($sale, $userId, $options['label'] ?? null);

            if ($paid > 0 || $walletUsed > 0) {
                $journal = $this->postPaymentJournal(
                    $sale, $customer, $paid, $walletUsed, $cashAccount, $data['date'],
                    self::NOTE_POS_PAYMENT . $sale->invoice_no, $userId
                );
                SalePayment::where('sale_id', $sale->id)->update(['journal_id' => $journal->id]);
            }

            $this->syncOverpaymentAdvance($sale, $userId);
            $this->syncPaymentTotals($sale);

            // Fulfilment
            $status = $this->initialStatus($data, $deliveryMethod);
            $this->applyStatusTimestamps($sale, $status, $userId);
            $sale->delivery_status = $status;
            $sale->save();

            if ($deliveryMethod === 'steadfast' && ($options['send_to_courier'] ?? true)) {
                SteadfastService::dispatchSale($sale);
            }
            if (in_array($status, self::DISPATCHED_STATUSES, true)) {
                $this->consumeStock($sale, $userId);
            }

            $customer->recalculateBalances();

            return $sale->fresh(['items', 'customer', 'payments']);
        });
    }

    /**
     * Edit a sale's items, prices, customer, warehouse and delivery details.
     *
     * Payments already recorded against the sale are kept as they are (their dates,
     * accounts and wallet use stay correct). To take a further payment while editing,
     * pass additional_payment (+ payment_method). To remove a payment, delete it from
     * the sale's payment list instead.
     *
     * $data keys: same as create(), plus additional_payment?, dispatched_at?, dispatched_by?, delivery_status?
     */
    public function update(Sale $sale, array $data, array $options = []): Sale
    {
        return DB::transaction(function () use ($sale, $data, $options) {
            $userId = $this->userId($options);
            $sale = Sale::lockForUpdate()->findOrFail($sale->id);
            $oldCustomerId = $sale->customer_id;
            $customer = Customer::findOrFail($data['customer_id'] ?? $sale->customer_id);

            // 1. Undo stock and the sale journal; keep payments.
            $this->revertStock($sale);
            $this->deleteSaleJournals($sale);

            // 2. Rebuild items and totals.
            $isPromotional = !empty($data['is_promotional']);
            $items = $this->prepareItems($data['items'] ?? [], $customer, $options['price_mode'] ?? 'given');
            [$subtotal, $totalWeight] = $this->itemTotals($items);

            $deliveryMethod = array_key_exists('delivery_method', $data) ? $data['delivery_method'] : $sale->delivery_method;
            $deliveryType = (int) ($data['delivery_type'] ?? $sale->delivery_type ?? 1);
            $deliveryCharge = $this->deliveryCharge($deliveryMethod, $deliveryType, $totalWeight, $data['delivery_charge'] ?? 0);
            $discount = round(max(0, (float) ($data['discount'] ?? 0)), 2);
            $total = round(max(0, $subtotal + $deliveryCharge - $discount), 2);

            SaleItem::where('sale_id', $sale->id)->delete();

            $sale->fill([
                'customer_id' => $customer->id,
                'warehouse_id' => $data['warehouse_id'] ?? $sale->warehouse_id,
                'date' => $data['date'] ?? $sale->date,
                'subtotal' => $subtotal,
                'discount' => $discount,
                'delivery_charge' => $deliveryCharge,
                'is_promotional' => $isPromotional,
                'total' => $total,
                'delivery_method' => $deliveryMethod,
                'delivery_type' => $deliveryType,
                'shipping_address' => $data['shipping_address'] ?? $sale->shipping_address,
                'total_weight' => $totalWeight,
            ]);
            if (array_key_exists('payment_details', $data)) {
                $sale->payment_details = $data['payment_details'];
            }
            if (array_key_exists('estimate_delivery_date', $data)) {
                $sale->estimate_delivery_date = $data['estimate_delivery_date'];
            }
            if (array_key_exists('dispatched_at', $data)) {
                $sale->dispatched_at = $data['dispatched_at'];
            }
            if (array_key_exists('dispatched_by', $data)) {
                $sale->dispatched_by = $data['dispatched_by'];
            }
            $sale->save();

            $this->writeItems($sale, $items);

            // 3. Payments now belong to the (possibly new) customer.
            if ($oldCustomerId != $customer->id) {
                $this->movePaymentJournalsToCustomer($sale, $customer->id);
            }

            // 4. Optional extra payment taken while editing.
            $additional = $isPromotional ? 0.0 : round(max(0, (float) ($data['additional_payment'] ?? 0)), 2);
            if ($additional > 0) {
                $cashAccount = $this->paymentAccount($data['payment_method'] ?? null);
                $date = now()->toDateString();
                $payment = SalePayment::create([
                    'sale_id' => $sale->id,
                    'amount' => $additional,
                    'method' => $cashAccount->name,
                    'date' => $date,
                    'reference' => 'Invoice Payment',
                ]);
                $journal = $this->postPaymentJournal(
                    $sale, $customer, $additional, 0, $cashAccount, $date,
                    self::NOTE_INVOICE_PAYMENT . $sale->invoice_no, $userId
                );
                $payment->update(['journal_id' => $journal->id]);
                $sale->payment_method = $cashAccount->id;
            }

            // 5. Rebuild the sale journal and any overpayment advance.
            $this->postSaleJournal($sale, $userId, 'Updated');
            $this->syncOverpaymentAdvance($sale, $userId);
            $this->syncPaymentTotals($sale);

            // 6. Delivery status and stock.
            $status = $data['delivery_status'] ?? $sale->delivery_status ?? 'pending';
            if ($sale->dispatched_at && !in_array($status, self::DISPATCHED_STATUSES, true)) {
                $status = 'dispatched';
            }
            $this->applyStatusTimestamps($sale, $status, $userId);
            $sale->delivery_status = $status;
            $sale->save();

            if (in_array($status, self::DISPATCHED_STATUSES, true)) {
                $this->consumeStock($sale, $userId);
            }

            ActivityLog::create([
                'user_id' => $userId,
                'action' => 'sale_updated',
                'reference_type' => Sale::class,
                'reference_id' => $sale->id,
                'description' => 'Order items and totals were modified.',
            ]);

            $customer->recalculateBalances();
            if ($oldCustomerId != $customer->id && ($oldCustomer = Customer::find($oldCustomerId))) {
                $oldCustomer->recalculateBalances();
            }

            return $sale->fresh(['items', 'customer', 'payments']);
        });
    }

    /**
     * Delete a sale and everything it created: stock movements, journals and payments.
     */
    public function delete(Sale $sale): void
    {
        DB::transaction(function () use ($sale) {
            $sale = Sale::lockForUpdate()->findOrFail($sale->id);
            $customerId = $sale->customer_id;

            $this->revertStock($sale);

            $journalIds = collect();
            $sharedJournalIds = collect();

            // Sale journal(s)
            $journalIds = $journalIds->merge(
                Journal::where('reference_type', Sale::class)->where('reference_id', $sale->id)->pluck('id')
            );

            // Payment journals
            $payments = SalePayment::where('sale_id', $sale->id)->get();
            if ($payments->isNotEmpty()) {
                $journalIds = $journalIds->merge(
                    Journal::where('reference_type', SalePayment::class)->whereIn('reference_id', $payments->pluck('id'))->pluck('id')
                );
            }
            foreach ($payments as $payment) {
                if (empty($payment->journal_id)) {
                    continue;
                }
                $isShared = SalePayment::where('journal_id', $payment->journal_id)->where('sale_id', '!=', $sale->id)->exists();
                if (!$isShared) {
                    $journalIds->push($payment->journal_id);
                    continue;
                }
                // A settlement journal that also pays other invoices: only take this sale's share out.
                $sharedJournalIds->push($payment->journal_id);
                $shared = Journal::with('entries')->find($payment->journal_id);
                foreach ($shared?->entries ?? [] as $entry) {
                    $entry->amount = max(0, $entry->amount - (float) $payment->amount);
                    $entry->save();
                }
            }

            // Older journals that only mention the invoice number in their notes.
            if (!empty($sale->invoice_no)) {
                $journalIds = $journalIds->merge(
                    Journal::where('notes', 'LIKE', '%' . $sale->invoice_no . '%')->pluck('id')
                );
            }

            $journalIds = $journalIds->unique()->filter()->diff($sharedJournalIds)->values();
            if ($journalIds->isNotEmpty()) {
                JournalEntry::whereIn('journal_id', $journalIds)->delete();
                Journal::whereIn('id', $journalIds)->delete();
            }

            SalePayment::where('sale_id', $sale->id)->delete();
            SaleItem::where('sale_id', $sale->id)->delete();
            $sale->delete();

            if ($customer = Customer::find($customerId)) {
                $customer->recalculateBalances();
            }
        });
    }

    /**
     * Change the delivery status: stamps dispatch/delivery times, sends Steadfast orders,
     * and consumes or returns stock when the order crosses the dispatched line.
     */
    public function changeDeliveryStatus(Sale $sale, string $newStatus, array $options = []): Sale
    {
        return DB::transaction(function () use ($sale, $newStatus, $options) {
            $userId = $this->userId($options);
            $sale = Sale::lockForUpdate()->findOrFail($sale->id);
            $oldStatus = $sale->delivery_status;

            $this->applyStatusTimestamps($sale, $newStatus, $userId);
            $sale->delivery_status = $newStatus;
            $sale->save();

            if ($newStatus === 'accepted' && $oldStatus !== 'accepted' && $sale->delivery_method === 'steadfast') {
                SteadfastService::dispatchSale($sale);
            }

            $this->syncStockWithStatus($sale, $oldStatus, $userId);

            if ($oldStatus !== $newStatus) {
                ActivityLog::create([
                    'user_id' => $userId,
                    'action' => 'status_updated',
                    'reference_type' => Sale::class,
                    'reference_id' => $sale->id,
                    'description' => 'Delivery status changed from ' . ucfirst($oldStatus ?? 'pending') . ' to ' . ucfirst($newStatus),
                ]);
            }

            return $sale->fresh();
        });
    }

    /**
     * Consume or return stock after something else (courier webhook / sync) already changed the status.
     */
    public function syncStockWithStatus(Sale $sale, ?string $oldStatus, ?int $userId = null): void
    {
        $was = in_array($oldStatus, self::DISPATCHED_STATUSES, true);
        $is = in_array($sale->delivery_status, self::DISPATCHED_STATUSES, true);

        if ($is && !$was) {
            $this->consumeStock($sale, $userId);
        } elseif ($was && !$is) {
            $this->revertStock($sale);
        }
    }

    /**
     * Take the sale's quantities out of stock (FIFO over the warehouse's batches) and book COGS.
     * Does nothing if stock was already taken for this sale.
     */
    public function consumeStock(Sale $sale, ?int $userId = null): void
    {
        $userId = $userId ?? $this->userId([]);

        if (InventoryTransaction::where('reference_type', Sale::class)->where('reference_id', $sale->id)->exists()) {
            return;
        }

        $date = $sale->dispatched_at ?? $sale->date;
        $totalCogs = 0.0;

        $quantities = SaleItem::where('sale_id', $sale->id)
            ->get()
            ->groupBy('product_variant_id')
            ->map(fn (Collection $rows) => (float) $rows->sum('qty'));

        foreach ($quantities as $variantId => $qty) {
            $remaining = $qty;

            $batches = Batch::where('product_variant_id', $variantId)
                ->where('warehouse_id', $sale->warehouse_id)
                ->where('remaining_qty', '>', 0)
                ->orderBy('id')
                ->lockForUpdate()
                ->get();

            foreach ($batches as $batch) {
                if ($remaining <= 0) {
                    break;
                }
                $take = min((float) $batch->remaining_qty, $remaining);
                $totalCogs += $this->takeFromBatch($sale, $batch, $variantId, $take, $date, $userId);
                $remaining -= $take;
            }

            // Not enough packed stock: try repacking from raw stock.
            if (round($remaining, 4) > 0) {
                $autoBatch = StockReconciliationService::autoRepackageRawToVariant(
                    $sale->warehouse_id,
                    $variantId,
                    $remaining,
                    $date,
                    'Auto-repackaged for Sale #' . ($sale->invoice_no ?? $sale->id)
                );
                if ($autoBatch && $autoBatch->remaining_qty > 0) {
                    $take = min((float) $autoBatch->remaining_qty, $remaining);
                    $totalCogs += $this->takeFromBatch($sale, $autoBatch, $variantId, $take, $date, $userId);
                    $remaining -= $take;
                }
            }

            // Still short: let the latest batch go negative (existing policy, see KNOWN-ISSUES B5).
            if (round($remaining, 4) > 0) {
                $batch = Batch::where('product_variant_id', $variantId)
                    ->where('warehouse_id', $sale->warehouse_id)
                    ->latest('id')
                    ->first();
                if (!$batch) {
                    $variant = ProductVariant::find($variantId);
                    $batch = Batch::create([
                        'batch_no' => 'B-POS-' . $sale->id . '-' . $variantId,
                        'product_id' => $variant?->product_id ?? 1,
                        'product_variant_id' => $variantId,
                        'warehouse_id' => $sale->warehouse_id,
                        'qty_in' => 0,
                        'qty_out' => 0,
                        'remaining_qty' => 0,
                        'cost_per_unit' => 0,
                    ]);
                }
                $totalCogs += $this->takeFromBatch($sale, $batch, $variantId, $remaining, $date, $userId);
            }
        }

        $totalCogs = round($totalCogs, 2);
        if ($totalCogs > 0) {
            $journal = Journal::where('reference_type', Sale::class)->where('reference_id', $sale->id)->first();
            if ($journal) {
                $this->entry($journal, $this->account('Cost of Goods Sold', 'expense'), 'debit', $totalCogs);
                $this->entry($journal, $this->account('Inventory (Finished)', 'asset'), 'credit', $totalCogs);
            }
        }
    }

    /**
     * Put the sale's quantities back into the batches they came from and remove the COGS lines.
     */
    public function revertStock(Sale $sale): void
    {
        $transactions = InventoryTransaction::where('reference_type', Sale::class)
            ->where('reference_id', $sale->id)
            ->get();

        foreach ($transactions as $txn) {
            if ($txn->batch_id && ($batch = Batch::lockForUpdate()->find($txn->batch_id))) {
                $batch->qty_out = (float) $batch->qty_out - (float) $txn->qty_out;
                $batch->remaining_qty = (float) $batch->remaining_qty + (float) $txn->qty_out;
                $batch->save();
            }
            // Delete one by one so InventoryTransactionObserver restores the stock caches.
            $txn->delete();
        }

        $journalIds = Journal::where('reference_type', Sale::class)->where('reference_id', $sale->id)->pluck('id');
        if ($journalIds->isNotEmpty()) {
            JournalEntry::whereIn('journal_id', $journalIds)
                ->whereIn('account_id', [
                    $this->account('Cost of Goods Sold', 'expense')->id,
                    $this->account('Inventory (Finished)', 'asset')->id,
                ])
                ->delete();
        }
    }

    /**
     * Rebuild a sale's own journals (sale + COGS + overpayment advance) from its current
     * items, stock movements and payments. Payments and their journals are not touched.
     * Used to repair journals written by the old edit code.
     */
    public function rebuildJournals(Sale $sale, ?int $userId = null): void
    {
        DB::transaction(function () use ($sale, $userId) {
            $userId = $userId ?? $this->userId([]);
            $cogs = round((float) InventoryTransaction::where('reference_type', Sale::class)
                ->where('reference_id', $sale->id)
                ->sum('cost'), 2);

            $this->deleteSaleJournals($sale);
            $journal = $this->postSaleJournal($sale, $userId, 'Rebuilt');
            if ($cogs > 0) {
                $this->entry($journal, $this->account('Cost of Goods Sold', 'expense'), 'debit', $cogs);
                $this->entry($journal, $this->account('Inventory (Finished)', 'asset'), 'credit', $cogs);
            }
            $this->syncOverpaymentAdvance($sale, $userId);
            $this->syncPaymentTotals($sale);
        });
    }

    /**
     * Recompute paid / due / payment status from the payments recorded against the sale.
     */
    public function syncPaymentTotals(Sale $sale): void
    {
        $paidTotal = (float) SalePayment::where('sale_id', $sale->id)->sum('amount');
        $receivable = $sale->is_promotional ? 0.0 : (float) $sale->total;
        $applied = round(min($receivable, $paidTotal), 2);
        $due = round(max(0, $receivable - $applied), 2);

        $sale->paid_amount = $applied;
        $sale->due_amount = $due;
        $sale->payment_status = $due <= 0 ? 'paid' : ($applied > 0 ? 'partial' : 'due');
        $sale->save();
    }

    /**
     * Unit price from the catalogue for this customer's type.
     */
    public function catalogPrice(ProductVariant $variant, Customer $customer): float
    {
        return match (true) {
            $customer->customer_type === 'dealer' && (float) $variant->dealer_price > 0 => (float) $variant->dealer_price,
            $customer->customer_type === 'special_dealer' && (float) $variant->special_dealer_price > 0 => (float) $variant->special_dealer_price,
            default => (float) $variant->price,
        };
    }

    // =========================================================================
    // Internals
    // =========================================================================

    private function userId(array $options): int
    {
        return (int) ($options['user_id'] ?? auth()->id() ?? 1);
    }

    /**
     * Normalise items: resolve prices, merge repeated lines of the same variant at the same price.
     *
     * @return array<int, array{variant: ProductVariant, qty: float, unit_price: float}>
     */
    private function prepareItems(array $rawItems, Customer $customer, string $priceMode): array
    {
        if (empty($rawItems)) {
            throw new InvalidArgumentException('A sale needs at least one item.');
        }

        $merged = [];
        foreach ($rawItems as $raw) {
            $variant = ProductVariant::with('unit')->findOrFail($raw['product_variant_id']);
            $qty = (float) ($raw['qty'] ?? 0);
            if ($qty <= 0) {
                throw new InvalidArgumentException("Quantity must be greater than zero for {$variant->name}.");
            }

            $given = isset($raw['unit_price']) ? (float) $raw['unit_price'] : null;
            $price = match ($priceMode) {
                'catalog' => $this->catalogPrice($variant, $customer),
                'given_or_catalog' => ($given !== null && $given > 0) ? $given : $this->catalogPrice($variant, $customer),
                'given' => $given ?? throw new InvalidArgumentException("Unit price is required for {$variant->name}."),
                default => throw new InvalidArgumentException("Unknown price mode '{$priceMode}'."),
            };
            $price = round($price, 2);

            $key = $variant->id . '@' . $price;
            if (!isset($merged[$key])) {
                $merged[$key] = ['variant' => $variant, 'qty' => 0.0, 'unit_price' => $price];
            }
            $merged[$key]['qty'] += $qty;
        }

        return array_values($merged);
    }

    /** @return array{0: float, 1: float} subtotal, total weight */
    private function itemTotals(array $items): array
    {
        $subtotal = 0.0;
        $weight = 0.0;
        foreach ($items as $item) {
            $subtotal += $item['qty'] * $item['unit_price'];
            $weight += $item['qty'] * (float) $item['variant']->getBaseQuantity();
        }

        return [round($subtotal, 2), round($weight, 3)];
    }

    private function writeItems(Sale $sale, array $items): void
    {
        foreach ($items as $item) {
            SaleItem::create([
                'sale_id' => $sale->id,
                'product_variant_id' => $item['variant']->id,
                'batch_id' => null,
                'qty' => $item['qty'],
                'unit_price' => $item['unit_price'],
                'total_price' => round($item['qty'] * $item['unit_price'], 2),
                'total_weight' => round($item['qty'] * (float) $item['variant']->getBaseQuantity(), 3),
            ]);
        }
    }

    /** Steadfast home delivery is ৳20 per started kg; Steadfast point delivery is free; other methods use the entered charge. */
    private function deliveryCharge(?string $method, int $type, float $weight, $entered): float
    {
        if ($method === 'steadfast') {
            return $type === 0 ? (float) (max(1, ceil($weight)) * 20) : 0.0;
        }

        return round(max(0, (float) $entered), 2);
    }

    private function initialStatus(array $data, ?string $deliveryMethod): string
    {
        if ($deliveryMethod === 'steadfast') {
            return 'accepted';
        }
        if (!empty($data['delivered_now'])) {
            return 'delivered';
        }
        $status = $data['delivery_status'] ?? 'pending';

        return in_array($status, self::DELIVERY_STATUSES, true) ? $status : 'pending';
    }

    private function applyStatusTimestamps(Sale $sale, string $status, int $userId): void
    {
        if (in_array($status, self::DISPATCHED_STATUSES, true) && !$sale->dispatched_at) {
            $sale->dispatched_at = now();
            $sale->dispatched_by = $sale->dispatched_by ?? $userId;
        }
        if ($status === 'delivered' && !$sale->delivered_at) {
            $sale->delivered_at = now();
            $sale->delivered_by = $sale->delivered_by ?? $userId;
        }
    }

    private function postSaleJournal(Sale $sale, int $userId, ?string $label): Journal
    {
        $tags = array_filter([$label, $sale->is_promotional ? 'Promotional' : null]);
        $journal = Journal::create([
            'journal_no' => 'JNL-' . strtoupper(Str::random(6)),
            'date' => $sale->date,
            'reference_type' => Sale::class,
            'reference_id' => $sale->id,
            'notes' => self::NOTE_SALE . $sale->invoice_no . ($tags ? ' (' . implode(', ', $tags) . ')' : ''),
            'created_by' => $userId,
        ]);

        $total = round((float) $sale->total, 2);
        if ($total > 0) {
            $debitAccount = $sale->is_promotional
                ? $this->account('Promotional Expense', 'expense')
                : $this->account('Accounts Receivable', 'asset');
            $this->entry($journal, $debitAccount, 'debit', $total);
            $this->entry($journal, $this->account('Sales Revenue', 'income'), 'credit', $total);
        }

        return $journal;
    }

    private function postPaymentJournal(
        Sale $sale,
        Customer $customer,
        float $paid,
        float $walletUsed,
        ChartOfAccount $cashAccount,
        $date,
        string $notes,
        int $userId
    ): Journal {
        $journal = Journal::create([
            'journal_no' => 'PAY-' . strtoupper(Str::random(6)),
            'date' => $date,
            'reference_type' => Customer::class,
            'reference_id' => $customer->id,
            'notes' => $notes,
            'created_by' => $userId,
        ]);

        if ($paid > 0) {
            $this->entry($journal, $cashAccount, 'debit', $paid);
        }
        if ($walletUsed > 0) {
            $this->entry($journal, $this->account('Customer Advance', 'liability'), 'debit', $walletUsed);
        }
        $this->entry($journal, $this->account('Accounts Receivable', 'asset'), 'credit', round($paid + $walletUsed, 2));

        return $journal;
    }

    /**
     * Anything paid above the invoice total becomes customer advance (wallet).
     * One journal per sale, rebuilt every time.
     */
    private function syncOverpaymentAdvance(Sale $sale, int $userId): void
    {
        $this->deleteOverpaymentJournals($sale);

        $paidTotal = (float) SalePayment::where('sale_id', $sale->id)->sum('amount');
        $receivable = $sale->is_promotional ? 0.0 : (float) $sale->total;
        $excess = round($paidTotal - $receivable, 2);
        if ($excess <= 0) {
            return;
        }

        $journal = Journal::create([
            'journal_no' => 'ADV-' . strtoupper(Str::random(6)),
            'date' => $sale->date,
            'reference_type' => Customer::class,
            'reference_id' => $sale->customer_id,
            'notes' => self::NOTE_OVERPAYMENT . $sale->invoice_no,
            'created_by' => $userId,
        ]);
        $this->entry($journal, $this->account('Accounts Receivable', 'asset'), 'debit', $excess);
        $this->entry($journal, $this->account('Customer Advance', 'liability'), 'credit', $excess);
    }

    private function deleteSaleJournals(Sale $sale): void
    {
        $ids = Journal::where('reference_type', Sale::class)->where('reference_id', $sale->id)->pluck('id');
        if ($ids->isNotEmpty()) {
            JournalEntry::whereIn('journal_id', $ids)->delete();
            Journal::whereIn('id', $ids)->delete();
        }
        $this->deleteOverpaymentJournals($sale);
    }

    private function deleteOverpaymentJournals(Sale $sale): void
    {
        $ids = Journal::where('reference_type', Customer::class)
            ->where('notes', self::NOTE_OVERPAYMENT . $sale->invoice_no)
            ->pluck('id');
        if ($ids->isNotEmpty()) {
            JournalEntry::whereIn('journal_id', $ids)->delete();
            Journal::whereIn('id', $ids)->delete();
        }
    }

    /** When a sale is moved to another customer, its payment journals follow it. */
    private function movePaymentJournalsToCustomer(Sale $sale, int $customerId): void
    {
        $journalIds = SalePayment::where('sale_id', $sale->id)->whereNotNull('journal_id')->pluck('journal_id')->unique();
        foreach ($journalIds as $journalId) {
            $shared = SalePayment::where('journal_id', $journalId)->where('sale_id', '!=', $sale->id)->exists();
            if (!$shared) {
                Journal::where('id', $journalId)
                    ->where('reference_type', Customer::class)
                    ->update(['reference_id' => $customerId]);
            }
        }
    }

    private function takeFromBatch(Sale $sale, Batch $batch, int $variantId, float $qty, $date, int $userId): float
    {
        $cost = round($qty * (float) $batch->cost_per_unit, 2);

        $batch->qty_out = (float) $batch->qty_out + $qty;
        $batch->remaining_qty = (float) $batch->remaining_qty - $qty;
        $batch->save();

        InventoryTransaction::create([
            'warehouse_id' => $sale->warehouse_id,
            'product_id' => $batch->product_id,
            'product_variant_id' => $variantId,
            'batch_id' => $batch->id,
            'type' => 'sale',
            'qty_in' => 0,
            'qty_out' => $qty,
            'cost' => $cost,
            'reference_type' => Sale::class,
            'reference_id' => $sale->id,
            'date' => $date,
            'created_by' => $userId,
        ]);

        return $cost;
    }

    private function paymentAccount($accountId): ChartOfAccount
    {
        return ($accountId ? ChartOfAccount::find($accountId) : null)
            ?? $this->account('Cash', 'asset');
    }

    private function account(string $name, string $type): ChartOfAccount
    {
        return ChartOfAccount::firstOrCreate(['name' => $name], ['type' => $type]);
    }

    private function entry(Journal $journal, ChartOfAccount $account, string $type, float $amount): void
    {
        JournalEntry::create([
            'journal_id' => $journal->id,
            'account_id' => $account->id,
            'type' => $type,
            'amount' => round($amount, 2),
        ]);
    }
}
