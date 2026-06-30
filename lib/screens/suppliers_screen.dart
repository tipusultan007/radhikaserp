import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  bool isLoading = true;
  List<dynamic> suppliers = [];

  @override
  void initState() {
    super.initState();
    fetchSuppliers();
  }

  Future<void> fetchSuppliers() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService.get('/admin/suppliers');
      if (response.statusCode == 200) {
        setState(() {
          suppliers = jsonDecode(response.body)['suppliers'];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch suppliers');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> saveSupplier(Map<String, dynamic> data, {int? id}) async {
    try {
      final response = id == null
          ? await ApiService.post('/admin/suppliers', data)
          : await ApiService.put('/admin/suppliers/$id', data);
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back();
        fetchSuppliers();
        Get.snackbar('Success', 'Supplier saved successfully');
      } else {
        Get.snackbar('Error', 'Failed to save supplier');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    }
  }

  Future<void> deleteSupplier(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this supplier?'),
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
        final response = await ApiService.delete('/admin/suppliers/$id');
        if (response.statusCode == 200) {
          fetchSuppliers();
          Get.snackbar('Success', 'Supplier deleted');
        } else {
          Get.snackbar('Error', 'Failed to delete supplier');
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  void showSupplierDialog({Map<String, dynamic>? supplier}) {
    final nameController = TextEditingController(text: supplier?['name']);
    final phoneController = TextEditingController(text: supplier?['phone']);
    final addressController = TextEditingController(text: supplier?['address']);

    Get.dialog(
      AlertDialog(
        title: Text(supplier == null ? 'Add Supplier' : 'Edit Supplier'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name')),
              TextField(controller: phoneController, decoration: const InputDecoration(labelText: 'Phone')),
              TextField(controller: addressController, decoration: const InputDecoration(labelText: 'Address')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              saveSupplier({
                'name': nameController.text,
                'phone': phoneController.text,
                'address': addressController.text,
              }, id: supplier?['id']);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Suppliers')),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : suppliers.isEmpty
          ? const Center(child: Text('No suppliers found.'))
          : ListView.builder(
              itemCount: suppliers.length,
              itemBuilder: (context, index) {
                final supplier = suppliers[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.business)),
                    title: Text(supplier['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Phone: ${supplier['phone'] ?? 'N/A'}\nPayable: ৳${supplier['total_payable'] ?? '0.00'}'),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => showSupplierDialog(supplier: supplier)),
                        IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteSupplier(supplier['id'])),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showSupplierDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
