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
  int unreadNotifications = 0;

  @override
  void initState() {
    super.initState();
    fetchDues();
    fetchUnreadNotifications();
  }

  Future<void> fetchUnreadNotifications() async {
    try {
      final response = await ApiService.get('/customer/notifications');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          unreadNotifications = data['unread_count'] ?? 0;
        });
      }
    } catch (e) {}
  }

  Future<void> fetchDues() async {
    try {
      final response = await ApiService.get('/customer/dues');
      if (response.statusCode == 200) {
        setState(() {
          dueData = jsonDecode(response.body);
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
    return WillPopScope(
      onWillPop: () async {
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
        )) ?? false;
      },
      child: Scaffold(
        appBar: AppBar(
        title: Text('Dashboard'.tr),
        elevation: 0,
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
        actions: [
          badges.Badge(
            position: badges.BadgePosition.topEnd(top: 8, end: 8),
            showBadge: unreadNotifications > 0,
            badgeContent: Text(
              unreadNotifications.toString(),
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
            ),
            child: IconButton(
              icon: const Icon(Icons.notifications),
              onPressed: () {
                Get.to(() => NotificationsScreen())?.then((_) => fetchUnreadNotifications());
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => authController.logout(),
          ),
        ],
      ),
      body: isLoading 
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: fetchDues,
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _buildProfileHeader(context),
                const SizedBox(height: 16),
                _buildDueCard(context),
                const SizedBox(height: 16),
                Text('Quick Actions'.tr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                _buildActionGrid(context),
              ],
            ),
          ),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    final customer = dueData['customer'];
    if (customer == null) return const SizedBox.shrink();

    final name = customer['name'] ?? 'Unknown'.tr;
    final phone = customer['phone'] ?? 'No phone'.tr;
    final address = customer['address'] ?? 'No address provided'.tr;
    final firstLetter = name.isNotEmpty ? name[0].toUpperCase() : 'U';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xFF0D47A1).withOpacity(0.1),
            child: Text(
              firstLetter,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.phone_outlined, size: 14, color: Colors.grey.shade600),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        phone,
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2.0),
                      child: Icon(Icons.location_on_outlined, size: 14, color: Colors.grey.shade600),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        address,
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                        maxLines: 2,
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
    );
  }

  Widget _buildDueCard(BuildContext context) {
    final totalDue = dueData['total_due']?.toString() ?? '0.00';
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF0D47A1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Total Due'.tr, style: const TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 4),
          Text(
            '৳$totalDue',
            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildActionGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.3,
      children: [
        _buildActionCard(
          context,
          icon: Icons.add_shopping_cart,
          title: 'New Order'.tr,
          color: Colors.orange,
          onTap: () {
            Get.to(() => const ProductsScreen());
          },
        ),
        _buildActionCard(
          context,
          icon: Icons.list_alt,
          title: 'My Orders'.tr,
          color: Colors.green,
          onTap: () {
            Get.to(() => const OrdersScreen());
          },
        ),
        _buildActionCard(
          context,
          icon: Icons.payment,
          title: 'Payments'.tr,
          color: Colors.purple,
          onTap: () {
            Get.to(() => const PaymentsScreen());
          },
        ),
        _buildActionCard(
          context,
          icon: Icons.person,
          title: 'Profile'.tr,
          color: Colors.teal,
          onTap: () {
            Get.to(() => const ProfileScreen());
          },
        ),
        _buildActionCard(
          context,
          icon: Icons.account_balance_wallet,
          title: 'Ledger'.tr,
          color: Colors.blueGrey,
          onTap: () {
            Get.to(() => const LedgerScreen());
          },
        ),
      ],
    );
  }

  Widget _buildActionCard(BuildContext context, {required IconData icon, required String title, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24, color: color),
            ),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
