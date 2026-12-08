import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class PurchaseEditScreen extends StatefulWidget {
  final Map<String, dynamic> purchaseData;

  const PurchaseEditScreen({super.key, required this.purchaseData});

  @override
  State<PurchaseEditScreen> createState() => _PurchaseEditScreenState();
}

class _PurchaseEditScreenState extends State<PurchaseEditScreen> {
  bool isLoading = true;
  List<dynamic> suppliers = [];
  List<dynamic> warehouses = [];
  List<dynamic> products = [];
  List<dynamic> variants = [];
  List<Map<String, dynamic>> allPurchasableItems = [];
  List<Map<String, dynamic>> filteredPurchasableItems = [];
  String filterType = 'all'; // 'all', 'variants', 'raw'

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
          variants = d['variants'] ?? [];
          _buildPurchasableItems();

          if (suppliers.isNotEmpty) selectedSupplierId = widget.purchaseData['supplier_id'] ?? suppliers[0]['id'];
          if (warehouses.isNotEmpty) selectedWarehouseId = widget.purchaseData['warehouse_id'] ?? warehouses[0]['id'];
          
          if (widget.purchaseData['date'] != null) {
            selectedDate = DateTime.parse(widget.purchaseData['date']);
          }

          if (widget.purchaseData['items'] != null) {
            cartItems = (widget.purchaseData['items'] as List).map((i) {
              final isVariant = i['product_variant_id'] != null;
              final pName = i['product'] != null ? i['product']['name'] : 'Unknown';
              final vName = i['product_variant'] != null ? i['product_variant']['name'] : '';
              final displayName = isVariant
                  ? ((vName == pName || vName == 'Default') ? pName : '$pName - $vName')
                  : '$pName (Bulk Raw)';
              final unitName = isVariant
                  ? (i['product_variant']?['unit']?['short_name'] ?? i['product']?['unit']?['short_name'] ?? 'Pcs')
                  : (i['product']?['unit']?['short_name'] ?? 'Unit');

              return {
                'product_id': i['product_id'],
                'product_variant_id': i['product_variant_id'],
                'is_variant': isVariant,
                'name': displayName,
                'qty': double.tryParse(i['qty'].toString()) ?? 1.0,
                'unit_cost': double.tryParse(i['unit_cost'].toString()) ?? 0.0,
                'unit_name': unitName,
              };
            }).toList();
          }
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load form data');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _buildPurchasableItems() {
    allPurchasableItems = [];

    // 1. Packaged Variants
    for (var v in variants) {
      final pName = v['product']?['name'] ?? '';
      final vName = v['name'] ?? '';
      final title = (vName == pName || vName == 'Default') ? pName : '$pName - $vName';
      final unit = v['unit']?['short_name'] ?? (v['product']?['unit']?['short_name'] ?? 'Pcs');

      allPurchasableItems.add({
        'key': 'variant_${v['id']}',
        'is_variant': true,
        'variant_id': v['id'],
        'product_id': v['product_id'],
        'title': title,
        'subtitle': 'Packaged Variant • SKU: ${v['sku'] ?? v['product']?['sku'] ?? 'N/A'}',
        'unit_name': unit,
        'search_text': '$title ${v['sku'] ?? ''} package variant'.toLowerCase(),
      });
    }

    // 2. Bulk / Raw Products
    for (var p in products) {
      final title = '${p['name']} (Bulk Raw)';
      final unit = p['unit']?['short_name'] ?? 'Unit';

      allPurchasableItems.add({
        'key': 'product_${p['id']}',
        'is_variant': false,
        'variant_id': null,
        'product_id': p['id'],
        'title': title,
        'subtitle': 'Bulk Material • SKU: ${p['sku'] ?? 'N/A'}',
        'unit_name': unit,
        'search_text': '$title ${p['name']} ${p['sku'] ?? ''} bulk raw'.toLowerCase(),
      });
    }

