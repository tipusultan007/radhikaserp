import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import 'package:dropdown_search/dropdown_search.dart';

class AdjustmentCreateScreen extends StatefulWidget {
  const AdjustmentCreateScreen({super.key});

  @override
  State<AdjustmentCreateScreen> createState() => _AdjustmentCreateScreenState();
}

class _AdjustmentCreateScreenState extends State<AdjustmentCreateScreen> {
  bool isLoading = true;
  List<dynamic> warehouses = [];
  List<dynamic> batches = [];

  int? selectedWarehouseId;
  int? selectedBatchId;
  String selectedType = 'remove';
  TextEditingController qtyCtrl = TextEditingController();
  TextEditingController reasonCtrl = TextEditingController();

  List<dynamic> filteredBatches = [];

  @override
  void initState() {
    super.initState();
    fetchFormData();
  }

  Future<void> fetchFormData() async {
    try {
      final res = await ApiService.get('/admin/adjustment-form-data');
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        setState(() {
          warehouses = d['warehouses'] ?? [];
          batches = d['batches'] ?? [];

          if (warehouses.isNotEmpty) {
            selectedWarehouseId = warehouses[0]['id'];
            filterBatches(selectedWarehouseId!);
          }
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load form data');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void filterBatches(int warehouseId) {
    setState(() {
      filteredBatches = batches.where((b) => b['warehouse_id'] == warehouseId).toList();
      selectedBatchId = null;
    });
  }

  Future<void> saveAdjustment() async {
    if (selectedWarehouseId == null || selectedBatchId == null || qtyCtrl.text.isEmpty || reasonCtrl.text.isEmpty) {
      Get.snackbar(
        'Error',
        'Please fill all required fields',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade50,
        colorText: Colors.red.shade900,
      );
      return;
    }

    final data = {
      'warehouse_id': selectedWarehouseId,
      'batch_id': selectedBatchId,
      'type': selectedType,
      'qty': qtyCtrl.text,
      'reason': reasonCtrl.text,
    };

    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);

    try {
      final res = await ApiService.post('/admin/stock-adjustments', data);
      Get.back(); // close loading

      if (res.statusCode == 201) {
        Get.back(result: true); // return to adjustments list
        Get.snackbar(
          'Success',
          'Stock adjustment recorded successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.shade50,
          colorText: Colors.green.shade900,
        );
      } else {
        final err = jsonDecode(res.body);
        Get.snackbar(
          'Error',
          err['error'] ?? 'Failed to create adjustment',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade900,
        );
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red.shade50);
    }
  }

  InputDecoration _buildCompactInputDecoration(String label, IconData icon, {Color? iconColor}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12, fontWeight: FontWeight.w500),
      prefixIcon: Icon(icon, color: iconColor ?? AppColors.primary, size: 18),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      isDense: true,
    );
  }

  String _getBatchDisplayName(dynamic b) {
    if (b == null) return '';
    String productDetails = 'Unknown Product';
    if (b['product'] != null && b['product_variant'] != null) {
      productDetails = '${b['product']['name']} - ${b['product_variant']['name']}';
    } else if (b['product_variant'] != null) {
      productDetails = b['product_variant']['name'];
    }
    return '${b['batch_no']} - $productDetails (${b['remaining_qty']} avail)';
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
      drawer: AppDrawer(),
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('New Stock Adjustment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
          flexibleSpace: Container(decoration: const BoxDecoration(gradient: AppColors.heroGradient)),
          backgroundColor: Colors.transparent,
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
        title: const Text('New Stock Adjustment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Section 1: Location & Target Batch
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
                        child: Icon(Icons.location_on_rounded, color: Colors.blue.shade700, size: 16),
                      ),
                      const SizedBox(width: 10),
                      Text('1. Location & Target Batch', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: selectedWarehouseId,
                    decoration: _buildCompactInputDecoration('Target Warehouse *', Icons.warehouse_rounded),
                    items: warehouses.map((w) => DropdownMenuItem<int>(
                      value: w['id'],
                      child: Text(w['name'], style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis),
                    )).toList(),
                    onChanged: (val) {
                      setState(() => selectedWarehouseId = val);
                      if (val != null) filterBatches(val);
                    },
                    isExpanded: true,
                  ),
                  const SizedBox(height: 10),
                  DropdownSearch<dynamic>(
                    popupProps: PopupProps.menu(
                      showSearchBox: true,
                      searchFieldProps: TextFieldProps(
                        decoration: InputDecoration(
                          hintText: 'Search batch or product...',
                          prefixIcon: const Icon(Icons.search, size: 18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                      ),
                      menuProps: MenuProps(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 4,
                      ),
                      itemBuilder: (context, item, isDisabled, isSelected) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Text(_getBatchDisplayName(item), style: const TextStyle(fontSize: 13)),
                        );
                      },
                    ),
                    items: (filter, loadProps) => filteredBatches,
                    selectedItem: filteredBatches.firstWhereOrNull((b) => b['id'] == selectedBatchId),
                    itemAsString: (item) => _getBatchDisplayName(item),
                    compareFn: (item1, item2) => item1['id'] == item2['id'],
                    onSelected: (val) {
                      setState(() => selectedBatchId = val?['id']);
                    },
                    decoratorProps: DropDownDecoratorProps(
                      decoration: _buildCompactInputDecoration('Select Stock Batch *', Icons.inventory_2_outlined),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 10),

            // Section 2: Adjustment Rules & Particulars
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.orange.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
                        child: Icon(Icons.tune_rounded, color: Colors.orange.shade700, size: 16),
                      ),
                      const SizedBox(width: 10),
                      Text('2. Adjustment Rules & Quantity', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.orange.shade900)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedType,
                          decoration: _buildCompactInputDecoration(
                            'Adjustment Type *',
                            selectedType == 'add' ? Icons.add_circle_rounded : Icons.remove_circle_rounded,
                            iconColor: selectedType == 'add' ? Colors.green.shade700 : Colors.red.shade700,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'add',
                              child: Text('Add Stock (+ Surplus)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                            ),
                            DropdownMenuItem(
                              value: 'remove',
                              child: Text('Remove Stock (- Loss)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                            ),
                          ],
                          onChanged: (val) => setState(() => selectedType = val!),
                          isExpanded: true,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          decoration: _buildCompactInputDecoration('Quantity *', Icons.numbers_rounded),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: reasonCtrl,
                    decoration: _buildCompactInputDecoration('Reason for Adjustment *', Icons.note_alt_outlined),
                    style: const TextStyle(fontSize: 13),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),

            // Submit Button
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: saveAdjustment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_rounded, size: 20),
                    SizedBox(width: 8),
                    Text('Submit Adjustment', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
