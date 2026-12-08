import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/api_service.dart';
import 'package:dropdown_search/dropdown_search.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class SaleCreateScreen extends StatefulWidget {
  const SaleCreateScreen({super.key});

  @override
  State<SaleCreateScreen> createState() => _SaleCreateScreenState();
}

class _SaleCreateScreenState extends State<SaleCreateScreen> {
  bool isLoading = true;
  List<dynamic> customers = [];
  List<dynamic> warehouses = [];
  List<dynamic> products = [];
  List<dynamic> paymentMethods = [];
  List<dynamic> allVariants = [];
  List<dynamic> filteredProducts = [];
  String searchQuery = '';

  int? selectedCustomerId;
  int? selectedWarehouseId;
  int? selectedPaymentMethodId;
  DateTime selectedDate = DateTime.now();
  DateTime? estimateDeliveryDate = DateTime.now().add(const Duration(days: 2));
  String deliveryStatus = 'pending';
  String deliveryMethod = 'manual';
  int deliveryType = 1; // 1 = Point, 0 = Home
  bool isPromotional = false;

  List<Map<String, dynamic>> cart = [];

  final discountController = TextEditingController(text: '0');
  final deliveryChargeController = TextEditingController(text: '0');
  final paidAmountController = TextEditingController(text: '0');
  final paymentDetailsController = TextEditingController(text: '');
  final shippingAddressController = TextEditingController(text: '');

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    try {
      final custRes = await ApiService.get('/admin/customers?all=1');
      final whRes = await ApiService.get('/admin/warehouses');
      final prodRes = await ApiService.get('/admin/products');
      final pmRes = await ApiService.get('/admin/payment-methods');

      if (custRes.statusCode == 200) {
        final cBody = jsonDecode(custRes.body)['customers'];
        customers = cBody is List ? cBody : (cBody['data'] ?? []);
      }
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
            final unitName = v['unit'] != null
                ? v['unit']['short_name']
                : (p['unit'] != null ? p['unit']['short_name'] : 'Unit');
            final baseName = (v['name'] == p['name'] || v['name'] == 'Default')
                ? p['name']
                : '${p['name']} - ${v['name']}';

            allVariants.add({
              'id': v['id'],
              'name': '$baseName',
              'price': double.tryParse(v['price'].toString()) ?? 0.0,
              'dealer_price':
                  double.tryParse(v['dealer_price']?.toString() ?? '') ?? 0.0,
              'special_dealer_price':
                  double.tryParse(
                    v['special_dealer_price']?.toString() ?? '',
                  ) ??
                  0.0,
            });
          }
        }
        filteredProducts = List.from(products);
      }

      if (customers.isNotEmpty) selectedCustomerId = customers[0]['id'];
      if (warehouses.isNotEmpty) selectedWarehouseId = warehouses[0]['id'];
      if (paymentMethods.isNotEmpty)
        selectedPaymentMethodId = paymentMethods[0]['id'];
    } catch (e) {
      Get.snackbar('Error', 'Failed to load POS data');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void filterProducts(String query) {
    setState(() {
      searchQuery = query;
      if (query.isEmpty) {
        filteredProducts = List.from(products);
      } else {
        filteredProducts = products
            .where(
              (p) => (p['name'] ?? '').toString().toLowerCase().contains(
                query.toLowerCase(),
              ),
            )
            .toList();
      }
    });
  }

  double _getVariantPrice(dynamic variant) {
    if (selectedCustomerId == null) return variant['price'];
    final customer = customers.firstWhereOrNull(
      (c) => c['id'] == selectedCustomerId,
    );
    final customerType = customer?['customer_type'] ?? 'customer';

    if (customerType == 'dealer' && variant['dealer_price'] > 0) {
      return variant['dealer_price'];
    } else if (customerType == 'special_dealer' &&
        variant['special_dealer_price'] > 0) {
      return variant['special_dealer_price'];
    }
    return variant['price'];
  }

  void _updateCartPrices() {
    setState(() {
      for (var item in cart) {
        final variant = allVariants.firstWhereOrNull(
          (v) => v['id'] == item['id'],
        );
        if (variant != null) {
          item['price'] = _getVariantPrice(variant);
        }
      }
    });
  }

  void addToCart(dynamic variant) {
    setState(() {
      final existing = cart.firstWhereOrNull(
        (item) => item['id'] == variant['id'],
      );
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

  void editVariantPrice(dynamic v, [StateSetter? sheetState]) {
    final priceController = TextEditingController(
      text:
          (cart.firstWhereOrNull((item) => item['id'] == v['id'])?['price'] ??
                  v['price'])
              .toString(),
    );
    Get.dialog(
      AlertDialog(
        title: Text('Edit Price - ${v['name']}'),
        content: TextField(
          controller: priceController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Rate', prefixText: ''),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final newPrice = double.tryParse(priceController.text);
              if (newPrice != null && newPrice >= 0) {
                setState(() {
                  v['price'] = newPrice;
                  final cartItem = cart.firstWhereOrNull(
                    (item) => item['id'] == v['id'],
                  );
                  if (cartItem != null) {
                    cartItem['price'] = newPrice;
                  }
                });
                if (sheetState != null) sheetState(() {});
                Get.back();
              } else {
                Get.snackbar(
                  'Error',
                  'Please enter a valid price',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: Colors.red,
                  colorText: Colors.white,
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void editPrice(Map<String, dynamic> item, int index, Function setSheetState) {
    final priceController = TextEditingController(
      text: item['price'].toString(),
    );
    Get.dialog(
      AlertDialog(
        title: Text('Edit Price - ${item['name']}'),
        content: TextField(
          controller: priceController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Rate', prefixText: ''),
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
                Get.snackbar(
                  'Error',
                  'Please enter a valid price',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: Colors.red,
                  colorText: Colors.white,
                );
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
          decoration: const InputDecoration(
            labelText: 'Quantity',
            border: OutlineInputBorder(),
          ),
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
                Get.snackbar(
                  'Error',
                  'Please enter a valid quantity',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: Colors.red,
                  colorText: Colors.white,
                );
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

  double get subtotal => cart.fold(
    0.0,
    (sum, item) => sum + (item['price'] * (item['qty'] as num).toDouble()),
  );
  double get totalItems =>
      cart.fold(0.0, (sum, item) => sum + (item['qty'] as num).toDouble());

  double get total {
    double delivery = double.tryParse(deliveryChargeController.text) ?? 0.0;

    // Auto-calculate Steadfast Delivery Charge
    if (deliveryMethod == 'steadfast') {
      if (deliveryType == 1) {
        // Point Delivery
        delivery = 0.0;
        deliveryChargeController.text = '0';
      } else if (deliveryType == 0) {
        // Home Delivery
        double totalWeight = 0;
        for (var item in cart) {
          final variant = allVariants.firstWhereOrNull(
            (v) => v['id'] == item['id'],
          );
          final unitQty = variant != null && variant['unit_qty'] != null
              ? (variant['unit_qty'] as num).toDouble()
              : 1.0;
          totalWeight += (item['qty'] as num).toDouble() * unitQty;
        }
        delivery = (totalWeight <= 0 ? 1 : totalWeight.ceil()) * 20.0;
        deliveryChargeController.text = delivery.toStringAsFixed(0);
      }
    }

    final discount = double.tryParse(discountController.text) ?? 0.0;
    return (subtotal + delivery - discount) > 0
        ? (subtotal + delivery - discount)
        : 0;
  }

  Future<void> submitSale() async {
    if (cart.isEmpty) {
      Get.snackbar('Error', 'Cart is empty');
      return;
    }
    if (selectedCustomerId == null || selectedWarehouseId == null) {
      Get.snackbar('Error', 'Select Customer and Warehouse');
      return;
    }

    final payload = {
      'customer_id': selectedCustomerId,
      'warehouse_id': selectedWarehouseId,
      'date': selectedDate.toIso8601String().split('T')[0],
      'discount': double.tryParse(discountController.text) ?? 0,
      'delivery_charge': double.tryParse(deliveryChargeController.text) ?? 0,
      'paid_amount': isPromotional
          ? 0
          : (double.tryParse(paidAmountController.text) ?? 0),
      'payment_method': isPromotional ? null : selectedPaymentMethodId,
      'payment_details': isPromotional ? null : paymentDetailsController.text,
      'shipping_address': shippingAddressController.text,
      'is_promotional': isPromotional,
      'estimate_delivery_date': estimateDeliveryDate?.toIso8601String().split(
        'T',
      )[0],
      'delivery_status': deliveryStatus,
      'delivery_method': deliveryMethod,
      'delivery_type': deliveryType,
      'items': cart
          .map(
            (c) => {
              'product_variant_id': c['id'],
              'qty': c['qty'],
              'unit_price': c['price'],
            },
          )
          .toList(),
    };

    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );
    try {
      final res = await ApiService.post('/admin/sales', payload);
      Get.back(); // close loader
      if (res.statusCode == 201 || res.statusCode == 200) {
        Get.back(); // close bottom sheet
        Get.back(); // close screen
        Get.snackbar('Success', 'Sale created successfully');
      } else {
        final err = jsonDecode(res.body);
        Get.snackbar('Error', err['error'] ?? 'Failed to create sale');
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed');
    }
  }

  void _selectDate(BuildContext context, Function setSheetState) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
      setSheetState(() {});
    }
  }

  void showCheckoutSheet() {
    Get.bottomSheet(
      StatefulBuilder(
        builder: (context, setSheetState) {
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
                      const Text(
                        'Checkout Details',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Get.back(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: () => _selectDate(context, setSheetState),
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Sale Date',
                              border: OutlineInputBorder(),
                            ),
                            child: Text(
                              "${selectedDate.toLocal()}".split(' ')[0],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final DateTime? picked = await showDatePicker(
                                    context: context,
                                    initialDate:
                                        estimateDeliveryDate ?? DateTime.now(),
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime(2101),
                                  );
                                  if (picked != null) {
                                    setState(
                                      () => estimateDeliveryDate = picked,
                                    );
                                    setSheetState(() {});
                                  }
                                },
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Est. Delivery Date',
                                    border: OutlineInputBorder(),
                                  ),
                                  child: Text(
                                    estimateDeliveryDate != null
                                        ? "${estimateDeliveryDate!.toLocal()}"
                                              .split(' ')[0]
                                        : 'Select Date',
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                decoration: const InputDecoration(
                                  labelText: 'Delivery Status',
                                  border: OutlineInputBorder(),
                                ),
                                value: deliveryStatus,
                                items:
                                    [
                                          'pending',
                                          'processing',
                                          'shipped',
                                          'delivered',
                                          'cancelled',
                                        ]
                                        .map(
                                          (s) => DropdownMenuItem(
                                            value: s,
                                            child: Text(s.toUpperCase()),
                                          ),
                                        )
                                        .toList(),
                                onChanged: (val) {
                                  if (val != null)
                                    setState(() => deliveryStatus = val);
                                  setSheetState(() {});
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Delivery Method',
                            border: OutlineInputBorder(),
                          ),
                          value: deliveryMethod,
                          items:
                              ['manual', 'pickup', 'own_delivery', 'steadfast']
                                  .map(
                                    (m) => DropdownMenuItem(
                                      value: m,
                                      child: Text(m.toUpperCase()),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (val) {
                            if (val != null)
                              setState(() => deliveryMethod = val);
                            setSheetState(() {});
                          },
                        ),
                        if (deliveryMethod == 'steadfast') ...[
                          const SizedBox(height: 12),
                          DropdownButtonFormField<int>(
                            decoration: const InputDecoration(
                              labelText: 'Delivery Type',
                              border: OutlineInputBorder(),
                            ),
                            value: deliveryType,
                            items: const [
                              DropdownMenuItem(
                                value: 1,
                                child: Text('Point Delivery'),
                              ),
                              DropdownMenuItem(
                                value: 0,
                                child: Text('Home Delivery'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null)
                                setState(() => deliveryType = val);
                              setSheetState(() {});
                            },
                          ),
                        ],
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          decoration: const InputDecoration(
                            labelText: 'Warehouse',
                            border: OutlineInputBorder(),
                          ),
                          value: selectedWarehouseId,
                          isExpanded: true,
                          items: warehouses
                              .map<DropdownMenuItem<int>>(
                                (w) => DropdownMenuItem(
                                  value: w['id'],
                                  child: Text(
                                    w['name'],
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            setState(() => selectedWarehouseId = val);
                            setSheetState(() {});
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownSearch<dynamic>(
                          popupProps: const PopupProps.menu(
                            showSearchBox: true,
                            searchFieldProps: TextFieldProps(
                              decoration: InputDecoration(
                                hintText: "Search customer",
                                prefixIcon: Icon(Icons.search),
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ),
                          items: (filter, props) => customers
                              .where(
                                (c) => c['name']
                                    .toString()
                                    .toLowerCase()
                                    .contains(filter.toLowerCase()),
                              )
                              .toList(),
                          itemAsString: (dynamic c) =>
                              c['name']?.toString() ?? '',
                          compareFn: (dynamic item1, dynamic item2) =>
                              item1['id'] == item2['id'],
                          decoratorProps: const DropDownDecoratorProps(
                            decoration: InputDecoration(
                              labelText: "Customer",
                              border: OutlineInputBorder(),
                            ),
                          ),
                          onSelected: (dynamic c) {
                            if (c != null) {
                              setState(() => selectedCustomerId = c['id']);
                              _updateCartPrices();
                              setSheetState(() {});
                            }
                          },
                          selectedItem: customers.firstWhereOrNull(
                            (c) => c['id'] == selectedCustomerId,
                          ),
                        ),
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
                        const Text(
                          'Cart Items',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (cart.isEmpty)
                          const Text(
                            'Cart is empty',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: cart.length,
                          separatorBuilder: (_, __) => const Divider(),
                          itemBuilder: (context, index) {
                            final item = cart[index];
                            return InkWell(
                              onTap: () =>
                                  editPrice(item, index, setSheetState),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8.0,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item['name'],
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Text(
                                                'Unit: ${item['price']}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              InkWell(
                                                onTap: () => editVariantPrice(
                                                  item,
                                                  setSheetState,
                                                ),
                                                child: const Icon(
                                                  Icons.edit,
                                                  size: 14,
                                                  color: Colors.blue,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.grey.shade300,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          InkWell(
                                            onTap: () {
                                              setState(() {
                                                if (item['qty'] > 1) {
                                                  item['qty'] -= 1.0;
                                                } else {
                                                  cart.removeAt(index);
                                                }
                                              });
                                              setSheetState(() {});
                                            },
                                            borderRadius:
                                                const BorderRadius.horizontal(
                                                  left: Radius.circular(8),
                                                ),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 6,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.red.shade50,
                                                borderRadius:
                                                    const BorderRadius.horizontal(
                                                      left: Radius.circular(8),
                                                    ),
                                              ),
                                              child: Icon(
                                                Icons.remove,
                                                size: 16,
                                                color: Colors.red.shade700,
                                              ),
                                            ),
                                          ),
                                          InkWell(
                                            onTap: () => editQty(
                                              item,
                                              index,
                                              setSheetState,
                                            ),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 6,
                                                  ),
                                              child: Text(
                                                item['qty']
                                                    .toStringAsFixed(3)
                                                    .replaceAll(
                                                      RegExp(
                                                        r"([.]*0+)(?!.*\d)",
                                                      ),
                                                      "",
                                                    ),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                          ),
                                          InkWell(
                                            onTap: () {
                                              setState(
                                                () => item['qty'] += 1.0,
                                              );
                                              setSheetState(() {});
                                            },
                                            borderRadius:
                                                const BorderRadius.horizontal(
                                                  right: Radius.circular(8),
                                                ),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 6,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.green.shade50,
                                                borderRadius:
                                                    const BorderRadius.horizontal(
                                                      right: Radius.circular(8),
                                                    ),
                                              ),
                                              child: Icon(
                                                Icons.add,
                                                size: 16,
                                                color: Colors.green.shade700,
                                              ),
                                            ),
                                          ),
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
                            Expanded(
                              child: TextField(
                                controller: discountController,
                                decoration: const InputDecoration(
                                  labelText: 'Discount',
                                  prefixText: '',
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) => setSheetState(() {}),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: deliveryChargeController,
                                decoration: const InputDecoration(
                                  labelText: 'Delivery',
                                  prefixText: '',
                                  border: OutlineInputBorder(),
                                ),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (_) => setSheetState(() {}),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              flex: 1,
                              child: DropdownButtonFormField<int>(
                                decoration: const InputDecoration(
                                  labelText: 'Payment Method',
                                  border: OutlineInputBorder(),
                                ),
                                value: selectedPaymentMethodId,
                                isExpanded: true,
                                items: paymentMethods
                                    .map<DropdownMenuItem<int>>(
                                      (pm) => DropdownMenuItem(
                                        value: pm['id'],
                                        child: Text(
                                          pm['name'],
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  setState(() => selectedPaymentMethodId = val);
                                  setSheetState(() {});
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 1,
                              child: TextField(
                                controller: paidAmountController,
                                readOnly: isPromotional,
                                enabled: !isPromotional,
                                decoration: InputDecoration(
                                  labelText: isPromotional
                                      ? 'Paid Amount (Disabled for Promo)'
                                      : 'Paid Amount',
                                  prefixText: '',
                                  border: const OutlineInputBorder(),
                                  filled: isPromotional,
                                ),
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setSheetState(() {}),
                              ),
                            ),
                          ],
                        ),
                        if (selectedPaymentMethodId != null &&
                            paymentMethods
                                    .firstWhereOrNull(
                                      (pm) =>
                                          pm['id'] == selectedPaymentMethodId,
                                    )?['name']
                                    ?.toString()
                                    .toLowerCase()
                                    .contains('bank') ==
                                true) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: paymentDetailsController,
                            decoration: const InputDecoration(
                              labelText: 'Bank Details (Cheque No, Txn ID)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextField(
                          controller: shippingAddressController,
                          decoration: const InputDecoration(
                            labelText: 'Shipping Address (Optional)',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Subtotal'),
                                  Text('${subtotal.toStringAsFixed(2)}'),
                                ],
                              ),
                              const Divider(),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Total',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${total.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 55,
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.check_circle),
                            label: const Text(
                              'Confirm Sale',
                              style: TextStyle(fontSize: 18),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: submitSale,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text(
          'POS',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        ),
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
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: filteredProducts.isEmpty
          ? const Center(
              child: Text(
                'No products found.',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: filteredProducts.length,
              itemBuilder: (context, index) {
                final product = filteredProducts[index];
                final productVariants = (product['variants'] as List?) ?? [];
                if (productVariants.isEmpty) return const SizedBox.shrink();

                return Card(
                  margin: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 4,
                  ),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ExpansionTile(
                    backgroundColor: Colors.grey.shade50,
                    collapsedBackgroundColor: Colors.white,
                    leading: Container(
                      width: 48,
                      height: 48,
                      padding: product['image_url'] != null
                          ? EdgeInsets.zero
                          : const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: product['image_url'] != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: CachedNetworkImage(
                                imageUrl: product['image_url'],
                                fit: BoxFit.cover,
                              ),
                            )
                          : Icon(
                              Icons.inventory_2_outlined,
                              color: Colors.blue.shade700,
                            ),
                    ),
                    title: Text(
                      product['name'] ?? 'Unknown',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: Text(
                      '${productVariants.length} ${productVariants.length == 1 ? "variant" : "variants"} available',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    childrenPadding: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: 8,
                    ),
                    children: productVariants.asMap().entries.map((entry) {
                      int idx = entry.key;
                      dynamic rawVariant = entry.value;
                      final v = allVariants.firstWhereOrNull(
                        (vnt) => vnt['id'] == rawVariant['id'],
                      );
                      if (v == null) return const SizedBox.shrink();

                      final qty = getQtyInCart(v['id']);

                      return Column(
                        children: [
                          if (idx > 0)
                            Divider(height: 1, color: Colors.grey.shade200),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        v['name'],
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '${cart.firstWhereOrNull((item) => item['id'] == v['id'])?['price'] ?? v['price']}',
                                            style: TextStyle(
                                              color: Colors.green.shade700,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          InkWell(
                                            onTap: () => editVariantPrice(v),
                                            child: const Icon(
                                              Icons.edit,
                                              size: 14,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (qty == 0)
                                  ElevatedButton(
                                    onPressed: () => addToCart(v),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.blue.shade50,
                                      foregroundColor: Colors.blue.shade700,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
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
                                          decoration: BoxDecoration(
                                            color: Colors.red.shade100,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          padding: const EdgeInsets.all(8),
                                          child: const Icon(
                                            Icons.remove,
                                            size: 20,
                                            color: Colors.red,
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () {
                                          final cartIndex = cart.indexWhere(
                                            (item) => item['id'] == v['id'],
                                          );
                                          if (cartIndex != -1) {
                                            editQty(
                                              cart[cartIndex],
                                              cartIndex,
                                              (fn) {},
                                            );
                                          }
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          child: Text(
                                            '$qty',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: Colors.blue,
                                              decoration:
                                                  TextDecoration.underline,
                                            ),
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => addToCart(v),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.green.shade100,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          padding: const EdgeInsets.all(8),
                                          child: const Icon(
                                            Icons.add,
                                            size: 20,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                );
              },
            ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$totalItems items in cart',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${subtotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: cart.isEmpty ? null : showCheckoutSheet,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.shopping_cart_checkout),
                    SizedBox(width: 8),
                    Text(
                      'Checkout',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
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
