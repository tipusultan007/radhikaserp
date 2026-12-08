import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:get/get.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class InvestmentFormScreen extends StatefulWidget {
  final Map<String, dynamic>? investment;
  const InvestmentFormScreen({super.key, this.investment});

  @override
  State<InvestmentFormScreen> createState() => _InvestmentFormScreenState();
}

class _InvestmentFormScreenState extends State<InvestmentFormScreen> {
  bool isLoading = true;
  bool isSaving = false;

  final _formKey = GlobalKey<FormState>();

  late TextEditingController dateController;
  late TextEditingController amountController;
  late TextEditingController nameController;
  late TextEditingController refController;
  late TextEditingController notesController;

  String selectedType = 'investment';
  int? selectedAccountId;
  List<dynamic> accounts = [];

  @override
  void initState() {
    super.initState();
    dateController = TextEditingController(text: widget.investment?['date'] ?? DateFormat('yyyy-MM-dd').format(DateTime.now()));
    amountController = TextEditingController(text: widget.investment?['amount']?.toString() ?? '');
    nameController = TextEditingController(text: widget.investment?['investor_name'] ?? '');
    refController = TextEditingController(text: widget.investment?['reference'] ?? '');
    notesController = TextEditingController(text: widget.investment?['notes'] ?? '');

    if (widget.investment != null) {
      selectedType = widget.investment!['type'];
      selectedAccountId = widget.investment!['payment_method'];
    }

    fetchFormData();
  }

  Future<void> fetchFormData() async {
    try {
      final response = await ApiService.get('/admin/investment-form-data');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          accounts = data['accounts'];
          // Ensure selectedAccountId is valid or reset to null
          if (selectedAccountId != null && !accounts.any((acc) => acc['id'] == selectedAccountId)) {
            selectedAccountId = null;
          }
        });
      } else {
        Get.snackbar('Error', 'Failed to load form data');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;
    if (selectedAccountId == null) {
      Get.snackbar('Error', 'Please select an account');
      return;
    }

    setState(() => isSaving = true);

    final payload = {
      'date': dateController.text,
      'type': selectedType,
      'amount': amountController.text,
      'payment_method': selectedAccountId,
      'investor_name': nameController.text,
      'reference': refController.text,
      'notes': notesController.text,
    };

    try {
      final response = widget.investment == null
          ? await ApiService.post('/admin/investments', payload)
          : await ApiService.put('/admin/investments/${widget.investment!['id']}', payload);

      if (response.statusCode == 200 || response.statusCode == 201) {
        Get.back();
        Get.snackbar('Success', 'Transaction saved successfully');
      } else {
        final data = jsonDecode(response.body);
        Get.snackbar('Error', data['message'] ?? 'Failed to save');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    } finally {
      setState(() => isSaving = false);
    }
  }

  Future<void> _selectDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(dateController.text) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        dateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.investment == null ? 'Add Transaction' : 'Edit Transaction',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
        ),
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
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            DropdownButtonFormField<String>(
                              value: selectedType,
                              decoration: const InputDecoration(labelText: 'Transaction Type', border: OutlineInputBorder()),
                              items: const [
                                DropdownMenuItem(value: 'investment', child: Text('Investment / Capital Intro')),
                                DropdownMenuItem(value: 'withdraw', child: Text('Withdrawal / Drawing')),
                              ],
                              onChanged: (val) => setState(() => selectedType = val!),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: dateController,
                              readOnly: true,
                              decoration: const InputDecoration(labelText: 'Date', border: OutlineInputBorder(), suffixIcon: Icon(Icons.calendar_today)),
                              onTap: _selectDate,
                              validator: (val) => val!.isEmpty ? 'Required' : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: amountController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(labelText: 'Amount', border: OutlineInputBorder(), prefixText: 'BDT '),
                              validator: (val) => val!.isEmpty ? 'Required' : null,
                            ),
                            const SizedBox(height: 16),
                            DropdownButtonFormField<int>(
                              value: selectedAccountId,
                              decoration: const InputDecoration(labelText: 'Paid Through Account', border: OutlineInputBorder()),
                              items: accounts.map<DropdownMenuItem<int>>((acc) {
                                return DropdownMenuItem<int>(
                                  value: acc['id'],
                                  child: Text(acc['name']),
                                );
                              }).toList(),
                              onChanged: (val) => setState(() => selectedAccountId = val),
                              validator: (val) => val == null ? 'Required' : null,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: nameController,
                              decoration: const InputDecoration(labelText: 'Investor Name (Optional)', border: OutlineInputBorder()),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: refController,
                              decoration: const InputDecoration(labelText: 'Reference (Optional)', border: OutlineInputBorder()),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: notesController,
                              maxLines: 3,
                              decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder()),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(fontSize: 18),
                      ),
                      onPressed: isSaving ? null : saveTransaction,
                      child: isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save Transaction'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
