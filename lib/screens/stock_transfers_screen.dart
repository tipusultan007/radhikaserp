import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'transfer_create_screen.dart';
import 'transfer_details_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class StockTransfersScreen extends StatefulWidget {
  const StockTransfersScreen({super.key});

  @override
  State<StockTransfersScreen> createState() => _StockTransfersScreenState();
}

class _StockTransfersScreenState extends State<StockTransfersScreen> {
  bool isLoading = true;
  List<dynamic> allTransfers = [];
  List<dynamic> filteredTransfers = [];
  bool isFetchingMore = false;
  ScrollController scrollController = ScrollController();
  int currentPage = 1;
  int lastPage = 1;

  TextEditingController searchCtrl = TextEditingController();
  String selectedStatus = 'all';

  @override
  void initState() {
    super.initState();
    fetchTransfers();
    scrollController.addListener(() {
      if (scrollController.position.pixels >= scrollController.position.maxScrollExtent - 200 &&
          !isFetchingMore &&
          currentPage < lastPage) {
        fetchMoreTransfers();
      }
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  Future<void> fetchTransfers() async {
    setState(() => isLoading = true);
    currentPage = 1;
    try {
      final response = await ApiService.get('/admin/stock-transfers?page=$currentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['stock_transfers'];
        setState(() {
          allTransfers = data['data'] ?? [];
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
          applyFilters();
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch transfers');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchMoreTransfers() async {
    setState(() => isFetchingMore = true);
    currentPage++;
    try {
      final response = await ApiService.get('/admin/stock-transfers?page=$currentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['stock_transfers'];
        setState(() {
          allTransfers.addAll(data['data'] ?? []);
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
          applyFilters();
        });
      }
    } finally {
      setState(() => isFetchingMore = false);
    }
  }

  void applyFilters() {
    setState(() {
      filteredTransfers = allTransfers.where((t) {
        final matchSearch = (t['transfer_no'] ?? '').toString().toLowerCase().contains(searchCtrl.text.toLowerCase());
        final matchStatus = selectedStatus == 'all' || t['status'] == selectedStatus;
        return matchSearch && matchStatus;
      }).toList();
    });
  }

  Future<void> deleteTransfer(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this draft transfer?'),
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
        final response = await ApiService.delete('/admin/stock-transfers/$id');
        if (response.statusCode == 200) {
          fetchTransfers();
          Get.snackbar('Success', 'Transfer deleted');
        } else {
          Get.snackbar('Error', 'Failed to delete transfer');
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
        title: const Text('Stock Transfers', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8.0),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: searchCtrl,
                    decoration: InputDecoration(
                      hintText: 'Search Transfer No...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                    ),
                    onChanged: (v) => applyFilters(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    value: selectedStatus,
                    decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0)),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('All Status')),
                      DropdownMenuItem(value: 'draft', child: Text('Draft')),
                      DropdownMenuItem(value: 'sent', child: Text('Sent')),
                      DropdownMenuItem(value: 'received', child: Text('Received')),
                    ],
                    onChanged: (val) {
                      setState(() => selectedStatus = val!);
                      applyFilters();
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredTransfers.isEmpty
                ? const Center(child: Text('No stock transfers found.'))
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(8),
                    itemCount: filteredTransfers.length + (isFetchingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == filteredTransfers.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final transfer = filteredTransfers[index];
                      final status = transfer['status'];
                      
                      double totalWeight = 0;
                      Map<String, double> unitTotals = {};
                      for (var item in transfer['items'] ?? []) {
                        final variant = item['product_variant'];
                        if (variant != null) {
                          final qty = double.tryParse(item['qty'].toString()) ?? 0;
                          final unitQty = double.tryParse(variant['unit_qty'].toString()) ?? 0;
                          final unitType = variant['unit']?['short_name'] ?? '';

                          totalWeight += (qty * unitQty);
                          unitTotals[unitType] = (unitTotals[unitType] ?? 0) + qty;
                        }
                      }
                      String totalsString = unitTotals.entries.map((e) => 'Total ${e.value.toStringAsFixed(0)} ${e.key}').join(', ');
                      if (totalsString.isEmpty) totalsString = 'No items';
                      String weightString = 'Total ${totalWeight.toStringAsFixed(2)}kg';

                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            Get.to(() => TransferDetailsScreen(transferId: transfer['id']))?.then((_) => fetchTransfers());
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  backgroundColor: Colors.orange,
                                  child: Icon(Icons.swap_horiz, color: Colors.white),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(transfer['transfer_no'] ?? 'TRF', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                      const SizedBox(height: 4),
                                      Text('${transfer['from_warehouse']?['name']} ➔ ${transfer['to_warehouse']?['name']}', style: const TextStyle(color: Colors.grey)),
                                      const SizedBox(height: 4),
                                      Text('$totalsString, $weightString', style: const TextStyle(fontSize: 12, color: Colors.blueGrey, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Chip(
                                      label: Text(status.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                      backgroundColor: status == 'draft' ? Colors.grey : (status == 'sent' ? Colors.blue : Colors.green),
                                      padding: EdgeInsets.zero,
                                    ),
                                    if (status == 'draft')
                                      IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: () => deleteTransfer(transfer['id']), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Get.to(() => const TransferCreateScreen())?.then((res) {
            if (res == true) fetchTransfers();
          });
        },
        icon: const Icon(Icons.add),
        label: const Text('New Transfer'),
      ),
    );
  }
}
