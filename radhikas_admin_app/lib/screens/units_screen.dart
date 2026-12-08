import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(unit == null ? 'Add Unit' : 'Edit Unit', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name (e.g. Kilogram)')),
                  const SizedBox(height: 12),
                  TextField(controller: shortNameController, decoration: const InputDecoration(labelText: 'Short Name (e.g. kg)')),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: parentId,
                    decoration: const InputDecoration(labelText: 'Parent Unit (Optional)'),
                    items: [
                      const DropdownMenuItem<int>(value: null, child: Text('None (Base Unit)')),
                      ...parentUnits.map((u) => DropdownMenuItem<int>(
                        value: u['id'], 
                        child: Text('${u['name']} (${u['short_name']})')
                      )),
                    ],
                    onChanged: (val) => setState(() => parentId = val),
                    isExpanded: true,
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: multiplierController, decoration: const InputDecoration(labelText: 'Multiplier'), keyboardType: const TextInputType.numberWithOptions(decimal: true)),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Active Status'),
                    value: statusValue,
                    activeColor: AppColors.primary,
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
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
      drawer: AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Units Management', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
        : units.isEmpty
          ? Center(child: Text('No units found.', style: TextStyle(color: Colors.grey.shade600, fontSize: 14)))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: units.length,
              itemBuilder: (context, index) {
                final unit = units[index];
                final isActive = unit['status'] == 1 || unit['status'] == true;
                final parent = unit['parent'];

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    leading: CircleAvatar(
                      backgroundColor: (isActive ? AppColors.primary : Colors.grey).withValues(alpha: 0.1),
                      child: Icon(Icons.scale_rounded, color: isActive ? AppColors.primary : Colors.grey, size: 20),
                    ),
                    title: Text('${unit['name']} (${unit['short_name']})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.onSurface)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Multiplier: ${unit['multiplier']}', style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                        if (parent != null)
                          Text('Parent: ${parent['name']} (${parent['short_name']})', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(icon: const Icon(Icons.edit_outlined, color: AppColors.primary, size: 20), onPressed: () => showUnitDialog(unit: unit)),
                        IconButton(icon: Icon(Icons.delete_outline, color: Colors.red.shade400, size: 20), onPressed: () => deleteUnit(unit['id'])),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showUnitDialog(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Unit', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 3,
      ),
    );
  }
}
