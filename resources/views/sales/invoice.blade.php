<!DOCTYPE html>
<html lang="en">
<head>
    <meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>Invoice #{{ $sale->invoice_no }}</title>
    <style>
        @page { margin: 20px; }
        body {
            font-family: sans-serif;
            font-size: 12px;
            color: #333;
            line-height: 1.4;
        }
        .invoice-box { width: 100%; padding: 10px; }
        .header-table { width: 100%; border-bottom: 2px solid #333; margin-bottom: 10px; }
        .header-table td { vertical-align: top; }
        .company-info h2 { margin: 0; font-size: 18px; text-transform: uppercase; }
        .company-info p { margin: 2px 0; font-size: 11px; }
        h3 { margin: 5px 0; font-size: 14px; color: #000; }
        table { border-collapse: collapse; width: 100%; }
        .items-table th, .items-table td { border: 1px solid #ddd; padding: 8px; }
        .items-table th { background-color: #333; color: #fff; font-weight: bold; text-transform: uppercase; font-size: 10px; }
        .text-right { text-align: right; }
        .text-center { text-align: center; }
        .totals { margin-top: 10px; width: 100%; border-collapse: collapse; }
        .totals td { padding: 4px; border: none; }
        .totals tr.grand-total td { border-top: 1px solid #000; font-weight: bold; font-size: 14px; color: #0d6efd; }
        .notes { margin-top: 20px; padding: 10px; border: 1px dashed #ccc; background: #fdfdfd; font-size: 11px; }
        .footer { margin-top: 50px; text-align: center; font-size: 10px; color: #999; border-top: 1px solid #eee; padding-top: 10px; }
        .bank-info { font-size: 10px; }
        .bank-info td { border: 1px solid #eee; padding: 4px; }
    </style>
</head>
<body>
<div class="invoice-box">

    <!-- Header -->
    @php
        $logoPath = null;
        if (file_exists(public_path('logo.png'))) {
            $logoPath = public_path('logo.png');
        } elseif (file_exists(public_path('images/logo.png'))) {
            $logoPath = public_path('images/logo.png');
        } elseif (file_exists(public_path('build/images/radhikas-logo.png'))) {
            $logoPath = public_path('build/images/radhikas-logo.png');
        }
        $logoDataUri = $logoPath ? 'data:image/png;base64,' . base64_encode(file_get_contents($logoPath)) : null;
    @endphp
    <table class="header-table">
        <tr>
            <td style="width: 20%; vertical-align: middle;">
                @if($logoDataUri)
                    <img src="{{ $logoDataUri }}" style="max-height: 70px; max-width: 120px;">
                @endif
            </td>
            <td class="company-info" style="width: 80%; text-align: right; vertical-align: top;">
                <h2>Radhikas Trade International</h2>
                <p>88/89, Sadarghat Road, Chattogram, Bangladesh 4000</p>
                <p><b>Phone</b>: 018 9770 1188, 019 9984 8389, 017 3222 6604</p>
                <p><b>Email</b>: sales.radhikastradeintl@gmail.com</p>
            </td>
        </tr>
    </table>

    <!-- Billing & Shipping Info -->
    <table style="margin-bottom: 20px;">
        <tr>
            <td style="width: @if($sale->shipping_address) 35% @else 60% @endif; vertical-align: top;">
                <h3 style="border-bottom: 1px solid #eee; width: 70%;">Bill To:</h3>
                <p style="margin-bottom: 2px;"><strong style="font-size: 14px;">{{ $sale->customer->name ?? 'Walk-in Customer' }}</strong></p>
                @if(isset($sale->customer) && $sale->customer->company)
                    <p style="margin: 0; color: #555;"><b>{{ $sale->customer->company }}</b></p>
                @endif
                <p style="margin: 0; color: #555;">{{ $sale->customer->address ?? '' }}</p>
                <p style="margin: 0; color: #555;">Phone: {{ $sale->customer->phone ?? 'N/A' }}</p>
            </td>
            @if($sale->shipping_address)
            <td style="width: 30%; vertical-align: top; padding-left: 15px;">
                <h3 style="border-bottom: 1px solid #eee; width: 70%;">Ship To:</h3>
                <p style="margin-bottom: 2px;"><strong style="font-size: 13px;">{{ $sale->customer->name ?? 'Recipient' }}</strong></p>
                <p style="margin: 0; color: #555;">{{ $sale->shipping_address }}</p>
                @if(isset($sale->customer) && $sale->customer->phone)
                    <p style="margin: 0; color: #555;">Phone: {{ $sale->customer->phone }}</p>
                @endif
            </td>
            @endif
            <td style="width: @if($sale->shipping_address) 35% @else 40% @endif; vertical-align: top; text-align: right;">
                <h2 style="color: #0d6efd; margin: 0;">INVOICE</h2>
                <p style="margin: 2px 0;"><strong>No:</strong> {{ $sale->invoice_no }}</p>
                <p style="margin: 2px 0;"><strong>Date:</strong> {{ $sale->date->format('d M, Y') }}</p>
                <p style="margin: 2px 0;"><strong>Status:</strong> {{ strtoupper($sale->payment_status) }}</p>
                @if($sale->delivery_method)
                    <p style="margin: 2px 0;"><strong>Delivery:</strong> {{ ucwords(str_replace('_', ' ', $sale->delivery_method)) }}</p>
                @endif
                @if($sale->delivery_method == 'steadfast' && !empty($sale->consignment_id))
                    <p style="margin: 4px 0; font-size: 14px; font-weight: bold; background-color: #ffeb3b; padding: 2px 5px; display: inline-block; color: #000;">Consignment ID: {{ $sale->consignment_id }}</p>
                @endif
            </td>
        </tr>
    </table>

    <!-- Products Table -->
    @php $totalWeight = 0; @endphp
    <table class="items-table">
        <thead>
        <tr>
            <th class="text-center" style="width: 30px;">#</th>
            <th>Product Description</th>
            <th class="text-center">Variant / Package</th>
            <th class="text-center">Unit</th>
            <th class="text-right">Qty</th>
            <th class="text-right">Unit Price</th>
            <th class="text-right">Weight (KG)</th>
            <th class="text-right">Subtotal</th>
        </tr>
        </thead>
        <tbody>
        @foreach($sale->items as $index => $item)
            @php
                $rowWeight = (float) ($item->total_weight ?? 0);
                $totalWeight += $rowWeight;
                $variantName = $item->productVariant->name ?? 'N/A';
                $unitShort   = $item->productVariant->unit->short_name ?? '';
                $productName = $item->productVariant->product->name ?? 'N/A';
            @endphp
            <tr>
                <td class="text-center">{{ $index + 1 }}</td>
                <td><b>{{ $productName }}</b></td>
                <td class="text-center">{{ $variantName }}</td>
                <td class="text-center">{{ $unitShort }}</td>
                <td class="text-right">{{ number_format($item->qty, 0) }}</td>
                <td class="text-right">{{ number_format($item->unit_price, 2) }}</td>
                <td class="text-right">{{ number_format($rowWeight, 2) }}</td>
                <td class="text-right">{{ number_format($item->total_price, 2) }}</td>
            </tr>
        @endforeach
        </tbody>
    </table>

    <!-- Totals & Payment Info Wrapper -->
    <table style="width: 100%; margin-top: 15px;">
        <tr>
            <!-- Left: Bank / Payment Instructions -->
            <td style="width: 55%; vertical-align: top;">
                <p style="margin: 0 0 5px 0; font-weight: bold; font-size: 11px;">Payment Instructions:</p>
                <p style="margin: 0 0 4px 0; font-size: 10px;"><b>Bkash (Personal):</b> 01897-701188</p>
                <table style="width: 100%; border-collapse: collapse;">
                    <tr>
                        <td style="width: 50%; vertical-align: top; padding-right: 3px; border: none;">
                            <table class="bank-info" style="width: 100%;">
                                <tr>
                                    <td colspan="2" style="background: #f9f9f9; font-weight: bold; text-align: center;">Southeast Bank PLC</td>
                                </tr>
                                <tr>
                                    <td style="background: #f9f9f9; width: 32%;">A/C Name</td>
                                    <td>Radhikas Trade International</td>
                                </tr>
                                <tr>
                                    <td style="background: #f9f9f9;">A/C No</td>
                                    <td>000311100027215</td>
                                </tr>
                                <tr>
                                    <td style="background: #f9f9f9;">Branch</td>
                                    <td>Agrabad, Chattogram</td>
                                </tr>
                            </table>
                        </td>
                        <td style="width: 50%; vertical-align: top; padding-left: 3px; border: none;">
                            <table class="bank-info" style="width: 100%;">
                                <tr>
                                    <td colspan="2" style="background: #f9f9f9; font-weight: bold; text-align: center;">DBBL</td>
                                </tr>
                                <tr>
                                    <td style="background: #f9f9f9; width: 32%;">A/C Name</td>
                                    <td>Radhikas Trade Intl</td>
                                </tr>
                                <tr>
                                    <td style="background: #f9f9f9;">A/C No</td>
                                    <td>1021100317006</td>
                                </tr>
                                <tr>
                                    <td style="background: #f9f9f9;">Branch</td>
                                    <td>Agrabad</td>
                                </tr>
                            </table>
                        </td>
                    </tr>
                </table>
            </td>

            <!-- Right: Totals -->
            <td style="width: 45%; vertical-align: top; padding-left: 20px;">
                <table class="totals">
                    <tr>
                        <td style="color: #666;">Items Subtotal:</td>
                        <td class="text-right">{{ number_format($sale->subtotal, 2) }} Tk</td>
                    </tr>
                    <tr>
                        <td style="color: #666;">Discount:</td>
                        <td class="text-right" style="color: #dc3545;">-{{ number_format($sale->discount, 2) }} Tk</td>
                    </tr>
                    <tr>
                        <td style="color: #666;">Delivery Charge:</td>
                        <td class="text-right">+{{ number_format($sale->delivery_charge ?? 0, 2) }} Tk</td>
                    </tr>
                    <tr>
                        <td style="color: #666; padding-bottom: 8px;">Total Weight:</td>
                        <td class="text-right" style="padding-bottom: 8px;">{{ number_format($totalWeight, 2) }} KG</td>
                    </tr>
                    <tr class="grand-total">
                        <td style="padding-top: 8px;">Grand Total:</td>
                        <td class="text-right" style="padding-top: 8px;">{{ number_format($sale->total, 2) }} Tk</td>
                    </tr>
                    <tr>
                        <td style="color: #198754; font-weight: bold;">Paid Amount:</td>
                        <td class="text-right" style="color: #198754; font-weight: bold;">{{ number_format($sale->paid_amount, 2) }} Tk</td>
                    </tr>
                    <tr style="border-top: 1px solid #ddd;">
                        <td style="color: #dc3545; font-weight: bold;">Net Due:</td>
                        <td class="text-right" style="color: #dc3545; font-weight: bold;">{{ number_format($sale->due_amount, 2) }} Tk</td>
                    </tr>
                </table>
            </td>
        </tr>
    </table>

    <!-- Notes -->
    @if($sale->notes)
        <div class="notes">
            <strong>Notes:</strong> {{ $sale->notes }}
        </div>
    @endif

    <!-- Sold By / Signatures -->
    <table style="width: 100%; margin-top: 40px;">
        <tr>
            <td style="width: 50%; text-align: left;">
                <div style="width: 150px; border-top: 1px solid #000; padding-top: 5px;">Customer Signature</div>
            </td>
            <td style="width: 50%; text-align: right;">
                <p style="margin: 0;">Sold By: <strong>{{ $sale->creator->name ?? 'System' }}</strong></p>
                <div style="width: 150px; border-top: 1px solid #000; padding-top: 5px; margin-left: auto;">Authorized Signature</div>
            </td>
        </tr>
    </table>

    <div class="footer">
        This is a computer-generated document. No signature required for validation. <br>
        <strong>Thank you for your business!</strong>
    </div>

</div>
</body>
</html>
