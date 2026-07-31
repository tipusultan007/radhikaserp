import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'purchase_create_screen.dart';
import 'purchase_details_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  bool isLoading = true;
  List<dynamic> purchases = [];
  List<dynamic> filteredPurchases = [];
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
    fetchPurchases();
  }

  Future<void> fetchPurchases() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService.get('/admin/purchases');
      if (response.statusCode == 200) {
        setState(() {
          purchases = jsonDecode(response.body)['purchases'] ?? [];
          _filterPurchases(searchCtrl.text);
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch purchases');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void _filterPurchases(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredPurchases = List.from(purchases);
      } else {
        filteredPurchases = purchases.where((p) {
          final purchaseNo = p['purchase_no']?.toString().toLowerCase() ?? '';
          final supplierName = p['supplier']?['name']?.toString().toLowerCase() ?? '';
          final warehouseName = p['warehouse']?['name']?.toString().toLowerCase() ?? '';
          final q = query.toLowerCase();
          return purchaseNo.contains(q) || supplierName.contains(q) || warehouseName.contains(q);
        }).toList();
      }
    });
  }

  double get totalSpent {
    return filteredPurchases.fold(0.0, (sum, item) {
      final cost = double.tryParse(item['total_cost']?.toString() ?? '0') ?? 0.0;
      return sum + cost;
    });
  }

  Future<void> deletePurchase(int id) async {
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
        final response = await ApiService.delete('/admin/purchases/$id');
        if (response.statusCode == 200) {
          fetchPurchases();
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
        title: const Text('Purchases', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  children: [
                    TextField(
                      controller: searchCtrl,
                      onChanged: _filterPurchases,
                      decoration: InputDecoration(
                        hintText: 'Search purchase no, supplier or warehouse...',
                        prefixIcon: const Icon(Icons.search, color: _textMuted),
                        suffixIcon: searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, color: _textMuted),
                                onPressed: () {
                                  searchCtrl.clear();
                                  _filterPurchases('');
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
                                Text('${filteredPurchases.length}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _textDark)),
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
              Expanded(
                child: filteredPurchases.isEmpty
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
                      itemCount: filteredPurchases.length,
                      itemBuilder: (context, index) {
                        final purchaseData = filteredPurchases[index];
                        final double cost = double.tryParse(purchaseData['total_cost']?.toString() ?? '0') ?? 0.0;
                        final int itemCount = purchaseData['items'] != null ? (purchaseData['items'] as List).length : 0;
                        final String purchaseType = purchaseData['purchase_type'] ?? 'imported';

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
                                Get.to(() => PurchaseDetailsScreen(purchaseId: purchaseData['id']))?.then((_) => fetchPurchases());
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: _primary.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Icon(Icons.receipt_long_rounded, color: _primary, size: 24),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      purchaseData['purchase_no'] ?? 'PUR',
                                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _textDark),
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: purchaseType == 'imported' ? Colors.blue.shade50 : Colors.green.shade50,
                                                      borderRadius: BorderRadius.circular(6),
                                                      border: Border.all(
                                                        color: purchaseType == 'imported' ? Colors.blue.shade200 : Colors.green.shade200,
                                                      ),
                                                    ),
                                                    child: Text(
                                                      purchaseType == 'imported' ? 'Imported' : 'Local',
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.bold,
                                                        color: purchaseType == 'imported' ? Colors.blue.shade700 : Colors.green.shade700,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    'BDT ${cost.toStringAsFixed(2)}',
                                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: _primary),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 8),
                                              Row(
                                                children: [
                                                  const Icon(Icons.business, size: 14, color: _textMuted),
                                                  const SizedBox(width: 6),
                                                  Expanded(
                                                    child: Text(
                                                      purchaseData['supplier']?['name'] ?? 'N/A',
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
                                                      '${purchaseData['warehouse']?['name'] ?? 'N/A'} ($itemCount items)',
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
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            const Icon(Icons.calendar_today_outlined, size: 12, color: _textMuted),
                                            const SizedBox(width: 6),
                                            Text(
                                              _formatDate(purchaseData['date']),
                                              style: const TextStyle(color: _textMuted, fontSize: 12),
                                            ),
                                          ],
                                        ),
                                        Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(8),
                                            onTap: () => deletePurchase(purchaseData['id']),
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
          Get.to(() => const PurchaseCreateScreen())?.then((res) {
            if (res == true) fetchPurchases();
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
