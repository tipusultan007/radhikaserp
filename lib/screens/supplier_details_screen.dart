import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../services/api_service.dart';

class SupplierDetailsScreen extends StatefulWidget {
  final int supplierId;

  const SupplierDetailsScreen({super.key, required this.supplierId});

  @override
  State<SupplierDetailsScreen> createState() => _SupplierDetailsScreenState();
}

class _SupplierDetailsScreenState extends State<SupplierDetailsScreen> {
  bool isLoading = true;
  Map<String, dynamic>? supplier;
  List<dynamic> purchases = [];
  List<dynamic> payments = [];

  List<dynamic> ledgerEntries = [];
  bool isLedgerLoading = true;
  bool isLedgerFetchingMore = false;
  ScrollController ledgerScrollController = ScrollController();
  int ledgerCurrentPage = 1;
  int ledgerLastPage = 1;

  bool isPurchasesLoading = true;
  bool isPurchasesFetchingMore = false;
  ScrollController purchasesScrollController = ScrollController();
  int purchasesCurrentPage = 1;
  int purchasesLastPage = 1;

  bool isPaymentsLoading = true;
  bool isPaymentsFetchingMore = false;
  ScrollController paymentsScrollController = ScrollController();
  int paymentsCurrentPage = 1;
  int paymentsLastPage = 1;

