import 'package:flutter/material.dart';
import 'dart:convert';
import '../../services/api_service.dart';
import 'package:get/get.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_drawer.dart';

class WarehouseStocksScreen extends StatefulWidget {
  const WarehouseStocksScreen({super.key});

  @override
  State<WarehouseStocksScreen> createState() => _WarehouseStocksScreenState();
}

class _WarehouseStocksScreenState extends State<WarehouseStocksScreen> with SingleTickerProviderStateMixin {
  bool isLoading = true;
  List<dynamic> allStocks = [];
  Map<String, List<dynamic>> groupedStocks = {};
  late TabController _tabController;
  List<String> warehouseNames = [];

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  @override
  void dispose() {
    if (warehouseNames.isNotEmpty) {
      _tabController.dispose();
    }
    super.dispose();
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService.get('/admin/reports/inventory/warehouse-stocks');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> stocks = data['stocks'] ?? [];
        
        Map<String, List<dynamic>> grouped = {};
        for (var stock in stocks) {
          String wName = stock['warehouse']?['name'] ?? 'Unknown Warehouse';
          if (!grouped.containsKey(wName)) {
            grouped[wName] = [];
          }
          grouped[wName]!.add(stock);
        }

        setState(() {
          allStocks = stocks;
          groupedStocks = grouped;
          warehouseNames = groupedStocks.keys.toList();
          if (warehouseNames.isNotEmpty) {
            _tabController = TabController(length: warehouseNames.length, vsync: this);
          }
        });
      }
    } catch (e) {
      // ignore
    } finally {
      setState(() => isLoading = false);
    }
  }

  Widget _buildList(List<dynamic> stocks) {
    if (stocks.isEmpty) return const Center(child: Text('No stock found.'));
    
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: stocks.length,
      itemBuilder: (context, index) {
        final stock = stocks[index];
        final type = stock['type'];
        final variant = stock['product_variant'];
        final product = stock['product'];
        
        String name = '';
        String skuOrBatch = '';
        
        if (type == 'variant' && variant != null) {
          name = '${variant['product']?['name'] ?? 'Product'} - ${variant['name'] ?? 'Variant'}';
          skuOrBatch = 'SKU: ${variant['sku'] ?? 'N/A'}';
        } else if (type == 'batch' && product != null) {
          name = '${product['name'] ?? 'Product'} (Raw/Standalone)';
          skuOrBatch = 'Batch: ${stock['batch_no'] ?? 'N/A'}';
        } else {
          name = 'Unknown Product';
        }
          
        String weightStr = '';
        double stockQty = double.tryParse(stock['stock']?.toString() ?? '0') ?? 0;
        
        if (type == 'variant' && variant != null) {
          double unitQty = double.tryParse(variant['unit_qty']?.toString() ?? '0') ?? 0;
          String unitType = variant['unit']?['short_name']?.toString() ?? '';
          
          if (unitQty > 0) {
            double totalWeight = unitQty * stockQty;
            String baseUnit = variant['product']?['unit']?['short_name']?.toString() ?? 'kg';

            if (unitType.toLowerCase() == 'g' || unitType.toLowerCase() == 'gm') {
              weightStr = '${(totalWeight / 1000).toStringAsFixed(3).replaceAll(RegExp(r'\.?0*$'), '')} kg';
            } else if (unitType.toLowerCase() == 'ml') {
              weightStr = '${(totalWeight / 1000).toStringAsFixed(3).replaceAll(RegExp(r'\.?0*$'), '')} L';
            } else if (unitType.toLowerCase() == 'l' || unitType.toLowerCase() == 'ltr') {
              weightStr = '${totalWeight.toStringAsFixed(3).replaceAll(RegExp(r'\.?0*$'), '')} L';
            } else {
              weightStr = '${totalWeight.toStringAsFixed(3).replaceAll(RegExp(r'\.?0*$'), '')} $baseUnit';
            }
          }
        } else if (type == 'batch' && product != null) {
          // For raw/standalone products, the unit is on the product itself
          String unitType = product['unit']?['short_name']?.toString() ?? '';
          if (unitType.isNotEmpty) {
             weightStr = '${stockQty.toStringAsFixed(3).replaceAll(RegExp(r'\.?0*$'), '')} $unitType';
          }
        }

        String qtyStr = stockQty.toStringAsFixed(2).replaceAll(RegExp(r'\.?0*$'), '');
        
        return Card(
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: type == 'variant' ? AppColors.secondary : Colors.indigo, 
              child: Icon(type == 'variant' ? Icons.inventory_2 : Icons.category, color: Colors.white)
            ),
            title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(skuOrBatch),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Qty: $qtyStr',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blue),
                ),
                if (weightStr.isNotEmpty)
                  Text(
                    'Weight: $weightStr',
                    style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 12),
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
        title: const Text('Warehouse Stocks', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: AppColors.heroGradient)),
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
        bottom: warehouseNames.isNotEmpty
          ? TabBar(
              controller: _tabController,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: Colors.white,
              isScrollable: warehouseNames.length > 3,
              tabs: warehouseNames.map((name) => Tab(text: name)).toList(),
            )
          : null,
      ),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : warehouseNames.isEmpty
            ? const Center(child: Text('No stock data available.'))
            : TabBarView(
                controller: _tabController,
                children: warehouseNames.map((name) => _buildList(groupedStocks[name] ?? [])).toList(),
              ),
    );
  }
}
