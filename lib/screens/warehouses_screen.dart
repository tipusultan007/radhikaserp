import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';

class WarehousesScreen extends StatefulWidget {
  const WarehousesScreen({super.key});

  @override
  State<WarehousesScreen> createState() => _WarehousesScreenState();
}

class _WarehousesScreenState extends State<WarehousesScreen> {
  bool isLoading = true;
  List<dynamic> warehouses = [];

  @override
  void initState() {
    super.initState();
    fetchWarehouses();
  }

  Future<void> fetchWarehouses() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService.get('/admin/warehouses');
      if (response.statusCode == 200) {
        setState(() {
          warehouses = jsonDecode(response.body)['warehouses'];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch warehouses');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> saveWarehouse(Map<String, dynamic> data, {int? id}) async {
    try {
      final response = id == null
          ? await ApiService.post('/admin/warehouses', data)
          : await ApiService.put('/admin/warehouses/$id', data);
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back();
        fetchWarehouses();
        Get.snackbar('Success', 'Warehouse saved successfully');
      } else {
        Get.snackbar('Error', 'Failed to save warehouse');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    }
  }

  Future<void> deleteWarehouse(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this warehouse?'),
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
        final response = await ApiService.delete('/admin/warehouses/$id');
        if (response.statusCode == 200) {
          fetchWarehouses();
          Get.snackbar('Success', 'Warehouse deleted');
        } else {
          Get.snackbar('Error', 'Failed to delete warehouse');
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  void showWarehouseDialog({Map<String, dynamic>? warehouse}) {
    final nameController = TextEditingController(text: warehouse?['name']);
    final locationController = TextEditingController(text: warehouse?['location']);

    Get.dialog(
      AlertDialog(
        title: Text(warehouse == null ? 'Add Warehouse' : 'Edit Warehouse'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name')),
              TextField(controller: locationController, decoration: const InputDecoration(labelText: 'Location')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              saveWarehouse({
                'name': nameController.text,
                'location': locationController.text,
              }, id: warehouse?['id']);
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
      appBar: AppBar(title: const Text('Warehouses')),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : warehouses.isEmpty
          ? const Center(child: Text('No warehouses found.'))
          : ListView.builder(
              itemCount: warehouses.length,
              itemBuilder: (context, index) {
                final warehouse = warehouses[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.warehouse)),
                    title: Text(warehouse['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Location: ${warehouse['location'] ?? 'N/A'}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => showWarehouseDialog(warehouse: warehouse)),
                        IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteWarehouse(warehouse['id'])),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showWarehouseDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
