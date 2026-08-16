import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'package:get/get.dart';
import '../widgets/app_drawer.dart';
import 'sale_details_screen.dart';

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

  Future<void> _handleNotificationClick(Map<String, dynamic> item) async {
    if (item['read_at'] == null) {
      setState(() {
        item['read_at'] = DateTime.now().toIso8601String();
        if (unreadCount > 0) unreadCount--;
      });
      // Optionally update backend in background
      try { ApiService.post('/admin/notifications/mark-read', {}); } catch (e) {}
    }

    final data = item['data'] ?? {};
    final type = item['type'] as String?;
    final innerType = data['type'] as String?;
    final extraData = data['data'] is Map ? data['data'] : {};
    
    String? invoiceNo = data['invoice_no']?.toString() ?? extraData['invoice_no']?.toString();

    bool isOrderRelated = (type != null && type.contains('NewOrder')) || 
                          innerType == 'order' || 
                          innerType == 'dispatch' || 
                          innerType == 'deliver' || 
                          innerType == 'NewOrder';

    if (isOrderRelated && invoiceNo != null) {
      Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
      
      try {
        final response = await ApiService.get('/admin/sales?invoice_no=$invoiceNo');
        Get.back(); // close loader
        
        if (response.statusCode == 200) {
          final resData = jsonDecode(response.body)['sales'];
          final salesList = resData['data'] as List?;
          if (salesList != null && salesList.isNotEmpty) {
            Get.to(() => SaleDetailsScreen(sale: salesList.first));
          } else {
            Get.snackbar('Error', 'Order not found');
          }
        } else {
          Get.snackbar('Error', 'Failed to fetch order details');
        }
      } catch (e) {
        Get.back();
        Get.snackbar('Error', 'Connection failed');
      }
    }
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

  void _showBroadcastDialog() {
    final titleController = TextEditingController();
    final messageController = TextEditingController();
    String selectedTarget = 'all';
    String selectedType = 'promotion';
    int? selectedCustomerId;
    List customersList = [];
    bool isLoadingCustomers = false;

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Send Push Notification', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Target Audience', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<String>(
                    value: selectedTarget,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('📢 All Customers (Broadcast)')),
                      DropdownMenuItem(value: 'specific', child: Text('👤 Specific Customer')),
                    ],
                    onChanged: (val) async {
                      if (val == null) return;
                      setDialogState(() {
                        selectedTarget = val;
                      });
                      if (val == 'specific' && customersList.isEmpty) {
                        setDialogState(() => isLoadingCustomers = true);
                        try {
                          final res = await ApiService.get('/admin/customers?all=1');
                          if (res.statusCode == 200) {
                            final data = jsonDecode(res.body);
                            setDialogState(() {
                              customersList = data['customers'] ?? [];
                            });
                          }
                        } catch (e) {}
                        setDialogState(() => isLoadingCustomers = false);
                      }
                    },
                  ),
                  if (selectedTarget == 'specific') ...[
                    const SizedBox(height: 12),
                    const Text('Select Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 4),
                    isLoadingCustomers
                        ? const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()))
                        : DropdownButtonFormField<int>(
                            value: selectedCustomerId,
                            isExpanded: true,
                            hint: const Text('Choose customer'),
                            decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                            items: customersList.map<DropdownMenuItem<int>>((c) {
                              return DropdownMenuItem<int>(
                                value: c['id'],
                                child: Text('${c['name']} (${c['phone'] ?? ''})', overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            onChanged: (val) => setDialogState(() => selectedCustomerId = val),
                          ),
                  ],
                  const SizedBox(height: 12),
                  const Text('Notification Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                    items: const [
                      DropdownMenuItem(value: 'promotion', child: Text('🏷️ Promotion / Offer')),
                      DropdownMenuItem(value: 'announcement', child: Text('📢 Announcement')),
                      DropdownMenuItem(value: 'due_reminder', child: Text('🔔 Due Reminder')),
                      DropdownMenuItem(value: 'info', child: Text('ℹ️ General Info')),
                    ],
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedType = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      hintText: 'e.g. Special 20% Offer!',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: messageController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Message Body',
                      hintText: 'Enter text that will pop up on customer phones...',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  if (titleController.text.trim().isEmpty || messageController.text.trim().isEmpty) {
                    Get.snackbar('Error', 'Please fill in title and message');
                    return;
                  }
                  if (selectedTarget == 'specific' && selectedCustomerId == null) {
                    Get.snackbar('Error', 'Please select a customer');
                    return;
                  }

                  Get.back();
                  Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
                  try {
                    final response = await ApiService.post('/admin/broadcast-notification', {
                      'title': titleController.text.trim(),
                      'message': messageController.text.trim(),
                      'target': selectedTarget,
                      'customer_id': selectedCustomerId,
                      'type': selectedType,
                    });
                    Get.back();
                    if (response.statusCode == 200) {
                      Get.snackbar('Success', 'Push notification sent successfully!');
                    } else {
                      Get.snackbar('Error', 'Failed to send push notification');
                    }
                  } catch (e) {
                    Get.back();
                    Get.snackbar('Error', 'Connection error');
                  }
                },
                icon: const Icon(Icons.send_rounded),
                label: const Text('Send Push'),
              ),
            ],
          );
        },
      ),
    );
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
          IconButton(
            icon: const Icon(Icons.campaign_rounded, color: Colors.white),
            tooltip: 'Send Promotional Push',
            onPressed: _showBroadcastDialog,
          ),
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
                          onTap: () => _handleNotificationClick(item),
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
