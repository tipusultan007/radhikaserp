import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import 'dart:convert';
import '../services/api_service.dart';
import '../widgets/app_drawer.dart';
import '../widgets/exit_dialog.dart';
import 'package:fl_chart/fl_chart.dart';

import 'notifications_screen.dart';
import 'package:badges/badges.dart' as badges;

import '../theme/app_theme.dart';
import 'sale_create_screen.dart';
import 'products_screen.dart';
import 'sales_screen.dart';
import 'reports/stock_report_screen.dart';
import 'cashbook_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AuthController authController = Get.find<AuthController>();
  bool isLoading = true;
  Map<String, dynamic> dashboardData = {};

  @override
  void initState() {
    super.initState();
    fetchDashboard();
  }

  Future<void> fetchDashboard() async {
    try {
      final response = await ApiService.get('/admin/dashboard');
      if (response.statusCode == 200) {
        setState(() {
          dashboardData = jsonDecode(response.body);
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
        Get.snackbar('Error', 'Failed to load dashboard data');
      }
    } catch (e) {
      setState(() => isLoading = false);
      Get.snackbar('Error', 'Connection failed');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldExit = await showExitConfirmationDialog(context);
        if (shouldExit) {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        drawer: AppDrawer(),
        floatingActionButton: FloatingActionButton(
          onPressed: () => Get.to(() => const SaleCreateScreen()),
          backgroundColor: Colors.white,
          shape: const CircleBorder(),
          elevation: 4,
          child: const Icon(
            Icons.point_of_sale_rounded,
            color: AppColors.primary,
            size: 28,
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: BottomAppBar(
          shape: const CircularNotchedRectangle(),
          notchMargin: 8.0,
          color: AppColors.primary,
          elevation: 10,
          child: SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(Icons.inventory_2_rounded, size: 26),
                      color: Colors.white,
                      tooltip: 'Products',
                      onPressed: () => Get.to(() => const ProductsScreen()),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(Icons.receipt_long_rounded, size: 26),
                      color: Colors.white,
                      tooltip: 'Sales',
                      onPressed: () => Get.to(() => const SalesScreen()),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.stacked_bar_chart_rounded,
                        size: 26,
                      ),
                      color: Colors.white,
                      tooltip: 'Stock',
                      onPressed: () => Get.to(() => const StockReportScreen()),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: const Icon(
                        Icons.account_balance_wallet_rounded,
                        size: 26,
                      ),
                      color: Colors.white,
                      tooltip: 'Cashbook',
                      onPressed: () => Get.to(() => const CashbookScreen()),
                    ),
                    const SizedBox(width: 10),
                  ],
                ),
              ],
            ),
          ),
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: fetchDashboard,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    _buildSliverAppBar(),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 20.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildStatsOverview(),
                            const SizedBox(height: 24),
                            _buildChartSection(),
                            const SizedBox(height: 24),
                            _buildLowStockAlerts(),
                            const SizedBox(height: 24),
                            _buildRecentActivity(),
                            const SizedBox(height: 40), // Bottom padding
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSliverAppBar() {
    final user = authController.adminData;
    final name = user['name'] ?? 'Admin';
    final unreadCount = dashboardData['unread_notifications'] ?? 0;

    return SliverAppBar(
      expandedHeight: 120.0,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: AppColors.primary,
      iconTheme: const IconThemeData(color: Colors.white),
      actions: [
        IconButton(
          icon: unreadCount > 0
              ? badges.Badge(
                  badgeContent: Text(
                    '$unreadCount',
                    style: const TextStyle(color: Colors.white, fontSize: 10),
                  ),
                  child: const Icon(Icons.notifications, color: Colors.white),
                )
              : const Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.white,
                ),
          onPressed: () {
            Get.to(
              () => const NotificationsScreen(),
            )?.then((_) => fetchDashboard());
          },
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
        title: const Text(
          'Dashboard',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            ),
            Positioned(
              right: -20,
              top: -20,
              child: Icon(
                Icons.insights_rounded,
                size: 120,
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsOverview() {
    final todaySales = dashboardData['today_sales'] ?? '0';
    final todayExpenses = dashboardData['today_expenses'] ?? '0';
    final todayPayments = dashboardData['today_payments'] ?? '0';
    final todayDues = dashboardData['today_dues'] ?? '0';

    final totalSales = dashboardData['total_sales'] ?? '0';
    final totalCustomers = dashboardData['total_customers'] ?? '0';
    final totalProducts = dashboardData['total_products'] ?? '0';
    final totalExpenses = dashboardData['total_expenses'] ?? '0';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Today\'s Summary',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildMiniStatCard(
                'Today Sales',
                '৳ $todaySales',
                Icons.trending_up_rounded,
                [Colors.blue.shade400, Colors.blue.shade700],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMiniStatCard(
                'Today Expense',
                '৳ $todayExpenses',
                Icons.account_balance_wallet_rounded,
                [Colors.red.shade400, Colors.red.shade700],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMiniStatCard(
                'Today Payments',
                '৳ $todayPayments',
                Icons.payments_rounded,
                [Colors.green.shade400, Colors.green.shade700],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMiniStatCard(
                'Today Dues',
                '৳ $todayDues',
                Icons.money_off_csred_rounded,
                [Colors.orange.shade400, Colors.orange.shade700],
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        const Text(
          'Overall Summary',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildMiniStatCard(
                'Total Sales',
                '৳ $totalSales',
                Icons.analytics_rounded,
                [Colors.indigo.shade400, Colors.indigo.shade700],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMiniStatCard(
                'Total Expenses',
                '৳ $totalExpenses',
                Icons.account_balance_wallet_rounded,
                [Colors.pink.shade400, Colors.pink.shade700],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMiniStatCard(
                'Customers',
                '$totalCustomers',
                Icons.people_rounded,
                [Colors.teal.shade400, Colors.teal.shade700],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMiniStatCard(
                'Products',
                '$totalProducts',
                Icons.inventory_2_rounded,
                [Colors.purple.shade400, Colors.purple.shade700],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMiniStatCard(
    String title,
    String value,
    IconData icon,
    List<Color> gradientColors,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: gradientColors[1].withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FittedBox(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartSection() {
    final List chartData = dashboardData['chart_data'] ?? [];
    if (chartData.isEmpty) return const SizedBox.shrink();

    List<FlSpot> revenueSpots = [];
    List<FlSpot> expenseSpots = [];
    List<String> xLabels = [];

    double maxVal = 0;

    for (int i = 0; i < chartData.length; i++) {
      double rev =
          double.tryParse(chartData[i]['revenue']?.toString() ?? '0') ?? 0;
      double exp =
          double.tryParse(chartData[i]['expense']?.toString() ?? '0') ?? 0;

      if (rev > maxVal) maxVal = rev;
      if (exp > maxVal) maxVal = exp;

      revenueSpots.add(FlSpot(i.toDouble(), rev));
      expenseSpots.add(FlSpot(i.toDouble(), exp));
      xLabels.add(chartData[i]['date']);
    }

    // Add 20% padding to maxVal for chart upper bound
    maxVal = maxVal == 0 ? 100 : maxVal * 1.2;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Revenue vs Expense (Last 7 Days)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (chartData.length - 1).toDouble(),
                minY: 0,
                maxY: maxVal,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Colors.grey.shade200, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value >= 1000
                              ? '${(value / 1000).toStringAsFixed(0)}k'
                              : value.toStringAsFixed(0),
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 10,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        int index = value.toInt();
                        if (index < 0 || index >= xLabels.length)
                          return const Text('');
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            xLabels[index],
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: revenueSpots,
                    isCurved: true,
                    color: Colors.blue,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.blue.withOpacity(0.1),
                    ),
                  ),
                  LineChartBarData(
                    spots: expenseSpots,
                    isCurved: true,
                    color: Colors.redAccent,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: Colors.redAccent.withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildChartLegend(Colors.blue, 'Revenue'),
              const SizedBox(width: 24),
              _buildChartLegend(Colors.redAccent, 'Expense'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartLegend(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildLowStockAlerts() {
    final List lowStock = dashboardData['low_stock'] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Colors.orange,
              size: 20,
            ),
            const SizedBox(width: 8),
            const Text(
              'Low Stock Alerts',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${lowStock.length}',
                style: TextStyle(
                  color: Colors.red.shade700,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (lowStock.isEmpty)
          const Text(
            'All stock levels are optimal.',
            style: TextStyle(color: Colors.grey),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: lowStock.length,
            itemBuilder: (context, index) {
              final item = lowStock[index];
              final pv = item['product_variant'];
              final prodName = pv?['product']?['name'] ?? 'Unknown';
              final varName = pv?['name'] ?? '';
              final warehouse = item['warehouse']?['name'] ?? 'Unknown';
              final stock = item['stock'] ?? 0;

              return Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: Colors.red.shade100),
                ),
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: Colors.red.shade50,
                    child: Text(
                      stock.toString(),
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    '$prodName $varName',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    'Warehouse: $warehouse',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _buildRecentActivity() {
    final List logs = dashboardData['recent_logs'] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Activity',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 12),
        if (logs.isEmpty)
          const Text(
            'No recent activity.',
            style: TextStyle(color: Colors.grey),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: logs.length,
            itemBuilder: (context, index) {
              final log = logs[index];
              final user = log['user']?['name'] ?? 'System';
              final action = log['action'] ?? 'Performed an action';

              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.blue.shade300,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade800,
                              ),
                              children: [
                                TextSpan(
                                  text: '$user ',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                TextSpan(text: action),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}
