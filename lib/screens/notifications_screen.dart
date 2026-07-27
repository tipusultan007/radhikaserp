import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'package:get/get.dart';
import '../widgets/app_drawer.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool isLoading = true;
  List notifications = [];
  int unreadCount = 0;

  @override
  void initState() {
    super.initState();
    fetchNotifications();
  }

  Future<void> fetchNotifications() async {
    try {
      final response = await ApiService.get('/admin/notifications');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          notifications = data['notifications'] ?? [];
          unreadCount = data['unread_count'] ?? 0;
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> markAsRead() async {
    if (unreadCount == 0) return;
    
    setState(() {
      unreadCount = 0;
      for (var notif in notifications) {
        notif['read_at'] = DateTime.now().toIso8601String();
      }
    });

    try {
      await ApiService.post('/admin/notifications/mark-read', {});
    } catch (e) {}
  }

  IconData _getIconForType(String? type) {
    if (type == null) return Icons.notifications_rounded;
    if (type.contains('NewOrder')) return Icons.shopping_bag_rounded;
    if (type == 'dispatch') return Icons.local_shipping_rounded;
    if (type == 'deliver') return Icons.check_circle_rounded;
    if (type == 'stock') return Icons.warning_rounded;
    return Icons.notifications_rounded;
  }

  Color _getColorForType(String? type) {
    if (type == null) return AppColors.primary;
    if (type.contains('NewOrder')) return AppColors.primary;
    if (type == 'dispatch') return AppColors.secondary;
    if (type == 'deliver') return AppColors.success;
    if (type == 'stock') return AppColors.error;
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
        actions: [
          if (unreadCount > 0)
            TextButton.icon(
              onPressed: markAsRead,
              icon: const Icon(Icons.done_all_rounded, color: Colors.white, size: 18),
              label: const Text('Mark all read', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
            )
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: fetchNotifications,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: notifications.length,
                    separatorBuilder: (context, index) => const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (context, index) {
                      final item = notifications[index];
                      final data = item['data'] ?? {};
                      final isUnread = item['read_at'] == null;
                      final type = item['type'] as String?;
                      
                      String title = data['title'] ?? data['message'] ?? 'Notification';
                      String subtitle = data['title'] != null ? (data['message'] ?? '') : '';

                      final typeColor = _getColorForType(data['type'] ?? type);

                      return Container(
                        color: isUnread ? AppColors.primary.withValues(alpha: 0.05) : Colors.transparent,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: typeColor.withValues(alpha: 0.1),
                            child: Icon(_getIconForType(data['type'] ?? type), color: typeColor, size: 20),
                          ),
                          title: Text(title, style: TextStyle(fontWeight: isUnread ? FontWeight.bold : FontWeight.normal, fontSize: 14, color: AppColors.onSurface)),
                          subtitle: subtitle.isNotEmpty 
                            ? Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                              )
                            : null,
                          trailing: isUnread 
                            ? Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle))
                            : null,
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined, size: 70, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text('No notifications yet', style: TextStyle(fontSize: 16, color: AppColors.onSurface, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('You\'re all caught up!', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}
