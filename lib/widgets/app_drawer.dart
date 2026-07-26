import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../widgets/exit_dialog.dart';
import '../screens/dashboard_screen.dart';
import '../screens/products_screen.dart';
import '../screens/units_screen.dart';
import '../screens/sales_screen.dart';
import '../screens/customers_screen.dart';
import '../screens/suppliers_screen.dart';
import '../screens/imports_screen.dart';
import '../screens/expenses_screen.dart';
import '../screens/expense_categories_screen.dart';
import '../screens/warehouses_screen.dart';
import '../screens/settlements_screen.dart';
import '../screens/stock_transfers_screen.dart';
import '../screens/stock_adjustments_screen.dart';
import '../screens/repackaging_screen.dart';
import '../screens/reports_screen.dart';
import '../screens/journals_screen.dart';
import '../screens/activity_logs_screen.dart';
import '../screens/chart_of_accounts_screen.dart';
import '../screens/cashbook_screen.dart';
import '../screens/balance_sheet_screen.dart';
import '../screens/investments_screen.dart';

class AppDrawer extends StatelessWidget {
  AppDrawer({super.key});

  final AuthController authController = Get.find<AuthController>();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      elevation: 0,
      width: 270, // Sleeker compact width
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildDrawerItem(
                    icon: Icons.dashboard_rounded,
                    title: 'Dashboard',
                    onTap: () => Get.offAll(() => const DashboardScreen()),
                  ),
                  _buildSectionDivider('Management'),
                  _buildDrawerItem(
                    icon: Icons.inventory_2_rounded,
                    title: 'Products',
                    onTap: () {
                      Get.back();
                      Get.to(() => const ProductsScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.scale_rounded,
                    title: 'Units',
                    onTap: () {
                      Get.back();
                      Get.to(() => const UnitsScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.shopping_cart_rounded,
                    title: 'Sales',
                    onTap: () {
                      Get.back();
                      Get.to(() => const SalesScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.people_rounded,
                    title: 'Customers',
                    onTap: () {
                      Get.back();
                      Get.to(() => const CustomersScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.business_rounded,
                    title: 'Suppliers',
                    onTap: () {
                      Get.back();
                      Get.to(() => const SuppliersScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.local_shipping_rounded,
                    title: 'Purchases',
                    onTap: () {
                      Get.back();
                      Get.to(() => const ImportsScreen());
                    },
                  ),
                  _buildSectionDivider('Operations'),
                  _buildDrawerItem(
                    icon: Icons.account_balance_wallet_rounded,
                    title: 'Expenses',
                    onTap: () {
                      Get.back();
                      Get.to(() => const ExpensesScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.category_rounded,
                    title: 'Expense Categories',
                    onTap: () {
                      Get.back();
                      Get.to(() => const ExpenseCategoriesScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.warehouse_rounded,
                    title: 'Warehouses',
                    onTap: () {
                      Get.back();
                      Get.to(() => const WarehousesScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.payments_rounded,
                    title: 'Settlements',
                    onTap: () {
                      Get.back();
                      Get.to(() => const SettlementsScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.swap_horiz_rounded,
                    title: 'Transfers',
                    onTap: () {
                      Get.back();
                      Get.to(() => const StockTransfersScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.tune_rounded,
                    title: 'Adjustments',
                    onTap: () {
                      Get.back();
                      Get.to(() => const StockAdjustmentsScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.transform_rounded,
                    title: 'Repackaging',
                    onTap: () {
                      Get.back();
                      Get.to(() => const RepackagingScreen());
                    },
                  ),
                  _buildSectionDivider('Accounting'),
                  _buildDrawerItem(
                    icon: Icons.account_balance_rounded,
                    title: 'Chart of Accounts',
                    onTap: () {
                      Get.back();
                      Get.to(() => const ChartOfAccountsScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.book_online_rounded,
                    title: 'Cashbook',
                    onTap: () {
                      Get.back();
                      Get.to(() => const CashbookScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.account_balance_wallet_rounded,
                    title: 'Balance Sheet',
                    onTap: () {
                      Get.back();
                      Get.to(() => const BalanceSheetScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.monetization_on_rounded,
                    title: 'Investments',
                    onTap: () {
                      Get.back();
                      Get.to(() => const InvestmentsScreen());
                    },
                  ),
                  _buildSectionDivider('Analytics'),
                  _buildDrawerItem(
                    icon: Icons.bar_chart_rounded,
                    title: 'Reports',
                    onTap: () {
                      Get.back();
                      Get.to(() => const ReportsScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.book_rounded,
                    title: 'Journals',
                    onTap: () {
                      Get.back();
                      Get.to(() => const JournalsScreen());
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.history_rounded,
                    title: 'Activity Logs',
                    onTap: () {
                      Get.back();
                      Get.to(() => const ActivityLogsScreen());
                    },
                  ),
                ],
              ),
            ),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFC62828), Color(0xFF8E0000)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Obx(() {
        final user = authController.adminData;
        final name = user['name'] ?? 'Admin User';
        final email = user['email'] ?? 'admin@radhikas.com';

        return Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: Colors.white,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'A',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFC62828),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildSectionDivider(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 12, top: 12, bottom: 4),
      child: Row(
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Divider(
              color: Colors.grey.shade200,
              thickness: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          dense: true,
          visualDensity: VisualDensity.compact,
          minLeadingWidth: 0,
          horizontalTitleGap: 10,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          leading: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 16,
              color: Colors.grey.shade700,
            ),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade800,
            ),
          ),
          onTap: onTap,
          hoverColor: Colors.grey.shade50,
          splashColor: const Color(0xFFC62828).withValues(alpha: 0.1),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Colors.grey.shade200,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  Get.back();
                  final shouldExit = await showExitConfirmationDialog(context);
                  if (shouldExit) {
                    SystemNavigator.pop();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.power_settings_new_rounded,
                        color: Colors.grey.shade800,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Exit',
                        style: TextStyle(
                          color: Colors.grey.shade800,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  Get.back();
                  authController.logout();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.red.shade100,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.logout_rounded,
                        color: Colors.red.shade700,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Logout',
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
