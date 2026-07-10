import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';

class ImportEditScreen extends StatefulWidget {
  final Map<String, dynamic> importData;

  const ImportEditScreen({super.key, required this.importData});

  @override
  State<ImportEditScreen> createState() => _ImportEditScreenState();
}

class _ImportEditScreenState extends State<ImportEditScreen> {
  bool isLoading = true;
  List<dynamic> suppliers = [];
  List<dynamic> warehouses = [];
  List<dynamic> variants = [];
  List<dynamic> filteredVariants = [];

  int? selectedSupplierId;
  int? selectedWarehouseId;
  DateTime selectedDate = DateTime.now();

  List<Map<String, dynamic>> cartItems = [];
  TextEditingController productSearchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchFormData();
  }

  Future<void> fetchFormData() async {
    try {
      final res = await ApiService.get('/admin/import-form-data');
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        setState(() {
          suppliers = d['suppliers'] ?? [];
          warehouses = d['warehouses'] ?? [];
          variants = d['variants'] ?? [];
          filteredVariants = List.from(variants);

          if (suppliers.isNotEmpty) selectedSupplierId = widget.importData['supplier_id'] ?? suppliers[0]['id'];
          if (warehouses.isNotEmpty) selectedWarehouseId = widget.importData['warehouse_id'] ?? warehouses[0]['id'];
          
          if (widget.importData['date'] != null) {
            selectedDate = DateTime.parse(widget.importData['date']);
          }

          if (widget.importData['items'] != null) {
            cartItems = (widget.importData['items'] as List).map((i) => {
              'product_variant_id': i['product_variant_id'],
              'name': i['variant'] != null ? '${i['variant']['product']?['name'] ?? ''} - ${i['variant']['name'] ?? ''}' : 'Unknown',
              'qty': double.tryParse(i['qty'].toString()) ?? 1.0,
              'unit_cost': double.tryParse(i['unit_cost'].toString()) ?? 0.0,
              'unit_name': i['variant'] != null && i['variant']['unit'] != null ? i['variant']['unit']['short_name'] : 'Unit',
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

  void filterVariants(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredVariants = variants;
      } else {
        filteredVariants = variants.where((v) {
          final productName = v['product']?['name']?.toString().toLowerCase() ?? '';
          final variantName = v['name']?.toString().toLowerCase() ?? '';
          return productName.contains(query.toLowerCase()) || variantName.contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  void addToCart(dynamic variant) {
    setState(() {
      cartItems.add({
        'product_variant_id': variant['id'],
        'name': '${variant['product']['name']} - ${variant['name']}',
        'qty': 1.0,
        'unit_cost': 0.0,
        'unit_name': variant['unit'] != null ? variant['unit']['short_name'] : 'Unit',
      });
    });
    Get.snackbar('Added', '${variant['product']['name']} - ${variant['name']} added to cart', snackPosition: SnackPosition.BOTTOM, duration: const Duration(seconds: 1));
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

  Future<void> saveImport() async {
    if (selectedSupplierId == null || selectedWarehouseId == null || cartItems.isEmpty) {
      Get.snackbar('Error', 'Please select supplier, warehouse, and add items.');
      return;
    }

    final data = {
      'supplier_id': selectedSupplierId,
      'warehouse_id': selectedWarehouseId,
      'date': selectedDate.toString().split(' ')[0],
      'items': cartItems.map((i) => {
        'product_variant_id': i['product_variant_id'],
        'qty': i['qty'],
        'unit_cost': i['unit_cost'],
      }).toList(),
    };

    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);

    try {
      final res = await ApiService.put('/admin/imports/${widget.importData['id']}', data);
      Get.back(); // close loading

      if (res.statusCode == 200) {
        Get.back(result: true); // return to imports list
        Get.snackbar('Success', 'Purchase updated successfully!');
      } else {
        Get.snackbar('Error', 'Failed to record purchase.');
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed');
    }
  }

  void showVariantPicker() {
    productSearchCtrl.clear();
    filterVariants('');
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return FractionallySizedBox(
              heightFactor: 0.8,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Select Raw Material Variants', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: productSearchCtrl,
                          decoration: InputDecoration(
                            hintText: 'Search variants...',
                            prefixIcon: const Icon(Icons.search),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          ),
                          onChanged: (val) {
                            setState(() {
                              if (val.isEmpty) {
                                filteredVariants = variants;
                              } else {
                                filteredVariants = variants.where((v) {
                                  final productName = v['product']?['name']?.toString().toLowerCase() ?? '';
                                  final variantName = v['name']?.toString().toLowerCase() ?? '';
                                  return productName.contains(val.toLowerCase()) || variantName.contains(val.toLowerCase());
                                }).toList();
                              }
                            });
                            setModalState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filteredVariants.length,
                      itemBuilder: (context, index) {
                        final variant = filteredVariants[index];
                        final productName = variant['product'] != null ? variant['product']['name'] : 'Unknown';
                        return ListTile(
                          leading: const CircleAvatar(backgroundColor: Colors.blueAccent, child: Icon(Icons.inventory_2, color: Colors.white)),
                          title: Text('$productName - ${variant['name']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('SKU: ${variant['sku'] ?? 'N/A'}'),
                          trailing: const Icon(Icons.add_circle, color: Colors.green, size: 30),
                          onTap: () {
                            addToCart(variant);
                            // Do NOT pop, allow multiple additions
                          },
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

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('New Purchase')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Purchase (Import)'), backgroundColor: Colors.white, foregroundColor: Colors.black),
      body: Column(
        children: [
          // Upper Form Section
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                DropdownButtonFormField<int>(
                  value: selectedSupplierId,
                  decoration: const InputDecoration(labelText: 'Supplier', border: OutlineInputBorder()),
                  items: suppliers.map((s) => DropdownMenuItem<int>(value: s['id'], child: Text(s['name'], overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (val) => setState(() => selectedSupplierId = val),
                  isExpanded: true,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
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
          
          // Action Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.blue.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Items', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ElevatedButton.icon(
                  onPressed: showVariantPicker,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Item'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade800, foregroundColor: Colors.white),
                ),
              ],
            ),
          ),
          
          // Cart Items List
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
                                Expanded(child: Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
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
                                    decoration: const InputDecoration(labelText: 'Unit Cost', border: OutlineInputBorder(), isDense: true),
                                    keyboardType: TextInputType.number,
                                    onChanged: (val) => updateCartItem(index, 'unit_cost', val),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text('Line Total: ৳${(item['qty'] * item['unit_cost']).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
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
                  Text('৳${subtotal.toStringAsFixed(2)}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue.shade800)),
                ],
              ),
              ElevatedButton.icon(
                onPressed: cartItems.isEmpty ? null : saveImport,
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
