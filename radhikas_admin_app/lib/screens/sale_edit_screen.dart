import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class SaleEditScreen extends StatefulWidget {
  final Map<String, dynamic> sale;

  const SaleEditScreen({super.key, required this.sale});

  @override
  State<SaleEditScreen> createState() => _SaleEditScreenState();
}

class _SaleEditScreenState extends State<SaleEditScreen> {
  bool isLoading = true;
  List<dynamic> customers = [];
  List<dynamic> warehouses = [];
  List<dynamic> paymentMethods = [];
  List<dynamic> products = [];
  List<dynamic> allVariants = [];
  List<dynamic> filteredVariants = [];
  String searchQuery = '';

  int? selectedWarehouseId;
  int? selectedPaymentMethodId;
  DateTime selectedDate = DateTime.now();
  DateTime? estimateDeliveryDate;
  String? deliveryStatus;
  String deliveryMethod = 'manual';
  int deliveryType = 1;

  List<Map<String, dynamic>> cart = [];

  late TextEditingController discountController;
  late TextEditingController deliveryChargeController;
  late TextEditingController paidAmountController;
  late TextEditingController paymentDetailsController;
  late TextEditingController shippingAddressController;

  bool isDispatched = false;
  bool isPromotional = false;

  @override
  void initState() {
    super.initState();
    isPromotional = (widget.sale['is_promotional'] == 1 || widget.sale['is_promotional'] == true);
    discountController = TextEditingController(text: widget.sale['discount']?.toString() ?? '0');
    deliveryChargeController = TextEditingController(text: widget.sale['delivery_charge']?.toString() ?? '0');
    paidAmountController = TextEditingController(text: isPromotional ? '0' : (widget.sale['paid_amount']?.toString() ?? '0'));
    paymentDetailsController = TextEditingController(text: widget.sale['payment_details']?.toString() ?? '');
    shippingAddressController = TextEditingController(text: widget.sale['shipping_address']?.toString() ?? '');
    
    selectedWarehouseId = widget.sale['warehouse_id'];
    selectedPaymentMethodId = widget.sale['payment_method'];

    if (widget.sale['date'] != null) {
      selectedDate = DateTime.tryParse(widget.sale['date']) ?? DateTime.now();
    }
    
    if (widget.sale['dispatched_at'] != null) {
      isDispatched = true;
    }
    
    if (widget.sale['estimate_delivery_date'] != null) {
      estimateDeliveryDate = DateTime.tryParse(widget.sale['estimate_delivery_date']);
    }
    
    deliveryStatus = widget.sale['delivery_status'];
    deliveryMethod = widget.sale['delivery_method'] ?? 'manual';
    deliveryType = widget.sale['delivery_type'] ?? 1;

    // Populate cart
    final items = widget.sale['items'] as List<dynamic>? ?? [];
    for (var item in items) {
      String pName = item['product_variant']?['product']?['name'] ?? '';
      String vName = item['product_variant']?['name'] ?? '';
      String uName = item['product_variant']?['unit']?['short_name'] ?? item['product_variant']?['product']?['unit']?['short_name'] ?? 'Unit';
      String uQty = item['product_variant']?['unit_qty']?.toString() ?? '1';
      String baseName = (vName == pName || vName == 'Default') ? pName : '$pName - $vName';
      cart.add({
        'id': item['product_variant_id'],
        'name': '$baseName ($uQty $uName)',
        'price': double.tryParse(item['unit_price']?.toString() ?? '0') ?? 0.0,
        'qty': item['qty'] is int ? item['qty'] : double.tryParse(item['qty']?.toString() ?? '1')?.toInt() ?? 1,
      });
    }

    fetchData();
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    try {
      final whRes = await ApiService.get('/admin/warehouses');
      final prodRes = await ApiService.get('/admin/products');
      final pmRes = await ApiService.get('/admin/payment-methods');

      if (whRes.statusCode == 200) {
        final wBody = jsonDecode(whRes.body)['warehouses'];
        warehouses = wBody is List ? wBody : (wBody['data'] ?? []);
      }
      if (pmRes.statusCode == 200) {
        final pBody = jsonDecode(pmRes.body)['payment_methods'];
        paymentMethods = pBody is List ? pBody : (pBody['data'] ?? []);
      }
      
      if (prodRes.statusCode == 200) {
        final prBody = jsonDecode(prodRes.body)['products'];
        products = prBody is List ? prBody : (prBody['data'] ?? []);
        allVariants = [];
        for (var p in products) {
          for (var v in (p['variants'] as List? ?? [])) {
            final unitName = v['unit'] != null ? v['unit']['short_name'] : (p['unit'] != null ? p['unit']['short_name'] : 'Unit');
            final baseName = (v['name'] == p['name'] || v['name'] == 'Default') ? p['name'] : '${p['name']} - ${v['name']}';
            allVariants.add({
              'id': v['id'],
              'name': '$baseName (${v['unit_qty']} $unitName)',
              'price': double.tryParse(v['price'].toString()) ?? 0.0,
              'dealer_price': double.tryParse(v['dealer_price']?.toString() ?? '') ?? 0.0,
              'special_dealer_price': double.tryParse(v['special_dealer_price']?.toString() ?? '') ?? 0.0,
              'unit_qty': v['unit_qty'] ?? 1,
            });
          }
        }
        filteredVariants = List.from(allVariants);
      }
      
      if (selectedWarehouseId == null && warehouses.isNotEmpty) {
        selectedWarehouseId = warehouses[0]['id'];
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load data');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void filterProducts(String query) {
    setState(() {
      searchQuery = query;
      if (query.isEmpty) {
        filteredVariants = List.from(allVariants);
      } else {
        filteredVariants = allVariants.where((v) => v['name'].toString().toLowerCase().contains(query.toLowerCase())).toList();
      }
    });
  }

  double _getVariantPrice(dynamic variant) {
    if (widget.sale['customer'] == null) return variant['price'];
    final customerType = widget.sale['customer']['customer_type'] ?? 'customer';

    if (customerType == 'dealer' && variant['dealer_price'] > 0) {
      return variant['dealer_price'];
    } else if (customerType == 'special_dealer' && variant['special_dealer_price'] > 0) {
      return variant['special_dealer_price'];
    }
    return variant['price'];
  }

  void addToCart(dynamic variant) {
    setState(() {
      final existing = cart.firstWhereOrNull((item) => item['id'] == variant['id']);
      if (existing != null) {
        existing['qty'] += 1.0;
      } else {
        cart.add({
          'id': variant['id'],
          'name': variant['name'],
          'price': _getVariantPrice(variant),
          'qty': 1.0,
        });
      }
    });
  }

  void removeFromCart(dynamic variant) {
    setState(() {
      final index = cart.indexWhere((item) => item['id'] == variant['id']);
      if (index != -1) {
        if (cart[index]['qty'] > 1) {
          cart[index]['qty'] -= 1.0;
        } else {
          cart.removeAt(index);
        }
      }
    });
  }

  void editPrice(Map<String, dynamic> item, int index, Function setSheetState) {
    final priceController = TextEditingController(text: item['price'].toString());
    Get.dialog(
      AlertDialog(
        title: Text('Edit Price - ${item['name']}'),
        content: TextField(
          controller: priceController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Unit Price', prefixText: 'BDT '),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final newPrice = double.tryParse(priceController.text);
              if (newPrice != null && newPrice >= 0) {
                setState(() => cart[index]['price'] = newPrice);
                setSheetState(() {});
                Get.back();
              } else {
                Get.snackbar('Error', 'Please enter a valid price', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void editQty(Map<String, dynamic> item, int index, Function setSheetState) {
    final qtyController = TextEditingController(text: item['qty'].toString());
    Get.dialog(
      AlertDialog(
        title: Text('Edit Quantity - ${item['name']}'),
        content: TextField(
          controller: qtyController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Quantity', border: OutlineInputBorder()),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final newQty = double.tryParse(qtyController.text);
              if (newQty != null) {
                if (newQty > 0) {
                  setState(() => cart[index]['qty'] = newQty);
                } else {
                  setState(() => cart.removeAt(index));
                }
                setSheetState(() {});
                Get.back();
              } else {
                Get.snackbar('Error', 'Please enter a valid quantity', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  double getQtyInCart(int variantId) {
    final existing = cart.firstWhereOrNull((item) => item['id'] == variantId);
    return existing != null ? (existing['qty'] as num).toDouble() : 0.0;
  }

  double get subtotal => cart.fold(0.0, (sum, item) => sum + (item['price'] * (item['qty'] as num).toDouble()));
  double get totalItems => cart.fold(0.0, (sum, item) => sum + (item['qty'] as num).toDouble());
  
  double get total {
    double delivery = double.tryParse(deliveryChargeController.text) ?? 0.0;
    
    // Auto-calculate Steadfast Delivery Charge
    if (deliveryMethod == 'steadfast') {
      if (deliveryType == 1) { // Point Delivery
        delivery = 0.0;
        // We don't update controller text directly here to avoid infinite loops during build
      } else if (deliveryType == 0) { // Home Delivery
        double totalWeight = 0;
        for (var item in cart) {
          final variant = allVariants.firstWhereOrNull((v) => v['id'] == item['id']);
          final unitQty = variant != null && variant['unit_qty'] != null ? (variant['unit_qty'] as num).toDouble() : 1.0;
          totalWeight += (item['qty'] as num).toDouble() * unitQty;
        }
        delivery = (totalWeight <= 0 ? 1 : totalWeight.ceil()) * 20.0;
        // We don't update controller text directly here to avoid infinite loops during build
      }
    }

    final discount = double.tryParse(discountController.text) ?? 0.0;
    return (subtotal + delivery - discount) > 0 ? (subtotal + delivery - discount) : 0;
  }

  Future<void> submitEdit() async {
    if (cart.isEmpty) {
      Get.snackbar('Error', 'Cart is empty');
      return;
    }
    if (selectedWarehouseId == null) {
      Get.snackbar('Error', 'Select Warehouse');
      return;
    }

    final payload = {
      'warehouse_id': selectedWarehouseId,
      'discount': double.tryParse(discountController.text) ?? 0,
      'delivery_charge': double.tryParse(deliveryChargeController.text) ?? 0,
      'paid_amount': isPromotional ? 0 : (double.tryParse(paidAmountController.text) ?? 0),
      'payment_method': isPromotional ? null : selectedPaymentMethodId,
      'payment_details': isPromotional ? null : paymentDetailsController.text,
      'is_promotional': isPromotional,
      'shipping_address': shippingAddressController.text,
      'estimate_delivery_date': estimateDeliveryDate?.toIso8601String().split('T')[0],
      'delivery_status': deliveryStatus,
      'delivery_method': deliveryMethod,
      'delivery_type': deliveryType,
      'dispatched_at': widget.sale['dispatched_at'],
      'dispatched_by': widget.sale['dispatched_by'],
      'items': cart.map((c) => {
        'product_variant_id': c['id'],
        'qty': c['qty'],
        'unit_price': c['price'],
      }).toList(),
      if (isDispatched && widget.sale['dispatched_at'] == null) ...{
        'dispatched_at': DateTime.now().toIso8601String(),
        'dispatched_by': 1, // Defaulting to admin user ID 1 for now, ideally fetched from auth service
      }
    };

    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
    try {
      final res = await ApiService.put('/admin/sales/${widget.sale['id']}', payload);
      Get.back(); // close loader
      if (res.statusCode == 200) {
        Get.back(); // close bottom sheet
        Get.back(result: true); // close screen and indicate success
        Get.snackbar('Success', 'Sale updated successfully');
      } else {
        final err = jsonDecode(res.body);
        Get.snackbar('Error', err['error'] ?? 'Failed to update sale');
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed');
    }
  }

  void showCheckoutSheet() {
    Get.bottomSheet(
      StatefulBuilder(builder: (context, setSheetState) {
        return Container(
          color: Colors.white,
          height: MediaQuery.of(context).size.height * 0.9,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                color: AppColors.primary,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Edit Order Items', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Get.back()),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<int>(
                        decoration: const InputDecoration(labelText: 'Warehouse', border: OutlineInputBorder()),
                        value: selectedWarehouseId,
                        isExpanded: true,
                        items: warehouses.map<DropdownMenuItem<int>>((w) => DropdownMenuItem(value: w['id'], child: Text(w['name'], overflow: TextOverflow.ellipsis))).toList(),
                        onChanged: (val) {
                          setState(() => selectedWarehouseId = val);
                          setSheetState(() {});
                        },
                      ),
                      const SizedBox(height: 16),
                      SwitchListTile(
                        title: const Text('Dispatch Order'),
                        subtitle: const Text('Deduct stock and mark as dispatched'),
                        value: isDispatched,
                        onChanged: widget.sale['dispatched_at'] != null ? null : (val) {
                          setState(() => isDispatched = val);
                          setSheetState(() {});
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final DateTime? picked = await showDatePicker(
                                  context: context,
                                  initialDate: estimateDeliveryDate ?? DateTime.now(),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(2101),
                                );
                                if (picked != null) {
                                  setState(() => estimateDeliveryDate = picked);
                                  setSheetState(() {});
                                }
                              },
                              child: InputDecorator(
                                decoration: const InputDecoration(labelText: 'Est. Delivery Date', border: OutlineInputBorder()),
                                child: Text(estimateDeliveryDate != null ? "${estimateDeliveryDate!.toLocal()}".split(' ')[0] : 'Select Date'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              decoration: const InputDecoration(labelText: 'Delivery Status', border: OutlineInputBorder()),
                              value: deliveryStatus,
                              items: ['pending', 'processing', 'shipped', 'delivered', 'cancelled']
                                  .map((s) => DropdownMenuItem(value: s, child: Text(s.toUpperCase())))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => deliveryStatus = val);
                                setSheetState(() {});
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'Delivery Method', border: OutlineInputBorder()),
                        value: deliveryMethod,
                        items: ['manual', 'pickup', 'own_delivery', 'steadfast']
                            .map((m) => DropdownMenuItem(value: m, child: Text(m.toUpperCase())))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => deliveryMethod = val);
                          setSheetState(() {});
                        },
                      ),
                      if (deliveryMethod == 'steadfast') ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          decoration: const InputDecoration(labelText: 'Delivery Type', border: OutlineInputBorder()),
                          value: deliveryType,
                          items: const [
                            DropdownMenuItem(value: 1, child: Text('Point Delivery')),
                            DropdownMenuItem(value: 0, child: Text('Home Delivery')),
                          ],
                          onChanged: (val) {
                            if (val != null) setState(() => deliveryType = val);
                            setSheetState(() {});
                          },
                        ),
                      ],
                      const SizedBox(height: 12),
                      SwitchListTile(
                        title: const Text('Promotional Sale'),
                        value: isPromotional,
                        onChanged: (val) {
                          setState(() {
                            isPromotional = val;
                            if (val) {
                              paidAmountController.text = '0';
                            }
                          });
                          setSheetState(() {});
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      const SizedBox(height: 16),
                      const Text('Cart Items', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      if (cart.isEmpty) const Text('Cart is empty', style: TextStyle(color: Colors.grey)),
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: cart.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (context, index) {
                          final item = cart[index];
                          return InkWell(
                            onTap: () => editPrice(item, index, setSheetState),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                                        Text('Unit: BDT ${item['price']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      InkWell(
                                        onTap: () {
                                          setState(() {
                                            if (item['qty'] > 1) item['qty'] -= 1.0; else cart.removeAt(index);
                                          });
                                          setSheetState(() {});
                                        },
                                        child: Container(decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(4)), padding: const EdgeInsets.all(4), child: const Icon(Icons.remove, size: 16, color: Colors.red)),
                                      ),
                                      InkWell(
                                        onTap: () => editQty(item, index, setSheetState),
                                        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text(item['qty'].toStringAsFixed(3).replaceAll(RegExp(r"([.]*0+)(?!.*\d)"), ""), style: const TextStyle(fontWeight: FontWeight.bold))),
                                      ),
                                      InkWell(
                                        onTap: () {
                                          setState(() => item['qty'] += 1.0);
                                          setSheetState(() {});
                                        },
                                        child: Container(decoration: BoxDecoration(color: Colors.green.shade100, borderRadius: BorderRadius.circular(4)), padding: const EdgeInsets.all(4), child: const Icon(Icons.add, size: 16, color: Colors.green)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 55,
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        Flexible(child: Text('BDT ${(item['price'] * (item['qty'] as num).toDouble()).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)),
                                        const SizedBox(width: 2),
                                        const Icon(Icons.edit, size: 12, color: Colors.grey),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(child: TextField(controller: discountController, decoration: const InputDecoration(labelText: 'Discount', prefixText: 'BDT ', border: OutlineInputBorder()), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setSheetState(() {}))),
                          const SizedBox(width: 12),
                          Expanded(child: TextField(controller: deliveryChargeController, decoration: const InputDecoration(labelText: 'Delivery', prefixText: 'BDT ', border: OutlineInputBorder()), keyboardType: const TextInputType.numberWithOptions(decimal: true), onChanged: (_) => setSheetState(() {}))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: paidAmountController, 
                        readOnly: isPromotional,
                        enabled: !isPromotional,
                        decoration: InputDecoration(
                          labelText: isPromotional ? 'Paid Amount (Disabled for Promo)' : 'Paid Amount', 
                          prefixText: 'BDT ', 
                          border: const OutlineInputBorder(),
                          filled: isPromotional,
                        ), 
                        keyboardType: TextInputType.number, 
                        onChanged: (_) => setSheetState(() {})
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        decoration: const InputDecoration(labelText: 'Payment Method', border: OutlineInputBorder()),
                        value: selectedPaymentMethodId,
                        isExpanded: true,
                        items: paymentMethods.map<DropdownMenuItem<int>>((pm) => DropdownMenuItem(value: pm['id'], child: Text(pm['name'], overflow: TextOverflow.ellipsis))).toList(),
                        onChanged: (val) {
                          setState(() => selectedPaymentMethodId = val);
                          setSheetState(() {});
                        },
                      ),
                      if (selectedPaymentMethodId != null && paymentMethods.firstWhereOrNull((pm) => pm['id'] == selectedPaymentMethodId)?['name']?.toString().toLowerCase().contains('bank') == true) ...[
                        const SizedBox(height: 16),
                        TextField(controller: paymentDetailsController, decoration: const InputDecoration(labelText: 'Bank Details (Cheque No, Txn ID)', border: OutlineInputBorder())),
                      ],
                      const SizedBox(height: 16),
                      TextField(controller: shippingAddressController, decoration: const InputDecoration(labelText: 'Shipping Address (Optional)', border: OutlineInputBorder()), maxLines: 2),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
                        child: Column(
                          children: [
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Subtotal'), Text('BDT ${subtotal.toStringAsFixed(2)}')]),
                            const Divider(),
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Total', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), Text('BDT ${total.toStringAsFixed(2)}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.orange.shade800))]),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.save),
                          label: const Text('Save Changes', style: TextStyle(fontSize: 18)),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                          onPressed: submitEdit,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text('Edit Order ${widget.sale['invoice_no']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: AppColors.heroGradient)),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: Colors.white),
            onPressed: () => Get.back(),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              onChanged: filterProducts,
              decoration: InputDecoration(
                hintText: 'Search products to add...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
              ),
            ),
          ),
        ),
      ),
      body: filteredVariants.isEmpty
          ? const Center(child: Text('No products found.', style: TextStyle(fontSize: 18, color: Colors.grey)))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: filteredVariants.length,
              itemBuilder: (context, index) {
                final v = filteredVariants[index];
                final qty = getQtyInCart(v['id']);
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: Colors.orangeAccent,
                          child: Icon(Icons.inventory_2, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(v['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              const SizedBox(height: 2),
                              Text('BDT ${v['price']}', style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                        ),
                        if (qty == 0)
                          ElevatedButton(
                            onPressed: () => addToCart(v),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange.shade50,
                              foregroundColor: Colors.orange.shade700,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: const Text('ADD'),
                          )
                        else
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () => removeFromCart(v),
                                child: Container(
                                  decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(4)),
                                  padding: const EdgeInsets.all(8),
                                  child: const Icon(Icons.remove, size: 20, color: Colors.red),
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  final cartIndex = cart.indexWhere((item) => item['id'] == v['id']);
                                  if (cartIndex != -1) {
                                    editQty(cart[cartIndex], cartIndex, (fn) {});
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.blue, decoration: TextDecoration.underline)),
                                ),
                              ),
                              InkWell(
                                onTap: () => addToCart(v),
                                child: Container(
                                  decoration: BoxDecoration(color: Colors.green.shade100, borderRadius: BorderRadius.circular(4)),
                                  padding: const EdgeInsets.all(8),
                                  child: const Icon(Icons.add, size: 20, color: Colors.green),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$totalItems items in cart', style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                    Text('BDT ${subtotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: cart.isEmpty ? null : showCheckoutSheet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.edit_note),
                    SizedBox(width: 8),
                    Text('Review Edits', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
