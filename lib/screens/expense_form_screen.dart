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
      selectedCategoryId = int.tryParse(
        e['expense_category_id']?.toString() ?? '',
      );
      selectedPaymentMethodId = int.tryParse(
        e['payment_method_id']?.toString() ?? '',
      );
      amountController.text = e['amount']?.toString() ?? '';
      notesController.text = e['notes'] ?? '';
      referenceController.text = e['reference'] ?? '';
      if (e['date'] != null) {
        selectedDate =
            DateTime.tryParse(e['date'].toString()) ?? DateTime.now();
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
          paymentMethods =
              data['paymentMethods'] ?? data['payment_methods'] ?? [];

          if (widget.expense == null) {
            if (categories.isNotEmpty) {
              selectedCategoryId = int.tryParse(
                categories.first['id'].toString(),
              );
            }
            if (paymentMethods.isNotEmpty) {
              selectedPaymentMethodId = int.tryParse(
                paymentMethods.first['id'].toString(),
              );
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
          : await ApiService.put(
              '/admin/expenses/${widget.expense!['id']}',
              data,
            );

      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back(result: true);
        Get.snackbar(
          'Success',
          widget.expense == null
              ? 'Expense recorded successfully'
              : 'Expense updated successfully',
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

  void _showCategoryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.65,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.purple.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.category_rounded,
                            color: Colors.purple.shade700,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Select Category',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: categories.length,
                  separatorBuilder: (c, i) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = categories[index];
                    final id = int.tryParse(item['id'].toString());
                    final isSelected = (id == selectedCategoryId);
                    final name = item['name']?.toString() ?? 'Category';
                    final code = item['code']?.toString();

                    return InkWell(
                      onTap: () {
                        setState(() => selectedCategoryId = id);
                        Navigator.pop(context);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.purple.shade50
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? Colors.purple.shade300
                                : Colors.grey.shade200,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.purple.shade700
                                    : Colors.grey.shade200,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.label_important_outline_rounded,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.grey.shade600,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: TextStyle(
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w600,
                                      fontSize: 15,
                                      color: isSelected
                                          ? Colors.purple.shade900
                                          : const Color(0xFF1E293B),
                                    ),
                                  ),
                                  if (code != null && code.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      'CODE: $code',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isSelected
                                            ? Colors.purple.shade700
                                            : Colors.grey.shade500,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check_circle_rounded,
                                color: Colors.purple.shade700,
                                size: 22,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPaymentMethodPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.65,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Colors.teal.shade700,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Select Payment Account',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: paymentMethods.length,
                  separatorBuilder: (c, i) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = paymentMethods[index];
                    final id = int.tryParse(item['id'].toString());
                    final isSelected = (id == selectedPaymentMethodId);
                    final name = item['name']?.toString() ?? 'Account';
                    final type =
                        item['type']?.toString().toUpperCase() ?? 'PAYMENT';

                    final isCash = name.toLowerCase().contains('cash');
                    final isBank =
                        name.toLowerCase().contains('bank') ||
                        name.toLowerCase().contains('sebl') ||
                        name.toLowerCase().contains('dbbl');

                    return InkWell(
                      onTap: () {
                        setState(() => selectedPaymentMethodId = id);
                        Navigator.pop(context);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.teal.shade50
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? Colors.teal.shade400
                                : Colors.grey.shade200,
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.teal.shade700
                                    : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                isCash
                                    ? Icons.payments_outlined
                                    : isBank
                                    ? Icons.account_balance_outlined
                                    : Icons.mobile_friendly_rounded,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.grey.shade700,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: TextStyle(
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.w600,
                                      fontSize: 15,
                                      color: isSelected
                                          ? Colors.teal.shade900
                                          : const Color(0xFF1E293B),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.teal.shade100
                                          : Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      isCash
                                          ? 'CASH ACCOUNT'
                                          : isBank
                                          ? 'BANK ACCOUNT'
                                          : 'MOBILE BANKING',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: isSelected
                                            ? Colors.teal.shade800
                                            : Colors.grey.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check_circle_rounded,
                                color: Colors.teal.shade700,
                                size: 22,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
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
      labelStyle: TextStyle(
        color: Colors.grey.shade700,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Padding(
        padding: const EdgeInsets.only(left: 12, right: 8),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (iconColor ?? Colors.blue).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            prefixIcon,
            color: iconColor ?? Colors.blue.shade700,
            size: 18,
          ),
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
    );
  }

  Widget _buildSelectorTile({
    required String label,
    required String valueText,
    required IconData prefixIcon,
    required Color accentColor,
    required VoidCallback onTap,
    required bool hasError,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: hasError ? Colors.red.shade400 : Colors.grey.shade200,
                width: hasError ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(prefixIcon, color: accentColor, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        valueText,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.unfold_more_rounded,
                    size: 16,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 4),
            child: Text(
              'Selection required',
              style: TextStyle(color: Colors.red.shade700, fontSize: 12),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleText = widget.expense == null
        ? 'Record New Expense'
        : 'Edit Expense Entry';

    final selectedCategory = categories.firstWhere(
      (c) => int.tryParse(c['id'].toString()) == selectedCategoryId,
      orElse: () => null,
    );
    final selectedCategoryName = selectedCategory != null
        ? (selectedCategory['name']?.toString() ?? 'Select Category')
        : 'Select Category';

    final selectedPayment = paymentMethods.firstWhere(
      (p) => int.tryParse(p['id'].toString()) == selectedPaymentMethodId,
      orElse: () => null,
    );
    final selectedPaymentName = selectedPayment != null
        ? (selectedPayment['name']?.toString() ?? 'Select Account')
        : 'Select Account';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          titleText,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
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
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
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
                                colors: [
                                  Colors.purple.shade700,
                                  Colors.indigo.shade800,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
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
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.calendar_today_rounded,
                                              size: 12,
                                              color: Colors.white,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              DateFormat(
                                                'dd MMM yyyy',
                                              ).format(selectedDate),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                              ),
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
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                  decoration: const InputDecoration(
                                    hintText: '0.00',
                                    hintStyle: TextStyle(color: Colors.white38),
                                    prefixText: '৳ ',
                                    prefixStyle: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.amber,
                                    ),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                  validator: (val) {
                                    if (val == null || val.trim().isEmpty)
                                      return 'Amount is required';
                                    if (double.tryParse(val.trim()) == null)
                                      return 'Enter a valid amount';
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Custom Category Selector Tile
                          FormField<int>(
                            initialValue: selectedCategoryId,
                            validator: (val) => selectedCategoryId == null
                                ? 'Please select a category'
                                : null,
                            builder: (state) {
                              return _buildSelectorTile(
                                label: 'Expense Category *',
                                valueText: selectedCategoryName,
                                prefixIcon: Icons.category_rounded,
                                accentColor: Colors.purple,
                                onTap: _showCategoryPicker,
                                hasError: state.hasError,
                              );
                            },
                          ),

                          const SizedBox(height: 14),

                          // Custom Payment Account Selector Tile
                          FormField<int>(
                            initialValue: selectedPaymentMethodId,
                            validator: (val) => selectedPaymentMethodId == null
                                ? 'Please select a payment method'
                                : null,
                            builder: (state) {
                              return _buildSelectorTile(
                                label: 'Payment Account (Cash/Bank/Mobile) *',
                                valueText: selectedPaymentName,
                                prefixIcon:
                                    Icons.account_balance_wallet_rounded,
                                accentColor: Colors.teal,
                                onTap: _showPaymentMethodPicker,
                                hasError: state.hasError,
                              );
                            },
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
                                colors: [
                                  Colors.purple.shade700,
                                  Colors.indigo.shade800,
                                ],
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
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: isSaving ? null : saveExpense,
                              child: isSaving
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          widget.expense == null
                                              ? Icons.check_circle_rounded
                                              : Icons.save_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          widget.expense == null
                                              ? 'Save Expense Entry'
                                              : 'Update Expense Entry',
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
