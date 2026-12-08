@extends('layouts.vertical', ['page_title' => 'POS Terminal', 'mode' => $mode ?? '', 'demo' => $demo ?? ''])

@section('css')
@endsection

@section('content')
    <div class="container-fluid">
         <div class="row">
            <div class="col-12">
                <div class="page-title-box justify-content-between d-flex align-items-md-center flex-md-row flex-column">
                    <div class="d-flex align-items-center gap-2">
                        <h4 class="page-title m-0">Point of Sale (POS)</h4>
                        <a href="{{ route('pos.grid') }}" class="btn btn-xs btn-outline-primary ms-2">
                            <i class="ri-grid-fill me-1"></i> Grid POS
                        </a>
                    </div>
                    <ol class="breadcrumb m-0">
                        <li class="breadcrumb-item"><a href="{{ route('home') }}">ERP</a></li>
                        <li class="breadcrumb-item active">POS</li>
                    </ol>
                </div>
            </div>
         </div>

         <form action="{{ route('sales.store') }}" method="POST">
             @csrf
             <div class="row">
                 <div class="col-lg-8">
                     <div class="card">
                         <div class="card-body">
                             <div class="row mb-3">
                                 <div class="col-md-4">
                                     <label class="form-label">Date <span class="text-danger">*</span></label>
                                     <input type="text" name="date" class="form-control flatpickr-date" value="{{ old('date', date('Y-m-d')) }}" required>
                                 </div>
                                 <div class="col-md-4">
                                     <label class="form-label">Warehouse (Stock Source) <span class="text-danger">*</span></label>
                                     <select name="warehouse_id" id="warehouse_id" class="form-select" required>
                                         @foreach($warehouses as $index => $wh)
                                             <option value="{{ $wh->id }}" {{ $index === 0 ? 'selected' : '' }}>{{ $wh->name }}</option>
                                         @endforeach
                                     </select>
                                 </div>
                                 <div class="col-md-4">
                                     <label class="form-label">Customer <span class="text-danger">*</span></label>
                                     <div class="d-flex">
                                         <select name="customer_id" id="customer_id" class="form-control select2" data-toggle="select2" required style="width: 100%;">
                                             <option value="">--Select Customer--</option>
                                             @foreach($customers as $customer)
                                                 <option value="{{ $customer->id }}" data-customer-type="{{ $customer->customer_type }}">{{ $customer->name }} (Wallet: {{ $customer->wallet_balance }}, Due: {{ $customer->total_due }}{{ $customer->credit_limit > 0 ? ', Limit: ' . number_format($customer->credit_limit, 0) : '' }})</option>
                                             @endforeach
                                         </select>
                                         <button type="button" class="btn btn-primary ms-1" data-bs-toggle="modal" data-bs-target="#addCustomerModal"><i class="ri-add-line"></i></button>
                                     </div>
                                 </div>
                             </div>

                             <h4 class="header-title mb-3"><i class="ri-shopping-cart-fill text-primary"></i> Current Cart</h4>

                             @if ($errors->any())
                                 <div class="alert alert-danger">
                                     <ul class="mb-0">
                                         @foreach ($errors->all() as $error)
                                             <li>{{ $error }}</li>
                                         @endforeach
                                     </ul>
                                 </div>
                             @endif

                             <div class="table-responsive">
                                 <table class="table table-bordered mb-0">
                                     <thead class="table-light">
                                         <tr>
                                             <th>Product Variant</th>
                                             <th width="15%">Qty</th>
                                             <th width="20%">Unit Price ()</th>
                                             <th width="20%">Subtotal ()</th>
                                         </tr>
                                     </thead>
                                     <tbody id="cart-items">
                                         <tr>
                                             <td>
                                                 <select name="items[0][product_variant_id]" class="form-control select2 variant-select" data-toggle="select2" required style="width: 100%;">
                                                     <option value="">Select Variant</option>
                                                 </select>
                                             </td>
                                             <td>
                                                 <input type="number" step="any" min="0.001" name="items[0][qty]" class="form-control qty-input" placeholder="Qty" required>
                                             </td>
                                             <td>
                                                 <input type="number" step="1" name="items[0][unit_price]" class="form-control price-input" placeholder="Price" required>
                                             </td>
                                             <td>
                                                 <input type="number" step="1" class="form-control row-subtotal" placeholder="0.00" readonly>
                                             </td>
                                         </tr>
                                     </tbody>
                                 </table>
                             </div>
                             
                             <div class="mt-3">
                                 <button type="button" id="add-item-btn" class="btn btn-sm btn-outline-primary"><i class="ri-add-circle-fill"></i> Add Item</button>
                             </div>
                         </div>
                     </div>
                 </div>

                 <div class="col-lg-4">
                     <div class="card">
                         <div class="card-body">
                             <h4 class="header-title mb-3"><i class="ri-file-list-3-fill text-success"></i> Order Details</h4>
                             
                             <div class="mb-3 form-check form-switch">
                                 <input type="checkbox" name="is_promotional" class="form-check-input" id="isPromotional" value="1">
                                 <label class="form-check-label" for="isPromotional">Is Promotional Sale?</label>
                             </div>

                             <hr>
                             <h5 class="header-title mb-3"><i class="ri-truck-fill text-primary"></i> Shipping & Fulfillment</h5>

                             <div class="mb-3">
                                 <label class="form-label">Delivery Method</label>
                                 <select name="delivery_method" class="form-select" id="deliveryMethodSelect">
                                     <option value="">None / Walk-in</option>
                                     <option value="pickup">Pickup</option>
                                     <option value="own_delivery">Own Delivery</option>
                                     <option value="by_bus">By Bus</option>
                                     <option value="by_train">By Train</option>
                                     <option value="steadfast">Steadfast Courier</option>
                                 </select>
                             </div>

                             <div class="mb-3" id="deliveryTypeContainer" style="display: none;">
                                 <label class="form-label">Delivery Type (Steadfast)</label>
                                 <select name="delivery_type" class="form-select" id="deliveryTypeSelect">
                                     <option value="1" selected>Point Delivery</option>
                                     <option value="0">Home Delivery</option>
                                 </select>
                             </div>

                             <div class="mb-3">
                                 <label class="form-label">Shipping Address (Optional)</label>
                                 <textarea name="shipping_address" class="form-control" rows="2" placeholder="Leave blank to use customer's default address"></textarea>
                             </div>

                              <div class="mb-3 form-check form-switch bg-light p-2 rounded ps-5 border">
                                  <input type="checkbox" name="delivered_now" class="form-check-input" id="deliveredNow" value="1" checked>
                                  <label class="form-check-label fw-bold text-success" for="deliveredNow">
                                      <i class="ri-checkbox-circle-line me-1"></i> Delivered Now (Deduct Stock Immediately)
                                  </label>
                                  <small class="d-block text-muted fs-11 mt-1">Uncheck if this is an Advance Invoice / Pending Order (no stock will be deducted now).</small>
                              </div>

                              <hr>
                             <h5 class="header-title mb-3"><i class="ri-money-dollar-circle-fill text-success"></i> Billing & Payment</h5>

                             <div class="row">
                                 <div class="col-md-6 mb-3">
                                     <label class="form-label">Delivery Charge ()</label>
                                     <input type="number" step="1" name="delivery_charge" class="form-control" value="0">
                                 </div>
                                 <div class="col-md-6 mb-3">
                                     <label class="form-label">Discount ()</label>
                                     <input type="number" step="1" name="discount" class="form-control" value="0">
                                 </div>
                             </div>

                             <div class="mb-3 text-end bg-light p-2 rounded border">
                                 <h3 class="text-danger m-0">Grand Total: <span id="grandTotalDisplay">0.00</span></h3>
                             </div>

                             <div class="mb-3">
                                 <label class="form-label">Payment Method</label>
                                 <select name="payment_method" class="form-select">
                                     <option value="">Default (Cash)</option>
                                     @if(isset($paymentMethods))
                                         @foreach($paymentMethods as $method)
                                             <option value="{{ $method->id }}">{{ $method->name }}</option>
                                         @endforeach
                                     @endif
                                 </select>
                             </div>

                             <div class="mb-3 form-check form-switch">
                                 <input type="checkbox" class="form-check-input" id="fullPaymentToggle">
                                 <label class="form-check-label text-primary fw-bold" for="fullPaymentToggle">Pay Full Amount</label>
                             </div>

                             <div class="mb-3">
                                 <label class="form-label text-success"><strong>Amount Paid Now ()</strong></label>
                                 <input type="number" step="1" name="paid_amount" id="paidAmount" class="form-control" value="0" style="font-size: 1.2rem; font-weight: bold;">
                                 <small class="text-muted d-block mt-1">If the customer has a <strong>Wallet Balance</strong>, it will be automatically applied to any remaining due. Overpayments will be added to the Wallet.</small>
                             </div>

                             <div class="mt-4 d-grid">
                                 <button type="submit" id="submitSaleBtn" class="btn btn-primary btn-lg shadow-sm"><i class="ri-checkbox-circle-fill"></i> Complete Sale</button>
                             </div>
                         </div>
                     </div>
                 </div>
             </div>
         </form>

         <!-- Add Customer Modal -->
         <div class="modal fade" id="addCustomerModal" tabindex="-1" aria-labelledby="addCustomerModalLabel" aria-hidden="true">
             <div class="modal-dialog">
                 <div class="modal-content">
                     <div class="modal-header">
                         <h5 class="modal-title" id="addCustomerModalLabel">Add New Customer</h5>
                         <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                     </div>
                     <div class="modal-body">
                         <form id="addCustomerForm">
                             <div class="mb-3">
                                 <label class="form-label">Name <span class="text-danger">*</span></label>
                                 <input type="text" class="form-control" id="new_customer_name" required>
                             </div>
                             <div class="mb-3">
                                 <label class="form-label">Phone <span class="text-danger">*</span></label>
                                 <input type="text" class="form-control" id="new_customer_phone" required>
                             </div>
                             <div class="mb-3">
                                 <label class="form-label">Email (Optional)</label>
                                 <input type="email" class="form-control" id="new_customer_email">
                             </div>
                             <div class="mb-3">
                                 <label class="form-label">Customer Type</label>
                                 <select class="form-control" id="new_customer_type">
                                     <option value="customer">Customer</option>
                                     <option value="dealer">Dealer</option>
                                     <option value="special_dealer">Special Dealer</option>
                                 </select>
                             </div>
                             <div class="mb-3">
                                 <label class="form-label">Password (Optional)</label>
                                 <input type="password" class="form-control" id="new_customer_password">
                             </div>
                             <div class="mb-3">
                                 <label class="form-label">Address (Optional)</label>
                                 <textarea class="form-control" id="new_customer_address" rows="2"></textarea>
                             </div>
                             <div class="text-end">
                                 <button type="submit" class="btn btn-primary">Save Customer</button>
                             </div>
                         </form>
                     </div>
                 </div>
             </div>
         </div>
    </div>
