import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import '../services/api_service.dart';

class ProductDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> product;

  const ProductDetailsScreen({super.key, required this.product});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  late Map<String, dynamic> product;
  bool isLoading = false;
  List<dynamic> units = [];

  @override
  void initState() {
    super.initState();
    product = widget.product;
  }

  Future<void> fetchProduct() async {
    setState(() => isLoading = true);
    try {
      final unitRes = await ApiService.get('/units');
      if (unitRes.statusCode == 200) {
        units = jsonDecode(unitRes.body)['units'] ?? [];
      }

      final response = await ApiService.get('/admin/products');
      if (response.statusCode == 200) {
        final productsList = jsonDecode(response.body)['products'] as List<dynamic>;
        final updatedProduct = productsList.firstWhere((p) => p['id'] == product['id'], orElse: () => product);
        setState(() {
          product = updatedProduct;
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to refresh product data');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> saveVariant(Map<String, dynamic> data, {int? id}) async {
    try {
      final response = id == null
          ? await ApiService.post('/admin/product-variants', data)
          : await ApiService.put('/admin/product-variants/$id', data);
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back();
        fetchProduct();
        Get.snackbar('Success', 'Variant saved');
      } else {
        Get.snackbar('Error', 'Failed to save variant: ${response.body}');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed: $e');
    }
  }

  Future<void> deleteVariant(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Delete this variant?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(onPressed: () => Get.back(result: true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm) {
      try {
        final response = await ApiService.delete('/admin/product-variants/$id');
        if (response.statusCode == 200) {
          fetchProduct();
          Get.snackbar('Success', 'Variant deleted');
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  void showVariantDialog({Map<String, dynamic>? variant}) {
    final nameController = TextEditingController(text: variant?['name']);
    final skuController = TextEditingController(text: variant?['sku']);
    final barcodeController = TextEditingController(text: variant?['barcode']);
    final unitQtyController = TextEditingController(text: variant?['unit_qty']?.toString());
    final priceController = TextEditingController(text: variant?['price']?.toString());
    int? initialUnit = variant?['unit_id'];
    if (initialUnit == null && units.isNotEmpty) {
      initialUnit = units.first['id'];
    }
    int? selectedUnit = initialUnit;
    
    bool statusValue = variant == null ? true : (variant['status'] == 1 || variant['status'] == true);
    bool isGeneratingSku = false;

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(variant == null ? 'Add Variant' : 'Edit Variant'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name (e.g. 500g, Red)')),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(controller: skuController, decoration: const InputDecoration(labelText: 'SKU')),
                      ),
                      const SizedBox(width: 8),
                      isGeneratingSku
                          ? const Padding(
                              padding: EdgeInsets.all(12.0),
                              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                            )
                          : IconButton(
                              icon: const Icon(Icons.auto_awesome, color: Colors.blue),
                              tooltip: 'Auto Generate SKU',
                              onPressed: () async {
                                setDialogState(() => isGeneratingSku = true);
                                try {
                                  final response = await ApiService.get('/admin/product-variants/generate-sku?product_id=${product['id']}');
                                  if (response.statusCode == 200) {
                                    final data = jsonDecode(response.body);
                                    setDialogState(() => skuController.text = data['sku']);
                                    Get.snackbar('Success', 'Unique SKU generated!', backgroundColor: Colors.green, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
                                  } else {
                                    Get.snackbar('Error', 'Failed to generate SKU', snackPosition: SnackPosition.BOTTOM);
                                  }
                                } catch (e) {
                                  Get.snackbar('Error', 'Connection failed: $e', snackPosition: SnackPosition.BOTTOM);
                                } finally {
                                  setDialogState(() => isGeneratingSku = false);
                                }
                              },
                            ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: barcodeController, decoration: const InputDecoration(labelText: 'Barcode')),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(controller: unitQtyController, decoration: const InputDecoration(labelText: 'Unit Qty'), keyboardType: TextInputType.number),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          value: selectedUnit,
                          decoration: const InputDecoration(labelText: 'Unit Type'),
                          items: units.map((u) => DropdownMenuItem<int>(
                            value: u['id'], 
                            child: Text('${u['name']} (${u['short_name']})', overflow: TextOverflow.ellipsis)
                          )).toList(),
                          onChanged: (val) => setDialogState(() => selectedUnit = val),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: priceController, decoration: const InputDecoration(labelText: 'Price', prefixText: '৳'), keyboardType: TextInputType.number),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Active Status'),
                    value: statusValue,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) => setDialogState(() => statusValue = val),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  saveVariant({
                    'product_id': product['id'],
                    'name': nameController.text,
                    'sku': skuController.text,
                    'barcode': barcodeController.text,
                    'unit_qty': double.tryParse(unitQtyController.text) ?? 1,
                    'unit_id': selectedUnit,
                    'price': double.tryParse(priceController.text) ?? 0,
                    'status': statusValue ? 1 : 0,
                  }, id: variant?['id']);
                },
                child: const Text('Save'),
              ),
            ],
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final variants = product['variants'] as List<dynamic>? ?? [];
    final isActive = product['status'] == 1 || product['status'] == true;

    return Scaffold(
      appBar: AppBar(title: const Text('Product Details')),
      body: isLoading 
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: fetchProduct,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Master Product Card
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: isActive ? Colors.blueAccent : Colors.grey,
                              child: const Icon(Icons.inventory_2, color: Colors.white, size: 30),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(product['name'] ?? 'Unknown', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: isActive ? Colors.green.shade50 : Colors.red.shade50, borderRadius: BorderRadius.circular(4)),
                                    child: Text(isActive ? 'ACTIVE' : 'INACTIVE', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isActive ? Colors.green.shade700 : Colors.red.shade700)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 32),
                        _infoRow('SKU', product['sku'] ?? 'N/A'),
                        _infoRow('Type', product['type']?.toUpperCase() ?? 'N/A'),
                        _infoRow('Base Unit', product['unit']?['short_name'] ?? product['base_unit'] ?? 'N/A'),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Variants Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Variants Configured', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Variant'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade50, foregroundColor: Colors.blue.shade700, elevation: 0),
                      onPressed: () => showVariantDialog(),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Variants List
                if (variants.isEmpty)
                  const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('No variants configured. Please add one.', style: TextStyle(color: Colors.grey))))
                else
                  ...variants.map((variant) {
                    final isVariantActive = variant['status'] == 1 || variant['status'] == true;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.layers, color: isVariantActive ? Colors.blue : Colors.grey, size: 20),
                                    const SizedBox(width: 8),
                                    Text(variant['name'] ?? 'Unnamed', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  ],
                                ),
                                Row(
                                  children: [
                                    IconButton(icon: const Icon(Icons.edit, size: 20, color: Colors.blue), onPressed: () => showVariantDialog(variant: variant), constraints: const BoxConstraints(), padding: const EdgeInsets.all(4)),
                                    IconButton(icon: const Icon(Icons.delete, size: 20, color: Colors.red), onPressed: () => deleteVariant(variant['id']), constraints: const BoxConstraints(), padding: const EdgeInsets.all(4)),
                                  ],
                                ),
                              ],
                            ),
                            const Divider(),
                            _infoRow('Price', '৳${variant['price']}'),
                            _infoRow('SKU', variant['sku'] ?? 'N/A'),
                            _infoRow('Barcode', variant['barcode'] ?? 'N/A'),
                            _infoRow('Unit details', '${variant['unit_qty']} ${variant['unit']?['short_name'] ?? variant['unit_type'] ?? ''}'),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }
}
