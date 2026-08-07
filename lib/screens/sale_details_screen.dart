import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/api_service.dart';
import 'sale_edit_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class SaleDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> sale;
  const SaleDetailsScreen({super.key, required this.sale});

  @override
  State<SaleDetailsScreen> createState() => _SaleDetailsScreenState();
}

class _SaleDetailsScreenState extends State<SaleDetailsScreen> {
  late Map<String, dynamic> sale;
  bool isUpdatingStatus = false;

  static const Color _primary = AppColors.primary;
  static const Color _success = AppColors.success;

  final List<Map<String, dynamic>> _deliveryStatuses = [
    {
      'value': 'pending',
      'label': 'Pending',
      'icon': Icons.hourglass_empty,
      'color': Color(0xFFF59E0B),
    },
    {
      'value': 'processing',
      'label': 'Processing',
      'icon': Icons.settings_outlined,
      'color': Color(0xFF3B82F6),
    },
    {
      'value': 'dispatched',
      'label': 'Dispatched',
      'icon': Icons.local_shipping,
      'color': Color(0xFF8B5CF6),
    },
    {
      'value': 'delivered',
      'label': 'Delivered',
      'icon': Icons.check_circle,
      'color': Color(0xFF10B981),
    },
    {
      'value': 'cancelled',
      'label': 'Cancelled',
      'icon': Icons.cancel,
      'color': Color(0xFFEF4444),
    },
  ];

  @override
  void initState() {
    super.initState();
    sale = widget.sale;
  }

  Map<String, dynamic> _statusInfo(String? status) {
    return _deliveryStatuses.firstWhere(
      (s) => s['value'] == status,
      orElse: () => {
        'value': status ?? 'pending',
        'label': (status ?? 'Pending').toUpperCase(),
        'icon': Icons.circle_outlined,
        'color': const Color(0xFF94A3B8),
      },
    );
  }

  Future<void> updateDeliveryStatus(String newStatus) async {
    setState(() => isUpdatingStatus = true);
    try {
      final response = await ApiService.patch(
        '/admin/sales/' + sale['id'].toString() + '/delivery-status',
        {'delivery_status': newStatus},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() => sale = {...sale, 'delivery_status': newStatus});
        final info = _statusInfo(newStatus);
        Get.snackbar(
          'Status Updated',
          'Delivery status: ' + info['label'],
          backgroundColor: info['color'] as Color,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
          icon: Icon(info['icon'] as IconData, color: Colors.white),
        );
      } else {
        try {
          final err = jsonDecode(response.body);
          Get.snackbar(
            'Error',
            err['error'] ?? 'Failed to update',
            backgroundColor: Colors.red,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
          );
        } catch (_) {
          Get.snackbar(
            'Error',
            'Failed to update status',
            backgroundColor: Colors.red,
            colorText: Colors.white,
            snackPosition: SnackPosition.BOTTOM,
          );
        }
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Connection failed',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      setState(() => isUpdatingStatus = false);
    }
  }

