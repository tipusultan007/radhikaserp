import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';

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
    if (type == null) return Icons.notifications;
    if (type.contains('NewOrder')) return Icons.shopping_bag;
    if (type == 'dispatch') return Icons.local_shipping;
    if (type == 'deliver') return Icons.check_circle;
    if (type == 'stock') return Icons.warning;
    return Icons.notifications;
  }

  Color _getColorForType(String? type) {
    if (type == null) return Colors.blue;
    if (type.contains('NewOrder')) return Colors.green;
    if (type == 'dispatch') return Colors.orange;
    if (type == 'deliver') return Colors.teal;
    if (type == 'stock') return Colors.red;
    return Colors.blue;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unreadCount > 0)
            TextButton.icon(
              onPressed: markAsRead,
              icon: const Icon(Icons.done_all, color: Colors.white),
              label: const Text('Mark all read', style: TextStyle(color: Colors.white)),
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
                    itemCount: notifications.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = notifications[index];
                      final data = item['data'] ?? {};
                      final isUnread = item['read_at'] == null;
                      final type = item['type'] as String?;
                      
                      String title = data['title'] ?? data['message'] ?? 'Notification';
                      String subtitle = data['title'] != null ? (data['message'] ?? '') : '';

                      return Container(
                        color: isUnread ? Colors.blue.withOpacity(0.05) : Colors.transparent,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: _getColorForType(data['type'] ?? type).withOpacity(0.1),
                            child: Icon(_getIconForType(data['type'] ?? type), color: _getColorForType(data['type'] ?? type)),
                          ),
                          title: Text(title, style: TextStyle(fontWeight: isUnread ? FontWeight.bold : FontWeight.normal)),
                          subtitle: subtitle.isNotEmpty 
                            ? Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(subtitle),
                              )
                            : null,
                          trailing: isUnread 
                            ? Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle))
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
          Icon(Icons.notifications_off_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('No notifications yet', style: TextStyle(fontSize: 18, color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('You\'re all caught up!', style: TextStyle(color: Colors.grey.shade500)),
        ],
      ),
    );
  }
}
