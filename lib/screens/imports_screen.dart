import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'import_create_screen.dart';
import 'import_details_screen.dart';

class ImportsScreen extends StatefulWidget {
  const ImportsScreen({super.key});

  @override
  State<ImportsScreen> createState() => _ImportsScreenState();
}

class _ImportsScreenState extends State<ImportsScreen> {
  bool isLoading = true;
  List<dynamic> imports = [];

  @override
  void initState() {
    super.initState();
    fetchImports();
  }

  Future<void> fetchImports() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService.get('/admin/imports');
      if (response.statusCode == 200) {
        setState(() {
          imports = jsonDecode(response.body)['imports'];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch purchases');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> deleteImport(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Reversal'),
        content: const Text('Are you sure you want to reverse and delete this purchase? This will remove the inventory batches and revert the accounting journals.'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Reverse & Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm) {
      try {
        final response = await ApiService.delete('/admin/imports/$id');
        if (response.statusCode == 200) {
          fetchImports();
          Get.snackbar('Success', 'Purchase reversed and deleted');
        } else {
          final err = jsonDecode(response.body);
          Get.snackbar('Error', err['error'] ?? 'Failed to delete purchase. Ensure stock is not consumed.');
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Purchases (Imports)')),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : imports.isEmpty
          ? const Center(child: Text('No purchases found.'))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: imports.length,
              itemBuilder: (context, index) {
                final importData = imports[index];
                return Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      Get.to(() => ImportDetailsScreen(importId: importData['id']));
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Colors.indigo,
                            child: Icon(Icons.local_shipping, color: Colors.white),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(importData['import_no'] ?? 'IMP', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.business, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(importData['supplier']?['name'] ?? 'N/A', style: const TextStyle(color: Colors.grey)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(importData['date'], style: const TextStyle(color: Colors.grey)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('৳${importData['total_cost']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.indigo)),
                              const SizedBox(height: 4),
                              IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: () => deleteImport(importData['id']), padding: EdgeInsets.zero, constraints: const BoxConstraints()),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Get.to(() => const ImportCreateScreen())?.then((res) {
            if (res == true) fetchImports();
          });
        },
        icon: const Icon(Icons.add),
        label: const Text('New Purchase'),
      ),
    );
  }
}
