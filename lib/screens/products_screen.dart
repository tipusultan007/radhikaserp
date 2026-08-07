import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'product_details_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:io';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});
  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  bool isLoading = true;
  List<dynamic> products = [];
  List<dynamic> units = [];
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  List<dynamic> get filteredProducts {
    if (searchQuery.isEmpty) return products;
    return products.where((p) {
      final name = p['name']?.toString().toLowerCase() ?? '';
      final sku = p['sku']?.toString().toLowerCase() ?? '';
      final q = searchQuery.toLowerCase();
      return name.contains(q) || sku.contains(q);
    }).toList();
  }

  Future<void> fetchProducts() async {
    setState(() => isLoading = true);
    try {
      final unitRes = await ApiService.get('/admin/units');
      if (unitRes.statusCode == 200) units = jsonDecode(unitRes.body)['units'] ?? [];
      final response = await ApiService.get('/admin/products');
      if (response.statusCode == 200) {
        setState(() => products = jsonDecode(response.body)['products']);
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch products');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> saveProduct(Map<String, String> data, {int? id, String? imagePath}) async {
    try {
      final response = id == null
          ? await ApiService.postMultipart('/admin/products', data, fileField: 'image', filePath: imagePath)
          : await ApiService.postMultipart('/admin/products/$id', {...data, '_method': 'PUT'}, fileField: 'image', filePath: imagePath);
      if (response.statusCode == 201 || response.statusCode == 200) {
        Navigator.of(context).pop();
        fetchProducts();
        Get.snackbar('Success', id == null ? 'Product created' : 'Product updated',
            backgroundColor: const Color(0xFF10B981), colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16), borderRadius: 12);
      } else {
        try {
          final e = jsonDecode(response.body);
          Get.snackbar('Error', e['message'] ?? 'Failed to save',
              backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
        } catch (_) {
          Get.snackbar('Error', 'Failed to save product',
              backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
        }
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed',
          backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> deleteProduct(int id) async {
    final confirm = await Get.dialog<bool>(Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.red.shade50, shape: BoxShape.circle),
            child: Icon(Icons.delete_forever, color: Colors.red.shade600, size: 36),
          ),
          const SizedBox(height: 16),
          const Text('Delete Product?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('This action cannot be undone.', style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: OutlinedButton(
              onPressed: () => Get.back(result: false),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('Cancel'),
            )),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(
              onPressed: () => Get.back(result: true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade500, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
              child: const Text('Delete'),
            )),
          ]),
        ]),
      ),
    )) ?? false;

    if (confirm) {
      try {
        final response = await ApiService.delete('/admin/products/$id');
        if (response.statusCode == 200) {
          fetchProducts();
          Get.snackbar('Deleted', 'Product removed',
              backgroundColor: Colors.orange.shade600, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
        } else {
          try {
            final d = jsonDecode(response.body);
            Get.snackbar('Error', d['message'] ?? 'Failed to delete',
                backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
          } catch (_) {
            Get.snackbar('Error', 'Failed to delete', backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
          }
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed', backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      }
    }
  }

  InputDecoration _fieldDecor(String label, {String? hint}) => InputDecoration(
    labelText: label, hintText: hint,
    filled: true, fillColor: const Color(0xFFF8FAFC),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2)),
    labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
  );

  Widget _sectionLabel(String title, IconData icon) => Row(children: [
    Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: const Color(0xFF6366F1).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, size: 16, color: const Color(0xFF6366F1)),
    ),
    const SizedBox(width: 8),
    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
  ]);

  Widget _actionBtn({required IconData icon, required Color color, required VoidCallback onTap}) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, color: color, size: 18),
    ),
  );

  void showProductSheet({Map<String, dynamic>? product}) {
    final nameCtrl = TextEditingController(text: product?['name']);
    final validTypes = ['raw', 'finished'];
    String selType = validTypes.contains(product?['type']) ? product!['type'] : 'raw';
    int? selUnit = product?['unit_id'];
    if (selUnit == null && units.isNotEmpty) selUnit = units.first['id'];
    bool statusVal = product == null ? true : (product['status'] == 1 || product['status'] == true);
    final vNameCtrl = TextEditingController();
    final vQtyCtrl = TextEditingController(text: '1');
    final vPriceCtrl = TextEditingController(text: '0.00');
    int? vUnit = selUnit;
    bool isSaving = false;
    File? selectedImage;
    final picker = ImagePicker();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, ss) {
        return Container(
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Handle bar
            Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),

            // Header card
            Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: const Color(0xFF6366F1).withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                  child: Icon(product == null ? Icons.add_box_rounded : Icons.edit_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(product == null ? 'New Master Product' : 'Edit Product',
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text(product == null ? 'Define product with its first variant' : 'Update product information',
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
                ])),
                GestureDetector(
                  onTap: () => Navigator.of(ctx).pop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.close, color: Colors.white, size: 18),
                  ),
                ),
              ]),
            ),

            // Form
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _sectionLabel('Product Information', Icons.inventory_2_outlined),
                  const SizedBox(height: 12),
                  Center(
                    child: GestureDetector(
                      onTap: () async {
                        final picked = await picker.pickImage(source: ImageSource.gallery);
                        if (picked != null) {
                          ss(() => selectedImage = File(picked.path));
                        }
                      },
                      child: Container(
                        width: 100, height: 100,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: selectedImage != null
                            ? ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.file(selectedImage!, fit: BoxFit.cover))
                            : (product?['image_url'] != null
                                ? ClipRRect(borderRadius: BorderRadius.circular(16), child: CachedNetworkImage(imageUrl: product!['image_url'], fit: BoxFit.cover))
                                : Icon(Icons.add_a_photo, color: Colors.grey.shade400, size: 32)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(controller: nameCtrl, decoration: _fieldDecor('Product Name', hint: 'e.g. Vegi Soya'), style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 14),

                  // Type chips
                  Text('Product Type', style: TextStyle(fontSize: 13, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  Row(children: validTypes.asMap().entries.map((e) {
                    final t = e.value;
                    final isSelected = selType == t;
                    final isRaw = t == 'raw';
                    final col = isRaw ? const Color(0xFF10B981) : const Color(0xFF6366F1);
                    return Expanded(child: GestureDetector(
                      onTap: () => ss(() => selType = t),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: EdgeInsets.only(right: isRaw ? 8 : 0),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: isSelected ? col : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isSelected ? col : const Color(0xFFE2E8F0)),
                          boxShadow: isSelected ? [BoxShadow(color: col.withOpacity(0.25), blurRadius: 10, offset: const Offset(0, 4))] : [],
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(isRaw ? Icons.grain : Icons.category, color: isSelected ? Colors.white : Colors.grey.shade500, size: 18),
                          const SizedBox(width: 6),
                          Text(t.toUpperCase(), style: TextStyle(color: isSelected ? Colors.white : Colors.grey.shade600, fontWeight: FontWeight.bold, fontSize: 13)),
                        ]),
                      ),
                    ));
                  }).toList()),
                  const SizedBox(height: 14),

                  // Base unit
                  DropdownButtonFormField<int>(
                    value: selUnit,
                    decoration: _fieldDecor('Base Unit'),
                    items: units.map((u) => DropdownMenuItem<int>(value: u['id'], child: Text('${u['name']} (${u['short_name']})'))).toList(),
                    onChanged: (val) => ss(() { selUnit = val; vUnit ??= val; }),
                  ),
                  const SizedBox(height: 14),

                  // Status toggle
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
                    child: Row(children: [
                      Icon(statusVal ? Icons.check_circle : Icons.cancel, color: statusVal ? const Color(0xFF10B981) : Colors.grey.shade400, size: 22),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Active Status', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        Text(statusVal ? 'Product is active & visible' : 'Product is inactive', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                      ])),
                      Switch(value: statusVal, activeColor: const Color(0xFF10B981), onChanged: (v) => ss(() => statusVal = v)),
                    ]),
                  ),

                  // Variant section
                  if (product == null) ...[
                    const SizedBox(height: 24),
                    _sectionLabel('Initial Variant', Icons.view_agenda_outlined),
                    const SizedBox(height: 4),
                    Text('Add the first variant (more can be added later)', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                    const SizedBox(height: 14),
                    TextField(controller: vNameCtrl, decoration: _fieldDecor('Variant Name', hint: 'e.g. 1kg Packet')),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      value: vUnit ?? selUnit,
                      decoration: _fieldDecor('Variant Unit'),
                      items: units.map((u) => DropdownMenuItem<int>(value: u['id'], child: Text('${u['name']} (${u['short_name']})'))).toList(),
                      onChanged: (val) => ss(() => vUnit = val),
                    ),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: TextField(controller: vQtyCtrl, decoration: _fieldDecor('Unit Qty', hint: '1.00'), keyboardType: const TextInputType.numberWithOptions(decimal: true))),
                      const SizedBox(width: 12),
                      Expanded(child: TextField(controller: vPriceCtrl, decoration: _fieldDecor('Selling Price', hint: '0.00'), keyboardType: const TextInputType.numberWithOptions(decimal: true))),
                    ]),
                  ],
                  const SizedBox(height: 24),
                ]),
              ),
            ),

            // Save button
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4))]),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isSaving ? null : () {
                    if (nameCtrl.text.trim().isEmpty) {
                      Get.snackbar('Validation', 'Product name is required',
                          backgroundColor: Colors.orange, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
                      return;
                    }
                    ss(() => isSaving = true);
                    final payload = {
                      'name': nameCtrl.text.trim(),
                      'type': selType,
                      'unit_id': selUnit.toString(),
                      'status': statusVal ? '1' : '0',
                    };
                    if (product == null) {
                      payload['variants[0][name]'] = vNameCtrl.text.trim().isNotEmpty ? vNameCtrl.text.trim() : 'Default';
                      payload['variants[0][unit_qty]'] = vQtyCtrl.text;
                      payload['variants[0][unit_id]'] = (vUnit ?? selUnit).toString();
                      payload['variants[0][price]'] = vPriceCtrl.text;
                    }
                    saveProduct(payload, id: product?['id'], imagePath: selectedImage?.path).then((_) {
                      if (mounted) ss(() => isSaving = false);
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1), foregroundColor: Colors.white,
                    elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: isSaving
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(product == null ? Icons.add_circle_outline : Icons.save_outlined, size: 20),
                          const SizedBox(width: 8),
                          Text(product == null ? 'Create Product' : 'Save Changes', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ]),
                ),
              ),
            ),
          ]),
        );
      }),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Products', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
            onPressed: () {
              if (Scaffold.maybeOf(context)?.hasDrawer ?? false) {
                Scaffold.of(context).openDrawer();
              } else {
                Get.back();
              }
            },
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: (val) => setState(() => searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: Colors.grey.shade50,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
              ),
            ),
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : filteredProducts.isEmpty
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text(searchQuery.isEmpty ? 'No products yet' : 'No results for "$searchQuery"',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                ]))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredProducts.length,
                  itemBuilder: (context, index) {
                    final product = filteredProducts[index];
                    final variantsCount = (product['variants'] as List?)?.length ?? 0;
                    final isActive = product['status'] == 1 || product['status'] == true;
                    final isRaw = product['type'] == 'raw';

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: InkWell(
                        onTap: () => Get.to(() => ProductDetailsScreen(product: product)),
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(children: [
                            Container(
                              padding: product['image_url'] != null ? EdgeInsets.zero : const EdgeInsets.all(10),
                              width: 50, height: 50,
                              decoration: BoxDecoration(
                                color: (isRaw ? AppColors.secondary : AppColors.primary).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: product['image_url'] != null
                                  ? ClipRRect(borderRadius: BorderRadius.circular(12), child: CachedNetworkImage(imageUrl: product['image_url'], fit: BoxFit.cover))
                                  : Icon(
                                      isRaw ? Icons.raw_on_rounded : Icons.inventory_2_rounded,
                                      color: isRaw ? AppColors.secondary : AppColors.primary,
                                      size: 24,
                                    ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Expanded(child: Text(product['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.onSurface))),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: (isActive ? AppColors.primary : Colors.grey).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(isActive ? 'ACTIVE' : 'INACTIVE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isActive ? AppColors.primary : Colors.grey)),
                                ),
                              ]),
                              const SizedBox(height: 6),
                              Row(children: [
                                _badge(isRaw ? 'RAW MATERIAL' : 'FINISHED', isRaw ? AppColors.secondary : AppColors.primary),
                                const SizedBox(width: 8),
                                _badge('$variantsCount VARIANTS', Colors.blue.shade700),
                              ]),
                            ])),
                            const SizedBox(width: 10),
                            Column(children: [
                              _actionBtn(icon: Icons.edit_outlined, color: AppColors.primary, onTap: () => showProductSheet(product: product)),
                              const SizedBox(height: 6),
                              _actionBtn(icon: Icons.delete_outline, color: Colors.red.shade400, onTap: () => deleteProduct(product['id'])),
                            ]),
                          ]),
                        ),
                      ),
                    );
                  },
                ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showProductSheet(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Product', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