  void showStatusUpdateSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: _primary.withOpacity(0.3),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.local_shipping_outlined,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Update Delivery Status',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Invoice: ' + (sale['invoice_no'] ?? ''),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                child: Column(
                  children: _deliveryStatuses.map((s) {
                    final isCurrent = sale['delivery_status'] == s['value'];
                    final col = s['color'] as Color;
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(ctx).pop();
                        if (!isCurrent)
                          updateDeliveryStatus(s['value'] as String);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? col.withOpacity(0.08)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isCurrent ? col : const Color(0xFFE2E8F0),
                            width: isCurrent ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: col.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                s['icon'] as IconData,
                                color: col,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                s['label'] as String,
                                style: TextStyle(
                                  fontWeight: isCurrent
                                      ? FontWeight.bold
                                      : FontWeight.w500,
                                  color: isCurrent
                                      ? col
                                      : const Color(0xFF1E293B),
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            if (isCurrent)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: col.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'Current',
                                  style: TextStyle(
                                    color: col,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'N/A';
    try {
      DateTime d = DateTime.parse(dateString).toLocal();
      List<String> months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      int h = d.hour == 0 ? 12 : (d.hour > 12 ? d.hour - 12 : d.hour);
      String amPm = d.hour >= 12 ? 'PM' : 'AM';
      String min = d.minute.toString().padLeft(2, '0');
      return d.day.toString() +
          ' ' +
          months[d.month - 1] +
          ', ' +
          d.year.toString() +
          ' ' +
          h.toString() +
          ':' +
          min +
          ' ' +
          amPm;
    } catch (e) {
      return dateString;
    }
  }

  Widget _paymentBadge(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'paid':
        color = Colors.green;
        break;
      case 'partial':
        color = Colors.orange;
        break;
      default:
        color = Colors.red;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Future<void> _shareInvoice() async {
    try {
      Get.snackbar(
        'Processing',
        'Preparing invoice PDF...',
        showProgressIndicator: true,
        duration: const Duration(seconds: 2),
      );
      final response = await ApiService.get(
        '/admin/sales/' + sale['id'].toString() + '/pdf',
      );
      if (response.statusCode == 200) {
        final dir = await getTemporaryDirectory();
        final file = File(
          dir.path + '/Invoice_' + (sale['invoice_no'] ?? 'INV') + '.pdf',
        );
        await file.writeAsBytes(response.bodyBytes);
        await Share.shareXFiles([
          XFile(file.path),
        ], text: 'Invoice ' + (sale['invoice_no'] ?? ''));
      } else {
        Get.snackbar('Error', 'Failed to generate invoice');
      }
    } catch (e) {
      Get.snackbar('Error', 'Could not download invoice');
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = sale['items'] as List<dynamic>? ?? [];
    final currentStatus = _statusInfo(sale['delivery_status']);

    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'Invoice Details',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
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
            onPressed: () => Get.back(),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            onPressed: _shareInvoice,
            tooltip: 'Share / Download Invoice',
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white),
            onPressed: () {
              Get.to(() => SaleEditScreen(sale: sale))?.then((updated) {
                if (updated == true) Get.back();
              });
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCustomerInfo(),
                  const SizedBox(height: 16),
                  _buildDeliveryStatusCard(currentStatus),
                  const SizedBox(height: 24),
                  const Text(
                    'ORDER ITEMS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildItemsList(items),
                  const SizedBox(height: 24),
                  const Text(
                    'PAYMENT SUMMARY',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildSummaryCard(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sale['invoice_no'] ?? 'INV',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: Colors.indigo,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatDate(sale['created_at'] ?? sale['date']),
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Warehouse: ' + (sale['warehouse']?['name'] ?? 'N/A'),
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _paymentBadge(sale['payment_status'] ?? 'unpaid'),
        ],
      ),
    );
  }

  Widget _buildCustomerInfo() {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: Colors.indigo.shade50,
              child: const Icon(Icons.person, color: Colors.indigo),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Customer',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sale['customer']?['name'] ?? 'Walk-in',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if (sale['customer']?['phone'] != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      sale['customer']['phone'],
                      style: const TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryStatusCard(Map<String, dynamic> currentStatus) {
    final col = currentStatus['color'] as Color;
    return Container(
      decoration: BoxDecoration(
        color: col.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: col.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: col.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    currentStatus['icon'] as IconData,
                    color: col,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Delivery Status',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        currentStatus['label'] as String,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: col,
                        ),
                      ),
                      if (sale['delivery_method'] != null)
                        Text(
                          'Method: ' +
                              sale['delivery_method'].toString().toUpperCase(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      if (sale['consignment_id'] != null &&
                          sale['consignment_id'].toString().isNotEmpty)
                        Text(
                          'Tracking: ' + sale['consignment_id'].toString(),
                          style: const TextStyle(
                            color: Colors.indigo,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                if (isUpdatingStatus)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  GestureDetector(
                    onTap: showStatusUpdateSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: col,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: col.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.swap_horiz,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'Update',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Progress stepper
          Container(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: _deliveryStatuses
                  .where((s) => s['value'] != 'cancelled')
                  .map((s) {
                    final sCol = s['color'] as Color;
                    final statusOrder = [
                      'pending',
                      'processing',
                      'dispatched',
                      'delivered',
                    ];
                    final currentIdx = statusOrder.indexOf(
                      sale['delivery_status'] ?? 'pending',
                    );
                    final thisIdx = statusOrder.indexOf(s['value'] as String);
                    final isPast = thisIdx <= currentIdx;
                    final isCurrent = s['value'] == sale['delivery_status'];
                    final isLast = s['value'] == 'delivered';

                    return Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: isPast ? sCol : Colors.grey.shade200,
                                    shape: BoxShape.circle,
                                    boxShadow: isCurrent
                                        ? [
                                            BoxShadow(
                                              color: sCol.withOpacity(0.3),
                                              blurRadius: 6,
                                              spreadRadius: 1,
                                            ),
                                          ]
                                        : [],
                                  ),
                                  child: Icon(
                                    isPast
                                        ? Icons.check
                                        : (s['icon'] as IconData),
                                    color: isPast
                                        ? Colors.white
                                        : Colors.grey.shade400,
                                    size: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  s['label'] as String,
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: isPast ? sCol : Colors.grey.shade400,
                                    fontWeight: isCurrent
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                          if (!isLast)
                            Container(
                              height: 2,
                              width: 16,
                              color: isPast && thisIdx < currentIdx
                                  ? col
                                  : Colors.grey.shade200,
                            ),
                        ],
                      ),
                    );
                  })
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsList(List<dynamic> items) {
    if (items.isEmpty) return const Text('No items found.');
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = items[index];
          final product =
              item['product_variant']?['product']?['name'] ?? 'Unknown Product';
          final variant = item['product_variant']?['name'] ?? '';
          final name = (product + ' ' + variant).trim();
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.inventory_2, color: Colors.grey),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (item['unit_price']?.toString() ?? '0') +
                            '  x  ' +
                            (item['qty']?.toString() ?? '0'),
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  (item['total_price']?.toString() ?? '0'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _summaryRow('Subtotal', sale['subtotal'] ?? '0'),
            _summaryRow('Discount', sale['discount'] ?? '0'),
            _summaryRow('Delivery Charge', sale['delivery_charge'] ?? '0'),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1),
            ),
            _summaryRow('Total Amount', sale['total'] ?? '0', isTotal: true),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Paid Amount',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.green,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    (sale['paid_amount']?.toString() ?? '0'),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            if (double.tryParse(sale['due_amount']?.toString() ?? '0') !=
                    null &&
                double.parse(sale['due_amount'].toString()) > 0) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Due Amount',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.red,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      (sale['due_amount']?.toString() ?? '0'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, dynamic value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isTotal ? Colors.black : Colors.grey.shade700,
              fontSize: isTotal ? 16 : 14,
              fontWeight: isTotal ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          Text(
            value.toString(),
            style: TextStyle(
              color: Colors.black,
              fontSize: isTotal ? 20 : 15,
              fontWeight: isTotal ? FontWeight.w900 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
