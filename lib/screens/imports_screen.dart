import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'import_create_screen.dart';
import 'import_details_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class ImportsScreen extends StatefulWidget {
  const ImportsScreen({super.key});

  @override
  State<ImportsScreen> createState() => _ImportsScreenState();
}

class _ImportsScreenState extends State<ImportsScreen> {
  bool isLoading = true;
  List<dynamic> imports = [];
  List<dynamic> filteredImports = [];
  TextEditingController searchCtrl = TextEditingController();

  static const Color _primary = AppColors.primary;
  static const Color _surface = AppColors.background;
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _textDark = AppColors.onSurface;
  static const Color _textMuted = AppColors.onSurfaceVariant;
  static const Color _danger = AppColors.error;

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
          imports = jsonDecode(response.body)['imports'] ?? [];
          _filterImports(searchCtrl.text);
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch purchases');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _filterImports(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredImports = List.from(imports);
      } else {
        filteredImports = imports.where((imp) {
          final importNo = imp['import_no']?.toString().toLowerCase() ?? '';
          final supplierName = imp['supplier']?['name']?.toString().toLowerCase() ?? '';
          final warehouseName = imp['warehouse']?['name']?.toString().toLowerCase() ?? '';
          final q = query.toLowerCase();
          return importNo.contains(q) || supplierName.contains(q) || warehouseName.contains(q);
        }).toList();
      }
    });
  }

  double get totalSpent {
    return filteredImports.fold(0.0, (sum, item) {
      final cost = double.tryParse(item['total_cost']?.toString() ?? '0') ?? 0.0;
      return sum + cost;
    });
  }

  Future<void> deleteImport(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
            SizedBox(width: 8),
            Text('Confirm Reversal'),
          ],
        ),
        content: const Text(
          'Are you sure you want to reverse and delete this purchase? This will remove the inventory batches and revert the accounting journals.',
          style: TextStyle(color: _textDark, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel', style: TextStyle(color: _textMuted)),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _danger,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Reverse & Delete'),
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
      drawer: AppDrawer(),
      backgroundColor: _surface,
      appBar: AppBar(
        title: const Text('Purchases (Imports)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
        ? const Center(child: CircularProgressIndicator(color: _primary))
        : Column(
            children: [
              // Search & Stats Header Container
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  children: [
                    // Search bar
                    TextField(
                      controller: searchCtrl,
                      onChanged: _filterImports,
                      decoration: InputDecoration(
                        hintText: 'Search purchase no, supplier or warehouse...',
                        prefixIcon: const Icon(Icons.search, color: _textMuted),
                        suffixIcon: searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, color: _textMuted),
                                onPressed: () {
                                  searchCtrl.clear();
                                  _filterImports('');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: _surface,
                        contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _border)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _border)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _primary)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Quick Stats
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Total Transactions', style: TextStyle(fontSize: 12, color: _textMuted, fontWeight: FontWeight.w500)),
                                const SizedBox(height: 4),
                                Text('${filteredImports.length}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _textDark)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Total Purchases', style: TextStyle(fontSize: 12, color: _textMuted, fontWeight: FontWeight.w500)),
                                const SizedBox(height: 4),
                                Text('BDT ${totalSpent.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primary)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: _border),
              
              // Purchases List
              Expanded(
                child: filteredImports.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long_rounded, size: 64, color: Colors.grey.shade300),
                          const SizedBox(height: 16),
                          Text('No purchases found.', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      itemCount: filteredImports.length,
                      itemBuilder: (context, index) {
                        final importData = filteredImports[index];
                        final double cost = double.tryParse(importData['total_cost']?.toString() ?? '0') ?? 0.0;
                        final int itemCount = importData['items'] != null ? (importData['items'] as List).length : 0;
                        

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _border),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              )
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                Get.to(() => ImportDetailsScreen(importId: importData['id']))?.then((_) => fetchImports());
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Leading Icon Container
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: _primary.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Icon(Icons.receipt_long_rounded, color: _primary, size: 24),
                                        ),
                                        const SizedBox(width: 16),
                                        // Main info
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    importData['import_no'] ?? 'IMP',
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _textDark),
                                                  ),
                                                  const Spacer(),
                                                  Text(
                                                    'BDT ${cost.toStringAsFixed(2)}',
                                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _primary),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              // Details Row
                                              Row(
                                                children: [
                                                  const Icon(Icons.business, size: 14, color: _textMuted),
                                                  const SizedBox(width: 6),
                                                  Expanded(
                                                    child: Text(
                                                      importData['supplier']?['name'] ?? 'N/A',
                                                      style: const TextStyle(color: _textMuted, fontSize: 13, fontWeight: FontWeight.w500),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 6),
                                              Row(
                                                children: [
                                                  const Icon(Icons.warehouse_outlined, size: 14, color: _textMuted),
                                                  const SizedBox(width: 6),
                                                  Expanded(
                                                    child: Text(
                                                      '${importData['warehouse']?['name'] ?? 'N/A'} ($itemCount items)',
                                                      style: const TextStyle(color: _textMuted, fontSize: 13),
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    const Divider(height: 1, color: _border),
                                    const SizedBox(height: 8),
                                    // Footer Row
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        // Date Text with icon
                                        Row(
                                          children: [
                                            const Icon(Icons.calendar_today_outlined, size: 12, color: _textMuted),
                                            const SizedBox(width: 6),
                                            Text(
                                              _formatDate(importData['date']),
                                              style: const TextStyle(color: _textMuted, fontSize: 12),
                                            ),
                                          ],
                                        ),
                                        // Action button (Delete)
                                        Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(8),
                                            onTap: () => deleteImport(importData['id']),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              child: Row(
                                                children: [
                                                  Icon(Icons.delete_outline, color: _danger.withValues(alpha: 0.8), size: 16),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Reverse',
                                                    style: TextStyle(color: _danger.withValues(alpha: 0.8), fontSize: 12, fontWeight: FontWeight.w600),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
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
          Get.to(() => const ImportCreateScreen())?.then((res) {
            if (res == true) fetchImports();
          });
        },
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text('New Purchase', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
      ),
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';
    try {
      final dt = date is DateTime ? date : DateTime.parse(date.toString());
      final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return date.toString();
    }
  }
}
