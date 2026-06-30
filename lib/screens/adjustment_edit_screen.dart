import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';

class AdjustmentEditScreen extends StatefulWidget {
  final Map<String, dynamic> adjustmentData;

  const AdjustmentEditScreen({super.key, required this.adjustmentData});

  @override
  State<AdjustmentEditScreen> createState() => _AdjustmentEditScreenState();
}

class _AdjustmentEditScreenState extends State<AdjustmentEditScreen> {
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

          selectedWarehouseId = widget.adjustmentData['warehouse_id'];
          filterBatches(selectedWarehouseId!);

          selectedBatchId = widget.adjustmentData['batch_id'];
          selectedType = widget.adjustmentData['type'] ?? 'remove';
          qtyCtrl.text = widget.adjustmentData['qty'].toString();
          reasonCtrl.text = widget.adjustmentData['reason'] ?? '';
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
      Get.snackbar('Error', 'Please fill all required fields');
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
      final res = await ApiService.put('/admin/stock-adjustments/${widget.adjustmentData['id']}', data);
      Get.back(); // close loading

      if (res.statusCode == 200) {
        Get.back(result: true); // return to adjustments list
        Get.snackbar('Success', 'Adjustment updated successfully');
      } else {
        final err = jsonDecode(res.body);
        Get.snackbar('Error', err['error'] ?? 'Failed to create adjustment');
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Stock Adjustment')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('New Stock Adjustment'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // STEP 1: Target Location & Item
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: Colors.indigo.shade100, borderRadius: BorderRadius.circular(8)),
                          child: Icon(Icons.location_on, color: Colors.indigo.shade700),
                        ),
                        const SizedBox(width: 12),
                        const Text('1. Location & Item', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<int>(
                      value: selectedWarehouseId,
                      decoration: InputDecoration(
                        labelText: 'Warehouse', 
                        prefixIcon: const Icon(Icons.warehouse),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      items: warehouses.map((w) => DropdownMenuItem<int>(value: w['id'], child: Text(w['name']))).toList(),
                      onChanged: (val) {
                        setState(() => selectedWarehouseId = val);
                        if (val != null) filterBatches(val);
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: selectedBatchId,
                      decoration: InputDecoration(
                        labelText: 'Select Batch (Remaining Qty)', 
                        prefixIcon: const Icon(Icons.inventory_2),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      items: filteredBatches.map((b) {
                        String productDetails = 'Unknown Product';
                        if (b['product'] != null && b['product_variant'] != null) {
                          productDetails = '${b['product']['name']} - ${b['product_variant']['name']}';
                        } else if (b['product_variant'] != null) {
                          productDetails = b['product_variant']['name'];
                        }
                        
                        return DropdownMenuItem<int>(
                          value: b['id'],
                          child: Text('${b['batch_no']} - $productDetails (${b['remaining_qty']} units)'),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => selectedBatchId = val),
                      isExpanded: true,
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),

            // STEP 2: Adjustment Details
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: Colors.orange.shade100, borderRadius: BorderRadius.circular(8)),
                          child: Icon(Icons.tune, color: Colors.orange.shade700),
                        ),
                        const SizedBox(width: 12),
                        const Text('2. Adjustment Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<String>(
                      value: selectedType,
                      decoration: InputDecoration(
                        labelText: 'Adjustment Type', 
                        prefixIcon: Icon(selectedType == 'add' ? Icons.add_circle : Icons.remove_circle, color: selectedType == 'add' ? Colors.green : Colors.red),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'add', child: Text('Add Stock (Found / Surplus)')),
                        DropdownMenuItem(value: 'remove', child: Text('Remove Stock (Damaged / Lost)')),
                      ],
                      onChanged: (val) => setState(() => selectedType = val!),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: qtyCtrl,
                      decoration: InputDecoration(
                        labelText: 'Quantity', 
                        prefixIcon: const Icon(Icons.numbers),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: reasonCtrl,
                      decoration: InputDecoration(
                        labelText: 'Reason for Adjustment', 
                        prefixIcon: const Icon(Icons.notes),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 32),

            // Submit Button
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: saveAdjustment,
                icon: const Icon(Icons.check_circle),
                label: const Text('Submit Adjustment', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade800,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
