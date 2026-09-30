import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'products_screen.dart';
import 'orders_screen.dart';
import 'payments_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'ledger_screen.dart';
import 'monthly_target_screen.dart';
import 'package:badges/badges.dart' as badges;

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AuthController authController = Get.find<AuthController>();
  bool isLoading = true;
  Map<String, dynamic> dueData = {};
  Map<String, dynamic>? activeTargetSummary;
  int unreadNotifications = 0;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    fetchDues();
    fetchUnreadNotifications();
    fetchTargetSummary();
  }

  Future<void> fetchTargetSummary() async {
    try {
      final response = await ApiService.get('/customer/monthly-target');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final activeList = data['active_targets'] as List<dynamic>?;
        if (mounted && activeList != null && activeList.isNotEmpty) {
          setState(() {
            activeTargetSummary = activeList.first;
          });
        } else if (mounted) {
          setState(() {
            activeTargetSummary = null;
          });
        }
      }
    } catch (e) {
      // Ignore background target fetch error
    }
  }

  Future<void> fetchUnreadNotifications() async {
    try {
      final response = await ApiService.get('/customer/notifications');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            unreadNotifications = data['unread_count'] ?? 0;
          });
        }
      }
    } catch (e) {}
  }

  Future<void> fetchDues() async {
    try {
      final response = await ApiService.get('/customer/dues');
      if (response.statusCode == 200) {
        if (mounted) {
          setState(() {
            dueData = jsonDecode(response.body);
          });
        }
      }
    } catch (e) {
      // Handle error
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  void _handleCreateOrder() {
    final totalDueStr = dueData['total_due']?.toString() ?? '0.00';
    final totalDue = double.tryParse(totalDueStr) ?? 0.0;
    
    if (totalDue > 0) {
      Get.dialog(
        AlertDialog(
          title: Text('Order Creation Disabled'.tr),
          content: Text('You cannot make any new orders because you have an outstanding due balance. Please contact with administrator.'.tr),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: Text('OK'.tr, style: const TextStyle(color: Color(0xFF0A5C36))),
            ),
          ],
        ),
      );
    } else {
      Get.to(() => const ProductsScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (_selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
          return false;
        }
        return (await showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: Text('Exit App?'.tr),
                content: Text('Are you sure you want to exit?'.tr),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text('No'.tr, style: const TextStyle(color: Colors.grey)),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text('Yes'.tr, style: const TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            )) ??
            false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6F9),
        appBar: AppBar(
          title: Text(_getAppBarTitle(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          elevation: 0,
          backgroundColor: const Color(0xFF0A5C36),
          foregroundColor: Colors.white,
          centerTitle: true,
          actions: [
            badges.Badge(
              position: badges.BadgePosition.topEnd(top: 8, end: 8),
              showBadge: unreadNotifications > 0,
              badgeContent: Text(
                unreadNotifications.toString(),
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              ),
              child: IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {
                  setState(() => _selectedIndex = 2);
                  fetchUnreadNotifications();
                },
              ),
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => authController.logout(),
            ),
          ],
        ),
        body: _buildBody(),

        // ── Floating Center (+) Action Button for New Order ───────────────────
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: Container(
          height: 60,
          width: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF10B981), Color(0xFF047857)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF059669).withOpacity(0.4),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: FloatingActionButton(
            onPressed: _handleCreateOrder,
            elevation: 0,
            backgroundColor: Colors.transparent,
            child: const Icon(Icons.add, size: 36, color: Colors.white),
          ),
        ),

        // ── Curved Emerald Green Bottom Navigation Bar ─────────────────────
        bottomNavigationBar: BottomAppBar(
          shape: const CircularNotchedRectangle(),
          notchMargin: 8.0,
          color: const Color(0xFF0A5C36),
          elevation: 10,
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(icon: Icons.home_rounded, label: 'Home'.tr, index: 0),
                _buildNavItem(icon: Icons.account_balance_wallet_rounded, label: 'Transaction'.tr, index: 1),
                const SizedBox(width: 48), // Space for center notched FAB
                _buildNavItem(icon: Icons.notifications_rounded, label: 'Notification'.tr, index: 2, badgeCount: unreadNotifications),
                _buildNavItem(icon: Icons.person_rounded, label: 'Profile'.tr, index: 3),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getAppBarTitle() {
    switch (_selectedIndex) {
      case 1:
        return 'Account Ledger'.tr;
      case 2:
        return 'Notifications'.tr;
      case 3:
        return 'My Profile'.tr;
      case 0:
      default:
        return 'Dashboard'.tr;
    }
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 1:
        return const LedgerScreen(hideAppBar: true);
      case 2:
        return const NotificationsScreen(hideAppBar: true);
      case 3:
        return const ProfileScreen(hideAppBar: true);
      case 0:
      default:
        return isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () async {
                  await fetchDues();
                  await fetchUnreadNotifications();
                  await fetchTargetSummary();
                },
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  children: [
                    _buildCompactProfileHeader(),
                    const SizedBox(height: 12),
                    _buildGradientStatsCards(),
                    if (activeTargetSummary != null) _buildMonthlyTargetBanner(),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Quick Actions'.tr, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _buildCompactActionGrid(),
                  ],
                ),
              );
    }
  }

  // ── Compact Profile Header ─────────────────────────────────────────────────
  Widget _buildCompactProfileHeader() {
    final customer = dueData['customer'];
    if (customer == null) return const SizedBox.shrink();

    final name = customer['name'] ?? 'Customer'.tr;
    final phone = customer['phone'] ?? '';
    final district = customer['district'] ?? '';
    final firstLetter = name.isNotEmpty ? name[0].toUpperCase() : 'C';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFF0A5C36).withOpacity(0.12),
            child: Text(
              firstLetter,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0A5C36)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (phone.isNotEmpty) ...[
                      Icon(Icons.phone_outlined, size: 12, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(phone, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                    ],
                    if (district.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Icon(Icons.map_outlined, size: 12, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(district, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Colorful Gradient Dashboard Cards ─────────────────────────────────────
  Widget _buildGradientStatsCards() {
    final totalDue = dueData['total_due']?.toString() ?? '0.00';
    final walletBalance = dueData['wallet_balance']?.toString() ?? '0.00';
    final creditLimit = dueData['credit_limit']?.toString() ?? '0.00';
    final customerType = (dueData['customer']?['customer_type'] ?? 'customer').toString().replaceAll('_', ' ').toUpperCase();

    return Column(
      children: [
        // Card 1: Total Due & Wallet Balance (Purple/Indigo Gradient)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF4A148C), Color(0xFF7B1FA2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4A148C).withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.account_balance_wallet_outlined, size: 16, color: Colors.white.withOpacity(0.85)),
                        const SizedBox(width: 6),
                        Text('Total Due'.tr, style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 12, fontWeight: FontWeight.w500)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '৳$totalDue',
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 40, color: Colors.white.withOpacity(0.2)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.account_balance_outlined, size: 16, color: Colors.white.withOpacity(0.85)),
                        const SizedBox(width: 6),
                        Text('Wallet Balance'.tr, style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 12, fontWeight: FontWeight.w500)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '৳$walletBalance',
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // Card 2: Credit Limit & Customer Type (Emerald/Teal Gradient)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF00695C), Color(0xFF00897B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00695C).withOpacity(0.25),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.credit_score_outlined, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Credit Limit'.tr, style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 11)),
                      Text('৳$creditLimit', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                ),
                child: Text(
                  customerType,
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Monthly Target Banner Widget ──────────────────────────────────────────
  Widget _buildMonthlyTargetBanner() {
    if (activeTargetSummary == null) return const SizedBox.shrink();

    final name = activeTargetSummary!['name'] ?? 'Monthly Target'.tr;
    final targetMonth = activeTargetSummary!['target_month'] ?? '';
    final progressPercent = (activeTargetSummary!['progress_percent'] as num?)?.toDouble() ?? 0.0;
    final totalAchieved = (activeTargetSummary!['total_achieved_qty'] as num?)?.toDouble() ?? 0.0;
    final totalTarget = (activeTargetSummary!['total_target_qty'] as num?)?.toDouble() ?? 0.0;
    final totalBonus = (activeTargetSummary!['total_bonus_amount'] as num?)?.toDouble() ?? 0.0;
    final isTargetMet = activeTargetSummary!['is_target_met'] == true;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(
          color: isTargetMet ? const Color(0xFF10B981) : const Color(0xFF7B1FA2).withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: InkWell(
        onTap: () => Get.to(() => const MonthlyTargetScreen())?.then((_) => fetchTargetSummary()),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7B1FA2).withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.track_changes_rounded, size: 18, color: Color(0xFF7B1FA2)),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Monthly Target'.tr,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                      ),
                      if (targetMonth.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF7B1FA2).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            targetMonth,
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF7B1FA2)),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        'View'.tr,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0A5C36)),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFF0A5C36)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${progressPercent.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: isTargetMet ? const Color(0xFF047857) : const Color(0xFF7B1FA2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (progressPercent / 100).clamp(0.0, 1.0),
                  minHeight: 7,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isTargetMet ? const Color(0xFF10B981) : const Color(0xFF8E24AA),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${'Achieved:'.tr} ${totalAchieved.toStringAsFixed(0)} / ${totalTarget.toStringAsFixed(0)}',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  Text(
                    '${'Bonus:'.tr} ৳${totalBonus.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF7B1FA2)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Compact Mini-Gradient Action Cards Grid ────────────────────────────────
  Widget _buildCompactActionGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 2.2,
      children: [
        _buildGradientActionCard(
          title: 'New Order'.tr,
          icon: Icons.add_shopping_cart_rounded,
          gradient: const LinearGradient(colors: [Color(0xFFFF6D00), Color(0xFFFF9800)]),
          onTap: _handleCreateOrder,
        ),
        _buildGradientActionCard(
          title: 'My Orders'.tr,
          icon: Icons.receipt_long_rounded,
          gradient: const LinearGradient(colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)]),
          onTap: () => Get.to(() => const OrdersScreen()),
        ),
        _buildGradientActionCard(
          title: 'Monthly Target'.tr,
          icon: Icons.track_changes_rounded,
          gradient: const LinearGradient(colors: [Color(0xFF6A1B9A), Color(0xFF8E24AA)]),
          onTap: () => Get.to(() => const MonthlyTargetScreen())?.then((_) => fetchTargetSummary()),
        ),
        _buildGradientActionCard(
          title: 'Ledger'.tr,
          icon: Icons.menu_book_rounded,
          gradient: const LinearGradient(colors: [Color(0xFF1565C0), Color(0xFF2196F3)]),
          onTap: () => Get.to(() => const LedgerScreen()),
        ),
        _buildGradientActionCard(
          title: 'Payments'.tr,
          icon: Icons.payments_rounded,
          gradient: const LinearGradient(colors: [Color(0xFFC2185B), Color(0xFFE91E63)]),
          onTap: () => Get.to(() => const PaymentsScreen()),
        ),
        _buildGradientActionCard(
          title: 'Products'.tr,
          icon: Icons.inventory_2_rounded,
          gradient: const LinearGradient(colors: [Color(0xFF00695C), Color(0xFF00897B)]),
          onTap: () => Get.to(() => const ProductsScreen()),
        ),
      ],
    );
  }

  Widget _buildGradientActionCard({
    required String title,
    required IconData icon,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Bottom Navigation Item Widget ──────────────────────────────────────────
  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
    int badgeCount = 0,
  }) {
    final isSelected = _selectedIndex == index;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            badges.Badge(
              showBadge: badgeCount > 0,
              badgeContent: Text(
                '$badgeCount',
                style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : Colors.white.withOpacity(0.55),
                size: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white.withOpacity(0.55),
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

