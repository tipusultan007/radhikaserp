import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'investment_form_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class InvestmentsScreen extends StatefulWidget {
  const InvestmentsScreen({super.key});

  @override
  State<InvestmentsScreen> createState() => _InvestmentsScreenState();
}

class _InvestmentsScreenState extends State<InvestmentsScreen> {
  bool isLoading = true;
  List<dynamic> investments = [];
  int currentPage = 1;
  int lastPage = 1;
  bool isPaginating = false;

  @override
  void initState() {
    super.initState();
    fetchInvestments();
  }

  Future<void> fetchInvestments({bool loadMore = false}) async {
    if (loadMore) {
      if (currentPage >= lastPage) return;
      setState(() => isPaginating = true);
      currentPage++;
    } else {
      setState(() => isLoading = true);
      currentPage = 1;
      investments.clear();
    }

    try {
      final response = await ApiService.get('/admin/investments?page=$currentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          if (loadMore) {
            investments.addAll(data['data']);
          } else {
            investments = data['data'];
          }
          lastPage = data['last_page'] ?? 1;
        });
      } else {
        Get.snackbar('Error', 'Failed to fetch investments');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    } finally {
      setState(() {
        isLoading = false;
        isPaginating = false;
      });
    }
  }

  Future<void> deleteInvestment(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this transaction?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(onPressed: () => Get.back(result: true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm) {
      try {
        final response = await ApiService.delete('/admin/investments/$id');
        if (response.statusCode == 200) {
          fetchInvestments();
          Get.snackbar('Success', 'Transaction deleted successfully');
        } else {
          Get.snackbar('Error', 'Failed to delete transaction');
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      appBar: AppBar(
        title: const Text('Investments & Withdrawals', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: fetchInvestments,
          )
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : investments.isEmpty
              ? const Center(child: Text('No transactions found.'))
              : NotificationListener<ScrollNotification>(
                  onNotification: (ScrollNotification scrollInfo) {
                    if (!isPaginating && scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
                      fetchInvestments(loadMore: true);
                    }
                    return false;
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: investments.length + (isPaginating ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == investments.length) {
                        return const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()));
                      }

                      final item = investments[index];
                      final isInvestment = item['type'] == 'investment';
                      
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: isInvestment ? Colors.green.shade100 : Colors.red.shade100,
                                child: Icon(
                                  isInvestment ? Icons.arrow_downward : Icons.arrow_upward,
                                  color: isInvestment ? Colors.green : Colors.red,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isInvestment ? 'Investment' : 'Withdrawal',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'BDT ${item['amount']}',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: isInvestment ? Colors.green : Colors.red,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text('Account: ${item['account']?['name'] ?? 'N/A'}', style: const TextStyle(fontSize: 12)),
                                    if (item['investor_name'] != null)
                                      Text('Name: ${item['investor_name']}', style: const TextStyle(fontSize: 12)),
                                    Text('Date: ${item['date']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  ],
                                ),
                              ),
                              PopupMenuButton(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    Get.to(() => InvestmentFormScreen(investment: item))?.then((_) => fetchInvestments());
                                  } else if (value == 'delete') {
                                    deleteInvestment(item['id']);
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Get.to(() => const InvestmentFormScreen())?.then((_) => fetchInvestments());
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Transaction', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 3,
      ),
    );
  }
}
