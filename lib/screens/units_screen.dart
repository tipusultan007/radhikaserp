import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';

class UnitsScreen extends StatefulWidget {
  const UnitsScreen({super.key});

  @override
  State<UnitsScreen> createState() => _UnitsScreenState();
}

class _UnitsScreenState extends State<UnitsScreen> {
  bool isLoading = true;
  List<dynamic> units = [];

  @override
  void initState() {
    super.initState();
    fetchUnits();
  }

  Future<void> fetchUnits() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService.get('/admin/units');
      if (response.statusCode == 200) {
        setState(() {
          units = jsonDecode(response.body)['units'] ?? [];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch units');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> saveUnit(Map<String, dynamic> data, {int? id}) async {
    try {
      final response = id == null
          ? await ApiService.post('/admin/units', data)
          : await ApiService.put('/admin/units/$id', data);
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back();
        fetchUnits();
        Get.snackbar('Success', 'Unit saved');
      } else {
        Get.snackbar('Error', 'Failed to save unit');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    }
  }

  Future<void> deleteUnit(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Delete this unit?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(onPressed: () => Get.back(result: true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm) {
      try {
        final response = await ApiService.delete('/admin/units/$id');
        if (response.statusCode == 200) {
          fetchUnits();
          Get.snackbar('Success', 'Unit deleted');
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  void showUnitDialog({Map<String, dynamic>? unit}) {
    final nameController = TextEditingController(text: unit?['name']);
    final shortNameController = TextEditingController(text: unit?['short_name']);
    final multiplierController = TextEditingController(text: unit?['multiplier']?.toString() ?? '1');
    
    int? parentId = unit?['parent_id'];
    bool statusValue = unit == null ? true : (unit['status'] == 1 || unit['status'] == true);

    // List of units for parent selection excluding self
    final parentUnits = units.where((u) => u['id'] != unit?['id']).toList();

    Get.dialog(
      StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(unit == null ? 'Add Unit' : 'Edit Unit'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name (e.g. Kilogram)')),
                  const SizedBox(height: 12),
                  TextField(controller: shortNameController, decoration: const InputDecoration(labelText: 'Short Name (e.g. kg)')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: parentId,
                    decoration: const InputDecoration(labelText: 'Parent Unit (Optional)'),
                    items: [
                      const DropdownMenuItem<int>(value: null, child: Text('None (Base Unit)')),
                      ...parentUnits.map((u) => DropdownMenuItem<int>(
                        value: u['id'], 
                        child: Text('${u['name']} (${u['short_name']})')
                      )),
                    ],
                    onChanged: (val) => setState(() => parentId = val),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: multiplierController, decoration: const InputDecoration(labelText: 'Multiplier'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Active Status'),
                    value: statusValue,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) => setState(() => statusValue = val),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  saveUnit({
                    'name': nameController.text,
                    'short_name': shortNameController.text,
                    'parent_id': parentId,
                    'multiplier': double.tryParse(multiplierController.text) ?? 1,
                    'status': statusValue ? 1 : 0,
                  }, id: unit?['id']);
                },
                child: const Text('Save'),
              ),
            ],
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Units Management')),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : units.isEmpty
          ? const Center(child: Text('No units found.'))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: units.length,
              itemBuilder: (context, index) {
                final unit = units[index];
                final isActive = unit['status'] == 1 || unit['status'] == true;
                final parent = unit['parent'];

                return Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isActive ? Colors.deepPurpleAccent : Colors.grey,
                      child: const Icon(Icons.scale, color: Colors.white),
                    ),
                    title: Text('${unit['name']} (${unit['short_name']})', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Multiplier: ${unit['multiplier']}'),
                        if (parent != null)
                          Text('Parent: ${parent['name']} (${parent['short_name']})', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => showUnitDialog(unit: unit)),
                        IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteUnit(unit['id'])),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showUnitDialog(),
        backgroundColor: Colors.deepPurpleAccent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
