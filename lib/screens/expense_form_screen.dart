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
      selectedCategoryId = int.tryParse(e['expense_category_id']?.toString() ?? '');
      selectedPaymentMethodId = int.tryParse(e['payment_method_id']?.toString() ?? '');
      amountController.text = e['amount']?.toString() ?? '';
      notesController.text = e['notes'] ?? '';
      referenceController.text = e['reference'] ?? '';
      if (e['date'] != null) {
        selectedDate = DateTime.tryParse(e['date'].toString()) ?? DateTime.now();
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
          paymentMethods = data['paymentMethods'] ?? data['payment_methods'] ?? [];
          
          // Auto-select first item if new expense
          if (widget.expense == null) {
            if (categories.isNotEmpty) {
              selectedCategoryId = int.tryParse(categories.first['id'].toString());
            }
            if (paymentMethods.isNotEmpty) {
              selectedPaymentMethodId = int.tryParse(paymentMethods.first['id'].toString());
            }
          }
          isLoading = false;
        });
      } else {
        Get.snackbar(
          'Error',
          'Failed to load expense form data',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade700,
        );
        setState(() => isLoading = false);
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Connection failed',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade50,
        colorText: Colors.red.shade700,
      );
      setState(() => isLoading = false);
    }
  }

  Future<void> saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isSaving = true);
    final data = {
      'expense_category_id': selectedCategoryId,
      'payment_method_id': selectedPaymentMethodId,
      'amount': amountController.text.trim(),
      'date': DateFormat('yyyy-MM-dd').format(selectedDate),
      'reference': referenceController.text.trim(),
      'notes': notesController.text.trim(),
    };

    try {
      final response = widget.expense == null
          ? await ApiService.post('/admin/expenses', data)
          : await ApiService.put('/admin/expenses/${widget.expense!['id']}', data);

      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back(result: true);
        Get.snackbar(
          'Success',
          widget.expense == null ? 'Expense recorded successfully' : 'Expense updated successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.shade50,
          colorText: Colors.green.shade700,
          icon: Icon(Icons.check_circle_rounded, color: Colors.green.shade700),
        );
      } else {
        final err = jsonDecode(response.body);
        Get.snackbar(
          'Error',
          err['error'] ?? err['message'] ?? 'Failed to save expense',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade50,
          colorText: Colors.red.shade700,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Connection failed',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade50,
        colorText: Colors.red.shade700,
      );
    } finally {
      setState(() => isSaving = false);
    }
  }

  InputDecoration _buildInputDecoration({
    required String labelText,
    required IconData prefixIcon,
    Color? iconColor,
    String? hintText,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      labelStyle: TextStyle(color: Colors.grey.shade700, fontSize: 13, fontWeight: FontWeight.w500),
      prefixIcon: Padding(
        padding: const EdgeInsets.only(left: 12, right: 8),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (iconColor ?? Colors.blue).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(prefixIcon, color: iconColor ?? Colors.blue.shade700, size: 18),
        ),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 46, minHeight: 40),
      filled: true,
      fillColor: Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.purple.shade600, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.red.shade400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleText = widget.expense == null ? 'Record New Expense' : 'Edit Expense Entry';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(titleText, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade200, height: 1),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Main Compact Card Container
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top Amount Hero Header Banner
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.purple.shade700, Colors.indigo.shade800],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'EXPENSE AMOUNT',
                                      style: TextStyle(
                                        color: Colors.purple.shade100,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    // Date Picker Chip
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
                                      borderRadius: BorderRadius.circular(20),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.calendar_today_rounded, size: 12, color: Colors.white),
                                            const SizedBox(width: 6),
                                            Text(
                                              DateFormat('dd MMM yyyy').format(selectedDate),
                                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: amountController,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: '0.00',
                                    hintStyle: TextStyle(color: Colors.white38),
                                    prefixText: '৳ ',
                                    prefixStyle: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.amber),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty) return 'Amount is required';
                                    if (double.tryParse(val.trim()) == null) return 'Enter a valid amount';
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Expense Category Dropdown
                          DropdownButtonFormField<int>(
                            value: selectedCategoryId,
                            isExpanded: true,
                            icon: Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey.shade600),
                            decoration: _buildInputDecoration(
                              labelText: 'Expense Category *',
                              prefixIcon: Icons.category_rounded,
                              iconColor: Colors.purple,
                            ),
                            items: categories.map((c) {
                              final id = int.tryParse(c['id'].toString());
                              return DropdownMenuItem<int>(
                                value: id,
                                child: Text(
                                  c['name']?.toString() ?? 'Category',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                                ),
                              );
                            }).toList(),
                            onChanged: (val) => setState(() => selectedCategoryId = val),
                            validator: (val) => val == null ? 'Please select a category' : null,
                          ),

                          const SizedBox(height: 14),

                          // Payment Method Dropdown
                          DropdownButtonFormField<int>(
                            value: selectedPaymentMethodId,
                            isExpanded: true,
                            icon: Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey.shade600),
                            decoration: _buildInputDecoration(
                              labelText: 'Payment Account (Cash/Bank/Mobile) *',
                              prefixIcon: Icons.account_balance_wallet_rounded,
                              iconColor: Colors.teal,
                            ),
                            items: paymentMethods.map((p) {
                              final id = int.tryParse(p['id'].toString());
                              final name = p['name']?.toString() ?? 'Account';
                              return DropdownMenuItem<int>(
                                value: id,
                                child: Row(
                                  children: [
                                    Icon(
                                      name.toLowerCase().contains('cash')
                                          ? Icons.payments_outlined
                                          : name.toLowerCase().contains('bank') || name.toLowerCase().contains('sebl') || name.toLowerCase().contains('dbbl')
                                              ? Icons.account_balance_outlined
                                              : Icons.mobile_friendly_rounded,
                                      size: 16,
                                      color: Colors.grey.shade600,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        name,
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (val) => setState(() => selectedPaymentMethodId = val),
                            validator: (val) => val == null ? 'Please select a payment method' : null,
                          ),

                          const SizedBox(height: 14),

                          // Reference / Voucher No Field
                          TextFormField(
                            controller: referenceController,
                            decoration: _buildInputDecoration(
                              labelText: 'Reference / Voucher No',
                              prefixIcon: Icons.receipt_rounded,
                              iconColor: Colors.orange,
                              hintText: 'e.g., VOUCHER-#102',
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Notes Field
                          TextFormField(
                            controller: notesController,
                            maxLines: 2,
                            decoration: _buildInputDecoration(
                              labelText: 'Notes / Particulars',
                              prefixIcon: Icons.edit_note_rounded,
                              iconColor: Colors.indigo,
                              hintText: 'Add expense notes or memo...',
                            ),
                          ),

                          const SizedBox(height: 24),

                          // Submit Action Button
                          Container(
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.purple.shade700, Colors.indigo.shade800],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.purple.withOpacity(0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: isSaving ? null : saveExpense,
                              child: isSaving
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                                    )
                                  : Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          widget.expense == null ? Icons.check_circle_rounded : Icons.save_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          widget.expense == null ? 'Save Expense Entry' : 'Update Expense Entry',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}
