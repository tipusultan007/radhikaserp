import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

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

  static const Color _primary = AppColors.primary;
  static const Color _success = AppColors.success;
  static const Color _surface = AppColors.background;
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _textDark = AppColors.onSurface;
  static const Color _textMuted = AppColors.onSurfaceVariant;

  @override
  void initState() {
    super.initState();
    product = widget.product;
    _loadUnits();
  }

  Future<void> _loadUnits() async {
    try {
      final res = await ApiService.get('/admin/units');
      if (res.statusCode == 200) {
        setState(() => units = jsonDecode(res.body)['units'] ?? []);
      }
    } catch (_) {}
  }

  Future<void> fetchProduct() async {
    setState(() => isLoading = true);
    try {
      await _loadUnits();
      final response = await ApiService.get('/admin/products');
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body)['products'] as List<dynamic>;
        final updated = list.firstWhere((p) => p['id'] == product['id'], orElse: () => product);
        setState(() => product = updated);
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to refresh');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> saveVariant(Map<String, dynamic> data, {int? id}) async {
    try {
      final response = id == null
          ? await ApiService.post('/admin/product-variants', data)
          : await ApiService.put('/admin/product-variants/' + id.toString(), data);
      if (response.statusCode == 201 || response.statusCode == 200) {
        Navigator.of(context).pop();
        fetchProduct();
        Get.snackbar('Success', id == null ? 'Variant created' : 'Variant updated',
            backgroundColor: _success, colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM, margin: const EdgeInsets.all(16), borderRadius: 12);
      } else {
        try {
          final e = jsonDecode(response.body);
          Get.snackbar('Error', e['message'] ?? 'Failed to save',
              backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
        } catch (_) {
          Get.snackbar('Error', 'Failed to save variant',
              backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
        }
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed',
          backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    }
  }

  Future<void> deleteVariant(int id) async {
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
          const Text('Delete Variant?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('This action cannot be undone.', style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(child: OutlinedButton(
              onPressed: () => Get.back(result: false),
              style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text('Cancel'),
            )),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton(
              onPressed: () => Get.back(result: true),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade500, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
              child: const Text('Delete'),
            )),
          ]),
        ]),
      ),
    )) ?? false;

    if (confirm) {
      try {
        final response = await ApiService.delete('/admin/product-variants/' + id.toString());
        if (response.statusCode == 200) {
          fetchProduct();
          Get.snackbar('Deleted', 'Variant removed',
              backgroundColor: Colors.orange.shade600, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed',
            backgroundColor: Colors.red, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
      }
    }
  }

  InputDecoration _fieldDecor(String label, {String? hint, Widget? prefix, Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefix,
        suffixIcon: suffix,
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _primary, width: 2)),
        labelStyle: const TextStyle(color: _textMuted, fontSize: 14),
      );

  Widget _sheetSectionLabel(String title, IconData icon) => Row(children: [
    Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(color: _primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, size: 15, color: _primary),
    ),
    const SizedBox(width: 8),
    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _textDark)),
  ]);

  void showVariantSheet({Map<String, dynamic>? variant}) {
    final nameCtrl = TextEditingController(text: variant?['name']);
    final skuCtrl = TextEditingController(text: variant?['sku']);
    final barcodeCtrl = TextEditingController(text: variant?['barcode']);
    final unitQtyCtrl = TextEditingController(text: variant?['unit_qty']?.toString() ?? '1');
    final priceCtrl = TextEditingController(text: variant?['price']?.toString() ?? '0.00');
    int? selUnit = variant?['unit_id'];
    if (selUnit == null && units.isNotEmpty) selUnit = units.first['id'];
    bool statusVal = variant == null ? true : (variant['status'] == 1 || variant['status'] == true);
    bool isGeneratingSku = false;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, ss) {
        final headerColor = variant == null ? _success : _primary;
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),

            Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: variant == null
                      ? [const Color(0xFF10B981), const Color(0xFF059669)]
                      : [const Color(0xFF6366F1), const Color(0xFF8B5CF6)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: headerColor.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 6))],
              ),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                  child: Icon(variant == null ? Icons.add_box_rounded : Icons.edit_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(variant == null ? 'New Variant' : 'Edit Variant',
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('for ' + (product['name'] ?? ''),
                      style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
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

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                  _sheetSectionLabel('Basic Information', Icons.label_outline),
                  const SizedBox(height: 12),

                  TextField(controller: nameCtrl,
                    decoration: _fieldDecor('Variant Name', hint: 'e.g. 1kg Packet, 500g Pack',
                        prefix: const Icon(Icons.layers_outlined, size: 18)),
                  ),
                  const SizedBox(height: 14),

                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: TextField(controller: skuCtrl,
                      decoration: _fieldDecor('SKU', hint: 'Stock keeping unit',
                          prefix: const Icon(Icons.qr_code, size: 18)),
                    )),
                    const SizedBox(width: 10),
                    Tooltip(
                      message: 'Auto-generate SKU',
                      child: GestureDetector(
                        onTap: isGeneratingSku ? null : () async {
                          ss(() => isGeneratingSku = true);
                          try {
                            final res = await ApiService.get('/admin/product-variants/generate-sku?product_id=' + product['id'].toString());
                            if (res.statusCode == 200) {
                              final data = jsonDecode(res.body);
                              ss(() => skuCtrl.text = data['sku']);
                              Get.snackbar('Generated', 'Unique SKU created!',
                                  backgroundColor: _success, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
                            }
                          } catch (_) {
                            Get.snackbar('Error', 'Could not generate SKU', snackPosition: SnackPosition.BOTTOM);
                          } finally {
                            ss(() => isGeneratingSku = false);
                          }
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 52, height: 52,
                          decoration: BoxDecoration(
                            color: isGeneratingSku ? Colors.grey.shade100 : _primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isGeneratingSku ? _border : _primary.withOpacity(0.3)),
                          ),
                          child: isGeneratingSku
                              ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                              : const Icon(Icons.auto_awesome, color: _primary, size: 22),
                        ),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),

                  TextField(controller: barcodeCtrl,
                    decoration: _fieldDecor('Barcode', hint: 'Optional barcode',
                        prefix: const Icon(Icons.barcode_reader, size: 18)),
                  ),
                  const SizedBox(height: 24),

                  _sheetSectionLabel('Quantity and Unit', Icons.scale_outlined),
                  const SizedBox(height: 12),

                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(flex: 2, child: TextField(controller: unitQtyCtrl,
                      decoration: _fieldDecor('Quantity', hint: '1.00',
                          prefix: const Icon(Icons.pin_outlined, size: 18)),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    )),
                    const SizedBox(width: 12),
                    Expanded(flex: 3, child: DropdownButtonFormField<int>(
                      value: selUnit,
                      isExpanded: true,
                      decoration: _fieldDecor('Unit'),
                      items: units.map((u) => DropdownMenuItem<int>(
                        value: u['id'],
                        child: Text(u['name'] + ' (' + u['short_name'] + ')', overflow: TextOverflow.ellipsis),
                      )).toList(),
                      onChanged: (val) => ss(() => selUnit = val),
                    )),
                  ]),
                  const SizedBox(height: 24),

                  _sheetSectionLabel('Pricing', Icons.price_change_outlined),
                  const SizedBox(height: 12),

                  TextField(controller: priceCtrl,
                    decoration: _fieldDecor('Selling Price', hint: '0.00',
                        prefix: const Padding(padding: EdgeInsets.symmetric(horizontal: 14),
                            child: Text('BDT ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _textMuted)))),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: 24),

                  _sheetSectionLabel('Status', Icons.toggle_on_outlined),
                  const SizedBox(height: 12),

                  GestureDetector(
                    onTap: () => ss(() => statusVal = !statusVal),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: statusVal ? _success.withOpacity(0.06) : _surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: statusVal ? _success.withOpacity(0.4) : _border),
                      ),
                      child: Row(children: [
                        Icon(statusVal ? Icons.check_circle_rounded : Icons.cancel_rounded,
                            color: statusVal ? _success : Colors.grey.shade400, size: 24),
                        const SizedBox(width: 14),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(statusVal ? 'Active' : 'Inactive',
                              style: TextStyle(fontWeight: FontWeight.bold, color: statusVal ? _success : _textMuted)),
                          Text(statusVal ? 'Variant is visible and available' : 'Variant is hidden',
                              style: const TextStyle(fontSize: 12, color: _textMuted)),
                        ])),
                        Switch(value: statusVal, activeColor: _success, onChanged: (v) => ss(() => statusVal = v)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 24),
                ]),
              ),
            ),

            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4))],
              ),
              child: SizedBox(
                width: double.infinity, height: 52,
                child: ElevatedButton(
                  onPressed: isSaving ? null : () {
                    if (nameCtrl.text.trim().isEmpty) {
                      Get.snackbar('Validation', 'Variant name is required',
                          backgroundColor: Colors.orange, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
                      return;
                    }
                    ss(() => isSaving = true);
                    saveVariant({
                      'product_id': product['id'],
                      'name': nameCtrl.text.trim(),
                      'sku': skuCtrl.text.trim(),
                      'barcode': barcodeCtrl.text.trim(),
                      'unit_qty': double.tryParse(unitQtyCtrl.text) ?? 1,
                      'unit_id': selUnit,
                      'price': double.tryParse(priceCtrl.text) ?? 0,
                      'status': statusVal ? 1 : 0,
                    }, id: variant?['id']).then((_) {
                      if (mounted) ss(() => isSaving = false);
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: variant == null ? _success : _primary,
                    foregroundColor: Colors.white, elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: isSaving
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(variant == null ? Icons.add_circle_outline : Icons.save_outlined, size: 20),
                          const SizedBox(width: 8),
                          Text(variant == null ? 'Create Variant' : 'Save Changes',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ]),
                ),
              ),
            ),
          ]),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final variants = product['variants'] as List<dynamic>? ?? [];
    final isActive = product['status'] == 1 || product['status'] == true;
    final isRaw = product['type'] == 'raw';

    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: const Text('Product Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              onPressed: fetchProduct,
              tooltip: 'Refresh',
            ),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: fetchProduct,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Product Hero Card
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isRaw
                                ? [const Color(0xFF10B981), const Color(0xFF059669)]
                                : [const Color(0xFF6366F1), const Color(0xFF8B5CF6)],
                            begin: Alignment.topLeft, end: Alignment.bottomRight,
                          ),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
                            child: const Icon(Icons.inventory_2, color: Colors.white, size: 28),
                          ),
                          const SizedBox(width: 16),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(product['name'] ?? 'Unknown',
                                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Wrap(spacing: 8, children: [
                              _heroBadge(isRaw ? 'RAW' : 'FINISHED'),
                              _heroBadge(isActive ? 'ACTIVE' : 'INACTIVE'),
                            ]),
                          ])),
                        ]),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(children: [
                          _detailRow(Icons.qr_code, 'SKU', product['sku'] ?? 'N/A'),
                          const SizedBox(height: 12),
                          _detailRow(Icons.category_outlined, 'Type', (product['type'] ?? 'N/A').toString().toUpperCase()),
                          const SizedBox(height: 12),
                          _detailRow(Icons.scale_outlined, 'Base Unit',
                              product['unit'] != null
                                  ? product['unit']['name'] + ' (' + product['unit']['short_name'] + ')'
                                  : (product['base_unit'] ?? 'N/A')),
                        ]),
                      ),
                    ]),
                  ),

                  const SizedBox(height: 20),

                  // Variants Header
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Variants', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _textDark)),
                      Text(variants.length.toString() + ' variant' + (variants.length == 1 ? '' : 's') + ' configured',
                          style: const TextStyle(fontSize: 12, color: _textMuted)),
                    ]),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Variant', style: TextStyle(fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _success, foregroundColor: Colors.white, elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () => showVariantSheet(),
                    ),
                  ]),

                  const SizedBox(height: 14),

                  if (variants.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white, borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _border),
                      ),
                      child: Column(children: [
                        Icon(Icons.layers_outlined, size: 48, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        const Text('No variants yet', style: TextStyle(color: _textMuted, fontSize: 15)),
                        const SizedBox(height: 4),
                        const Text('Tap "Add Variant" to get started', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                      ]),
                    )
                  else
                    ...variants.map((variant) {
                      final isVActive = variant['status'] == 1 || variant['status'] == true;
                      final unitName = variant['unit'] != null ? variant['unit']['short_name'] : (variant['unit_type'] ?? '');
                      final unitQty = variant['unit_qty']?.toString() ?? '0';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2))],
                        ),
                        child: Column(children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: isVActive ? _primary.withOpacity(0.04) : Colors.grey.shade50,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                              border: Border(bottom: BorderSide(color: isVActive ? _primary.withOpacity(0.1) : _border)),
                            ),
                            child: Row(children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isVActive ? _primary.withOpacity(0.1) : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.layers, color: isVActive ? _primary : Colors.grey.shade400, size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(variant['name'] ?? 'Unnamed',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _textDark)),
                                Text(unitQty + ' ' + unitName, style: const TextStyle(fontSize: 12, color: _textMuted)),
                              ])),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isVActive ? _success.withOpacity(0.1) : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(isVActive ? 'Active' : 'Inactive',
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                                        color: isVActive ? _success : Colors.grey.shade500)),
                              ),
                              const SizedBox(width: 8),
                              _variantActionBtn(Icons.edit_outlined, _primary, () => showVariantSheet(variant: variant)),
                              const SizedBox(width: 6),
                              _variantActionBtn(Icons.delete_outline, Colors.red.shade400, () => deleteVariant(variant['id'])),
                            ]),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(children: [
                              Expanded(child: _variantStat('Price', 'BDT ' + (variant['price']?.toString() ?? '0'))),
                              _vDivider(),
                              Expanded(child: _variantStat('SKU', variant['sku'] ?? 'N/A')),
                              _vDivider(),
                              Expanded(child: _variantStat('Barcode',
                                  (variant['barcode'] != null && variant['barcode'].toString().isNotEmpty)
                                      ? variant['barcode'].toString() : 'N/A')),
                            ]),
                          ),
                        ]),
                      );
                    }),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _heroBadge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
  );

  Widget _detailRow(IconData icon, String label, String value) => Row(children: [
    Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: _primary.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, size: 16, color: _primary),
    ),
    const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 11, color: _textMuted, fontWeight: FontWeight.w500)),
      Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _textDark)),
    ])),
  ]);

  Widget _variantStat(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
    Text(label, style: const TextStyle(fontSize: 11, color: _textMuted)),
    const SizedBox(height: 4),
    Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _textDark),
        maxLines: 1, overflow: TextOverflow.ellipsis),
  ]);

  Widget _vDivider() => Container(
    height: 36, width: 1, color: _border,
    margin: const EdgeInsets.symmetric(horizontal: 8),
  );

  Widget _variantActionBtn(IconData icon, Color color, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, color: color, size: 17),
    ),
  );
}
