import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../services/api_service.dart';

class ExpenseFormScreen extends StatefulWidget {
  final Map<String, dynamic>? expense;

  const ExpenseFormScreen({super.key, this.expense});

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  bool isLoading = true;
  bool isSaving = false;

  List<dynamic> categories = [];
  List<dynamic> paymentMethods = [];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  int? selectedCategoryId;
  int? selectedPaymentMethodId;
  DateTime selectedDate = DateTime.now();

  final amountController = TextEditingController();
  final notesController = TextEditingController();
  final referenceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.expense != null) {
      final e = widget.expense!;
      selectedCategoryId = e['expense_category_id'];
      selectedPaymentMethodId = e['payment_method_id'];
      amountController.text = e['amount']?.toString() ?? '';
      notesController.text = e['notes'] ?? '';
      referenceController.text = e['reference'] ?? '';
      if (e['date'] != null) {
        selectedDate = DateTime.parse(e['date']);
      }
    }
    fetchFormData();
  }

  Future<void> fetchFormData() async {
    try {
      final res = await ApiService.get('/admin/expense-form-data');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          categories = data['categories'] ?? [];
          paymentMethods = data['paymentMethods'] ?? [];
          isLoading = false;
        });
      } else {
        Get.snackbar('Error', 'Failed to load form data');
        setState(() => isLoading = false);
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
      setState(() => isLoading = false);
    }
  }

  Future<void> saveExpense() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => isSaving = true);
    final data = {
      'expense_category_id': selectedCategoryId,
      'payment_method_id': selectedPaymentMethodId,
      'amount': amountController.text,
      'date': DateFormat('yyyy-MM-dd').format(selectedDate),
      'reference': referenceController.text,
      'notes': notesController.text,
    };

    try {
      final response = widget.expense == null
          ? await ApiService.post('/admin/expenses', data)
          : await ApiService.put('/admin/expenses/${widget.expense!['id']}', data);

      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back(result: true);
        Get.snackbar('Success', 'Expense saved successfully', backgroundColor: Colors.green.shade100);
      } else {
        final err = jsonDecode(response.body);
        Get.snackbar('Error', err['error'] ?? 'Failed to save expense', backgroundColor: Colors.red.shade100);
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed', backgroundColor: Colors.red.shade100);
    } finally {
      setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(widget.expense == null ? 'Add Expense' : 'Edit Expense', style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildCard(
                      title: 'Categorization',
                      icon: Icons.category,
                      color: Colors.purple,
                      children: [
                        DropdownButtonFormField<int>(
                          value: selectedCategoryId,
                          decoration: InputDecoration(
                            labelText: 'Expense Category *',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          items: categories.map((c) {
                            final id = int.tryParse(c['id'].toString());
                            return DropdownMenuItem<int>(
                              value: id,
                              child: Text(c['name']?.toString() ?? 'Category'),
                            );
                          }).toList(),
                          onChanged: (val) => setState(() => selectedCategoryId = val),
                          validator: (val) => val == null ? 'Please select a category' : null,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          value: selectedPaymentMethodId,
                          decoration: InputDecoration(
                            labelText: 'Payment Method (Cash/Bank) *',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          items: paymentMethods.map((p) {
                            final id = int.tryParse(p['id'].toString());
                            return DropdownMenuItem<int>(
                              value: id,
                              child: Text(p['name']?.toString() ?? 'Account'),
                            );
                          }).toList(),
                          onChanged: (val) => setState(() => selectedPaymentMethodId = val),
                          validator: (val) => val == null ? 'Please select a payment method' : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildCard(
                      title: 'Amount & Date',
                      icon: Icons.attach_money,
                      color: Colors.green,
                      children: [
                        TextFormField(
                          controller: amountController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Amount *',
                            prefixText: '৳ ',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          validator: (val) {
                            if (val == null || val.isEmpty) return 'Amount is required';
                            if (double.tryParse(val) == null) return 'Enter a valid number';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setState(() => selectedDate = picked);
                            }
                          },
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Date *',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(DateFormat('dd MMM, yyyy').format(selectedDate)),
                                const Icon(Icons.calendar_today, size: 20, color: Colors.grey),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildCard(
                      title: 'Additional Details',
                      icon: Icons.notes,
                      color: Colors.blue,
                      children: [
                        TextFormField(
                          controller: referenceController,
                          decoration: InputDecoration(
                            labelText: 'Reference / Voucher No',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: notesController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: 'Notes',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            alignLabelWithHint: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple.shade700,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: isSaving ? null : saveExpense,
                        child: isSaving 
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Save Expense', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCard({required String title, required IconData icon, required Color color, required List<Widget> children}) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}
