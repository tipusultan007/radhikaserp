import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'expense_form_screen.dart';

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
  
  // Filters
  DateTime? startDate;
  DateTime? endDate;
  int? filterCategoryId;

  @override
  void initState() {
    super.initState();
    fetchFormData();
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

  Future<void> fetchFormData() async {
    try {
      final formRes = await ApiService.get('/admin/expense-form-data');
      if (formRes.statusCode == 200) {
        final d = jsonDecode(formRes.body);
        setState(() {
          categories = d['categories'] ?? [];
        });
      }
    } catch (e) {
      debugPrint("Failed to fetch categories for filter");
    }
  }

  String _buildQueryString(int page) {
    String query = '/admin/expenses?page=$page';
    if (startDate != null) {
      query += '&start_date=${DateFormat('yyyy-MM-dd').format(startDate!)}';
    }
    if (endDate != null) {
      query += '&end_date=${DateFormat('yyyy-MM-dd').format(endDate!)}';
    }
    if (filterCategoryId != null) {
      query += '&category_id=$filterCategoryId';
    }
    return query;
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    currentPage = 1;
    try {
      final res = await ApiService.get(_buildQueryString(currentPage));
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
      final res = await ApiService.get(_buildQueryString(currentPage));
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
          Get.snackbar('Success', 'Expense deleted', backgroundColor: Colors.green.shade100);
        } else {
          Get.snackbar('Error', 'Failed to delete expense', backgroundColor: Colors.red.shade100);
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed', backgroundColor: Colors.red.shade100);
      }
    }
  }

  Future<void> selectDateRange() async {
    DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: startDate != null && endDate != null
          ? DateTimeRange(start: startDate!, end: endDate!)
          : null,
    );
    if (picked != null) {
      setState(() {
        startDate = picked.start;
        endDate = picked.end;
      });
      fetchData();
    }
  }

  void clearFilters() {
    setState(() {
      startDate = null;
      endDate = null;
      filterCategoryId = null;
    });
    fetchData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Expenses', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: fetchData,
          )
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : expenses.isEmpty
                      ? const Center(child: Text('No expenses found', style: TextStyle(color: Colors.grey, fontSize: 16)))
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                                      child: Icon(Icons.account_balance_wallet, color: Colors.red.shade400),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(catName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                                              const SizedBox(width: 4),
                                              Text(expense['date'], style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                                              const SizedBox(width: 12),
                                              const Icon(Icons.payment, size: 14, color: Colors.grey),
                                              const SizedBox(width: 4),
                                              Text(payMethod, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                                            ],
                                          ),
                                          if (expense['reference'] != null && expense['reference'].toString().isNotEmpty) ...[
                                            const SizedBox(height: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(4)),
                                              child: Text('Ref: ${expense['reference']}', style: TextStyle(fontSize: 12, color: Colors.grey.shade800)),
                                            ),
                                          ]
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text('৳${expense['amount']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red)),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.edit, color: Colors.blue, size: 20), 
                                              onPressed: () async {
                                                bool? res = await Get.to(() => ExpenseFormScreen(expense: expense));
                                                if (res == true) fetchData();
                                              }, 
                                              padding: EdgeInsets.zero, 
                                              constraints: const BoxConstraints()
                                            ),
                                            const SizedBox(width: 16),
                                            IconButton(
                                              icon: const Icon(Icons.delete, color: Colors.red, size: 20), 
                                              onPressed: () => deleteExpense(expense['id']), 
                                              padding: EdgeInsets.zero, 
                                              constraints: const BoxConstraints()
                                            ),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          bool? res = await Get.to(() => const ExpenseFormScreen());
          if (res == true) fetchData();
        },
        backgroundColor: Colors.purple.shade700,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Expense', style: TextStyle(color: Colors.white)),
      ),
    );
  }

  Widget _buildFilterBar() {
    bool hasFilters = startDate != null || filterCategoryId != null;
    
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: selectDateRange,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          startDate != null && endDate != null
                              ? '${DateFormat('MMM d').format(startDate!)} - ${DateFormat('MMM d').format(endDate!)}'
                              : 'Select Date Range',
                          style: TextStyle(color: startDate != null ? Colors.black87 : Colors.grey.shade600, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Icon(Icons.calendar_month, size: 18, color: Colors.grey),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 44, // Match height
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      isExpanded: true,
                      value: filterCategoryId,
                      hint: Text('All Categories', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                      items: [
                        const DropdownMenuItem<int>(value: null, child: Text('All Categories', style: TextStyle(fontSize: 13))),
                        ...categories.map((c) => DropdownMenuItem<int>(
                              value: c['id'],
                              child: Text(c['name'], style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis),
                            )),
                      ],
                      onChanged: (val) {
                        setState(() => filterCategoryId = val);
                        fetchData();
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (hasFilters) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: clearFilters, 
                  icon: const Icon(Icons.clear, size: 16, color: Colors.red), 
                  label: const Text('Clear Filters', style: TextStyle(color: Colors.red, fontSize: 13)),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                )
              ],
            )
          ]
        ],
      ),
    );
  }
}
