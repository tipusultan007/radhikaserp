import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import 'sale_details_screen.dart';
import '../theme/app_theme.dart';
import 'customer_form_screen.dart';
import '../widgets/app_drawer.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/whatsapp_share_modal.dart';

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

  // Customer Statement & Filter Variables
  DateTime? filterStartDate;
  DateTime? filterEndDate;
  bool isStatementLoading = false;
  double statementOpeningBalance = 0.0;
  double statementPeriodDebit = 0.0;
  double statementPeriodCredit = 0.0;
  double statementClosingBalance = 0.0;
  String? statementUrl;
  List<dynamic> statementEntries = [];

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
    fetchStatementData();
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

  Future<void> fetchStatementData() async {
    setState(() => isStatementLoading = true);
    try {
      String url = '/admin/customers/${widget.customerId}/statement';
      List<String> params = [];
      if (filterStartDate != null) {
        params.add('start_date=${DateFormat('yyyy-MM-dd').format(filterStartDate!)}');
      }
      if (filterEndDate != null) {
        params.add('end_date=${DateFormat('yyyy-MM-dd').format(filterEndDate!)}');
      }
      if (params.isNotEmpty) {
        url += '?${params.join('&')}';
      }

      final response = await ApiService.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          statementOpeningBalance = double.tryParse(data['opening_balance']?.toString() ?? '0') ?? 0.0;
          statementPeriodDebit = double.tryParse(data['period_debit']?.toString() ?? '0') ?? 0.0;
          statementPeriodCredit = double.tryParse(data['period_credit']?.toString() ?? '0') ?? 0.0;
          statementClosingBalance = double.tryParse(data['closing_balance']?.toString() ?? '0') ?? 0.0;
          statementUrl = data['statement_url'];
          statementEntries = data['entries'] ?? [];
        });
      }
    } catch (e) {
      // Fallback silently if not available
    } finally {
      if (mounted) {
        setState(() => isStatementLoading = false);
      }
    }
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
              icon: const Icon(Icons.chat_bubble_rounded, color: Colors.white),
              tooltip: 'Share via WhatsApp',
              onPressed: () {
                WhatsappShareModal.show(
                  context,
                  customer: customer!,
                  statementUrl: statementUrl ?? customer!['statement_url'],
                  startDate: filterStartDate != null ? DateFormat('yyyy-MM-dd').format(filterStartDate!) : null,
                  endDate: filterEndDate != null ? DateFormat('yyyy-MM-dd').format(filterEndDate!) : null,
                  openingBalance: statementOpeningBalance,
                  periodDebit: statementPeriodDebit,
                  periodCredit: statementPeriodCredit,
                  closingBalance: statementClosingBalance,
                );
              },
            ),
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

  Future<void> _pickDate({required bool isStart}) async {
    final initialDate = isStart
        ? (filterStartDate ?? DateTime.now())
        : (filterEndDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          filterStartDate = picked;
        } else {
          filterEndDate = picked;
        }
      });
      fetchStatementData();
    }
  }

  void _resetDateFilter() {
    setState(() {
      filterStartDate = null;
      filterEndDate = null;
    });
    fetchStatementData();
  }

  Widget _buildLedgerTab() {
    final dateFormat = DateFormat('dd MMM, yyyy');

    return RefreshIndicator(
      onRefresh: () async {
        await fetchStatementData();
        await fetchLedgerData();
      },
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        children: [
          // ── Date Range Filter Card ──────────────────────────────
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.date_range_rounded, size: 16, color: Color(0xFF0F766E)),
                          const SizedBox(width: 6),
                          Text(
                            'STATEMENT PERIOD FILTER',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      if (filterStartDate != null || filterEndDate != null)
                        TextButton(
                          onPressed: _resetDateFilter,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(40, 20),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Reset', style: TextStyle(fontSize: 11, color: Colors.red)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      // From Date
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(isStart: true),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today_outlined, size: 14, color: Colors.grey.shade600),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    filterStartDate != null ? dateFormat.format(filterStartDate!) : 'From Date',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: filterStartDate != null ? Colors.black87 : Colors.grey.shade500,
                                      fontWeight: filterStartDate != null ? FontWeight.bold : FontWeight.normal,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // To Date
                      Expanded(
                        child: InkWell(
                          onTap: () => _pickDate(isStart: false),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.calendar_today_outlined, size: 14, color: Colors.grey.shade600),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    filterEndDate != null ? dateFormat.format(filterEndDate!) : 'To Date',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: filterEndDate != null ? Colors.black87 : Colors.grey.shade500,
                                      fontWeight: filterEndDate != null ? FontWeight.bold : FontWeight.normal,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // ── Statement Snapshot 4-Metric Row ────────────────────
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  'Opening Bal',
                  '৳ ${statementOpeningBalance.toStringAsFixed(0)}',
                  Colors.grey.shade700,
                  Colors.grey.shade100,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildMetricTile(
                  'Purchases (+)',
                  '৳ ${statementPeriodDebit.toStringAsFixed(0)}',
                  Colors.red.shade700,
                  Colors.red.shade50,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildMetricTile(
                  'Payments (-)',
                  '৳ ${statementPeriodCredit.toStringAsFixed(0)}',
                  Colors.green.shade700,
                  Colors.green.shade50,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildMetricTile(
                  'Closing Due',
                  '৳ ${statementClosingBalance.toStringAsFixed(0)}',
                  statementClosingBalance > 0 ? Colors.red.shade700 : Colors.green.shade700,
                  statementClosingBalance > 0 ? Colors.red.shade50 : Colors.green.shade50,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Statement Action Buttons Row ───────────────────────
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    WhatsappShareModal.show(
                      context,
                      customer: customer!,
                      statementUrl: statementUrl ?? customer!['statement_url'],
                      startDate: filterStartDate != null ? DateFormat('yyyy-MM-dd').format(filterStartDate!) : null,
                      endDate: filterEndDate != null ? DateFormat('yyyy-MM-dd').format(filterEndDate!) : null,
                      openingBalance: statementOpeningBalance,
                      periodDebit: statementPeriodDebit,
                      periodCredit: statementPeriodCredit,
                      closingBalance: statementClosingBalance,
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_rounded, size: 16, color: Colors.white),
                  label: const Text('Share Statement', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (statementUrl != null && statementUrl!.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse(statementUrl!);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 16, color: Colors.red),
                  label: const Text('View PDF', style: TextStyle(fontSize: 12, color: Colors.red, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 14),

          // Section Title
          Text(
            'TRANSACTION LEDGER',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),

          // ── Ledger Entries List ────────────────────────────────
          if (isStatementLoading)
            const Padding(
              padding: EdgeInsets.all(32.0),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (statementEntries.isEmpty && ledgerEntries.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Center(child: Text('No transactions recorded for this period.')),
            )
          else
            ..._buildLedgerEntriesList(),
        ],
      ),
    );
  }

  Widget _buildMetricTile(String title, String value, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: textColor.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: textColor.withValues(alpha: 0.85),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: textColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildLedgerEntriesList() {
    final list = statementEntries.isNotEmpty ? statementEntries : ledgerEntries;

    return list.map<Widget>((entry) {
      final debitVal = double.tryParse(entry['debit']?.toString() ?? '0') ?? 0.0;
      final creditVal = double.tryParse(entry['credit']?.toString() ?? '0') ?? 0.0;
      final isDebit = debitVal > 0;
      final amount = isDebit ? debitVal : creditVal;
      final balance = entry['running_balance'] ?? entry['balance'] ?? 0.0;
      final date = DateTime.tryParse(entry['date']?.toString() ?? '') ?? DateTime.now();

      String desc = entry['description']?.toString() ?? '';
      if (desc.isEmpty) {
        if (isDebit) {
          desc = 'Sale Invoice (${entry['ref_no'] ?? 'INV'})';
        } else {
          desc = 'Payment Received (${entry['ref_no'] ?? 'PAY'})';
        }
      }

      final method = (entry['payment_method'] ?? '').toString();

      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    DateFormat('dd MMM, yyyy').format(date),
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 11),
                  ),
                  Row(
                    children: [
                      if (method.isNotEmpty && method != '—')
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            method,
                            style: TextStyle(color: Colors.grey.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDebit ? Colors.red.shade50 : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          isDebit ? 'Debit (+)' : 'Credit (-)',
                          style: TextStyle(
                            color: isDebit ? Colors.red.shade700 : Colors.green.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                desc,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Amount', style: TextStyle(color: Colors.grey.shade500, fontSize: 10)),
                      Text(
                        '৳ ${(double.tryParse(amount.toString()) ?? 0.0).toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: isDebit ? Colors.red.shade700 : Colors.green.shade700,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Running Balance', style: TextStyle(color: Colors.grey.shade500, fontSize: 10)),
                      Text(
                        '৳ ${(double.tryParse(balance.toString()) ?? 0.0).toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }).toList();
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
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              WhatsappShareModal.show(
                context,
                customer: customer!,
                statementUrl: statementUrl ?? customer!['statement_url'],
              );
            },
            icon: const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 20),
            label: const Text(
              'Share Customer via WhatsApp',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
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
