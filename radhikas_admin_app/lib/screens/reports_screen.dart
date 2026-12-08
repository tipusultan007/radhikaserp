import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'reports/sales_report_screen.dart';
import 'reports/stock_report_screen.dart';
import 'reports/warehouse_stocks_screen.dart';
import 'reports/cashbook_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool isLoading = true;
  Map<String, dynamic> reports = {};

  @override
  void initState() {
    super.initState();
    fetchReports();
  }

  Future<void> fetchReports() async {
    try {
      final response = await ApiService.get('/admin/reports');
      if (response.statusCode == 200) {
        setState(() {
          reports = jsonDecode(response.body);
        });
      }
    } catch (e) {
      // ignore
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Reports Dashboard', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
        : ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // Financial Overview at the top
              _buildReportCard('Financial Overview', [
                {'title': 'Total Income', 'value': reports['income'] ?? 0, 'color': AppColors.primary},
                {'title': 'Total Expenses', 'value': reports['expenses'] ?? 0, 'color': AppColors.error},
                {'title': 'Net Profit', 'value': reports['profit'] ?? 0, 'color': AppColors.tertiary},
                {'title': 'Total Assets', 'value': reports['assets'] ?? 0, 'color': AppColors.secondary},
                {'title': 'Total Liabilities', 'value': reports['liabilities'] ?? 0, 'color': Colors.amber.shade900},
              ]),
              const SizedBox(height: 20),
              const Text('Detailed Analytics', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.onSurface)),
              const SizedBox(height: 10),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.25,
                children: [
                  _buildDashboardGridItem(
                    context,
                    'Sales Report',
                    Icons.trending_up_rounded,
                    AppColors.primary,
                    () => Get.to(() => const SalesReportScreen()),
                  ),
                  _buildDashboardGridItem(
                    context,
                    'Stock Summary',
                    Icons.inventory_2_rounded,
                    AppColors.secondary,
                    () => Get.to(() => const StockReportScreen()),
                  ),
                  _buildDashboardGridItem(
                    context,
                    'Warehouse Stocks',
                    Icons.warehouse_rounded,
                    AppColors.secondary,
                    () => Get.to(() => const WarehouseStocksScreen()),
                  ),
                  _buildDashboardGridItem(
                    context,
                    'Cashbook',
                    Icons.account_balance_wallet_rounded,
                    AppColors.tertiary,
                    () => Get.to(() => const CashbookScreen()),
                  ),
                ],
              ),
            ],
          ),
    );
  }

  Widget _buildReportCard(String title, List<Map<String, dynamic>> items) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.onSurface)),
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 8),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 6.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(item['title'], style: const TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant)),
                Text(
                  'BDT ${item['value']}',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: item['color']),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildDashboardGridItem(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: color),
            ),
            const SizedBox(height: 10),
            Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
