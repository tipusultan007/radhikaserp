import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';

class RepackagingEditScreen extends StatefulWidget {
  final Map<String, dynamic> repackagingData;

  const RepackagingEditScreen({super.key, required this.repackagingData});

  @override
  State<RepackagingEditScreen> createState() => _RepackagingEditScreenState();
}

class _RepackagingEditScreenState extends State<RepackagingEditScreen> {
  bool isLoading = true;
  List<dynamic> warehouses = [];
  List<dynamic> rawProducts = [];
  List<dynamic> variants = [];

  int? selectedWarehouseId;
  DateTime selectedDate = DateTime.now();
  int? inputProductId;
  int? outputVariantId;
  
  TextEditingController inputQtyCtrl = TextEditingController();
  TextEditingController outputQtyCtrl = TextEditingController();
  TextEditingController expensesCtrl = TextEditingController();
  TextEditingController notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchFormData();
  }

  Future<void> fetchFormData() async {
    try {
      final res = await ApiService.get('/admin/repackaging-form-data');
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        setState(() {
          warehouses = d['warehouses'] ?? [];
          rawProducts = d['raw_products'] ?? [];
          variants = d['variants'] ?? [];

          selectedWarehouseId = widget.repackagingData['warehouse_id'];
          if (widget.repackagingData['date'] != null) {
            selectedDate = DateTime.parse(widget.repackagingData['date']);
          }

          if ((widget.repackagingData['inputs'] as List?)?.isNotEmpty ?? false) {
            inputProductId = widget.repackagingData['inputs'][0]['product_id'] ?? widget.repackagingData['inputs'][0]['batch']['product_id'];
            inputQtyCtrl.text = widget.repackagingData['inputs'].fold(0.0, (sum, item) => sum + (double.tryParse(item['qty_used'].toString()) ?? 0.0)).toString();
          }

          if ((widget.repackagingData['outputs'] as List?)?.isNotEmpty ?? false) {
            outputVariantId = widget.repackagingData['outputs'][0]['product_variant_id'];
            outputQtyCtrl.text = widget.repackagingData['outputs'].fold(0.0, (sum, item) => sum + (double.tryParse(item['qty_produced'].toString()) ?? 0.0)).toString();
          }

          if ((widget.repackagingData['adjustments'] as List?)?.isNotEmpty ?? false) {
            expensesCtrl.text = widget.repackagingData['adjustments'].fold(0.0, (sum, item) => sum + (double.tryParse(item['amount'].toString()) ?? 0.0)).toString();
          }

          notesCtrl.text = widget.repackagingData['notes'] ?? '';
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load form data');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> saveRepackaging() async {
    if (selectedWarehouseId == null || inputProductId == null || outputVariantId == null || inputQtyCtrl.text.isEmpty || outputQtyCtrl.text.isEmpty) {
      Get.snackbar('Error', 'Please fill all required fields');
      return;
    }

    final data = {
      'warehouse_id': selectedWarehouseId,
      'date': selectedDate.toString().split(' ')[0],
      'input_product_id': inputProductId,
      'input_qty': inputQtyCtrl.text,
      'output_variant_id': outputVariantId,
      'output_qty': outputQtyCtrl.text,
      'expenses': expensesCtrl.text.isEmpty ? '0' : expensesCtrl.text,
      'notes': notesCtrl.text,
    };

    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);

    try {
      final res = await ApiService.put('/admin/repackaging/${widget.repackagingData['id']}', data);
      Get.back();
      
      if (res.statusCode == 200) {
        Get.back(result: true);
        Get.snackbar('Success', 'Repackaging updated successfully');
      } else {
        final err = jsonDecode(res.body);
        Get.snackbar('Error', err['error'] ?? 'Failed to repackage');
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
        appBar: AppBar(title: const Text('Edit Repackaging Order')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('New Repackaging Order'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // STEP 1: Source Material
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
                          decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(8)),
                          child: Icon(Icons.outbox, color: Colors.red.shade700),
                        ),
                        const SizedBox(width: 12),
                        const Text('Step 1: Source Material', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<int>(
                      value: inputProductId,
                      decoration: InputDecoration(
                        labelText: 'Raw Product',
                        prefixIcon: const Icon(Icons.inventory_2),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      items: rawProducts.map((p) => DropdownMenuItem<int>(value: p['id'], child: Text(p['name']))).toList(),
                      onChanged: (val) => setState(() => inputProductId = val),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: inputQtyCtrl,
                      decoration: InputDecoration(
                        labelText: 'Quantity to Consume (Kg/Ltr)',
                        prefixIcon: const Icon(Icons.scale),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<int>(
                      value: selectedWarehouseId,
                      decoration: InputDecoration(
                        labelText: 'From Warehouse',
                        prefixIcon: const Icon(Icons.warehouse),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      items: warehouses.map((w) => DropdownMenuItem<int>(value: w['id'], child: Text(w['name']))).toList(),
                      onChanged: (val) => setState(() => selectedWarehouseId = val),
                    ),
                  ],
                ),
              ),
            ),
            
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Icon(Icons.arrow_downward_rounded, size: 32, color: Colors.grey),
            ),

            // STEP 2: Finished Goods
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
                          decoration: BoxDecoration(color: Colors.green.shade100, borderRadius: BorderRadius.circular(8)),
                          child: Icon(Icons.move_to_inbox, color: Colors.green.shade700),
                        ),
                        const SizedBox(width: 12),
                        const Text('Step 2: Finished Goods', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<int>(
                      value: outputVariantId,
                      decoration: InputDecoration(
                        labelText: 'Finished Product Variant',
                        prefixIcon: const Icon(Icons.category),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      items: variants.map((v) {
                        final name = '${v['product']?['name']} - ${v['color']} / ${v['size']}';
                        return DropdownMenuItem<int>(value: v['id'], child: Text(name));
                      }).toList(),
                      onChanged: (val) => setState(() => outputVariantId = val),
                      isExpanded: true,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: outputQtyCtrl,
                      decoration: InputDecoration(
                        labelText: 'Quantity Produced (Pcs)',
                        prefixIcon: const Icon(Icons.production_quantity_limits),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),

            // STEP 3: Additional Details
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
                          decoration: BoxDecoration(color: Colors.blue.shade100, borderRadius: BorderRadius.circular(8)),
                          child: Icon(Icons.receipt_long, color: Colors.blue.shade700),
                        ),
                        const SizedBox(width: 12),
                        const Text('Step 3: Details & Costs', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: expensesCtrl,
                      decoration: InputDecoration(
                        labelText: 'Extra Expenses (৳)',
                        prefixIcon: const Icon(Icons.attach_money),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: notesCtrl,
                      decoration: InputDecoration(
                        labelText: 'Notes / Remarks',
                        prefixIcon: const Icon(Icons.note),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      maxLines: 2,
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
                onPressed: saveRepackaging,
                icon: const Icon(Icons.check_circle),
                label: const Text('Process Repackaging', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
