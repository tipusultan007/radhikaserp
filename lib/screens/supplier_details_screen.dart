import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import 'import_details_screen.dart';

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
  List<dynamic> paymentMethods = [];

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
    fetchPaymentMethods();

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

  Future<void> fetchPaymentMethods() async {
    try {
      final response = await ApiService.get('/admin/settlements');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          paymentMethods = data['payment_methods'] ?? [];
        });
      }
    } catch (_) {}
  }

  void showPaymentDialog() async {
    if (paymentMethods.isEmpty) {
      await fetchPaymentMethods();
    }

    final amountController = TextEditingController();
    final referenceController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    int? selectedPaymentMethodId = paymentMethods.isNotEmpty ? paymentMethods[0]['id'] : null;

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 8,
            child: Container(
              padding: const EdgeInsets.all(24),
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.payment_rounded, color: Colors.green.shade700, size: 24),
                        ),
                        const SizedBox(width: 14),
                        const Text(
                          'Make Payment',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF212121)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Amount Input Field
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Amount (৳)',
                        prefixIcon: const Icon(Icons.payments_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Payment Method Dropdown
                    DropdownButtonFormField<int>(
                      value: selectedPaymentMethodId,
                      decoration: InputDecoration(
                        labelText: 'Payment Method / Account',
                        prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                      items: paymentMethods.map<DropdownMenuItem<int>>((pm) {
                        return DropdownMenuItem<int>(
                          value: pm['id'],
                          child: Text(
                            pm['name'] ?? 'Account #${pm['id']}',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setDialogState(() => selectedPaymentMethodId = val);
                      },
                    ),
                    const SizedBox(height: 16),

                    // Date Picker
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
                          labelText: 'Payment Date',
                          prefixIcon: const Icon(Icons.calendar_today_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                        child: Text(
                          DateFormat('dd MMM yyyy').format(selectedDate),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Reference Notes Field
                    TextField(
                      controller: referenceController,
                      decoration: InputDecoration(
                        labelText: 'Reference / Notes',
                        prefixIcon: const Icon(Icons.notes_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Actions
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Get.back(),
                          child: Text('Cancel', style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () async {
                            if (amountController.text.trim().isEmpty) {
                              Get.snackbar(
                                'Validation Error',
                                'Please enter an amount',
                                snackPosition: SnackPosition.BOTTOM,
                                backgroundColor: Colors.red.shade50,
                                colorText: Colors.red.shade700,
                              );
                              return;
                            }
                            
                            Get.back(); // close dialog
                            
                            // Show loading indicator
                            Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
                            
                            try {
                              final response = await ApiService.post('/admin/settlements/pay-supplier', {
                                'supplier_id': widget.supplierId,
                                'amount': amountController.text.trim(),
                                'payment_method_id': selectedPaymentMethodId,
                                'payment_method': selectedPaymentMethodId,
                                'date': DateFormat('yyyy-MM-dd').format(selectedDate),
                                'reference': referenceController.text.trim(),
                              });
                              
                              Get.back(); // close loading indicator
                              
                              if (response.statusCode == 200 || response.statusCode == 201) {
                                Get.snackbar('Success', 'Payment recorded & journal entry posted successfully');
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
                            backgroundColor: Colors.green.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Record Payment', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void showEditPaymentDialog(Map<String, dynamic> payment) async {
    if (paymentMethods.isEmpty) {
      await fetchPaymentMethods();
    }

    final amountController = TextEditingController(text: payment['amount']?.toString() ?? '');
    final referenceController = TextEditingController(text: payment['reference']?.toString() ?? '');
    DateTime selectedDate = DateTime.tryParse(payment['date']?.toString() ?? '') ?? DateTime.now();
    int? selectedPaymentMethodId = payment['payment_method_id'] ?? (paymentMethods.isNotEmpty ? paymentMethods[0]['id'] : null);

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            elevation: 8,
            child: Container(
              padding: const EdgeInsets.all(24),
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.edit_note_rounded, color: Colors.blue.shade700, size: 24),
                        ),
                        const SizedBox(width: 14),
                        const Text(
                          'Edit Payment',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF212121)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Amount Input Field
                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Amount (৳)',
                        prefixIcon: const Icon(Icons.payments_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Payment Method Dropdown
                    DropdownButtonFormField<int>(
                      value: selectedPaymentMethodId,
                      decoration: InputDecoration(
                        labelText: 'Payment Method / Account',
                        prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                      items: paymentMethods.map<DropdownMenuItem<int>>((pm) {
                        return DropdownMenuItem<int>(
                          value: pm['id'],
                          child: Text(
                            pm['name'] ?? 'Account #${pm['id']}',
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setDialogState(() => selectedPaymentMethodId = val);
                      },
                    ),
                    const SizedBox(height: 16),

                    // Date Picker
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
                          labelText: 'Payment Date',
                          prefixIcon: const Icon(Icons.calendar_today_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                        ),
                        child: Text(
                          DateFormat('dd MMM yyyy').format(selectedDate),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Reference Notes Field
                    TextField(
                      controller: referenceController,
                      decoration: InputDecoration(
                        labelText: 'Reference / Notes',
                        prefixIcon: const Icon(Icons.notes_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Actions
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Get.back(),
                          child: Text('Cancel', style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: () async {
                            if (amountController.text.trim().isEmpty) {
                              Get.snackbar(
                                'Validation Error',
                                'Please enter an amount',
                                snackPosition: SnackPosition.BOTTOM,
                                backgroundColor: Colors.red.shade50,
                                colorText: Colors.red.shade700,
                              );
                              return;
                            }
                            
                            Get.back(); // close dialog
                            
                            // Show loading indicator
                            Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
                            
                            try {
                              final response = await ApiService.put('/admin/settlements/payments/${payment['id']}', {
                                'amount': amountController.text.trim(),
                                'payment_method_id': selectedPaymentMethodId,
                                'date': DateFormat('yyyy-MM-dd').format(selectedDate),
                                'reference': referenceController.text.trim(),
                              });
                              
                              Get.back(); // close loading indicator
                              
                              if (response.statusCode == 200) {
                                Get.snackbar('Success', 'Payment updated successfully');
                                // Refresh all data
                                fetchSupplierData();
                                fetchLedgerData();
                                fetchPaymentsData();
                              } else {
                                Get.snackbar('Error', 'Failed to update payment');
                              }
                            } catch (e) {
                              Get.back(); // close loading indicator
                              Get.snackbar('Error', 'Connection failed');
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Update Payment', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void deletePayment(int paymentId) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Payment'),
        content: const Text('Are you sure you want to delete this payment transaction? This will adjust the supplier payable balance back.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Get.back(); // Close confirm dialog
              Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
              try {
                final response = await ApiService.delete('/admin/settlements/payments/$paymentId');
                Get.back(); // Close loading
                if (response.statusCode == 200) {
                  Get.snackbar('Success', 'Payment deleted successfully');
                  fetchSupplierData();
                  fetchLedgerData();
                  fetchPaymentsData();
                } else {
                  Get.snackbar('Error', 'Failed to delete payment');
                }
              } catch (e) {
                Get.back();
                Get.snackbar('Error', 'Connection failed');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete'),
          ),
        ],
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

  String _formatHumanDate(dynamic rawDate) {
    if (rawDate == null || rawDate.toString().isEmpty) return 'N/A';
    final str = rawDate.toString();
    final dt = DateTime.tryParse(str);
    if (dt == null) return str;
    if (dt.hour == 0 && dt.minute == 0 && dt.second == 0) {
      return DateFormat('dd MMM yyyy').format(dt);
    }
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
  }

  String _formatCurrency(dynamic amount) {
    if (amount == null) return '৳0.00';
    final parsed = double.tryParse(amount.toString()) ?? 0.0;
    final formatter = NumberFormat('#,##0.00', 'en_US');
    return '৳${formatter.format(parsed)}';
  }

  Widget _buildPurchasesTab() {
    if (isPurchasesLoading) return const Center(child: CircularProgressIndicator());
    if (purchases.isEmpty) return _emptyState('No purchase records found', Icons.shopping_bag_outlined);

    return RefreshIndicator(
      onRefresh: fetchPurchasesData,
      child: ListView.builder(
        controller: purchasesScrollController,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        itemCount: purchases.length + (isPurchasesFetchingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == purchases.length) {
            return const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final purchase = purchases[index];
          final importNo = purchase['import_no'] ?? 'IMP-#${purchase['id']}';
          final warehouseName = purchase['warehouse']?['name'] ?? 'N/A';
          final totalCost = purchase['total_cost'];
          final formattedDate = _formatHumanDate(purchase['date']);
          final status = purchase['status'] ?? 'Completed';

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: purchase['id'] != null 
                    ? () => Get.to(() => ImportDetailsScreen(importId: purchase['id']))
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.inventory_2_outlined,
                                    color: Colors.blue.shade700,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        importNo,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: Color(0xFF212121),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Icon(Icons.calendar_today_rounded, size: 12, color: Colors.grey.shade500),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              formattedDate,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.blue.shade100),
                            ),
                            child: Text(
                              status.toString().toUpperCase(),
                              style: TextStyle(
                                color: Colors.blue.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(height: 1),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(Icons.storefront_rounded, size: 16, color: Colors.grey.shade600),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    warehouseName,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade700,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Total Cost',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade500,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _formatCurrency(totalCost),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.blue,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPaymentsTab() {
    if (isPaymentsLoading) return const Center(child: CircularProgressIndicator());
    if (payments.isEmpty) return _emptyState('No payment transactions found', Icons.receipt_long_outlined);

    return RefreshIndicator(
      onRefresh: fetchPaymentsData,
      child: ListView.builder(
        controller: paymentsScrollController,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        itemCount: payments.length + (isPaymentsFetchingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == payments.length) {
            return const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final payment = payments[index];
          final amount = payment['amount'];
          final formattedDate = _formatHumanDate(payment['date']);
          final reference = payment['reference'] ?? payment['ref_no'] ?? 'N/A';
          final method = payment['payment_method'] ?? payment['account']?['name'] ?? 'Payment';
          final invoiceNo = payment['sale']?['invoice_no'];

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.green.shade100),
                              ),
                              child: Icon(
                                Icons.payments_rounded,
                                color: Colors.green.shade700,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    method.toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Color(0xFF1E293B),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(Icons.calendar_today_rounded, size: 12, color: Colors.grey.shade500),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          formattedDate,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Text(
                          _formatCurrency(amount),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Colors.green.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(Icons.notes_rounded, size: 15, color: Colors.grey.shade500),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Ref: $reference',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (invoiceNo != null && invoiceNo.toString().isNotEmpty) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Text(
                                'Inv: $invoiceNo',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade800,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          InkWell(
                            onTap: () => showEditPaymentDialog(payment),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.edit_outlined, color: Colors.blue.shade700, size: 18),
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () => deletePayment(payment['id']),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.delete_outline, color: Colors.red.shade700, size: 18),
                            ),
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
      ),
    );
  }

  Widget _emptyState(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 44, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}
