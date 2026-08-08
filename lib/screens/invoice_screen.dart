import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'dashboard_screen.dart';

class _StatusTheme {
  final IconData icon;
  final Color primaryColor;
  final Color bgColor;
  final String title;
  final String description;

  _StatusTheme({
    required this.icon,
    required this.primaryColor,
    required this.bgColor,
    required this.title,
    required this.description,
  });
}

class InvoiceScreen extends StatelessWidget {
  final Map<String, dynamic> order;
  final bool isNewOrder;

  const InvoiceScreen({
    super.key,
    required this.order,
    this.isNewOrder = false,
  });

  _StatusTheme _getDeliveryStatusTheme(String? status) {
    switch (status?.toLowerCase()) {
      case 'accepted':
        return _StatusTheme(
          icon: Icons.task_alt_rounded,
          primaryColor: const Color(0xFF2E7D32),
          bgColor: const Color(0xFFE8F5E9),
          title: isNewOrder
              ? 'Order Placed & Accepted!'.tr
              : 'Order Accepted'.tr,
          description: 'Your order has been approved and accepted.'.tr,
        );
      case 'processing':
        return _StatusTheme(
          icon: Icons.inventory_2_rounded,
          primaryColor: const Color(0xFF1565C0),
          bgColor: const Color(0xFFE3F2FD),
          title: 'Order Processing'.tr,
          description: 'Your order is currently being packed and processed.'.tr,
        );
      case 'dispatched':
        return _StatusTheme(
          icon: Icons.local_shipping_rounded,
          primaryColor: const Color(0xFF6A1B9A),
          bgColor: const Color(0xFFF3E5F5),
          title: 'Order Dispatched'.tr,
          description: 'Your order is on the way for delivery.'.tr,
        );
      case 'delivered':
        return _StatusTheme(
          icon: Icons.verified_user_rounded,
          primaryColor: const Color(0xFF00695C),
          bgColor: const Color(0xFFE0F2F1),
          title: 'Order Delivered'.tr,
          description: 'Your order has been delivered successfully.'.tr,
        );
      case 'cancelled':
        return _StatusTheme(
          icon: Icons.cancel_rounded,
          primaryColor: const Color(0xFFC62828),
          bgColor: const Color(0xFFFFEBEE),
          title: 'Order Cancelled'.tr,
          description: 'This order was cancelled.'.tr,
        );
      case 'pending':
      default:
        return _StatusTheme(
          icon: isNewOrder
              ? Icons.check_circle_rounded
              : Icons.hourglass_top_rounded,
          primaryColor: const Color(0xFFE65100),
          bgColor: const Color(0xFFFFF3E0),
          title: isNewOrder
              ? 'Order Placed Successfully!'.tr
              : 'Pending Approval'.tr,
          description: 'Your order is pending approval by admin.'.tr,
        );
    }
  }

  Color _getPaymentStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'paid':
        return const Color(0xFF2E7D32);
      case 'partial':
        return const Color(0xFFEF6C00);
      case 'due':
      default:
        return const Color(0xFFC62828);
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'N/A';
    try {
      final DateTime date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy, hh:mm a').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  String _getItemName(dynamic item) {
    final variant = item['product_variant'];
    if (variant == null) return item['name'] ?? 'Product Item';

    final productName =
        variant['product']?['name'] ?? variant['name'] ?? 'Product';
    final variantName = variant['name'] ?? '';

    if (variant['product'] != null &&
        variantName.isNotEmpty &&
        variantName.toLowerCase() != productName.toLowerCase()) {
      return '$productName ($variantName)';
    }
    return productName;
  }

