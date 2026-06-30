import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'import_edit_screen.dart';

class ImportDetailsScreen extends StatefulWidget {
  final int importId;

  const ImportDetailsScreen({super.key, required this.importId});

  @override
  State<ImportDetailsScreen> createState() => _ImportDetailsScreenState();
}

class _ImportDetailsScreenState extends State<ImportDetailsScreen> {
  bool isLoading = true;
  Map<String, dynamic>? importData;

  @override
  void initState() {
    super.initState();
    fetchImportDetails();
  }

  Future<void> fetchImportDetails() async {
    try {
      final res = await ApiService.get('/admin/imports/${widget.importId}');
      if (res.statusCode == 200) {
        setState(() {
          importData = jsonDecode(res.body)['import'];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch details');
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || importData == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Purchase Receipt')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final items = importData!['items'] as List<dynamic>? ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text('Purchase ${importData!['import_no']}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final result = await Get.to(() => ImportEditScreen(importData: importData!));
              if (result == true) {
                fetchImportDetails();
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.indigo,
                      child: Icon(Icons.local_shipping, color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Supplier', style: TextStyle(color: Colors.grey)),
                          Text(importData!['supplier']?['name'] ?? 'N/A', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text('Date: ${importData!['date']}'),
                          Text('Warehouse: ${importData!['warehouse']?['name'] ?? 'N/A'}'),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Total Cost', style: TextStyle(color: Colors.grey)),
                        Text('৳${importData!['total_cost']}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue.shade800)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text('Purchased Items', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (c, i) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return ListTile(
                    leading: CircleAvatar(backgroundColor: Colors.grey.shade200, child: Text('${index + 1}')),
                    title: Text(item['product']?['name'] ?? 'Unknown Product', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Qty: ${item['qty']} x ৳${item['unit_cost']}'),
                    trailing: Text('৳${item['total_cost']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