  @override
  void initState() {
    super.initState();
    fetchSupplierData();
    fetchLedgerData();
    fetchPurchasesData();
    fetchPaymentsData();

    ledgerScrollController.addListener(() {
      if (ledgerScrollController.position.pixels >= ledgerScrollController.position.maxScrollExtent - 200 &&
          !isLedgerFetchingMore &&
          ledgerCurrentPage < ledgerLastPage) {
        fetchMoreLedgerData();
      }
    });

    purchasesScrollController.addListener(() {
      if (purchasesScrollController.position.pixels >= purchasesScrollController.position.maxScrollExtent - 200 &&
          !isPurchasesFetchingMore &&
          purchasesCurrentPage < purchasesLastPage) {
        fetchMorePurchasesData();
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
    purchasesScrollController.dispose();
    paymentsScrollController.dispose();
    super.dispose();
  }

  Future<void> fetchSupplierData() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService.get('/admin/suppliers/${widget.supplierId}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          supplier = data['supplier'];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch supplier data');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchLedgerData() async {
    setState(() => isLedgerLoading = true);
    ledgerCurrentPage = 1;
    try {
      final response = await ApiService.get('/admin/suppliers/${widget.supplierId}/ledger?page=$ledgerCurrentPage');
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
      final response = await ApiService.get('/admin/suppliers/${widget.supplierId}/ledger?page=$ledgerCurrentPage');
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

  Future<void> fetchPurchasesData() async {
    setState(() => isPurchasesLoading = true);
    purchasesCurrentPage = 1;
    try {
      final response = await ApiService.get('/admin/suppliers/${widget.supplierId}/purchases?page=$purchasesCurrentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['purchases'];
        setState(() {
          purchases = data['data'] ?? [];
          purchasesCurrentPage = data['current_page'] ?? 1;
          purchasesLastPage = data['last_page'] ?? 1;
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch purchases');
    } finally {
      setState(() => isPurchasesLoading = false);
    }
  }

  Future<void> fetchMorePurchasesData() async {
    setState(() => isPurchasesFetchingMore = true);
    purchasesCurrentPage++;
    try {
      final response = await ApiService.get('/admin/suppliers/${widget.supplierId}/purchases?page=$purchasesCurrentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['purchases'];
        setState(() {
          purchases.addAll(data['data'] ?? []);
          purchasesCurrentPage = data['current_page'] ?? 1;
          purchasesLastPage = data['last_page'] ?? 1;
        });
      }
    } finally {
      setState(() => isPurchasesFetchingMore = false);
    }
  }

  Future<void> fetchPaymentsData() async {
    setState(() => isPaymentsLoading = true);
    paymentsCurrentPage = 1;
    try {
      final response = await ApiService.get('/admin/suppliers/${widget.supplierId}/payments?page=$paymentsCurrentPage');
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
      final response = await ApiService.get('/admin/suppliers/${widget.supplierId}/payments?page=$paymentsCurrentPage');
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

  void showPaymentDialog() {
    final amountController = TextEditingController();
    final referenceController = TextEditingController();
    DateTime selectedDate = DateTime.now();

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Container(
              padding: const EdgeInsets.all(24),
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), shape: BoxShape.circle),
                        child: const Icon(Icons.payment, color: Colors.green),
                      ),
                      const SizedBox(width: 16),
                      const Text('Make Payment', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Amount',
                      prefixIcon: const Icon(Icons.attach_money),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.grey.withOpacity(0.05),
                    ),
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () async {
                      final DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2101),
                      );
                      if (picked != null && picked != selectedDate) {
                        setDialogState(() => selectedDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Date',
                        prefixIcon: const Icon(Icons.calendar_today),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey.withOpacity(0.05),
                      ),
                      child: Text(DateFormat('yyyy-MM-dd').format(selectedDate)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: referenceController,
                    decoration: InputDecoration(
                      labelText: 'Reference / Notes',
                      prefixIcon: const Icon(Icons.notes),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.grey.withOpacity(0.05),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Get.back(),
                        child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: () async {
                          if (amountController.text.trim().isEmpty) {
                            Get.snackbar('Error', 'Please enter an amount', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red.withOpacity(0.1), colorText: Colors.red);
                            return;
                          }
                          
                          Get.back(); // close dialog
                          
                          // Show loading indicator
                          Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
                          
                          try {
                            final response = await ApiService.post('/admin/settlements/pay-supplier', {
                              'supplier_id': widget.supplierId,
                              'amount': amountController.text,
                              'date': DateFormat('yyyy-MM-dd').format(selectedDate),
                              'reference': referenceController.text,
                            });
                            
                            Get.back(); // close loading indicator
                            
                            if (response.statusCode == 200 || response.statusCode == 201) {
                              Get.snackbar('Success', 'Payment recorded successfully');
                              // Refresh all data
                              fetchSupplierData();
                              fetchLedgerData();
                              fetchPaymentsData();
                            } else {
                              Get.snackbar('Error', 'Failed to record payment');
                            }
                          } catch (e) {
                            Get.back(); // close loading indicator
                            Get.snackbar('Error', 'Connection failed');
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('Record Payment'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || supplier == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Supplier Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(supplier!['name'] ?? 'Supplier Details', style: const TextStyle(fontWeight: FontWeight.bold)),
          centerTitle: true,
          elevation: 0,
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Overview', icon: Icon(Icons.person)),
              Tab(text: 'Ledger', icon: Icon(Icons.account_balance_wallet)),
              Tab(text: 'Purchases', icon: Icon(Icons.shopping_bag)),
              Tab(text: 'Payments', icon: Icon(Icons.receipt_long)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildOverviewTab(),
            _buildLedgerTab(),
            _buildPurchasesTab(),
            _buildPaymentsTab(),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: showPaymentDialog,
          icon: const Icon(Icons.payment),
          label: const Text('Make Payment'),
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: fetchSupplierData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), shape: BoxShape.circle),
                        child: Text(supplier!['name'][0].toUpperCase(), style: const TextStyle(fontSize: 32, color: Colors.blue, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(supplier!['name'], style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.phone, size: 16, color: Colors.grey),
                                const SizedBox(width: 8),
                                Text(supplier!['phone'] ?? 'No Phone', style: const TextStyle(color: Colors.grey, fontSize: 16)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Divider(),
                  ),
                  _infoRow(Icons.location_on, 'Address', supplier!['address'] ?? 'N/A'),
                  const SizedBox(height: 16),
                  _infoRow(Icons.map, 'Country', supplier!['country'] ?? 'N/A'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Colors.orange.shade400, Colors.orange.shade600]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.orange.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.account_balance_wallet, color: Colors.white, size: 24),
                    SizedBox(width: 8),
                    Text('Total Payable Balance', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  '৳${supplier!['total_payable'] ?? '0.00'}',
                  style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade600),
        const SizedBox(width: 12),
        SizedBox(width: 100, child: Text(label, style: TextStyle(color: Colors.grey.shade600, fontSize: 16))),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
      ],
    );
  }

  Widget _buildLedgerTab() {
    if (isLedgerLoading) return const Center(child: CircularProgressIndicator());
    if (ledgerEntries.isEmpty) return _emptyState('No ledger entries found', Icons.menu_book);

    return ListView.builder(
      controller: ledgerScrollController,
      padding: const EdgeInsets.all(16),
      itemCount: ledgerEntries.length + (isLedgerFetchingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == ledgerEntries.length) {
          return const Padding(padding: EdgeInsets.all(16.0), child: Center(child: CircularProgressIndicator()));
        }
        
        final entry = ledgerEntries[index];
        final isCredit = (entry['type'] == 'credit'); 
        final amount = double.tryParse(entry['amount'].toString()) ?? 0.0;
        final balance = entry['balance'] ?? 0.0;
        final date = DateTime.tryParse(entry['date']) ?? DateTime.now();

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 1,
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
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isCredit ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isCredit ? 'Bill / Purchase' : 'Payment Made',
                        style: TextStyle(color: isCredit ? Colors.red : Colors.green, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(entry['description'] ?? '', style: const TextStyle(fontSize: 16)),
                const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider(height: 1)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Amount', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          '৳${(double.tryParse(amount.toString()) ?? 0.0).toStringAsFixed(2)}',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isCredit ? Colors.red : Colors.green),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Running Payable', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('৳${(double.tryParse(balance.toString()) ?? 0.0).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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

  Widget _buildPurchasesTab() {
    if (isPurchasesLoading) return const Center(child: CircularProgressIndicator());
    if (purchases.isEmpty) return _emptyState('No purchases found', Icons.shopping_bag_outlined);
    
    return ListView.builder(
      controller: purchasesScrollController,
      padding: const EdgeInsets.all(16),
      itemCount: purchases.length + (isPurchasesFetchingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == purchases.length) {
          return const Padding(padding: EdgeInsets.all(16.0), child: Center(child: CircularProgressIndicator()));
        }
        final purchase = purchases[index];
        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.inventory, color: Colors.blue),
            ),
            title: Text('${purchase['import_no'] ?? 'IMP'}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text('Date: ${purchase['date']}\nWarehouse: ${purchase['warehouse']?['name'] ?? 'N/A'}'),
            ),
            trailing: Text('৳${purchase['total_cost']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue)),
            isThreeLine: true,
          ),
        );
      },
    );
  }

  Widget _buildPaymentsTab() {
    if (isPaymentsLoading) return const Center(child: CircularProgressIndicator());
    if (payments.isEmpty) return _emptyState('No payments found', Icons.receipt_long_outlined);
    
    return ListView.builder(
      controller: paymentsScrollController,
      padding: const EdgeInsets.all(16),
      itemCount: payments.length + (isPaymentsFetchingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == payments.length) {
          return const Padding(padding: EdgeInsets.all(16.0), child: Center(child: CircularProgressIndicator()));
        }
        final payment = payments[index];
        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.payment, color: Colors.green),
            ),
            title: Text('৳${payment['amount']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green)),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text('Date: ${payment['date']}\nRef: ${payment['reference'] ?? 'N/A'}'),
            ),
            trailing: Text(payment['sale']?['invoice_no'] ?? '', style: const TextStyle(color: Colors.grey)),
            isThreeLine: true,
          ),
        );
      },
    );
  }

  Widget _emptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey.withOpacity(0.5)),
          const SizedBox(height: 16),
          Text(message, style: TextStyle(fontSize: 18, color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}
