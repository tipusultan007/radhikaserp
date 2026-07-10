import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'product_details_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  bool isLoading = true;
  List<dynamic> products = [];
  List<dynamic> units = [];

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    setState(() => isLoading = true);
    try {
      final unitRes = await ApiService.get('/units');
      if (unitRes.statusCode == 200) {
        units = jsonDecode(unitRes.body)['units'] ?? [];
      }

      final response = await ApiService.get('/admin/products');
      if (response.statusCode == 200) {
        setState(() {
          products = jsonDecode(response.body)['products'];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch products');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> saveProduct(Map<String, dynamic> data, {int? id}) async {
    try {
      final response = id == null
          ? await ApiService.post('/admin/products', data)
          : await ApiService.put('/admin/products/$id', data);
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back();
        fetchProducts();
        Get.snackbar('Success', 'Product saved');
      } else {
        Get.snackbar('Error', 'Failed to save product');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    }
  }

  Future<void> deleteProduct(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Delete this product?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(onPressed: () => Get.back(result: true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm) {
      try {
        final response = await ApiService.delete('/admin/products/$id');
        if (response.statusCode == 200) {
          fetchProducts();
          Get.snackbar('Success', 'Product deleted');
        } else {
          try {
            final data = jsonDecode(response.body);
            Get.snackbar('Error', data['message'] ?? 'Failed to delete product', backgroundColor: Colors.red, colorText: Colors.white);
          } catch (_) {
            Get.snackbar('Error', 'Failed to delete product', backgroundColor: Colors.red, colorText: Colors.white);
          }
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  void showProductDialog({Map<String, dynamic>? product}) {
    final nameController = TextEditingController(text: product?['name']);
    
    final validTypes = ['raw', 'finished'];
    String initialType = validTypes.contains(product?['type']) ? product!['type'] : 'finished';
    final typeController = TextEditingController(text: initialType);
    
    int? initialUnit = product?['unit_id'];
    if (initialUnit == null && units.isNotEmpty) {
      initialUnit = units.first['id'];
    }
    
    // We can use a local state variable for the dropdown value
    int? selectedUnit = initialUnit;
    
    bool statusValue = product == null ? true : (product['status'] == 1 || product['status'] == true);

    // Initial variant fields (only for creation)
    final variantNameController = TextEditingController(text: 'Default');
    final variantQtyController = TextEditingController(text: '1.00');
    final variantPriceController = TextEditingController(text: '0.00');
    int? variantUnit = initialUnit;

    Get.dialog(
      StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(product == null ? 'Add Master Product' : 'Edit Master Product'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Product Name')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: typeController.text,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: validTypes.map((t) => DropdownMenuItem(value: t, child: Text(t.toUpperCase()))).toList(),
                    onChanged: (val) => setState(() => typeController.text = val ?? 'finished'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: selectedUnit,
                    decoration: const InputDecoration(labelText: 'Base Unit'),
                    items: units.map((u) => DropdownMenuItem<int>(
                      value: u['id'], 
                      child: Text('${u['name']} (${u['short_name']})')
                    )).toList(),
                    onChanged: (val) => setState(() => selectedUnit = val),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Active Status'),
                    value: statusValue,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) => setState(() => statusValue = val),
                  ),
                  if (product == null) ...[
                    const Divider(height: 32),
                    const Text('Initial Variant', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),
                    TextField(controller: variantNameController, decoration: const InputDecoration(labelText: 'Variant Name (e.g. 5kg Pack)')),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      value: variantUnit ?? selectedUnit,
                      decoration: const InputDecoration(labelText: 'Variant Unit'),
                      items: units.map((u) => DropdownMenuItem<int>(
                        value: u['id'], 
                        child: Text('${u['name']} (${u['short_name']})')
                      )).toList(),
                      onChanged: (val) => setState(() => variantUnit = val),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: variantQtyController, decoration: const InputDecoration(labelText: 'Unit Qty'), keyboardType: const TextInputType.numberWithOptions(decimal: true))),
                        const SizedBox(width: 12),
                        Expanded(child: TextField(controller: variantPriceController, decoration: const InputDecoration(labelText: 'Selling Price'), keyboardType: const TextInputType.numberWithOptions(decimal: true))),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  final payload = {
                    'name': nameController.text,
                    'type': typeController.text,
                    'unit_id': selectedUnit,
                    'status': statusValue ? 1 : 0,
                  };
                  if (product == null) {
                    payload['variants'] = [
                      {
                        'name': variantNameController.text,
                        'unit_qty': variantQtyController.text,
                        'unit_id': variantUnit ?? selectedUnit,
                        'price': variantPriceController.text,
                      }
                    ];
                  }
                  saveProduct(payload, id: product?['id']);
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
    return Scaffold(
      appBar: AppBar(title: const Text('Products Master List')),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : products.isEmpty
          ? const Center(child: Text('No products found.'))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                final variantsCount = (product['variants'] as List?)?.length ?? 0;
                final isActive = product['status'] == 1 || product['status'] == true;

                return Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      Get.to(() => ProductDetailsScreen(product: product))?.then((_) => fetchProducts());
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: isActive ? Colors.blueAccent : Colors.grey,
                            child: const Icon(Icons.inventory_2, color: Colors.white),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(product['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(4)),
                                      child: Text(product['type']?.toUpperCase() ?? 'N/A', style: TextStyle(fontSize: 12, color: Colors.blue.shade700)),
                                    ),
                                    const SizedBox(width: 8),
                                    Text('SKU: ${product['sku']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text('$variantsCount variants configured', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          ),
                          IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => showProductDialog(product: product)),
                          IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteProduct(product['id'])),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showProductDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