@endsection

@section('script-bottom')
    @vite(['resources/js/pages/demo.form-advanced.js'])
<script>
    document.addEventListener('DOMContentLoaded', function () {
        const deliveryChargeInput = document.querySelector('input[name="delivery_charge"]');
        const discountInput = document.querySelector('input[name="discount"]');
        const paidAmountInput = document.getElementById('paidAmount');
        const fullPaymentToggle = document.getElementById('fullPaymentToggle');
        const isPromotionalCheckbox = document.getElementById('isPromotional');
        const paymentMethodSelect = document.querySelector('select[name="payment_method"]');

        function handlePromotionalState() {
            if (isPromotionalCheckbox && isPromotionalCheckbox.checked) {
                if (paidAmountInput) {
                    paidAmountInput.value = 0;
                    paidAmountInput.readOnly = true;
                }
                if (fullPaymentToggle) {
                    fullPaymentToggle.checked = false;
                    fullPaymentToggle.disabled = true;
                }
                if (paymentMethodSelect) {
                    paymentMethodSelect.disabled = true;
                }
            } else {
                if (paidAmountInput) {
                    paidAmountInput.readOnly = false;
                }
                if (fullPaymentToggle) {
                    fullPaymentToggle.disabled = false;
                }
                if (paymentMethodSelect) {
                    paymentMethodSelect.disabled = false;
                }
            }
        }

        if (isPromotionalCheckbox) {
            isPromotionalCheckbox.addEventListener('change', function() {
                handlePromotionalState();
                calculateTotal();
            });
        }



        if (isPromotionalCheckbox) {
            handlePromotionalState();
        }

        function calculateTotal() {
            let subtotal = 0;
            let totalWeight = 0;
            const liveQtyInputs = document.querySelectorAll('.qty-input');
            const livePriceInputs = document.querySelectorAll('.price-input');
            const liveRowSubtotals = document.querySelectorAll('.row-subtotal');
            const variantSelects = document.querySelectorAll('.variant-select');

            for (let i = 0; i < liveQtyInputs.length; i++) {
                const qty = parseFloat(liveQtyInputs[i].value) || 0;
                const price = parseFloat(livePriceInputs[i].value) || 0;
                const rowTotal = qty * price;
                if (liveRowSubtotals[i]) {
                    liveRowSubtotals[i].value = rowTotal.toFixed(0);
                }
                subtotal += rowTotal;

                // Calculate Weight
                const select = variantSelects[i];
                if (select && select.selectedIndex >= 0) {
                    const option = select.options[select.selectedIndex];
                    const unitQty = option.dataset.unit_qty ? parseFloat(option.dataset.unit_qty) : 1;
                    totalWeight += qty * unitQty;
                }
            }

            const deliveryMethod = document.getElementById('deliveryMethodSelect');
            const deliveryType = document.getElementById('deliveryTypeSelect');
            
            if (deliveryMethod && deliveryMethod.value === 'steadfast') {
                document.getElementById('deliveryTypeContainer').style.display = 'block';
                if (deliveryType && deliveryType.value === '1') { // Point Delivery
                    if (deliveryChargeInput) {
                        deliveryChargeInput.value = 0;
                    }
                } else if (deliveryType && deliveryType.value === '0') { // Home Delivery
                    const autoCharge = Math.max(1, Math.ceil(totalWeight)) * 20;
                    if (deliveryChargeInput) {
                        deliveryChargeInput.value = autoCharge;
                    }
                }
            } else {
                const typeContainer = document.getElementById('deliveryTypeContainer');
                if (typeContainer) typeContainer.style.display = 'none';
            }

            const delivery = parseFloat(deliveryChargeInput.value) || 0;
            const discount = parseFloat(discountInput.value) || 0;
            
            const grandTotal = Math.max(0, subtotal + delivery - discount);
            
            const grandTotalDisplay = document.getElementById('grandTotalDisplay');
            if (grandTotalDisplay) {
                grandTotalDisplay.innerText = grandTotal.toFixed(0);
            }
            
            return grandTotal;
        }

        const deliveryMethodSel = document.getElementById('deliveryMethodSelect');
        const deliveryTypeSel = document.getElementById('deliveryTypeSelect');
        if (deliveryMethodSel) deliveryMethodSel.addEventListener('change', calculateTotal);
        if (deliveryTypeSel) deliveryTypeSel.addEventListener('change', calculateTotal);

        function updateFullPayment() {
            if (isPromotionalCheckbox && isPromotionalCheckbox.checked) {
                if (paidAmountInput) paidAmountInput.value = 0;
                return;
            }
            if (fullPaymentToggle && fullPaymentToggle.checked) {
                paidAmountInput.value = calculateTotal().toFixed(0);
            }
        }

        document.addEventListener('input', function(e) {
            if (e.target.classList.contains('qty-input') || e.target.classList.contains('price-input')) {
                calculateTotal();
                updateFullPayment();
            }
        });

        [deliveryChargeInput, discountInput].forEach(input => {
            if(input) {
                input.addEventListener('input', () => {
                    calculateTotal();
                    updateFullPayment();
                });
            }
        });

        if(fullPaymentToggle) {
            fullPaymentToggle.addEventListener('change', updateFullPayment);
        }

        // Warehouse -> Variants Logic
        const warehouseSelect = document.getElementById('warehouse_id');
        
        function loadVariants() {
            const warehouseId = warehouseSelect.value;
            if(!warehouseId) return;
            
            fetch(`{{ route('pos.variants') }}?warehouse_id=${warehouseId}`)
                .then(res => res.json())
                .then(data => {
                    const variantSelects = document.querySelectorAll('.variant-select');
                    variantSelects.forEach(select => {
                        // Store previously selected value
                        const selectedVal = $(select).val();
                        
                        // Clear options
                        $(select).empty().append('<option value="">Select Variant</option>');
                        
                        // Add new options
                        data.forEach(item => {
                            const option = new Option(item.text, item.id, false, false);
                            option.dataset.stock = item.stock;
                            option.dataset.total_stock = item.total_stock;
                            option.dataset.price = item.price;
                            option.dataset.dealer_price = item.dealer_price;
                            option.dataset.special_dealer_price = item.special_dealer_price;
                            option.dataset.unit_qty = item.unit_qty;
                            $(select).append(option);
                        });
                        
                        // Restore selection if it still exists in the new list
                        if (selectedVal && data.some(d => d.id == selectedVal)) {
                            $(select).val(selectedVal);
                        }

                        // Refresh select2 UI
                        $(select).trigger('change.select2');
                    });
                })
                .catch(err => console.error('Error fetching variants:', err));
        }

        if(warehouseSelect) {
            warehouseSelect.addEventListener('change', loadVariants);
            // Initial load
            loadVariants();
        }

        // Update price when variant changes
        $('#cart-items').on('change', '.variant-select', function(e) {
            const currentSelect = this;
            const variantId = this.value;
            const tr = $(this).closest('tr');

            if (variantId) {
                let duplicateTr = null;
                $('#cart-items .variant-select').not(currentSelect).each(function() {
                    if (this.value === variantId) {
                        duplicateTr = $(this).closest('tr');
                        return false;
                    }
                });

                if (duplicateTr) {
                    alert('This product variant is already in the cart. Please adjust the quantity in the existing row.');
                    $(currentSelect).val('').trigger('change.select2');
                    duplicateTr.find('.qty-input').focus().select();
                    return;
                }
            }

            const selectedOption = this.options[this.selectedIndex];
            const priceInput = tr.find('.price-input')[0];
            const qtyInput = tr.find('.qty-input')[0];
            
            if (selectedOption && priceInput) {
                const customerOption = $('#customer_id option:selected');
                const customerType = customerOption.length ? (customerOption.data('customer-type') || 'customer') : 'customer';
                
                let variantPrice = 0;
                if (customerType === 'dealer' && selectedOption.dataset.dealer_price && parseFloat(selectedOption.dataset.dealer_price) > 0) {
                    variantPrice = parseFloat(selectedOption.dataset.dealer_price);
                } else if (customerType === 'special_dealer' && selectedOption.dataset.special_dealer_price && parseFloat(selectedOption.dataset.special_dealer_price) > 0) {
                    variantPrice = parseFloat(selectedOption.dataset.special_dealer_price);
                } else {
                    variantPrice = parseFloat(selectedOption.dataset.price || 0);
                }
                
                priceInput.value = variantPrice.toFixed(0);
                
                // Automatically set qty if it's empty
                if (!qtyInput.value || parseFloat(qtyInput.value) === 0) {
                    qtyInput.value = 1;
                }
                
                // Allow decimal quantities for bulk/loose products (e.g. Ponir)
                qtyInput.step = "any";
                qtyInput.min = "0.001";
                
                // trigger calculateTotal since input changed manually
                calculateTotal();
                updateFullPayment();
            }
        });
        
        // Update prices when customer changes
        $('#customer_id').on('change', function() {
            $('.variant-select').trigger('change');
        });

        // Add Item Row
        let itemIndex = 0;
        document.getElementById('add-item-btn').addEventListener('click', function() {
            itemIndex++;
            const warehouseId = document.getElementById('warehouse_id').value;
            
            const tr = document.createElement('tr');
            tr.innerHTML = `
                <td>
                    <select name="items[${itemIndex}][product_variant_id]" class="form-control select2 variant-select" required style="width: 100%;">
                        <option value="">Select Variant</option>
                    </select>
                </td>
                <td>
                    <input type="number" step="any" min="0.001" name="items[${itemIndex}][qty]" class="form-control qty-input" placeholder="Qty" required>
                </td>
                <td>
                    <input type="number" step="1" name="items[${itemIndex}][unit_price]" class="form-control price-input" placeholder="Price" required>
                </td>
                <td>
                    <div class="d-flex align-items-center">
                        <input type="number" step="1" class="form-control row-subtotal me-2" placeholder="0.00" readonly>
                        <button type="button" class="btn btn-sm btn-danger remove-item-btn"><i class="ri-delete-bin-line"></i></button>
                    </div>
                </td>
            `;
            
            document.getElementById('cart-items').appendChild(tr);
            
            // Handle remove
            tr.querySelector('.remove-item-btn').addEventListener('click', function() {
                tr.remove();
                calculateTotal();
                updateFullPayment();
            });
            
            // Reload variants into this new select
            const newSelect = $(tr).find('.variant-select');
            
            if (warehouseId) {
                fetch(`{{ route('pos.variants') }}?warehouse_id=${warehouseId}`)
                    .then(res => res.json())
                    .then(data => {
                        data.forEach(item => {
                            const option = new Option(item.text, item.id, false, false);
                            option.dataset.stock = item.stock;
                            option.dataset.total_stock = item.total_stock;
                            option.dataset.price = item.price;
                            option.dataset.dealer_price = item.dealer_price;
                            option.dataset.special_dealer_price = item.special_dealer_price;
                            option.dataset.unit_qty = item.unit_qty;
                            newSelect.append(option);
                        });
                        newSelect.select2({ width: '100%' });
                    });
            } else {
                newSelect.select2({ width: '100%' });
            }
        });

        // Add Customer AJAX
        document.getElementById('addCustomerForm').addEventListener('submit', function(e) {
            e.preventDefault();
            const name = document.getElementById('new_customer_name').value;
            const phone = document.getElementById('new_customer_phone').value;
            const email = document.getElementById('new_customer_email').value;
            const customerType = document.getElementById('new_customer_type').value;
            const password = document.getElementById('new_customer_password').value;
            const address = document.getElementById('new_customer_address').value;
            const submitBtn = this.querySelector('button[type="submit"]');
            submitBtn.disabled = true;
            submitBtn.innerHTML = 'Saving...';
            
            fetch('{{ route("customers.ajaxStore") }}', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'X-CSRF-TOKEN': '{{ csrf_token() }}',
                    'Accept': 'application/json'
                },
                body: JSON.stringify({ name: name, phone: phone, email: email, customer_type: customerType, password: password, address: address })
            })
            .then(response => {
                return response.text().then(text => {
                    let data;
                    try {
                        data = JSON.parse(text);
                    } catch(e) {
                        throw new Error('Server error (' + response.status + '): Please try again or check logs.');
                    }
                    if (!response.ok) {
                        if (response.status === 422 && data.errors) {
                            const messages = Object.values(data.errors).flat().join('\n');
                            throw new Error(messages);
                        }
                        throw new Error(data.message || 'An error occurred.');
                    }
                    return data;
                });
            })
            .then(data => {
                submitBtn.disabled = false;
                submitBtn.innerHTML = 'Save Customer';
                
                if(data.success) {
                    const customer = data.customer;
                    // Add to select2
                    const newOption = new Option(customer.name + ' (Wallet: 0, Due: 0)', customer.id, true, true);
                    newOption.dataset.customerType = customer.customer_type || 'customer';
                    $('#customer_id').append(newOption).trigger('change');
                    
                    // Close modal
                    bootstrap.Modal.getInstance(document.getElementById('addCustomerModal')).hide();
                    document.getElementById('addCustomerForm').reset();
                } else {
                    alert('Error adding customer: ' + (data.message || 'Validation failed.'));
                }
            })
            .catch(error => {
                submitBtn.disabled = false;
                submitBtn.innerHTML = 'Save Customer';
                console.error('Error:', error);
                alert('Error: ' + error.message);
            });
        });
    });
</script>
@endsection


