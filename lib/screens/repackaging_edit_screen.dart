import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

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
      Get.snackbar('Error', 'Please fill all required fields', backgroundColor: Colors.red.shade100, colorText: Colors.red.shade900);
      return;
    }

    final data = {
      'warehouse_id': selectedWarehouseId,
      'date': DateFormat('yyyy-MM-dd').format(selectedDate),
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
        Get.snackbar('Success', 'Repackaging updated successfully', backgroundColor: Colors.green.shade100, colorText: Colors.green.shade900);
      } else {
        final err = jsonDecode(res.body);
        Get.snackbar('Error', err['error'] ?? 'Failed to repackage', backgroundColor: Colors.red.shade100, colorText: Colors.red.shade900);
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed', backgroundColor: Colors.red.shade100, colorText: Colors.red.shade900);
    }
  }

  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: Colors.blue.shade700),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade400, width: 2)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(title: const Text('Edit Repackaging Order'), backgroundColor: Colors.white, elevation: 0),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Edit Repackaging Order', style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(24), bottomRight: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: selectedWarehouseId,
                          decoration: _buildInputDecoration('Warehouse', Icons.warehouse),
                          items: warehouses.map((w) => DropdownMenuItem<int>(value: w['id'], child: Text(w['name']))).toList(),
                          onChanged: (val) => setState(() => selectedWarehouseId = val),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) setState(() => selectedDate = picked);
                          },
                          child: InputDecorator(
                            decoration: _buildInputDecoration('Date', Icons.calendar_today),
                            child: Text(DateFormat('MMM dd, yyyy').format(selectedDate), style: const TextStyle(fontSize: 16)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // STEP 1: Source Material
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.red.shade100),
                      boxShadow: [BoxShadow(color: Colors.red.shade50.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(10)),
                              child: Icon(Icons.arrow_downward, color: Colors.red.shade700),
                            ),
                            const SizedBox(width: 16),
                            Text('Step 1: Consume Stock', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red.shade900)),
                          ],
                        ),
                        const SizedBox(height: 24),
                        DropdownButtonFormField<int>(
                          value: inputProductId,
                          decoration: _buildInputDecoration('Raw Material to Consume', Icons.inventory_2_outlined),
                          items: rawProducts.map((p) => DropdownMenuItem<int>(value: p['id'], child: Text(p['name']))).toList(),
                          onChanged: (val) => setState(() => inputProductId = val),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: inputQtyCtrl,
                          decoration: _buildInputDecoration('Quantity to Consume (Kg/Ltr)', Icons.scale_outlined),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                      ],
                    ),
                  ),
                  
                  // Connector
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.grey.shade200, shape: BoxShape.circle),
                          child: Icon(Icons.arrow_downward, color: Colors.grey.shade600, size: 24),
                        ),
                      ],
                    ),
                  ),

                  // STEP 2: Finished Goods
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.green.shade100),
                      boxShadow: [BoxShadow(color: Colors.green.shade50.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(10)),
                              child: Icon(Icons.arrow_upward, color: Colors.green.shade700),
                            ),
                            const SizedBox(width: 16),
                            Text('Step 2: Produce Goods', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green.shade900)),
                          ],
                        ),
                        const SizedBox(height: 24),
                        DropdownButtonFormField<int>(
                          value: outputVariantId,
                          decoration: _buildInputDecoration('Finished Product Variant', Icons.check_circle_outline),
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
                          decoration: _buildInputDecoration('Quantity Produced (Packages)', Icons.inventory),
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),

                  // STEP 3: Additional Details
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.blue.shade100),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10)),
                              child: Icon(Icons.receipt_long, color: Colors.blue.shade700),
                            ),
                            const SizedBox(width: 16),
                            Text('Step 3: Extra Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
                          ],
                        ),
                        const SizedBox(height: 24),
                        TextField(
                          controller: expensesCtrl,
                          decoration: _buildInputDecoration('Additional Expenses (৳)', Icons.payments_outlined),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: notesCtrl,
                          decoration: _buildInputDecoration('Notes / Remarks', Icons.note_alt_outlined),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Submit Button
                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: saveRepackaging,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_outline, size: 24),
                          SizedBox(width: 12),
                          Text('Update Repackaging', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
