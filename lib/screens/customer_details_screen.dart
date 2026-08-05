import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import 'sale_details_screen.dart';
import '../theme/app_theme.dart';
import 'customer_form_screen.dart';
import '../widgets/app_drawer.dart';

class CustomerDetailsScreen extends StatefulWidget {
  final int customerId;

  const CustomerDetailsScreen({super.key, required this.customerId});

  @override
  State<CustomerDetailsScreen> createState() => _CustomerDetailsScreenState();
}

class _CustomerDetailsScreenState extends State<CustomerDetailsScreen> {
  bool isLoading = true;
  Map<String, dynamic>? customer;
  List<dynamic> sales = [];
  List<dynamic> payments = [];

  List<dynamic> ledgerEntries = [];
  bool isLedgerLoading = true;
  bool isLedgerFetchingMore = false;
  ScrollController ledgerScrollController = ScrollController();
  int ledgerCurrentPage = 1;
  int ledgerLastPage = 1;

  bool isSalesLoading = true;
  bool isSalesFetchingMore = false;
  ScrollController salesScrollController = ScrollController();
  int salesCurrentPage = 1;
  int salesLastPage = 1;

  bool isPaymentsLoading = true;
  bool isPaymentsFetchingMore = false;
  ScrollController paymentsScrollController = ScrollController();
  int paymentsCurrentPage = 1;
  int paymentsLastPage = 1;

  @override
  void initState() {
    super.initState();
    fetchCustomerData();
    fetchLedgerData();
    fetchSalesData();
    fetchPaymentsData();
    ledgerScrollController.addListener(() {
      if (ledgerScrollController.position.pixels >= ledgerScrollController.position.maxScrollExtent - 200 &&
          !isLedgerFetchingMore &&
          ledgerCurrentPage < ledgerLastPage) {
        fetchMoreLedgerData();
      }
    });
    salesScrollController.addListener(() {
      if (salesScrollController.position.pixels >= salesScrollController.position.maxScrollExtent - 200 &&
          !isSalesFetchingMore &&
          salesCurrentPage < salesLastPage) {
        fetchMoreSalesData();
      }
    });
    paymentsScrollController.addListener(() {
      if (paymentsScrollController.position.pixels >= paymentsScrollController.position.maxScrollExtent - 200 &&
          !isPaymentsFetchingMore &&
          paymentsCurrentPage < paymentsLastPage) {
        fetchMorePaymentsData();
      }
    });
  }

  @override
  void dispose() {
    ledgerScrollController.dispose();
    salesScrollController.dispose();
    paymentsScrollController.dispose();
    super.dispose();
  }

