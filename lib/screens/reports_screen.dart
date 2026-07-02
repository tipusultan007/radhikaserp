import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'reports/sales_report_screen.dart';
import 'reports/stock_report_screen.dart';
import 'reports/cashbook_screen.dart';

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
      appBar: AppBar(title: const Text('Reports Dashboard')),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Financial Overview at the top
              _buildReportCard('Financial Overview', [
                {'title': 'Total Income', 'value': reports['income'] ?? 0, 'color': Colors.green},
                {'title': 'Total Expenses', 'value': reports['expenses'] ?? 0, 'color': Colors.red},
                {'title': 'Net Profit', 'value': reports['profit'] ?? 0, 'color': Colors.blue},
                {'title': 'Total Assets', 'value': reports['assets'] ?? 0, 'color': Colors.teal},
                {'title': 'Total Liabilities', 'value': reports['liabilities'] ?? 0, 'color': Colors.orange},
              ]),
              const SizedBox(height: 24),
              const Text('Detailed Reports', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.2,
                children: [
                  _buildDashboardGridItem(
                    context,
                    'Sales Report',
                    Icons.trending_up,
                    Colors.orange,
                    () => Get.to(() => const SalesReportScreen()),
                  ),
                  _buildDashboardGridItem(
                    context,
                    'Stock Summary',
                    Icons.inventory,
                    Colors.indigo,
                    () => Get.to(() => const StockReportScreen()),
                  ),
                  _buildDashboardGridItem(
                    context,
                    'Cashbook',
                    Icons.account_balance_wallet,
                    Colors.green,
                    () => Get.to(() => const CashbookScreen()),
                  ),
                ],
              ),
            ],
          ),
    );
  }

  Widget _buildReportCard(String title, List<Map<String, dynamic>> items) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Divider(),
            ...items.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(item['title'], style: const TextStyle(fontSize: 16)),
                  Text(
                    '৳${item['value']}',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: item['color']),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardGridItem(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 12),
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color.withOpacity(0.8))),
          ],
        ),
      ),
    );
  }
}
