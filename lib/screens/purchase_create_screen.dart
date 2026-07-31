import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class PurchaseCreateScreen extends StatefulWidget {
  const PurchaseCreateScreen({super.key});

  @override
  State<PurchaseCreateScreen> createState() => _PurchaseCreateScreenState();
}

class _PurchaseCreateScreenState extends State<PurchaseCreateScreen> {
  bool isLoading = true;
  List<dynamic> suppliers = [];
  List<dynamic> warehouses = [];
  List<dynamic> products = [];
  List<dynamic> filteredProducts = [];

  int? selectedSupplierId;
  int? selectedWarehouseId;
  DateTime selectedDate = DateTime.now();

  List<Map<String, dynamic>> cartItems = [];
  TextEditingController productSearchCtrl = TextEditingController();

  static const Color _primary = AppColors.primary;
  static const Color _surface = AppColors.background;
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _textDark = AppColors.onSurface;
  static const Color _textMuted = AppColors.onSurfaceVariant;
  static const Color _success = AppColors.success;
  static const Color _danger = AppColors.error;

  @override
  void initState() {
    super.initState();
    fetchFormData();
  }

  Future<void> fetchFormData() async {
    try {
      final res = await ApiService.get('/admin/purchase-form-data');
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        setState(() {
          suppliers = d['suppliers'] ?? [];
          warehouses = d['warehouses'] ?? [];
          products = d['products'] ?? [];
          filteredProducts = List.from(products);

          if (suppliers.isNotEmpty) selectedSupplierId = suppliers[0]['id'];
          if (warehouses.isNotEmpty) selectedWarehouseId = warehouses[0]['id'];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load form data');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void filterProducts(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredProducts = products;
      } else {
        filteredProducts = products.where((p) {
          final productName = p['name']?.toString().toLowerCase() ?? '';
          return productName.contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  void addToCart(dynamic product) {
    setState(() {
      cartItems.add({
        'product_id': product['id'],
        'name': '${product['name']} (${product['unit'] != null ? product['unit']['short_name'] : 'Unit'})',
        'qty': 1.0,
        'unit_cost': 0.0,
        'unit_name': product['unit'] != null ? product['unit']['short_name'] : 'Unit',
      });
    });
    Get.snackbar('Added', '${product['name']} added to cart', snackPosition: SnackPosition.BOTTOM, duration: const Duration(seconds: 1));
  }

  void updateCartItem(int index, String field, String value) {
    double? val = double.tryParse(value);
    if (val != null) {
      setState(() {
        cartItems[index][field] = val;
      });
    }
  }

  double get subtotal {
    return cartItems.fold(0, (sum, item) => sum + (item['qty'] * item['unit_cost']));
  }

  Future<void> savePurchase() async {
    if (selectedSupplierId == null || selectedWarehouseId == null || cartItems.isEmpty) {
      Get.snackbar('Error', 'Please select supplier, warehouse, and add items.');
      return;
    }

    final data = {
      'supplier_id': selectedSupplierId,
      'warehouse_id': selectedWarehouseId,
      'date': selectedDate.toString().split(' ')[0],
      'items': cartItems.map((i) => {
        'product_id': i['product_id'],
        'qty': i['qty'],
        'unit_cost': i['unit_cost'],
      }).toList(),
    };

    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);

    try {
      final res = await ApiService.post('/admin/purchases', data);
      Get.back(); // close loading

      if (res.statusCode == 201) {
        Get.back(result: true);
        Get.snackbar('Success', 'Purchase recorded successfully!');
      } else {
        Get.snackbar('Error', 'Failed to record purchase.');
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed');
    }
  }

  void showProductPicker() {
    productSearchCtrl.clear();
    filterProducts('');
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
                  Container(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Select Raw Products', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _textDark)),
                        const SizedBox(height: 16),
                        TextField(
                          controller: productSearchCtrl,
                          decoration: InputDecoration(
                            hintText: 'Search products...',
                            prefixIcon: const Icon(Icons.search, color: _textMuted),
                            filled: true,
                            fillColor: _surface,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _border)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _border)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _primary)),
                          ),
                          onChanged: (val) {
                            filterProducts(val);
                            setModalState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filteredProducts.length,
                      itemBuilder: (context, index) {
                        final product = filteredProducts[index];
                        return Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: _border)),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: _primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                              child: const Icon(Icons.inventory_2, color: _primary),
                            ),
                            title: Text('${product['name']} (${product['unit'] != null ? product['unit']['short_name'] : 'Unit'})', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('SKU: ${product['sku'] ?? 'N/A'}'),
                            trailing: IconButton(
                              icon: const Icon(Icons.add_circle, color: _success, size: 30),
                              onPressed: () => addToCart(product),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          }
        );
      },
    );
  }

  InputDecoration _inputDecor(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: _textMuted, fontSize: 13),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    filled: true,
    fillColor: _surface,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _border)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _border)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _primary)),
  );

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
      drawer: AppDrawer(),
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('New Purchase', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('New Purchase', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Purchase Details', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textDark)),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          // ignore: deprecated_member_use
                          value: selectedSupplierId,
                          decoration: _inputDecor('Supplier'),
                          items: suppliers.map((s) => DropdownMenuItem<int>(value: s['id'], child: Text(s['name'], overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (val) => setState(() => selectedSupplierId = val),
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down, color: _textMuted),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          // ignore: deprecated_member_use
                          value: selectedWarehouseId,
                          decoration: _inputDecor('Warehouse'),
                          items: warehouses.map((w) => DropdownMenuItem<int>(value: w['id'], child: Text(w['name'], overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (val) => setState(() => selectedWarehouseId = val),
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down, color: _textMuted),
                        ),
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: () async {
                            DateTime? picked = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime(2000), lastDate: DateTime(2100));
                            if (picked != null) setState(() => selectedDate = picked);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(color: _surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: _border)),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today_outlined, size: 18, color: _textMuted),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  const Text('Date', style: TextStyle(fontSize: 11, color: _textMuted)),
                                  Text(selectedDate.toString().split(' ')[0], style: const TextStyle(fontSize: 14, color: _textDark, fontWeight: FontWeight.w500)),
                                ])),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Order Items', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textDark)),
                      ElevatedButton.icon(
                        onPressed: showProductPicker,
                        icon: const Icon(Icons.add_circle_outline, size: 20),
                        label: const Text('Add Item', style: TextStyle(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (cartItems.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _border, style: BorderStyle.solid)),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.shopping_cart_outlined, size: 48, color: Colors.grey.shade300),
                            const SizedBox(height: 12),
                            Text('Cart is empty', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                          ],
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: cartItems.length,
                      itemBuilder: (context, index) {
                        final item = cartItems[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _border)),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(child: Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _textDark))),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: _danger),
                                      onPressed: () => setState(() => cartItems.removeAt(index)),
                                      constraints: const BoxConstraints(), padding: EdgeInsets.zero,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                        decoration: _inputDecor('Qty (${item['unit_name']})'),
                                        onChanged: (val) => updateCartItem(index, 'qty', val),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: TextField(
                                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                        decoration: _inputDecor('Unit Cost (BDT)'),
                                        onChanged: (val) => updateCartItem(index, 'unit_cost', val),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Text('Line Total: BDT ${(item['qty'] * item['unit_cost']).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: _primary)),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5))],
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Amount', style: TextStyle(fontSize: 14, color: _textMuted, fontWeight: FontWeight.bold)),
                      Text('BDT ${subtotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _textDark)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity, height: 54,
                    child: ElevatedButton(
                      onPressed: cartItems.isEmpty ? null : savePurchase,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primary, foregroundColor: Colors.white, elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        disabledBackgroundColor: Colors.grey.shade300,
                      ),
                      child: const Text('Save Purchase', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
