import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'dashboard_screen.dart';

class InvoiceScreen extends StatelessWidget {
  final Map<String, dynamic> order;

  const InvoiceScreen({super.key, required this.order});

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'paid': 
      case 'completed': 
      case 'accepted':
        return Colors.green;
      case 'partial': 
      case 'processing':
        return Colors.orange;
      case 'due': 
      case 'pending':
        return Colors.red;
      case 'cancelled':
        return Colors.red.shade900;
      default: return Colors.grey;
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'N/A';
    try {
      final DateTime date = DateTime.parse(dateStr);
      return DateFormat('dd MMM, yyyy • hh:mm a').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = order['items'] as List<dynamic>? ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text('Invoice Details'.tr),
        elevation: 0,
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Get.offAll(() => const DashboardScreen()),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.check_circle,
              color: Colors.green,
              size: 80,
            ),
            const SizedBox(height: 16),
            Text(
              'Order Placed Successfully!'.tr,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Your order is pending approval.'.tr,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 32),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${'Invoice No:'.tr} ${order['invoice_no']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text('${'Date:'.tr} ${_formatDate(order['date'])}', style: TextStyle(color: Colors.grey.shade700)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('${'Order Status:'.tr} ', style: TextStyle(color: Colors.grey.shade700)),
                        Text('${order['status']?.toString().toUpperCase() ?? 'PENDING'}', 
                          style: TextStyle(
                            color: _getStatusColor(order['status'] ?? 'pending'),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    if (order['delivery_status'] != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text('${'Delivery Status:'.tr} ', style: TextStyle(color: Colors.grey.shade700)),
                          Text('${order['delivery_status']?.toString().toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                        ],
                      ),
                    ],
                    if (order['consignment_id'] != null && order['consignment_id'].toString().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('${'Tracking Code:'.tr} ${order['consignment_id']}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
                    ],
                    if (order['estimate_delivery_date'] != null) ...[
                      const SizedBox(height: 8),
                      Text('${'Est. Delivery:'.tr} ${order['estimate_delivery_date']}', style: TextStyle(color: Colors.grey.shade700)),
                    ],
                    if (order['shipping_address'] != null && order['shipping_address'].toString().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text('${'Shipping Address:'.tr} ${order['shipping_address']}', style: TextStyle(color: Colors.grey.shade700)),
                    ],
                    const Divider(height: 32),
                    Text('Items'.tr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 16),
                    ...items.map((item) {
                      final variantName = item['product_variant']?['name'] ?? 'Product Variant';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text('${item['qty']} x $variantName')),
                            Text('৳${item['total_price']}'),
                          ],
                        ),
                      );
                    }).toList(),
                    const Divider(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total Due'.tr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        Text('৳${order['due_amount']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF0D47A1))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => Get.offAll(() => const DashboardScreen()),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D47A1),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text('Back to Home'.tr),
            ),
          ],
        ),
      ),
    );
  }
}
