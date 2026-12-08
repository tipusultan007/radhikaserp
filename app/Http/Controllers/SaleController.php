<?php

namespace App\Http\Controllers;

use App\Models\Sale;
use App\Models\SaleItem;
use App\Models\SalePayment;
use App\Models\Customer;
use App\Models\Warehouse;
use App\Models\Product;
use App\Models\ProductVariant;
use App\Models\Batch;
use App\Models\InventoryTransaction;
use App\Models\Journal;
use App\Models\JournalEntry;
use App\Models\ChartOfAccount;
use App\Exceptions\CreditLimitExceededException;
use App\Services\SaleService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class SaleController extends Controller
{
    public function index(Request $request)
    {
        $query = Sale::with(['customer', 'warehouse']);

        if ($request->filled('start_date')) {
            $query->whereDate('date', '>=', $request->start_date);
        }
        
        if ($request->filled('end_date')) {
            $query->whereDate('date', '<=', $request->end_date);
        }
        
        if ($request->filled('invoice_no')) {
            $query->where('invoice_no', 'like', '%' . $request->invoice_no . '%');
        }

        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function($q) use ($search) {
                $q->where('invoice_no', 'like', "%{$search}%")
                  ->orWhereHas('customer', function($cq) use ($search) {
                      $cq->where('name', 'like', "%{$search}%")
                         ->orWhere('phone', 'like', "%{$search}%")
                         ->orWhere('company', 'like', "%{$search}%");
                  });
            });
        }
        
        if ($request->filled('customer_id')) {
            $query->where('customer_id', $request->customer_id);
        }
        
        if ($request->filled('status')) {
            $query->where('payment_status', $request->status);
        }

        if ($request->filled('source')) {
            if ($request->source === 'admin') {
                $query->where(function ($q) {
                    $q->where('source', 'admin')->orWhereNull('source');
                });
            } else {
                $query->where('source', $request->source);
            }
        }

        if ($request->filled('is_promotional')) {
            $query->where('is_promotional', $request->is_promotional == '1');
        }

        if ($request->filled('delivery_status')) {
            if ($request->delivery_status === 'pending') {
                $query->where(function($q) {
                    $q->where('delivery_status', 'pending')->orWhere(function($subQ) {
                        $subQ->whereNull('delivery_status')->whereNull('dispatched_at')->whereNull('delivered_at');
                    });
                });
            } elseif ($request->delivery_status === 'accepted') {
                $query->where('delivery_status', 'accepted');
            } elseif ($request->delivery_status === 'processing') {
                $query->where('delivery_status', 'processing');
            } elseif ($request->delivery_status === 'cancelled') {
                $query->where('delivery_status', 'cancelled');
            } elseif ($request->delivery_status === 'dispatched') {
                $query->where(function($q) {
                    $q->where('delivery_status', 'dispatched')->orWhere(function($subQ) {
                        $subQ->whereNull('delivery_status')->whereNotNull('dispatched_at')->whereNull('delivered_at');
                    });
                });
            } elseif ($request->delivery_status === 'delivered') {
                $query->where(function($q) {
                    $q->where('delivery_status', 'delivered')->orWhere(function($subQ) {
                        $subQ->whereNull('delivery_status')->whereNotNull('delivered_at');
                    });
                });
            }
        }

        $sales = $query->orderBy('id', 'desc')->paginate(15)->withQueryString();
        $customers = Customer::orderBy('name')->get();
        
        $totalSalesCount = Sale::count();
        $pendingSalesCount = Sale::where(function($q) {
            $q->where('delivery_status', 'pending')->orWhere(function($subQ) {
                $subQ->whereNull('delivery_status')->whereNull('dispatched_at')->whereNull('delivered_at');
            });
        })->count();
        $acceptedSalesCount = Sale::where('delivery_status', 'accepted')->count();
        $processingSalesCount = Sale::where('delivery_status', 'processing')->count();
        $cancelledSalesCount = Sale::where('delivery_status', 'cancelled')->count();
        $dispatchedSalesCount = Sale::where(function($q) {
            $q->where('delivery_status', 'dispatched')->orWhere(function($subQ) {
                $subQ->whereNull('delivery_status')->whereNotNull('dispatched_at')->whereNull('delivered_at');
            });
        })->count();
        $deliveredSalesCount = Sale::where(function($q) {
            $q->where('delivery_status', 'delivered')->orWhere(function($subQ) {
                $subQ->whereNull('delivery_status')->whereNotNull('delivered_at');
            });
        })->count();

        return view('sales.index', compact('sales', 'customers', 'totalSalesCount', 'pendingSalesCount', 'acceptedSalesCount', 'processingSalesCount', 'cancelledSalesCount', 'dispatchedSalesCount', 'deliveredSalesCount'));
    }

    public function export(Request $request)
    {
        $query = Sale::with(['customer', 'warehouse']);

        if ($request->filled('start_date')) {
            $query->whereDate('date', '>=', $request->start_date);
        }
        
        if ($request->filled('end_date')) {
            $query->whereDate('date', '<=', $request->end_date);
        }
        
        if ($request->filled('invoice_no')) {
            $query->where('invoice_no', 'like', '%' . $request->invoice_no . '%');
        }

        if ($request->filled('search')) {
            $search = $request->search;
            $query->where(function($q) use ($search) {
                $q->where('invoice_no', 'like', "%{$search}%")
                  ->orWhereHas('customer', function($cq) use ($search) {
                      $cq->where('name', 'like', "%{$search}%")
                         ->orWhere('phone', 'like', "%{$search}%")
                         ->orWhere('company', 'like', "%{$search}%");
                  });
            });
        }
        
        if ($request->filled('customer_id')) {
            $query->where('customer_id', $request->customer_id);
        }
        
        if ($request->filled('status')) {
            $query->where('payment_status', $request->status);
        }

        if ($request->filled('source')) {
            if ($request->source === 'admin') {
                $query->where(function ($q) {
                    $q->where('source', 'admin')->orWhereNull('source');
                });
            } else {
                $query->where('source', $request->source);
            }
        }

        if ($request->filled('delivery_status')) {
            if ($request->delivery_status === 'pending') {
                $query->where(function($q) {
                    $q->where('delivery_status', 'pending')->orWhere(function($subQ) {
                        $subQ->whereNull('delivery_status')->whereNull('dispatched_at')->whereNull('delivered_at');
                    });
                });
            } elseif ($request->delivery_status === 'accepted') {
                $query->where('delivery_status', 'accepted');
            } elseif ($request->delivery_status === 'processing') {
                $query->where('delivery_status', 'processing');
            } elseif ($request->delivery_status === 'cancelled') {
                $query->where('delivery_status', 'cancelled');
            } elseif ($request->delivery_status === 'dispatched') {
                $query->where(function($q) {
                    $q->where('delivery_status', 'dispatched')->orWhere(function($subQ) {
                        $subQ->whereNull('delivery_status')->whereNotNull('dispatched_at')->whereNull('delivered_at');
                    });
                });
            } elseif ($request->delivery_status === 'delivered') {
                $query->where(function($q) {
                    $q->where('delivery_status', 'delivered')->orWhere(function($subQ) {
                        $subQ->whereNull('delivery_status')->whereNotNull('delivered_at');
                    });
                });
            }
        }

        $sales = $query->latest('date')->get();

        $headers = array(
            "Content-type"        => "text/csv",
            "Content-Disposition" => "attachment; filename=sales_export_" . date('Y-m-d_H-i-s') . ".csv",
            "Pragma"              => "no-cache",
            "Cache-Control"       => "must-revalidate, post-check=0, pre-check=0",
            "Expires"             => "0"
        );

        $callback = function() use($sales) {
            $file = fopen('php://output', 'w');
            fputcsv($file, array('Date', 'Invoice No', 'Customer', 'Warehouse', 'Payment Status', 'Total Amount', 'Paid Amount', 'Due Amount', 'Dispatched At', 'Delivered At'));

            foreach ($sales as $sale) {
                fputcsv($file, array(
                    $sale->date,
                    $sale->invoice_no,
                    $sale->customer->name ?? '',
                    $sale->warehouse->name ?? '',
                    $sale->payment_status,
                    $sale->total,
                    $sale->paid_amount,
                    $sale->due_amount,
                    $sale->dispatched_at,
                    $sale->delivered_at
                ));
            }
            fclose($file);
        };

        return response()->stream($callback, 200, $headers);
    }

    public function create()
    {
        $customers = Customer::all();
        $warehouses = Warehouse::all();
        $variants = ProductVariant::with('product')->get();
        $paymentMethods = ChartOfAccount::where('is_payment_method', true)->get();
        
        return view('pos.index', compact('customers', 'warehouses', 'variants', 'paymentMethods'));
    }

    public function grid()
    {
        $customers = Customer::all();
        $warehouses = Warehouse::all();
        $paymentMethods = ChartOfAccount::where('is_payment_method', true)->get();
        
        return view('pos.grid', compact('customers', 'warehouses', 'paymentMethods'));
    }

    public function ajaxGetGridData(Request $request)
    {
        $warehouse_id = $request->warehouse_id;
        if (!$warehouse_id) {
            return response()->json(['products' => []]);
        }

        // Get total stock per variant in this warehouse
        $stocks = DB::table('batches')
            ->where('warehouse_id', $warehouse_id)
            ->select('product_variant_id', DB::raw('SUM(remaining_qty) as stock'))
            ->groupBy('product_variant_id')
            ->pluck('stock', 'product_variant_id')
            ->toArray();

        // Get all active products with active variants
        $products = Product::with(['unit', 'variants' => function ($q) {
            $q->where('status', true)->with('unit');
        }])
        ->where('status', true)
        ->get();

        $data = $products->map(function ($product) use ($stocks) {
            $totalWarehouseStock = 0;
            $variantsData = $product->variants->map(function ($variant) use ($product, $stocks, &$totalWarehouseStock) {
                $whStock = isset($stocks[$variant->id]) ? (float)$stocks[$variant->id] : 0;
                $totalWarehouseStock += $whStock;
                $totalStock = (float)$variant->current_stock;
                
                $displayName = $variant->name;
                if ($variant->name === 'Default' || $variant->name === $product->name) {
                    $displayName = 'Default';
                }

                return [
                    'id' => $variant->id,
                    'name' => $displayName,
                    'sku' => $variant->sku,
                    'unit_qty' => (float)$variant->unit_qty,
                    'unit_name' => $variant->unit->name ?? ($product->unit->name ?? ''),
                    'price' => (float)$variant->price,
                    'dealer_price' => (float)$variant->dealer_price,
                    'special_dealer_price' => (float)$variant->special_dealer_price,
                    'stock' => $whStock,
                    'total_stock' => $totalStock,
                ];
            })->values();

            return [
                'id' => $product->id,
                'name' => $product->name,
                'sku' => $product->sku,
                'image_url' => $product->image_url,
                'unit_name' => $product->unit->name ?? '',
                'total_stock' => $totalWarehouseStock,
                'variants' => $variantsData,
            ];
        });

        return response()->json(['products' => $data]);
    }

    public function ajaxGetVariants(Request $request)
    {
        $warehouse_id = $request->warehouse_id;
        $sale_id = $request->sale_id;
        
        if (!$warehouse_id) {
            return response()->json([]);
        }

        $stocksArray = \App\Models\Batch::where('warehouse_id', $warehouse_id)
            ->select('product_variant_id', DB::raw('SUM(remaining_qty) as stock'))
            ->groupBy('product_variant_id')
            ->pluck('stock', 'product_variant_id')
            ->toArray();

        // If editing a sale, add back the quantities already held by this sale
        // so those variants still show up in the dropdown with their total available + held stock.
        if ($sale_id) {
            $saleItems = \App\Models\SaleItem::where('sale_id', $sale_id)->get();
            foreach ($saleItems as $item) {
                if (isset($stocksArray[$item->product_variant_id])) {
                    $stocksArray[$item->product_variant_id] += $item->qty;
                } else {
                    $stocksArray[$item->product_variant_id] = $item->qty;
                }
            }
        }

        $variants = ProductVariant::with('product')->get();

        $options = [];
        foreach ($variants as $variant) {
            $whStock = (float)($stocksArray[$variant->id] ?? 0);
            $totalStock = (float)$variant->current_stock;
            $displayName = $variant->product ? $variant->product->name : 'Unknown Product';
            // If variant name is different from product name, display both
            if ($variant->name !== ($variant->product ? $variant->product->name : '') && $variant->name !== 'Default') {
                $displayName .= ' - ' . $variant->name;
            }

            $stockLabel = ($whStock === $totalStock)
                ? "(Stock: {$whStock})"
                : "(WH: {$whStock} | Total: {$totalStock})";

            $options[] = [
                'id' => $variant->id,
                'text' => "{$displayName} {$stockLabel}",
                'stock' => $whStock,
                'total_stock' => $totalStock,
                'price' => $variant->price,
                'dealer_price' => $variant->dealer_price,
                'special_dealer_price' => $variant->special_dealer_price,
                'unit_qty' => $variant->unit_qty
            ];
        }

        return response()->json($options);
    }

    public function store(Request $request, SaleService $sales)
    {
        $validated = $request->validate([
            'customer_id' => 'required|exists:customers,id',
            'warehouse_id' => 'required|exists:warehouses,id',
            'date' => 'required|date',
            'discount' => 'nullable|numeric|min:0',
            'delivery_charge' => 'nullable|numeric|min:0',
            'is_promotional' => 'nullable|boolean',
            'paid_amount' => 'nullable|numeric|min:0',
            'payment_method' => 'nullable|exists:chart_of_accounts,id',
            'items' => 'required|array|min:1',
            'items.*.product_variant_id' => 'required|exists:product_variants,id',
            'items.*.qty' => 'required|numeric|min:0.001',
            'items.*.unit_price' => 'required|numeric|min:1',
            'delivery_method' => 'nullable|string|in:pickup,own_delivery,by_bus,by_train,steadfast',
            'delivery_type' => 'nullable|integer|in:0,1',
            'order_type' => 'nullable|string|in:direct,invoice',
            'delivery_status' => 'nullable|string|in:pending,delivered,processing,dispatched,cancelled',
            'delivered_now' => 'nullable|boolean',
        ]);

        try {
            $sale = $sales->create(array_merge($validated, [
                'shipping_address' => $request->input('shipping_address'),
                'delivered_now' => $request->boolean('delivered_now'),
                // Without "Delivered Now" a POS sale is an advance invoice and stays pending.
                'delivery_status' => 'pending',
                'source' => 'admin',
            ]));
        } catch (CreditLimitExceededException $e) {
            if ($request->expectsJson() || $request->ajax()) {
                return response()->json([
                    'success' => false,
                    'message' => $e->getMessage(),
                    'credit_check' => $e->check,
                ], 422);
            }
            return redirect()->back()->withInput()->with('error', $e->getMessage());
        } catch (\Exception $e) {
            return back()->withErrors(['error' => $e->getMessage()])->withInput();
        }

        $msg = ($sale->delivery_status === 'pending')
            ? 'Advance Invoice created successfully (Status: Pending, stock pending fulfillment). Invoice: ' . $sale->invoice_no
            : 'Sale completed successfully. Invoice: ' . $sale->invoice_no;

        return redirect()->route('sales.index')->with('success', $msg);
    }

    public function show(Sale $sale)
    {
        $sale->load([
            'items.productVariant.product',
            'customer',
            'warehouse',
            'payments' => function ($q) {
                $q->orderBy('date', 'desc')->orderBy('id', 'desc');
            },
            'activities.user'
        ]);
        $paymentMethods = \App\Models\ChartOfAccount::where('is_payment_method', true)->get();
        return view('sales.show', compact('sale', 'paymentMethods'));
    }

    public function print(Sale $sale)
    {
        $sale->load(['items.productVariant.product', 'items.productVariant.unit', 'customer', 'warehouse', 'creator']);
        return view('sales.invoice', compact('sale'));
    }

    public function pdf(Sale $sale)
    {
        $sale->load(['items.productVariant.product', 'items.productVariant.unit', 'customer', 'warehouse', 'creator']);
        $pdf = \Barryvdh\DomPDF\Facade\Pdf::loadView('sales.invoice', compact('sale'));
        return $pdf->download('Invoice_' . $sale->invoice_no . '.pdf');
    }

    public function edit(Sale $sale)
    {
        $sale->load(['items.productVariant.product', 'customer', 'warehouse']);
        $customers = Customer::all();
        $warehouses = Warehouse::all();
        $variants = ProductVariant::with('product')->get();
        $paymentMethods = ChartOfAccount::where('is_payment_method', true)->get();
        
        return view('sales.edit', compact('sale', 'customers', 'warehouses', 'variants', 'paymentMethods'));
    }

    public function update(Request $request, Sale $sale, SaleService $sales)
    {
        $validated = $request->validate([
            'customer_id' => 'required|exists:customers,id',
            'warehouse_id' => 'required|exists:warehouses,id',
            'date' => 'required|date',
            'discount' => 'nullable|numeric|min:0',
            'delivery_charge' => 'nullable|numeric|min:0',
            'is_promotional' => 'nullable|boolean',
            'additional_payment' => 'nullable|numeric|min:0',
            'payment_method' => 'nullable|exists:chart_of_accounts,id',
            'items' => 'required|array|min:1',
            'items.*.product_variant_id' => 'required|exists:product_variants,id',
            'items.*.qty' => 'required|numeric|min:0.001',
            'items.*.unit_price' => 'required|numeric|min:1',
            'dispatched_at' => 'nullable|date',
            'dispatched_by' => 'nullable|exists:users,id',
            'delivery_method' => 'nullable|string|in:pickup,own_delivery,by_bus,by_train,steadfast',
            'delivery_type' => 'nullable|integer|in:0,1',
        ]);

        $data = $validated;
        $data['shipping_address'] = $request->input('shipping_address', $sale->shipping_address);
        foreach (['dispatched_at', 'dispatched_by'] as $field) {
            if (!$request->filled($field)) {
                unset($data[$field]);
            }
        }

        try {
            $sales->update($sale, $data);
        } catch (\Exception $e) {
            return back()->withErrors(['error' => $e->getMessage()])->withInput();
        }

        return redirect()->route('sales.index')->with('success', 'Sale updated successfully.');
    }

    public function updateDetails(Request $request, Sale $sale, SaleService $sales)
    {
        $validated = $request->validate([
            'payment_status' => 'nullable|in:paid,partial,due',
            'delivery_status' => 'nullable|string|in:' . implode(',', SaleService::DELIVERY_STATUSES),
            'status' => 'nullable|string|in:' . implode(',', SaleService::DELIVERY_STATUSES),
            'notes' => 'nullable|string',
        ]);

        $newDeliveryStatus = $validated['delivery_status'] ?? $validated['status'] ?? null;

        try {
            DB::transaction(function () use ($sale, $validated, $newDeliveryStatus, $sales) {
                if (isset($validated['payment_status'])) {
                    $sale->payment_status = $validated['payment_status'];
                }
                if (isset($validated['notes'])) {
                    $sale->notes = $validated['notes'];
                }
                $sale->save();

                if ($newDeliveryStatus) {
                    $sales->changeDeliveryStatus($sale, $newDeliveryStatus);
                }
            });
            $sale->refresh();

            if ($request->expectsJson()) {
                return response()->json([
                    'success' => true,
                    'message' => 'Delivery status updated to ' . ucfirst($newDeliveryStatus ?? $sale->delivery_status) . ' successfully.',
                    'delivery_status' => $sale->delivery_status,
                ]);
            }

            return back()->with('success', 'Sale details updated successfully.');
        } catch (\Exception $e) {
            if ($request->expectsJson()) {
                return response()->json(['success' => false, 'message' => $e->getMessage()], 422);
            }
            return back()->withErrors(['error' => 'Failed to update details: ' . $e->getMessage()]);
        }
    }

    public function destroy(Sale $sale, SaleService $sales)
    {
        try {
            $sales->delete($sale);
        } catch (\Exception $e) {
            if (request()->expectsJson()) {
                return response()->json(['success' => false, 'error' => $e->getMessage()], 400);
            }
            return back()->withErrors(['error' => 'Failed to delete sale: ' . $e->getMessage()]);
        }

        if (request()->expectsJson()) {
            return response()->json(['success' => true, 'message' => 'Sale deleted and reversed successfully.']);
        }

        return redirect()->route('sales.index')->with('success', 'Sale deleted and reversed successfully.');
    }

    public function syncSteadfast(Request $request)
    {
        try {
            $result = \App\Services\SteadfastService::syncPendingSales();
            $msg = "Steadfast sync complete: {$result['updated']} order(s) updated out of {$result['total']} checked.";
            if ($result['errors'] > 0) {
                $msg .= " ({$result['errors']} errors encountered)";
            }
            return back()->with('success', $msg);
        } catch (\Exception $e) {
            return back()->withErrors(['error' => 'Steadfast sync failed: ' . $e->getMessage()]);
        }
    }

    public function syncSingleSteadfast(Request $request, Sale $sale)
    {
        try {
            if (!$sale->consignment_id) {
                return back()->withErrors(['error' => 'This sale has no Steadfast Consignment ID.']);
            }
            $updated = \App\Services\SteadfastService::syncSaleStatus($sale);
            if ($updated) {
                return back()->with('success', "Steadfast status synced: Current status is " . ucfirst($sale->delivery_status));
            } else {
                return back()->with('success', "Steadfast status verified: Status remains " . ucfirst($sale->delivery_status));
            }
        } catch (\Exception $e) {
            return back()->withErrors(['error' => 'Steadfast sync failed: ' . $e->getMessage()]);
        }
    }

    /**
     * @deprecated Use SaleService::consumeStock(). Kept for older callers.
     */
    public static function consumeStockForSale(Sale $sale)
    {
        app(SaleService::class)->consumeStock($sale);
    }

    /**
     * @deprecated Use SaleService::revertStock(). Kept for older callers.
     */
    public static function revertStockForSale(Sale $sale)
    {
        app(SaleService::class)->revertStock($sale);
    }
}
