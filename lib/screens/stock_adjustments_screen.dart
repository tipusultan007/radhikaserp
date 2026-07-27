import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'adjustment_create_screen.dart';
import 'adjustment_edit_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class StockAdjustmentsScreen extends StatefulWidget {
  const StockAdjustmentsScreen({super.key});

  @override
  State<StockAdjustmentsScreen> createState() => _StockAdjustmentsScreenState();
}

class _StockAdjustmentsScreenState extends State<StockAdjustmentsScreen> {
  bool isLoading = true;
  List<dynamic> allAdjustments = [];
  List<dynamic> filteredAdjustments = [];
  bool isFetchingMore = false;
  ScrollController scrollController = ScrollController();
  int currentPage = 1;
  int lastPage = 1;

  String selectedStatus = 'all';

  @override
  void initState() {
    super.initState();
    fetchAdjustments();
    scrollController.addListener(() {
      if (scrollController.position.pixels >= scrollController.position.maxScrollExtent - 200 &&
          !isFetchingMore &&
          currentPage < lastPage) {
        fetchMoreAdjustments();
      }
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  Future<void> fetchAdjustments() async {
    setState(() => isLoading = true);
    currentPage = 1;
    try {
      final response = await ApiService.get('/admin/stock-adjustments?page=$currentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['adjustments'];
        setState(() {
          allAdjustments = data['data'] ?? [];
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
          applyFilters();
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch adjustments');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchMoreAdjustments() async {
    setState(() => isFetchingMore = true);
    currentPage++;
    try {
      final response = await ApiService.get('/admin/stock-adjustments?page=$currentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['adjustments'];
        setState(() {
          allAdjustments.addAll(data['data'] ?? []);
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
      filteredAdjustments = allAdjustments.where((a) {
        return selectedStatus == 'all' || a['status'] == selectedStatus;
      }).toList();
    });
  }

  Future<void> updateStatus(int id, String action) async {
    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
    try {
      final res = await ApiService.post('/admin/stock-adjustments/$id/status', {'action': action});
      Get.back(); // close loading

      if (res.statusCode == 200) {
        Get.snackbar('Success', 'Adjustment $action\d successfully');
        fetchAdjustments();
      } else {
        final err = jsonDecode(res.body);
        Get.snackbar('Error', err['error'] ?? 'Failed to update adjustment');
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Stock Adjustments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
                const Expanded(flex: 1, child: Text('Filter Status:', style: TextStyle(fontWeight: FontWeight.bold))),
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<String>(
                    value: selectedStatus,
                    decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0)),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('All Status')),
                      DropdownMenuItem(value: 'pending', child: Text('Pending')),
                      DropdownMenuItem(value: 'approved', child: Text('Approved')),
                      DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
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
              : filteredAdjustments.isEmpty
                ? const Center(child: Text('No stock adjustments found.'))
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(8),
                    itemCount: filteredAdjustments.length + (isFetchingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == filteredAdjustments.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final adjustment = filteredAdjustments[index];
                      final status = adjustment['status'];
                      final type = adjustment['type'];
                      final batch = adjustment['batch'];
                      final variant = adjustment['product_variant'];

                      final name = variant != null 
                        ? '${variant['product']?['name']} - ${variant['name']} (${variant['unit_qty']} ${variant['unit']?['short_name']})'
                        : 'Unknown Product';

                      return Card(
                        elevation: 2,
                        shadowColor: Colors.black12,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header Row
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: type == 'add' ? Colors.green.shade50 : Colors.red.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(type == 'add' ? Icons.add_circle : Icons.remove_circle, 
                                      color: type == 'add' ? Colors.green : Colors.red, size: 24),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            const Icon(Icons.inventory_2_outlined, size: 14, color: Colors.grey),
                                            const SizedBox(width: 4),
                                            Text('Batch: ${batch?['batch_no'] ?? 'N/A'}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: status == 'pending' ? Colors.orange.shade100 : (status == 'approved' ? Colors.green.shade100 : Colors.red.shade100),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      status.toUpperCase(),
                                      style: TextStyle(
                                        color: status == 'pending' ? Colors.orange.shade800 : (status == 'approved' ? Colors.green.shade800 : Colors.red.shade800),
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Body
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text('Reason', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                        const SizedBox(height: 2),
                                        Text(adjustment['reason'] ?? 'N/A', style: const TextStyle(color: Colors.black87, fontSize: 14)),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text('Adj. Qty', style: TextStyle(color: Colors.grey, fontSize: 12)),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${type == 'add' ? '+' : '-'}${adjustment['qty']}', 
                                        style: TextStyle(
                                          color: type == 'add' ? Colors.green : Colors.red,
                                          fontWeight: FontWeight.bold, 
                                          fontSize: 16
                                        )
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (status == 'pending') ...[
                              const Divider(height: 1, thickness: 1),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => updateStatus(adjustment['id'], 'reject'),
                                        icon: const Icon(Icons.close, size: 18, color: Colors.red),
                                        label: const Text('Reject', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                                        style: OutlinedButton.styleFrom(
                                          side: BorderSide(color: Colors.red.shade200),
                                          foregroundColor: Colors.red,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => updateStatus(adjustment['id'], 'approve'),
                                        icon: const Icon(Icons.check, size: 18),
                                        label: const Text('Approve', style: TextStyle(fontWeight: FontWeight.bold)),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.green.shade600,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.blue.shade100),
                                      ),
                                      child: IconButton(
                                        onPressed: () async {
                                          final result = await Get.to(() => AdjustmentEditScreen(adjustmentData: adjustment));
                                          if (result == true) fetchAdjustments();
                                        },
                                        icon: Icon(Icons.edit_outlined, color: Colors.blue.shade700, size: 20),
                                        padding: const EdgeInsets.all(12),
                                        constraints: const BoxConstraints(),
                                        tooltip: 'Edit',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ]
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Get.to(() => const AdjustmentCreateScreen())?.then((res) {
            if (res == true) fetchAdjustments();
          });
        },
        icon: const Icon(Icons.add),
        label: const Text('New Adjustment'),
      ),
    );
  }
}
