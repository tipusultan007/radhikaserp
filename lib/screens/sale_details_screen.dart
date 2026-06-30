import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/api_service.dart';
import 'sale_edit_screen.dart';

class SaleDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> sale;

  const SaleDetailsScreen({super.key, required this.sale});

  String _formatDate(String? dateString) {
    if (dateString == null) return 'N/A';
    try {
      DateTime d = DateTime.parse(dateString).toLocal();
      List<String> months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      int h = d.hour == 0 ? 12 : (d.hour > 12 ? d.hour - 12 : d.hour);
      String amPm = d.hour >= 12 ? 'PM' : 'AM';
      String min = d.minute.toString().padLeft(2, '0');
      return "${d.day} ${months[d.month - 1]}, ${d.year} $h:$min $amPm";
    } catch (e) {
      return dateString;
    }
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'paid':
        color = Colors.green;
        break;
      case 'partial':
        color = Colors.orange;
        break;
      case 'unpaid':
      case 'due':
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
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
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  Future<void> _shareInvoice(BuildContext context) async {
    try {
      Get.snackbar('Processing', 'Preparing invoice PDF...', showProgressIndicator: true, duration: const Duration(seconds: 2));
      final response = await ApiService.get('/admin/sales/${sale['id']}/pdf');
      if (response.statusCode == 200) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/Invoice_${sale['invoice_no']}.pdf');
        await file.writeAsBytes(response.bodyBytes);
        await Share.shareXFiles([XFile(file.path)], text: 'Invoice ${sale['invoice_no']}');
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

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Invoice Details'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Colors.green),
            onPressed: () => _shareInvoice(context),
            tooltip: 'Share / Download Invoice',
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.indigo),
            onPressed: () {
              Get.to(() => SaleEditScreen(sale: sale))?.then((updated) {
                if (updated == true) {
                  Get.back();
                }
              });
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCustomerDeliveryInfo(),
                  const SizedBox(height: 24),
                  const Text('ORDER ITEMS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
                  const SizedBox(height: 8),
                  _buildItemsList(items),
                  const SizedBox(height: 24),
                  const Text('PAYMENT SUMMARY', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2)),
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
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${sale['invoice_no'] ?? 'INV'}',
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.indigo),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatDate(sale['created_at'] ?? sale['date']),
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(4)),
                      child: Text('Warehouse: ${sale['warehouse']?['name'] ?? 'N/A'}', style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
              _buildStatusBadge(sale['payment_status'] ?? 'unpaid'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerDeliveryInfo() {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 22, backgroundColor: Colors.indigo.shade50, child: const Icon(Icons.person, color: Colors.indigo)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Customer', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 2),
                      Text(sale['customer']?['name'] ?? 'Walk-in', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      if (sale['customer']?['phone'] != null) ...[
                        const SizedBox(height: 2),
                        Text(sale['customer']['phone'], style: const TextStyle(color: Colors.grey, fontSize: 14)),
                      ]
                    ],
                  ),
                ),
              ],
            ),
            if (sale['delivery_status'] != null || sale['delivery_method'] != null) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12.0),
                child: Divider(height: 1),
              ),
              Row(
                children: [
                  CircleAvatar(radius: 22, backgroundColor: Colors.orange.shade50, child: const Icon(Icons.local_shipping, color: Colors.orange)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Delivery Details', style: TextStyle(fontSize: 12, color: Colors.grey)),
                        const SizedBox(height: 2),
                        Text('${sale['delivery_method']?.toString().toUpperCase() ?? 'MANUAL'} - ${sale['delivery_status']?.toString().toUpperCase() ?? 'PENDING'}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        if (sale['consignment_id'] != null && sale['consignment_id'].toString().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text('Tracking: ${sale['consignment_id']}', style: const TextStyle(color: Colors.indigo, fontSize: 13, fontWeight: FontWeight.w600)),
                        ]
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildItemsList(List<dynamic> items) {
    if (items.isEmpty) return const Text('No items found.');
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = items[index];
          final product = item['product_variant']?['product']?['name'] ?? 'Unknown Product';
          final variant = item['product_variant']?['name'] ?? '';
          final name = '$product $variant'.trim();

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.inventory_2, color: Colors.grey),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      const SizedBox(height: 6),
                      Text('৳${item['unit_price']}  x  ${item['qty']}', style: TextStyle(color: Colors.grey.shade700, fontSize: 14, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                Text('৳${item['total_price']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            _summaryRow('Subtotal', sale['subtotal'] ?? '0'),
            _summaryRow('Discount', sale['discount'] ?? '0'),
            _summaryRow('Delivery Charge', sale['delivery_charge'] ?? '0'),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12.0),
              child: Divider(height: 1),
            ),
            _summaryRow('Total Amount', sale['total'] ?? '0', isTotal: true),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Paid Amount', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.green, fontSize: 15)),
                  Text('৳${sale['paid_amount'] ?? '0'}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 16)),
                ],
              ),
            ),
            if (double.tryParse(sale['due_amount']?.toString() ?? '0') != null && double.parse(sale['due_amount'].toString()) > 0) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Due Amount', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.red, fontSize: 15)),
                    Text('৳${sale['due_amount'] ?? '0'}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 16)),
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
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: isTotal ? Colors.black : Colors.grey.shade700, fontSize: isTotal ? 16 : 14, fontWeight: isTotal ? FontWeight.w800 : FontWeight.w500)),
          Text('৳$value', style: TextStyle(color: Colors.black, fontSize: isTotal ? 20 : 15, fontWeight: isTotal ? FontWeight.w900 : FontWeight.w600)),
        ],
      ),
    );
  }
}
