import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'transfer_edit_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class TransferDetailsScreen extends StatefulWidget {
  final int transferId;

  const TransferDetailsScreen({super.key, required this.transferId});

  @override
  State<TransferDetailsScreen> createState() => _TransferDetailsScreenState();
}

class _TransferDetailsScreenState extends State<TransferDetailsScreen> {
  bool isLoading = true;
  Map<String, dynamic>? transferData;

  @override
  void initState() {
    super.initState();
    fetchTransferDetails();
  }

  Future<void> fetchTransferDetails() async {
    try {
      final res = await ApiService.get(
        '/admin/stock-transfers/${widget.transferId}',
      );
      if (res.statusCode == 200) {
        setState(() {
          transferData = jsonDecode(res.body)['stock_transfer'];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch details');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> updateStatus(String action) async {
    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );
    try {
      final res = await ApiService.post(
        '/admin/stock-transfers/${widget.transferId}/status',
        {'action': action},
      );
      Get.back(); // close loading

      if (res.statusCode == 200) {
        Get.snackbar('Success', 'Transfer status updated');
        fetchTransferDetails(); // Refresh
      } else {
        final err = jsonDecode(res.body);
        Get.snackbar('Error', err['error'] ?? 'Failed to update status');
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || transferData == null) {
      return Scaffold(
        drawer: AppDrawer(),
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            'Transfer Details',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Colors.white,
            ),
          ),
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
              onPressed: () => Get.back(),
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final items = transferData!['items'] as List<dynamic>? ?? [];
    final status = transferData!['status'];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Transfer ${transferData!['transfer_no']}',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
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
            onPressed: () => Get.back(),
          ),
        ),
        actions: [
          if (transferData!['status'] == 'draft')
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.white),
              onPressed: () async {
                final result = await Get.to(
                  () => TransferEditScreen(transferData: transferData!),
                );
                if (result == true) {
                  fetchTransferDetails();
                }
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.orange,
                      child: Icon(
                        Icons.swap_horiz,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Route',
                            style: TextStyle(color: Colors.grey),
                          ),
                          Text(
                            '${transferData!['from_warehouse']?['name']} ➔ ${transferData!['to_warehouse']?['name']}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Created: ${transferData!['created_at'].toString().split('T')[0]}',
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Status',
                          style: TextStyle(color: Colors.grey),
                        ),
                        Chip(
                          label: Text(
                            status.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          backgroundColor: status == 'draft'
                              ? Colors.grey
                              : (status == 'sent' ? Colors.blue : Colors.green),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Transfer Items',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (c, i) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final variant = item['product_variant'];
                  final name =
                      '${variant['product']?['name']} - ${variant['name']}';
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.grey.shade200,
                      child: Text('${index + 1}'),
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    trailing: Text(
                      'Qty: ${item['qty']}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: status == 'received'
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (status == 'draft')
                      updateStatus('send');
                    else if (status == 'sent')
                      updateStatus('receive');
                  },
                  icon: Icon(
                    status == 'draft' ? Icons.local_shipping : Icons.archive,
                    size: 28,
                  ),
                  label: Text(
                    status == 'draft' ? 'Send Transfer' : 'Receive Transfer',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: status == 'draft'
                        ? Colors.blue
                        : Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
