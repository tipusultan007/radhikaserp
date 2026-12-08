import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'expense_category_form_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class ExpenseCategoriesScreen extends StatefulWidget {
  const ExpenseCategoriesScreen({super.key});

  @override
  State<ExpenseCategoriesScreen> createState() => _ExpenseCategoriesScreenState();
}

class _ExpenseCategoriesScreenState extends State<ExpenseCategoriesScreen> {
  bool isLoading = true;
  bool isFetchingMore = false;
  List<dynamic> categories = [];
  ScrollController scrollController = ScrollController();
  int currentPage = 1;
  int lastPage = 1;
  List<dynamic> chartOfAccounts = [];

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
      final res = await ApiService.get('/admin/expense-categories/form-data');
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        chartOfAccounts = d['chart_of_accounts'] ?? [];
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    currentPage = 1;
    try {
      final res = await ApiService.get('/admin/expense-categories?page=$currentPage');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['categories'];
        setState(() {
          categories = data['data'] ?? [];
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch categories', backgroundColor: Colors.red.shade100);
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchMoreData() async {
    setState(() => isFetchingMore = true);
    currentPage++;
    try {
      final res = await ApiService.get('/admin/expense-categories?page=$currentPage');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['categories'];
        setState(() {
          categories.addAll(data['data'] ?? []);
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
        });
      }
    } finally {
      setState(() => isFetchingMore = false);
    }
  }

  Future<void> deleteCategory(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this category?'),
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
        final response = await ApiService.delete('/admin/expense-categories/$id');
        if (response.statusCode == 200) {
          fetchData();
          Get.snackbar('Success', 'Category deleted', backgroundColor: Colors.green.shade100);
        } else {
          final err = jsonDecode(response.body);
          Get.snackbar('Error', err['error'] ?? 'Failed to delete category', backgroundColor: Colors.red.shade100);
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed', backgroundColor: Colors.red.shade100);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Expense Categories', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: Colors.white),
            onPressed: () {
              if (Scaffold.maybeOf(context)?.hasDrawer ?? false) {
                Scaffold.of(context).openDrawer();
              } else {
                Get.back();
              }
            },
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : categories.isEmpty
              ? const Center(child: Text('No categories found', style: TextStyle(color: Colors.grey, fontSize: 16)))
              : ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: categories.length + (isFetchingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == categories.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final category = categories[index];
                    final bool isActive = category['status'] == 1 || category['status'] == true;
                    final coaName = category['chart_of_account']?['name'] ?? 'Not Mapped';

                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(12)),
                              child: Icon(Icons.category, color: Colors.purple.shade600),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(child: Text(category['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                                      if (!isActive)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(4)),
                                          child: Text('Inactive', style: TextStyle(fontSize: 10, color: Colors.red.shade900)),
                                        )
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('Code: ${category['code'] ?? '-'}', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                                  const SizedBox(height: 2),
                                  Text('COA: $coaName', style: TextStyle(color: Colors.blue.shade600, fontSize: 13)),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.blue), 
                                  onPressed: () async {
                                    bool? res = await Get.to(() => ExpenseCategoryFormScreen(category: category));
                                    if (res == true) fetchData();
                                  }
                                ),
                                IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteCategory(category['id'])),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          bool? res = await Get.to(() => const ExpenseCategoryFormScreen());
          if (res == true) fetchData();
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Add Category', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