    _applyFilter();
  }

  void _applyFilter([StateSetter? setModalState]) {
    final query = productSearchCtrl.text.trim().toLowerCase();
    final updated = allPurchasableItems.where((item) {
      if (filterType == 'variants' && !item['is_variant']) return false;
      if (filterType == 'raw' && item['is_variant']) return false;
      if (query.isNotEmpty && !item['search_text'].contains(query)) return false;
      return true;
    }).toList();

    if (setModalState != null) {
      setModalState(() {
        filteredPurchasableItems = updated;
      });
    } else {
      setState(() {
        filteredPurchasableItems = updated;
      });
    }
  }

  void addToCart(Map<String, dynamic> item) {
    setState(() {
      cartItems.add({
        'product_id': item['product_id'],
        'product_variant_id': item['variant_id'],
        'is_variant': item['is_variant'],
        'name': item['title'],
        'qty': 1.0,
        'unit_cost': 0.0,
        'unit_name': item['unit_name'],
      });
    });
    Get.snackbar('Added', '${item['title']} added to cart', snackPosition: SnackPosition.BOTTOM, duration: const Duration(seconds: 1));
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
        if (i['product_variant_id'] != null) 'product_variant_id': i['product_variant_id'],
        'qty': i['qty'],
        'unit_cost': i['unit_cost'],
      }).toList(),
    };

    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);

    try {
      final res = await ApiService.put('/admin/purchases/${widget.purchaseData['id']}', data);
      Get.back(); // close loading

      if (res.statusCode == 200) {
        Get.back(result: true);
        Get.snackbar('Success', 'Purchase updated successfully!');
      } else {
        Get.snackbar('Error', 'Failed to update purchase.');
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed');
    }
  }

  void showProductPicker() {
    productSearchCtrl.clear();
    filterType = 'all';
    _applyFilter();
    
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
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Select Products / Packages', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _textDark)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: productSearchCtrl,
                          decoration: InputDecoration(
                            hintText: 'Search packages or raw materials...',
                            prefixIcon: const Icon(Icons.search, color: _textMuted),
                            filled: true,
                            fillColor: _surface,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _border)),
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _border)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _primary)),
                          ),
                          onChanged: (val) {
                            _applyFilter(setModalState);
                          },
                        ),
                        const SizedBox(height: 10),
                        // Filter chips
                        Row(
                          children: [
                            _filterChip('All Items', 'all', setModalState),
                            const SizedBox(width: 8),
                            _filterChip('Packages', 'variants', setModalState),
                            const SizedBox(width: 8),
                            _filterChip('Bulk Raw', 'raw', setModalState),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: filteredPurchasableItems.isEmpty
                        ? Center(
                            child: Text(
                              'No matching items found',
                              style: TextStyle(color: Colors.grey.shade500),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: filteredPurchasableItems.length,
                            itemBuilder: (context, index) {
                              final item = filteredPurchasableItems[index];
                              final isVariant = item['is_variant'] == true;
                              return Card(
                                elevation: 0,
                                margin: const EdgeInsets.symmetric(bottom: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: _border)),
                                child: ListTile(
                                  leading: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isVariant ? Colors.blue.withValues(alpha: 0.1) : Colors.amber.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      isVariant ? Icons.all_inbox_rounded : Icons.inventory_2_outlined,
                                      color: isVariant ? Colors.blue.shade700 : Colors.amber.shade800,
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${item['title']} (${item['unit_name']})',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isVariant ? Colors.blue.shade50 : Colors.amber.shade50,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          isVariant ? 'Package' : 'Raw',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: isVariant ? Colors.blue.shade800 : Colors.amber.shade900,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  subtitle: Text(item['subtitle'], style: const TextStyle(fontSize: 12)),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.add_circle, color: _success, size: 30),
                                    onPressed: () => addToCart(item),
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

  Widget _filterChip(String label, String value, StateSetter setModalState) {
    final isSelected = filterType == value;
    return InkWell(
      onTap: () {
        filterType = value;
        _applyFilter(setModalState);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? _primary : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
      drawer: AppDrawer(),
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Edit Purchase', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
        title: const Text('Edit Purchase', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                DropdownButtonFormField<int>(
                  // ignore: deprecated_member_use
                  value: selectedSupplierId,
                  decoration: const InputDecoration(labelText: 'Supplier', border: OutlineInputBorder()),
                  items: suppliers.map((s) => DropdownMenuItem<int>(value: s['id'], child: Text(s['name'], overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (val) => setState(() => selectedSupplierId = val),
                  isExpanded: true,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  // ignore: deprecated_member_use
                  value: selectedWarehouseId,
                  decoration: const InputDecoration(labelText: 'Warehouse', border: OutlineInputBorder()),
                  items: warehouses.map((w) => DropdownMenuItem<int>(value: w['id'], child: Text(w['name'], overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (val) => setState(() => selectedWarehouseId = val),
                  isExpanded: true,
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: () async {
                    DateTime? picked = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime(2000), lastDate: DateTime(2100));
                    if (picked != null) setState(() => selectedDate = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(labelText: 'Date', border: OutlineInputBorder()),
                    child: Text(selectedDate.toString().split(' ')[0]),
                  ),
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.blue.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Items', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ElevatedButton.icon(
                  onPressed: showProductPicker,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Item'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade800, foregroundColor: Colors.white),
                ),
              ],
            ),
          ),
          
          Expanded(
            child: cartItems.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 16),
                      Text('No items in cart.', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: cartItems.length,
                  itemBuilder: (context, index) {
                    final item = cartItems[index];
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                      if (item['is_variant'] == true) ...[
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(4)),
                                          child: Text('Packaged Variant', style: TextStyle(color: Colors.blue.shade800, fontSize: 10, fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => setState(() => cartItems.removeAt(index)),
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    initialValue: item['qty'].toString(),
                                    decoration: InputDecoration(
                                      labelText: 'Qty (${item['unit_name'] ?? 'Unit'})', 
                                      border: const OutlineInputBorder(), 
                                      isDense: true
                                    ),
                                    keyboardType: TextInputType.number,
                                    onChanged: (val) => updateCartItem(index, 'qty', val),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    initialValue: item['unit_cost'].toString(),
                                    decoration: const InputDecoration(labelText: 'Unit Cost (BDT)', border: OutlineInputBorder(), isDense: true),
                                    keyboardType: TextInputType.number,
                                    onChanged: (val) => updateCartItem(index, 'unit_cost', val),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text('Line Total: BDT ${(item['qty'] * item['unit_cost']).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.grey.shade300, offset: const Offset(0, -1), blurRadius: 4)],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Amount', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  Text('BDT ${subtotal.toStringAsFixed(2)}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue.shade800)),
                ],
              ),
              ElevatedButton.icon(
                onPressed: cartItems.isEmpty ? null : savePurchase,
                icon: const Icon(Icons.check),
                label: const Text('Confirm', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
