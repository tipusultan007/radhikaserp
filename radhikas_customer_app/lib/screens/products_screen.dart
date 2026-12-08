import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/api_service.dart';
import 'invoice_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  bool isLoading = true;
  List<dynamic> products = [];
  String searchQuery = '';
  Map<int, double> cart = {}; // variantId -> qty
  Map<int, dynamic> cartDetails = {}; // variantId -> detail map

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    try {
      final response = await ApiService.get('/customer/products');
      if (response.statusCode == 200) {
        setState(() {
          products = jsonDecode(response.body)['products'];
        });
      }
    } catch (e) {
      // Handle error quietly or log
    } finally {
      setState(() => isLoading = false);
    }
  }

  void addToCart(dynamic variant, dynamic product) {
    setState(() {
      int id = variant['id'];
      if (cart.containsKey(id)) {
        cart[id] = cart[id]! + 1.0;
      } else {
        cart[id] = 1.0;
        cartDetails[id] = {
          'variant': variant,
          'product': product,
        };
      }
    });
  }

  void removeFromCart(int id) {
    setState(() {
      if (cart.containsKey(id)) {
        if (cart[id]! > 1) {
          cart[id] = cart[id]! - 1.0;
        } else {
          cart.remove(id);
          cartDetails.remove(id);
        }
      }
    });
  }

  void _showQtyDialog(dynamic variant, dynamic product) {
    int id = variant['id'];
    double currentQty = cart[id] ?? 0.0;
    TextEditingController qtyController = TextEditingController(text: currentQty > 0 ? currentQty.toStringAsFixed(2).replaceAll(RegExp(r"([.]*0+)(?!.*\d)"), "") : '');

    Get.defaultDialog(
      title: 'Enter Quantity',
      content: TextField(
        controller: qtyController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          labelText: 'Quantity',
          border: OutlineInputBorder(),
        ),
        autofocus: true,
      ),
      textConfirm: 'Save',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      onConfirm: () {
        double? newQty = double.tryParse(qtyController.text);
        if (newQty != null && newQty > 0) {
          setState(() {
            cart[id] = newQty;
            cartDetails[id] = {
              'variant': variant,
              'product': product,
            };
          });
        } else if (newQty == 0) {
          setState(() {
            cart.remove(id);
            cartDetails.remove(id);
          });
        }
        Get.back();
      },
    );
  }

  Future<void> placeOrder() async {
    if (cart.isEmpty) return;
    
    DateTime? pickedDate;
    String shippingAddress = '';
    String deliveryMethod = 'manual';
    int deliveryType = 1;
    bool isConfirmed = false;

    await Get.defaultDialog(
      title: 'Checkout Details'.tr,
      titlePadding: const EdgeInsets.only(top: 24, bottom: 8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      radius: 16,
      content: StatefulBuilder(
        builder: (context, setDialogState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: pickedDate ?? DateTime.now().add(const Duration(days: 1)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                    builder: (context, child) {
                      return Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: const ColorScheme.light(primary: Color(0xFF0D47A1)),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (date != null) {
                    setDialogState(() => pickedDate = date);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey.shade50,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month_outlined, color: Colors.grey.shade600),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          pickedDate != null
                              ? '${pickedDate!.day}/${pickedDate!.month}/${pickedDate!.year}'
                              : 'Select Delivery Date'.tr,
                          style: TextStyle(
                            color: pickedDate != null ? Colors.black87 : Colors.grey.shade600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      if (pickedDate != null)
                        Icon(Icons.check_circle, color: Colors.green.shade600, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (val) => shippingAddress = val,
                decoration: InputDecoration(
                  labelText: 'Shipping Address *'.tr,
                  hintText: 'Enter full delivery address'.tr,
                  prefixIcon: const Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF0D47A1), width: 2),
                  ),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Delivery Method'.tr,
                  prefixIcon: const Icon(Icons.local_shipping_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                value: deliveryMethod,
                items: [
                  DropdownMenuItem(value: 'manual', child: Text('Manual / Standard'.tr)),
                  DropdownMenuItem(value: 'pickup', child: Text('Pickup'.tr)),
                  DropdownMenuItem(value: 'own_delivery', child: Text('Own Delivery'.tr)),
                  DropdownMenuItem(value: 'steadfast', child: Text('Steadfast Courier'.tr)),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => deliveryMethod = val);
                  }
                },
              ),
              if (deliveryMethod == 'steadfast') ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  decoration: InputDecoration(
                    labelText: 'Delivery Type'.tr,
                    prefixIcon: const Icon(Icons.map_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  value: deliveryType,
                  items: [
                    DropdownMenuItem(value: 1, child: Text('Point Delivery (Default)'.tr)),
                    DropdownMenuItem(value: 0, child: Text('Home Delivery'.tr)),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => deliveryType = val);
                    }
                  },
                ),
              ],
              const SizedBox(height: 16),
              Builder(builder: (context) {
                double totalCartValue = 0;
                double totalWeight = 0;
                cart.forEach((id, qty) {
                  final price = cartDetails[id]['variant']['price'] ?? 0.0;
                  final unitQty = cartDetails[id]['variant']['unit_qty'] ?? 1.0;
                  final multiplier = cartDetails[id]['variant']['unit'] != null ? (cartDetails[id]['variant']['unit']['multiplier'] ?? 1.0) : 1.0;
                  final baseQty = double.parse(unitQty.toString()) * double.parse(multiplier.toString());
                  
                  totalCartValue += double.parse(price.toString()) * qty;
                  totalWeight += baseQty * qty;
                });

                double deliveryCharge = 0;
                if (deliveryMethod == 'steadfast') {
                  if (deliveryType == 0) {
                    double weightToUse = totalWeight > 0 ? totalWeight.ceilToDouble() : 1.0;
                    deliveryCharge = weightToUse * 20.0;
                  }
                }
                
                double totalAmount = totalCartValue + deliveryCharge;

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Order Summary'.tr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Subtotal'.tr, style: TextStyle(color: Colors.grey.shade700)),
                          Text('৳${totalCartValue.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Delivery Charge'.tr, style: TextStyle(color: Colors.grey.shade700)),
                          Text('৳${deliveryCharge.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total'.tr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          Text('৳${totalAmount.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blue.shade800)),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        }
      ),
      textConfirm: 'Place Order'.tr,
      textCancel: 'Cancel'.tr,
      confirmTextColor: Colors.white,
      buttonColor: const Color(0xFF0D47A1),
      cancelTextColor: const Color(0xFF0D47A1),
      onConfirm: () {
        if (shippingAddress.trim().isEmpty) {
          Get.snackbar('Error'.tr, 'Shipping address is required'.tr, backgroundColor: Colors.red.shade50, colorText: Colors.red.shade900);
          return;
        }
        isConfirmed = true;
        Get.back();
      },
    );

    if (!isConfirmed) return;

    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
    
    List<Map<String, dynamic>> items = [];
    cart.forEach((variantId, qty) {
      final detail = cartDetails[variantId];
      items.add({
        'product_variant_id': variantId,
        'qty': qty,
        'unit_price': detail['variant']['price'] ?? 0.0, // Assuming price exists
      });
    });

    final payload = {
      'items': items,
      'delivery_method': deliveryMethod,
      'delivery_type': deliveryType,
      if (pickedDate != null) 'estimate_delivery_date': pickedDate!.toIso8601String().split('T')[0],
      'shipping_address': shippingAddress.trim(),
    };

    try {
      final response = await ApiService.post('/customer/orders', payload);
      Get.back(); // close dialog
      
      if (response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        final newOrder = responseData['order'];

        Get.snackbar('Success', 'Order placed successfully.', backgroundColor: Colors.green, colorText: Colors.white);
        
        setState(() {
          cart.clear();
          cartDetails.clear();
        });
        
        // Navigate to Invoice Screen
        Get.off(() => InvoiceScreen(order: newOrder, isNewOrder: true));
      } else {
        Get.snackbar('Error', 'Failed to place order');
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    double totalCartValue = 0;
    cart.forEach((id, qty) {
      final price = cartDetails[id]['variant']['price'] ?? 0.0;
      totalCartValue += double.parse(price.toString()) * qty;
    });

    List<dynamic> filteredProducts = products.where((product) {
      final name = (product['name'] ?? '').toString().toLowerCase();
      return name.contains(searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Products & Ordering'.tr),
        elevation: 0,
        backgroundColor: const Color(0xFF0A5C36),
        foregroundColor: Colors.white,
      ),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search products...'.tr,
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade200,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                  onChanged: (value) {
                    setState(() {
                      searchQuery = value;
                    });
                  },
                ),
              ),
              Expanded(
                child: filteredProducts.isEmpty
                    ? Center(child: Text('No products found.'.tr))
                    : ListView.builder(
                        itemCount: filteredProducts.length,
                        itemBuilder: (context, index) {
                          final product = filteredProducts[index];
                          final variants = product['variants'] as List<dynamic>? ?? [];
                          
                          if (variants.isEmpty) return const SizedBox.shrink();

                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            elevation: 2,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            clipBehavior: Clip.antiAlias,
                            child: ExpansionTile(
                              backgroundColor: Colors.grey.shade50,
                              collapsedBackgroundColor: Colors.white,
                              leading: Container(
                                width: 48, height: 48,
                                padding: product['image_url'] != null ? EdgeInsets.zero : const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: product['image_url'] != null
                                    ? ClipRRect(borderRadius: BorderRadius.circular(8), child: CachedNetworkImage(imageUrl: product['image_url'], fit: BoxFit.cover))
                                    : Icon(Icons.inventory_2_outlined, color: Colors.blue.shade700),
                              ),
                              title: Text(
                                product['name'] ?? 'Unknown'.tr,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                '${variants.length} ${variants.length == 1 ? "variant" : "variants"} available',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              ),
                              childrenPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                              children: variants.asMap().entries.map((entry) {
                                int idx = entry.key;
                                dynamic v = entry.value;
                                double qty = cart[v['id']] ?? 0.0;
                                return Column(
                                  children: [
                                    if (idx > 0) Divider(height: 1, color: Colors.grey.shade200),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(v['name'] ?? 'Default Variant'.tr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                                const SizedBox(height: 4),
                                                Text('৳${v['price'] ?? '0.00'}', style: TextStyle(fontSize: 13, color: Colors.green.shade700, fontWeight: FontWeight.bold)),
                                              ],
                                            ),
                                          ),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (qty > 0) InkWell(
                                                onTap: () => removeFromCart(v['id']),
                                                child: Container(
                                                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(6)),
                                                  padding: const EdgeInsets.all(6),
                                                  child: const Icon(Icons.remove, size: 20, color: Colors.red),
                                                ),
                                              ),
                                              if (qty > 0) InkWell(
                                                onTap: () => _showQtyDialog(v, product),
                                                child: Container(
                                                  margin: const EdgeInsets.symmetric(horizontal: 8),
                                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    border: Border.all(color: Colors.blue.shade200, width: 1.5),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    qty.toStringAsFixed(3).replaceAll(RegExp(r"([.]*0+)(?!.*\d)"), ""),
                                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.blue),
                                                  ),
                                                ),
                                              ),
                                              InkWell(
                                                onTap: () => addToCart(v, product),
                                                child: Container(
                                                  decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(6)),
                                                  padding: const EdgeInsets.all(6),
                                                  child: const Icon(Icons.add, size: 20, color: Colors.green),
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
              ),
            ],
          ),
      bottomNavigationBar: cart.isNotEmpty ? Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
        ),
        child: SafeArea(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total (@count items)'.trParams({'count': cart.length.toString()}), style: const TextStyle(color: Colors.grey)),
                  Text('৳$totalCartValue', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0A5C36))),
                ],
              ),
              ElevatedButton(
                onPressed: placeOrder,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0A5C36),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
                child: Text('Place Order'.tr),
              ),
            ],
          ),
        ),
      ) : null,
    );
  }
}
