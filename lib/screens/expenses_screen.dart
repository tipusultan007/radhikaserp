import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  bool isLoading = true;
  bool isFetchingMore = false;
  List<dynamic> expenses = [];
  ScrollController scrollController = ScrollController();
  int currentPage = 1;
  int lastPage = 1;
  List<dynamic> categories = [];
  List<dynamic> paymentMethods = [];

  @override
  void initState() {
    super.initState();
    fetchData();
    scrollController.addListener(() {
      if (scrollController.position.pixels >= scrollController.position.maxScrollExtent - 200 &&
          !isFetchingMore &&
          currentPage < lastPage) {
        fetchMoreData();
      }
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    currentPage = 1;
    try {
      final formRes = await ApiService.get('/admin/expense-form-data');
      if (formRes.statusCode == 200) {
        final d = jsonDecode(formRes.body);
        categories = d['categories'] ?? [];
        paymentMethods = d['paymentMethods'] ?? [];
      }
      
      final res = await ApiService.get('/admin/expenses?page=$currentPage');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['expenses'];
        setState(() {
          expenses = data['data'] ?? [];
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch data');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchMoreData() async {
    setState(() => isFetchingMore = true);
    currentPage++;
    try {
      final res = await ApiService.get('/admin/expenses?page=$currentPage');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['expenses'];
        setState(() {
          expenses.addAll(data['data'] ?? []);
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
        });
      }
    } finally {
      setState(() => isFetchingMore = false);
    }
  }

  Future<void> saveExpense(Map<String, dynamic> data, {int? id}) async {
    try {
      final response = id == null
          ? await ApiService.post('/admin/expenses', data)
          : await ApiService.put('/admin/expenses/$id', data);
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back();
        fetchData();
        Get.snackbar('Success', 'Expense saved successfully');
      } else {
        Get.snackbar('Error', 'Failed to save expense');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    }
  }

  Future<void> deleteExpense(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this expense?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm) {
      try {
        final response = await ApiService.delete('/admin/expenses/$id');
        if (response.statusCode == 200) {
          fetchData();
          Get.snackbar('Success', 'Expense deleted');
        } else {
          Get.snackbar('Error', 'Failed to delete expense');
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  void showExpenseDialog({Map<String, dynamic>? expense}) {
    if (categories.isEmpty || paymentMethods.isEmpty) {
      Get.snackbar('Error', 'Form data not loaded');
      return;
    }

    final amountController = TextEditingController(text: expense?['amount']?.toString());
    final dateController = TextEditingController(text: expense?['date'] ?? DateTime.now().toString().split(' ')[0]);
    final referenceController = TextEditingController(text: expense?['reference'] ?? '');
    final notesController = TextEditingController(text: expense?['notes'] ?? '');
    
    int selectedCategoryId = expense?['expense_category_id'] ?? categories[0]['id'];
    int selectedPaymentMethodId = expense?['payment_method_id'] ?? paymentMethods[0]['id'];

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(expense == null ? 'Add Expense' : 'Edit Expense'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    value: selectedCategoryId,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: categories.map((c) => DropdownMenuItem<int>(value: c['id'], child: Text(c['name']))).toList(),
                    onChanged: (val) => setDialogState(() => selectedCategoryId = val!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: selectedPaymentMethodId,
                    decoration: const InputDecoration(labelText: 'Payment Method'),
                    items: paymentMethods.map((pm) => DropdownMenuItem<int>(value: pm['id'], child: Text(pm['name']))).toList(),
                    onChanged: (val) => setDialogState(() => selectedPaymentMethodId = val!),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: amountController, decoration: const InputDecoration(labelText: 'Amount (৳)'), keyboardType: TextInputType.number),
                  const SizedBox(height: 12),
                  TextField(controller: dateController, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
                  const SizedBox(height: 12),
                  TextField(controller: referenceController, decoration: const InputDecoration(labelText: 'Reference No')),
                  const SizedBox(height: 12),
                  TextField(controller: notesController, decoration: const InputDecoration(labelText: 'Notes')),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  saveExpense({
                    'expense_category_id': selectedCategoryId,
                    'payment_method_id': selectedPaymentMethodId,
                    'amount': amountController.text,
                    'date': dateController.text,
                    'reference': referenceController.text,
                    'notes': notesController.text,
                  }, id: expense?['id']);
                },
                child: const Text('Save'),
              ),
            ],
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Expenses')),
      body: Column(
        children: [
          Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : expenses.isEmpty
                      ? const Center(child: Text('No expenses found'))
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          itemCount: expenses.length + (isFetchingMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == expenses.length) {
                              return const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Center(child: CircularProgressIndicator()),
                              );
                            }
                            final expense = expenses[index];
                final catName = expense['category']?['name'] ?? 'Unknown Category';
                final payMethod = expense['payment_method']?['name'] ?? 'Unknown Method';

                return Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: Colors.redAccent,
                          child: Icon(Icons.account_balance_wallet, color: Colors.white),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(catName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(expense['date'], style: const TextStyle(color: Colors.grey)),
                                  const SizedBox(width: 12),
                                  const Icon(Icons.payment, size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(payMethod, style: const TextStyle(color: Colors.grey)),
                                ],
                              ),
                              if (expense['reference'] != null && expense['reference'].toString().isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text('Ref: ${expense['reference']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ]
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('-৳${expense['amount']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red)),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(icon: const Icon(Icons.edit, color: Colors.blue, size: 20), onPressed: () => showExpenseDialog(expense: expense), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                                const SizedBox(width: 8),
                                IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: () => deleteExpense(expense['id']), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                              ],
                            ),
                          ],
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => showExpenseDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
