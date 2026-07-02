import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import '../services/api_service.dart';

class ExpenseCategoryFormScreen extends StatefulWidget {
  final Map<String, dynamic>? category;

  const ExpenseCategoryFormScreen({super.key, this.category});

  @override
  State<ExpenseCategoryFormScreen> createState() => _ExpenseCategoryFormScreenState();
}

class _ExpenseCategoryFormScreenState extends State<ExpenseCategoryFormScreen> {
  bool isLoading = true;
  bool isSaving = false;

  List<dynamic> chartOfAccounts = [];
  List<dynamic> parentCategories = [];

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final codeController = TextEditingController();
  
  int? selectedCoaId;
  int? selectedParentId;
  bool isActive = true;

  @override
  void initState() {
    super.initState();
    if (widget.category != null) {
      final c = widget.category!;
      nameController.text = c['name'] ?? '';
      codeController.text = c['code'] ?? '';
      selectedCoaId = c['chart_of_account_id'];
      selectedParentId = c['parent_id'];
      isActive = c['status'] == 1 || c['status'] == true;
    }
    fetchFormData();
  }

  Future<void> fetchFormData() async {
    try {
      final res = await ApiService.get('/admin/expense-categories/form-data');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          chartOfAccounts = data['chart_of_accounts'] ?? [];
          parentCategories = data['categories'] ?? [];
          
          // Remove itself from the parent list if editing
          if (widget.category != null) {
            parentCategories.removeWhere((item) => item['id'] == widget.category!['id']);
          }
          
          isLoading = false;
        });
      } else {
        Get.snackbar('Error', 'Failed to load form data');
        setState(() => isLoading = false);
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
      setState(() => isLoading = false);
    }
  }

  Future<void> saveCategory() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => isSaving = true);
    final data = {
      'name': nameController.text.trim(),
      'code': codeController.text.trim(),
      'chart_of_account_id': selectedCoaId,
      'parent_id': selectedParentId,
      'status': isActive ? 1 : 0,
    };

    try {
      final response = widget.category == null
          ? await ApiService.post('/admin/expense-categories', data)
          : await ApiService.put('/admin/expense-categories/${widget.category!['id']}', data);

      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back(result: true);
        Get.snackbar('Success', 'Category saved successfully', backgroundColor: Colors.green.shade100);
      } else {
        final err = jsonDecode(response.body);
        Get.snackbar('Error', err['error'] ?? 'Failed to save category', backgroundColor: Colors.red.shade100);
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed', backgroundColor: Colors.red.shade100);
    } finally {
      setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(widget.category == null ? 'Add Category' : 'Edit Category', style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildCard(
                      title: 'Basic Info',
                      icon: Icons.info_outline,
                      color: Colors.blue,
                      children: [
                        TextFormField(
                          controller: nameController,
                          decoration: InputDecoration(
                            labelText: 'Category Name *',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) return 'Name is required';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: codeController,
                          decoration: InputDecoration(
                            labelText: 'Code (Optional)',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildCard(
                      title: 'Relationships',
                      icon: Icons.account_tree_outlined,
                      color: Colors.purple,
                      children: [
                        DropdownButtonFormField<int>(
                          value: selectedParentId,
                          decoration: InputDecoration(
                            labelText: 'Parent Category',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          items: [
                            const DropdownMenuItem<int>(value: null, child: Text('-- None --')),
                            ...parentCategories.map((c) => DropdownMenuItem<int>(value: c['id'], child: Text(c['name'])))
                          ],
                          onChanged: (val) => setState(() => selectedParentId = val),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<int>(
                          value: selectedCoaId,
                          decoration: InputDecoration(
                            labelText: 'Map to Account (COA)',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          items: [
                            const DropdownMenuItem<int>(value: null, child: Text('-- None --')),
                            ...chartOfAccounts.map((c) => DropdownMenuItem<int>(value: c['id'], child: Text('${c['name']} (${c['code']})')))
                          ],
                          onChanged: (val) => setState(() => selectedCoaId = val),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildCard(
                      title: 'Settings',
                      icon: Icons.settings,
                      color: Colors.grey.shade700,
                      children: [
                        SwitchListTile(
                          title: const Text('Active Status', style: TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: const Text('If inactive, it won\'t appear in forms.'),
                          value: isActive,
                          onChanged: (val) => setState(() => isActive = val),
                          activeColor: Colors.purple.shade700,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.purple.shade700,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: isSaving ? null : saveCategory,
                        child: isSaving 
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Save Category', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCard({required String title, required IconData icon, required Color color, required List<Widget> children}) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}