  Future<void> fetchLedgerData() async {
    setState(() => isLedgerLoading = true);
    ledgerCurrentPage = 1;
    try {
      final response = await ApiService.get('/admin/customers/${widget.customerId}/ledger?page=$ledgerCurrentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['ledger'];
        setState(() {
          ledgerEntries = data['data'] ?? [];
          ledgerCurrentPage = data['current_page'] ?? 1;
          ledgerLastPage = data['last_page'] ?? 1;
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch ledger');
    } finally {
      setState(() => isLedgerLoading = false);
    }
  }

  Future<void> fetchMoreLedgerData() async {
    setState(() => isLedgerFetchingMore = true);
    ledgerCurrentPage++;
    try {
      final response = await ApiService.get('/admin/customers/${widget.customerId}/ledger?page=$ledgerCurrentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['ledger'];
        setState(() {
          ledgerEntries.addAll(data['data'] ?? []);
          ledgerCurrentPage = data['current_page'] ?? 1;
          ledgerLastPage = data['last_page'] ?? 1;
        });
      }
    } finally {
      setState(() => isLedgerFetchingMore = false);
    }
  }

  Future<void> fetchSalesData() async {
    setState(() => isSalesLoading = true);
    salesCurrentPage = 1;
    try {
      final response = await ApiService.get('/admin/customers/${widget.customerId}/sales?page=$salesCurrentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['sales'];
        setState(() {
          sales = data['data'] ?? [];
          salesCurrentPage = data['current_page'] ?? 1;
          salesLastPage = data['last_page'] ?? 1;
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch sales');
    } finally {
      setState(() => isSalesLoading = false);
    }
  }

  Future<void> fetchMoreSalesData() async {
    setState(() => isSalesFetchingMore = true);
    salesCurrentPage++;
    try {
      final response = await ApiService.get('/admin/customers/${widget.customerId}/sales?page=$salesCurrentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['sales'];
        setState(() {
          sales.addAll(data['data'] ?? []);
          salesCurrentPage = data['current_page'] ?? 1;
          salesLastPage = data['last_page'] ?? 1;
        });
      }
    } finally {
      setState(() => isSalesFetchingMore = false);
    }
  }

  Future<void> fetchPaymentsData() async {
    setState(() => isPaymentsLoading = true);
    paymentsCurrentPage = 1;
    try {
      final response = await ApiService.get('/admin/customers/${widget.customerId}/payments?page=$paymentsCurrentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['payments'];
        setState(() {
          payments = data['data'] ?? [];
          paymentsCurrentPage = data['current_page'] ?? 1;
          paymentsLastPage = data['last_page'] ?? 1;
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch payments');
    } finally {
      setState(() => isPaymentsLoading = false);
    }
  }

  Future<void> fetchMorePaymentsData() async {
    setState(() => isPaymentsFetchingMore = true);
    paymentsCurrentPage++;
    try {
      final response = await ApiService.get('/admin/customers/${widget.customerId}/payments?page=$paymentsCurrentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['payments'];
        setState(() {
          payments.addAll(data['data'] ?? []);
          paymentsCurrentPage = data['current_page'] ?? 1;
          paymentsLastPage = data['last_page'] ?? 1;
        });
      }
    } finally {
      setState(() => isPaymentsFetchingMore = false);
    }
  }

  Future<void> fetchCustomerData() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService.get('/admin/customers/${widget.customerId}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          customer = data['customer'];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch customer data');
    } finally {
      setState(() => isLoading = false);
    }
  }


  Future<void> deleteCustomer() async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this customer?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm) {
      try {
        final response = await ApiService.delete('/admin/customers/${widget.customerId}');
        if (response.statusCode == 200) {
          Get.back(); // Go back to customer list
          Get.snackbar('Success', 'Customer deleted');
        } else {
          Get.snackbar('Error', 'Failed to delete customer');
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || customer == null) {
      return Scaffold(
      drawer: AppDrawer(),
        appBar: AppBar(title: const Text('Customer Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(customer!['name'] ?? 'Customer Details', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
              icon: const Icon(Icons.edit_outlined, color: Colors.white),
              tooltip: 'Edit Customer',
              onPressed: () async {
                final result = await Get.to(() => CustomerFormScreen(customer: customer));
                if (result == true) {
                  fetchCustomerData();
                }
              },
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'delete') {
                  deleteCustomer();
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete Customer', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'Overview', icon: Icon(Icons.person_rounded)),
              Tab(text: 'Ledger', icon: Icon(Icons.account_balance_wallet_rounded)),
              Tab(text: 'Sales', icon: Icon(Icons.shopping_cart_rounded)),
              Tab(text: 'Payments', icon: Icon(Icons.receipt_long_rounded)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildOverviewTab(),
            _buildLedgerTab(),
            _buildSalesTab(),
            _buildPaymentsTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildLedgerTab() {
    if (isLedgerLoading) return const Center(child: CircularProgressIndicator());
    if (ledgerEntries.isEmpty) return const Center(child: Text('No ledger entries found'));

    return ListView.builder(
      controller: ledgerScrollController,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      itemCount: ledgerEntries.length + (isLedgerFetchingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == ledgerEntries.length) {
          return const Padding(
            padding: EdgeInsets.all(16.0),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        
        final entry = ledgerEntries[index];
        final debitVal = double.tryParse(entry['debit']?.toString() ?? '0') ?? 0.0;
        final creditVal = double.tryParse(entry['credit']?.toString() ?? '0') ?? 0.0;
        final isDebit = debitVal > 0;
        final amount = isDebit ? debitVal : creditVal;
        final balance = entry['balance'] ?? 0.0;
        final date = DateTime.tryParse(entry['date']) ?? DateTime.now();

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('MMM dd, yyyy').format(date),
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDebit ? Colors.red.shade50 : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isDebit ? 'Charge' : 'Payment',
                        style: TextStyle(
                            color: isDebit ? Colors.red : Colors.green,
                            fontWeight: FontWeight.bold,
                            fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  entry['description'] ?? '',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Amount', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        Text(
                          'BDT ${(double.tryParse(amount.toString()) ?? 0.0).toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isDebit ? Colors.red : Colors.green,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Running Balance', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        Text(
                          'BDT ${(double.tryParse(balance.toString()) ?? 0.0).toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: fetchCustomerData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.blueAccent,
                        child: Text(customer!['name'][0].toUpperCase(), style: const TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(customer!['name'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(customer!['phone'] ?? 'No Phone', style: const TextStyle(color: Colors.grey)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  _infoRow('Address', customer!['address'] ?? 'N/A'),
                  _infoRow('Credit Limit', 'BDT ${customer!['credit_limit'] ?? '0.00'}'),
                  _infoRow('Opening Balance', 'BDT ${customer!['opening_balance'] ?? '0.00'}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _statCard('Total Due', 'BDT ${customer!['total_due'] ?? '0.00'}', Colors.red.shade50, Colors.red.shade700),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _statCard('Wallet Balance', 'BDT ${customer!['wallet_balance'] ?? '0.00'}', Colors.green.shade50, Colors.green.shade700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSalesTab() {
    if (isSalesLoading) return const Center(child: CircularProgressIndicator());
    if (sales.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_cart_outlined, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text('No sales found for this customer.', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
          ],
        ),
      );
    }
    return ListView.builder(
      controller: salesScrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: sales.length + (isSalesFetchingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == sales.length) {
          return const Padding(padding: EdgeInsets.all(16.0), child: Center(child: CircularProgressIndicator()));
        }
        final sale = sales[index];
        final date = DateTime.tryParse(sale['date'] ?? '') ?? DateTime.now();
        final status = sale['payment_status']?.toString().toUpperCase() ?? 'N/A';
        final statusColor = status == 'PAID' ? Colors.green : (status == 'PARTIAL' ? Colors.orange : Colors.red);

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          color: Colors.white,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Get.to(() => SaleDetailsScreen(sale: sale)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${sale['invoice_no'] ?? 'INV'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              DateFormat('MMM dd, yyyy').format(date),
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                            ),
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade400,
                                shape: BoxShape.circle,
                              ),
                            ),
                            Text(
                              '${(sale['items'] as List?)?.length ?? 0} items',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'BDT ${sale['total']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: status == 'PAID' ? Colors.green.shade50 : (status == 'PARTIAL' ? Colors.orange.shade50 : Colors.red.shade50),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaymentsTab() {
    if (isPaymentsLoading) return const Center(child: CircularProgressIndicator());
    if (payments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.payments_outlined, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text('No payments found for this customer.', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
          ],
        ),
      );
    }
    return ListView.builder(
      controller: paymentsScrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: payments.length + (isPaymentsFetchingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == payments.length) {
          return const Padding(padding: EdgeInsets.all(16.0), child: Center(child: CircularProgressIndicator()));
        }
        final payment = payments[index];
        final date = DateTime.tryParse(payment['date'] ?? '') ?? DateTime.now();

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        payment['sale']?['invoice_no'] != null
                            ? 'Payment for ${payment['sale']['invoice_no']}'
                            : 'Manual / Advance Payment',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        DateFormat('MMM dd, yyyy').format(date),
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                      ),
                      if (payment['reference'] != null && payment['reference'].toString().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          payment['reference'].toString(),
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'BDT ${payment['amount']}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        payment['method']?.toString().toUpperCase() ?? 'RECEIVED',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statCard(String title, String value, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Text(title, style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500))),
        ],
      ),
    );
  }

}