  @override
  Widget build(BuildContext context) {
    final items = order['items'] as List<dynamic>? ?? [];
    final deliveryStatus = order['delivery_status']?.toString();
    final statusTheme = _getDeliveryStatusTheme(deliveryStatus);
    final paymentStatus =
        order['payment_status']?.toString().toLowerCase() ?? 'due';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F9),
      appBar: AppBar(
        title: Text(
          isNewOrder ? 'Order Placed'.tr : 'Invoice Details'.tr,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        elevation: 0,
        backgroundColor: const Color(0xFF0A5C36),
        foregroundColor: Colors.white,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(isNewOrder ? Icons.close : Icons.arrow_back),
          onPressed: () {
            if (isNewOrder) {
              Get.offAll(() => const DashboardScreen());
            } else {
              Get.back();
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Stylish Hero Status Card ─────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: statusTheme.bgColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: statusTheme.primaryColor.withOpacity(0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: statusTheme.primaryColor.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: statusTheme.primaryColor.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      statusTheme.icon,
                      size: 36,
                      color: statusTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusTheme.title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: statusTheme.primaryColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          statusTheme.description,
                          style: TextStyle(
                            fontSize: 13,
                            color: statusTheme.primaryColor.withOpacity(0.85),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Professional Invoice Document Paper ─────────────────────────
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.08),
                    blurRadius: 16,
                    spreadRadius: 2,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Invoice Top Ribbon Header
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0A5C36).withOpacity(0.04),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                      border: Border(
                        bottom: BorderSide(color: Colors.grey.shade200),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'INVOICE'.tr,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                                color: Color(0xFF0A5C36),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '#${order['invoice_no'] ?? 'N/A'}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _formatDate(order['date']),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            // Payment Status Pill
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _getPaymentStatusColor(
                                  paymentStatus,
                                ).withOpacity(0.12),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _getPaymentStatusColor(
                                    paymentStatus,
                                  ).withOpacity(0.4),
                                ),
                              ),
                              child: Text(
                                paymentStatus.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: _getPaymentStatusColor(paymentStatus),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Shipping & Delivery Info Grid
                        if (order['shipping_address'] != null &&
                            order['shipping_address']
                                .toString()
                                .isNotEmpty) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 20,
                                color: Color(0xFF0A5C36),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Shipping Address'.tr,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${order['shipping_address']}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Colors.black87,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Extra Order Meta Info
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            if (order['delivery_method'] != null)
                              _buildMetaChip(
                                Icons.local_shipping_outlined,
                                'Method'.tr,
                                order['delivery_method']
                                    .toString()
                                    .toUpperCase(),
                              ),
                            if (order['consignment_id'] != null &&
                                order['consignment_id'].toString().isNotEmpty)
                              _buildMetaChip(
                                Icons.qr_code_2_outlined,
                                'Tracking'.tr,
                                order['consignment_id'].toString(),
                              ),
                            if (order['estimate_delivery_date'] != null &&
                                order['estimate_delivery_date']
                                    .toString()
                                    .isNotEmpty)
                              _buildMetaChip(
                                Icons.event_outlined,
                                'Est. Delivery'.tr,
                                order['estimate_delivery_date'].toString(),
                              ),
                          ],
                        ),

                        const SizedBox(height: 20),
                        const Divider(height: 1),
                        const SizedBox(height: 20),

                        // ── Items Table ──────────────────────────────────────
                        Text(
                          'ORDER ITEMS'.tr,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0A5C36),
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 12),

                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            children: [
                              // Table Header
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(8),
                                    topRight: Radius.circular(8),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 4,
                                      child: Text(
                                        'ITEM',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        'QTY',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        'PRICE',
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        'TOTAL',
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Table Body
                              ...items.asMap().entries.map((entry) {
                                final index = entry.key;
                                final item = entry.value;
                                final itemName = _getItemName(item);
                                final isEven = index % 2 == 0;

                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 10,
                                  ),
                                  color: isEven
                                      ? Colors.white
                                      : Colors.grey.shade50,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 4,
                                        child: Text(
                                          itemName,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          '${item['qty']}',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          '${item['unit_price']}',
                                          textAlign: TextAlign.right,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          '${item['total_price']}',
                                          textAlign: TextAlign.right,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // ── Financial Calculation Summary ───────────────────
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Column(
                            children: [
                              _buildSummaryRow(
                                'Subtotal'.tr,
                                '৳${order['subtotal'] ?? order['total'] ?? '0'}',
                              ),
                              if (order['delivery_charge'] != null &&
                                  (double.tryParse(
                                            order['delivery_charge'].toString(),
                                          ) ??
                                          0) >
                                      0)
                                _buildSummaryRow(
                                  'Delivery Charge'.tr,
                                  '৳${order['delivery_charge']}',
                                ),
                              if (order['discount'] != null &&
                                  (double.tryParse(
                                            order['discount'].toString(),
                                          ) ??
                                          0) >
                                      0)
                                _buildSummaryRow(
                                  'Discount'.tr,
                                  '-৳${order['discount']}',
                                  isDiscount: true,
                                ),
                              const Divider(height: 20),
                              _buildSummaryRow(
                                'Grand Total'.tr,
                                '৳${order['total'] ?? '0'}',
                                isBold: true,
                                fontSize: 16,
                              ),
                              if (order['paid_amount'] != null) ...[
                                const SizedBox(height: 6),
                                _buildSummaryRow(
                                  'Paid Amount'.tr,
                                  '৳${order['paid_amount']}',
                                  textColor: Colors.green.shade700,
                                ),
                              ],
                              const SizedBox(height: 6),
                              _buildSummaryRow(
                                'Total Due'.tr,
                                '৳${order['due_amount'] ?? '0'}',
                                isBold: true,
                                fontSize: 16,
                                textColor: const Color(0xFF0A5C36),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── Action Button ────────────────────────────────────────────────
            ElevatedButton(
              onPressed: () {
                if (isNewOrder) {
                  Get.offAll(() => const DashboardScreen());
                } else {
                  Get.back();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0A5C36),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: Text(
                isNewOrder ? 'Back to Home'.tr : 'Back to Orders'.tr,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaChip(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF0A5C36)),
          const SizedBox(width: 4),
          Text(
            '$label: ',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isBold = false,
    double fontSize = 14,
    Color? textColor,
    bool isDiscount = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: Colors.grey.shade800,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isDiscount ? Colors.red : (textColor ?? Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}
