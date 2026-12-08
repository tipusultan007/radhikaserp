import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';

class NotificationsScreen extends StatefulWidget {
  final bool hideAppBar;
  const NotificationsScreen({super.key, this.hideAppBar = false});

  @override
  _NotificationsScreenState createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool isLoading = true;
  List notifications = [];

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    try {
      final response = await ApiService.get('/customer/notifications');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            notifications = data['notifications'] ?? [];
            isLoading = false;
          });
        }
        _markAsRead();
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _markAsRead() async {
    try {
      await ApiService.post('/customer/notifications/mark-read', {});
    } catch (e) {
      // Ignore
    }
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'order_processing':
        return Icons.shopping_bag;
      case 'order_shipped':
        return Icons.local_shipping;
      case 'order_delivered':
        return Icons.check_circle;
      case 'payment':
        return Icons.payment;
      default:
        return Icons.notifications;
    }
  }

  Color _getColorForType(String type) {
    switch (type) {
      case 'order_processing':
        return Colors.blue;
      case 'order_shipped':
        return Colors.orange;
      case 'order_delivered':
        return Colors.green;
      case 'payment':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: widget.hideAppBar
          ? null
          : AppBar(
              title: Text('Notifications'.tr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              backgroundColor: const Color(0xFF0A5C36),
              iconTheme: const IconThemeData(color: Colors.white),
            ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
              ? Center(child: Text('No notifications yet'.tr))
              : ListView.builder(
                  itemCount: notifications.length,
                  padding: const EdgeInsets.all(12),
                  itemBuilder: (context, index) {
                    final notif = notifications[index];
                    final data = notif['data'] ?? {};
                    final type = data['type'] ?? 'info';
                    final title = data['title'] ?? 'Alert';
                    final message = data['message'] ?? '';
                    final isRead = notif['read_at'] != null;
                    final date = DateTime.parse(notif['created_at']);
                    
                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      color: isRead ? Colors.white : Colors.blue.shade50,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: _getColorForType(type).withOpacity(0.1),
                          child: Icon(_getIconForType(type), color: _getColorForType(type)),
                        ),
                        title: Text(title, style: TextStyle(fontWeight: isRead ? FontWeight.normal : FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(message, style: TextStyle(color: Colors.grey[700])),
                            const SizedBox(height: 6),
                            Text(DateFormat('MMM dd, yyyy - hh:mm a').format(date), 
                              style: TextStyle(fontSize: 12, color: Colors.grey[500])
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
