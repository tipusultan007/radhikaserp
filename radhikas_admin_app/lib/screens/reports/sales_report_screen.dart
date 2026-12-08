import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:convert';
import '../../services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_drawer.dart';

class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({super.key});

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  bool isLoading = true;
  String reportType = 'Daily';
  List<dynamic> salesData = [];

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    try {
      final endpoint = reportType == 'Daily' ? '/admin/reports/sales/daily' : '/admin/reports/sales/monthly';
      final response = await ApiService.get(endpoint);
      if (response.statusCode == 200) {
        setState(() {
          salesData = jsonDecode(response.body)['sales'] ?? [];
        });
      }
    } catch (e) {
      // Handle error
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
        title: const Text('Sales Report', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: AppColors.heroGradient)),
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
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                reportType = reportType == 'Daily' ? 'Monthly' : 'Daily';
              });
              fetchData();
            },
            child: Text(
              reportType == 'Daily' ? 'Switch to Monthly' : 'Switch to Daily',
              style: const TextStyle(color: Colors.white),
            ),
          )
        ],
      ),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('$reportType Sales', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 24),
              if (salesData.isNotEmpty)
                SizedBox(
                  height: 250,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        barTouchData: BarTouchData(enabled: false),
                        titlesData: FlTitlesData(
                          show: true,
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (double value, TitleMeta meta) {
                                if (value.toInt() >= salesData.length) return const SizedBox();
                                final data = salesData[value.toInt()];
                                String title = '';
                                if (reportType == 'Daily') {
                                  title = DateFormat('dd MMM').format(DateTime.parse(data['sale_date']));
                                } else {
                                  title = 'M${data['sale_month']}';
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(title, style: const TextStyle(fontSize: 10)),
                                );
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        borderData: FlBorderData(show: false),
                        barGroups: List.generate(salesData.length, (index) {
                          final data = salesData[index];
                          double val = double.tryParse(data['total_revenue'].toString()) ?? 0;
                          return BarChartGroupData(
                            x: index,
                            barRods: [
                              BarChartRodData(
                                toY: val,
                                color: Colors.orange,
                                width: 16,
                                borderRadius: BorderRadius.circular(4),
                              )
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                )
              else
                const Expanded(child: Center(child: Text('No data found.'))),
              const SizedBox(height: 16),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: salesData.length,
                  itemBuilder: (context, index) {
                    final data = salesData[index];
                    String title = reportType == 'Daily' 
                      ? DateFormat.yMMMd().format(DateTime.parse(data['sale_date']))
                      : 'Month: ${data['sale_month']}';
                    return ListTile(
                      leading: const CircleAvatar(backgroundColor: Colors.orange, child: Icon(Icons.attach_money, color: Colors.white)),
                      title: Text(title),
                      subtitle: Text('Orders: ${data['total_orders']}'),
                      trailing: Text(
                        'BDT ${data['total_revenue']}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
                      ),
                    );
                  },
                ),
              )
            ],
          ),
    );
  }
}
