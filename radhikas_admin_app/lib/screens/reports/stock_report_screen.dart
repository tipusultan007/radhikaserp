import 'package:flutter/material.dart';
import 'dart:convert';
import '../../services/api_service.dart';
import 'package:get/get.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_drawer.dart';

class StockReportScreen extends StatefulWidget {
  const StockReportScreen({super.key});

  @override
  State<StockReportScreen> createState() => _StockReportScreenState();
}

class _StockReportScreenState extends State<StockReportScreen>
    with SingleTickerProviderStateMixin {
  bool isLoading = true;
  List<dynamic> rawBatches = [];
  List<dynamic> standaloneBatches = [];
  List<dynamic> packagedBatches = [];
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    fetchData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService.get(
        '/admin/reports/inventory/stock-summary',
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          rawBatches = data['raw_batches'] ?? [];
          standaloneBatches = data['standalone_batches'] ?? [];

          List<dynamic> rawPackaged = data['packaged_batches'] ?? [];
          Map<String, dynamic> groupedPackaged = {};

          for (var batch in rawPackaged) {
            String variantId =
                batch['product_variant_id']?.toString() ?? 'unknown';
            String warehouseId = batch['warehouse_id']?.toString() ?? 'unknown';
            String key = '${variantId}_$warehouseId';

            if (groupedPackaged.containsKey(key)) {
              double existingQty =
                  double.tryParse(
                    groupedPackaged[key]['remaining_qty']?.toString() ?? '0',
                  ) ??
                  0;
              double newQty =
                  double.tryParse(batch['remaining_qty']?.toString() ?? '0') ??
                  0;
              groupedPackaged[key]['remaining_qty'] = existingQty + newQty;

              String existingBatch =
                  groupedPackaged[key]['batch_no']?.toString() ?? '';
              if (!existingBatch.contains('Multiple')) {
                groupedPackaged[key]['batch_no'] = 'Multiple Batches';
              }
            } else {
              groupedPackaged[key] = Map<String, dynamic>.from(batch);
            }
          }

          packagedBatches = groupedPackaged.values.toList();
        });
      }
    } catch (e) {
      // ignore
    } finally {
      setState(() => isLoading = false);
    }
  }

  Widget _buildList(List<dynamic> batches, bool isPackaged) {
    if (batches.isEmpty) return const Center(child: Text('No stock found.'));
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: batches.length,
      itemBuilder: (context, index) {
        final batch = batches[index];
        String name = '';
        String weightStr = '';
        String rawUnit = '';
        if (isPackaged) {
          name = batch['product_variant'] != null
              ? '${batch['product_variant']['product']?['name'] ?? 'Product'} - ${batch['product_variant']['name'] ?? 'Variant'}'
              : 'Deleted/Unknown Variant';

          if (batch['product_variant'] != null) {
            double unitQty =
                double.tryParse(
                  batch['product_variant']['unit_qty']?.toString() ?? '0',
                ) ??
                0;
            String unitType =
                batch['product_variant']['unit']?['short_name']?.toString() ??
                '';
            double remaining =
                double.tryParse(batch['remaining_qty']?.toString() ?? '0') ?? 0;
            if (unitQty > 0) {
              double totalWeight = unitQty * remaining;
              String baseUnit =
                  batch['product_variant']?['product']?['unit']?['short_name']
                      ?.toString() ??
                  'kg';

              if (unitType.toLowerCase() == 'g' ||
                  unitType.toLowerCase() == 'gm') {
                weightStr =
                    '${(totalWeight / 1000).toStringAsFixed(3).replaceAll(RegExp(r'\.?0*$'), '')} kg';
              } else if (unitType.toLowerCase() == 'ml') {
                weightStr =
                    '${(totalWeight / 1000).toStringAsFixed(3).replaceAll(RegExp(r'\.?0*$'), '')} L';
              } else if (unitType.toLowerCase() == 'l' ||
                  unitType.toLowerCase() == 'ltr') {
                weightStr =
                    '${totalWeight.toStringAsFixed(3).replaceAll(RegExp(r'\.?0*$'), '')} L';
              } else {
                weightStr =
                    '${totalWeight.toStringAsFixed(3).replaceAll(RegExp(r'\.?0*$'), '')} $baseUnit';
              }
            }
          }
        } else {
          name = batch['product']?['name'] ?? 'Unknown';
          rawUnit = batch['product']?['unit']?['name'] ?? '';
        }

        String remainingQtyStr =
            double.tryParse(
              batch['remaining_qty']?.toString() ?? '0',
            )?.toStringAsFixed(0) ??
            '0';

        return Card(
          elevation: 2,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Colors.indigo,
              child: Icon(Icons.inventory, color: Colors.white),
            ),
            title: Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Warehouse: ${batch['warehouse']?['name'] ?? 'N/A'}'),
              ],
            ),
            isThreeLine: true,
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isPackaged
                      ? 'Qty: $remainingQtyStr packet'
                      : 'Qty: $remainingQtyStr $rawUnit'.trim(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Colors.blue,
                  ),
                ),
                if (weightStr.isNotEmpty)
                  Text(
                    'Weight: $weightStr',
                    style: const TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Stock Summary',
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
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Raw Materials'),
            Tab(text: 'Standalone'),
            Tab(text: 'Packaged'),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildList(rawBatches, false),
                _buildList(standaloneBatches, false),
                _buildList(packagedBatches, true),
              ],
            ),
    );
  }
}
