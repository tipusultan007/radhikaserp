import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';

class SettlementsScreen extends StatefulWidget {
  const SettlementsScreen({super.key});

  @override
  State<SettlementsScreen> createState() => _SettlementsScreenState();
}

class _SettlementsScreenState extends State<SettlementsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool isLoading = true;
  
  List<dynamic> allCustomerDues = [];
  List<dynamic> allSupplierPayables = [];
  List<dynamic> paymentMethods = [];

  List<dynamic> filteredCustomerDues = [];
  List<dynamic> filteredSupplierPayables = [];

  int customerCurrentPage = 1;
  int customerLastPage = 1;
  bool isCustomerFetchingMore = false;
  ScrollController customerScrollController = ScrollController();

  int supplierCurrentPage = 1;
  int supplierLastPage = 1;
  bool isSupplierFetchingMore = false;
  ScrollController supplierScrollController = ScrollController();

  TextEditingController customerSearchCtrl = TextEditingController();
  TextEditingController supplierSearchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchSettlements();
    customerScrollController.addListener(() {
      if (customerScrollController.position.pixels >= customerScrollController.position.maxScrollExtent - 200 &&
          !isCustomerFetchingMore &&
          customerCurrentPage < customerLastPage) {
        fetchMoreCustomers();
      }
    });
    supplierScrollController.addListener(() {
      if (supplierScrollController.position.pixels >= supplierScrollController.position.maxScrollExtent - 200 &&
          !isSupplierFetchingMore &&
          supplierCurrentPage < supplierLastPage) {
        fetchMoreSuppliers();
      }
    });
  }

  @override
  void dispose() {
    customerScrollController.dispose();
    supplierScrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> fetchSettlements() async {
    setState(() => isLoading = true);
    customerCurrentPage = 1;
    supplierCurrentPage = 1;
    try {
      final response = await ApiService.get('/admin/settlements?customer_page=$customerCurrentPage&supplier_page=$supplierCurrentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          allCustomerDues = data['customer_dues']?['data'] ?? [];
          customerCurrentPage = data['customer_dues']?['current_page'] ?? 1;
          customerLastPage = data['customer_dues']?['last_page'] ?? 1;

          allSupplierPayables = data['supplier_payables']?['data'] ?? [];
          supplierCurrentPage = data['supplier_payables']?['current_page'] ?? 1;
          supplierLastPage = data['supplier_payables']?['last_page'] ?? 1;

          paymentMethods = data['payment_methods'] ?? [];
          
          _filterCustomers(customerSearchCtrl.text);
          _filterSuppliers(supplierSearchCtrl.text);
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch settlements');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchMoreCustomers() async {
    setState(() => isCustomerFetchingMore = true);
    customerCurrentPage++;
    try {
      final response = await ApiService.get('/admin/settlements?customer_page=$customerCurrentPage&supplier_page=$supplierCurrentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          allCustomerDues.addAll(data['customer_dues']?['data'] ?? []);
          customerCurrentPage = data['customer_dues']?['current_page'] ?? 1;
          customerLastPage = data['customer_dues']?['last_page'] ?? 1;
          _filterCustomers(customerSearchCtrl.text);
        });
      }
    } finally {
      setState(() => isCustomerFetchingMore = false);
    }
  }

  Future<void> fetchMoreSuppliers() async {
    setState(() => isSupplierFetchingMore = true);
    supplierCurrentPage++;
    try {
      final response = await ApiService.get('/admin/settlements?customer_page=$customerCurrentPage&supplier_page=$supplierCurrentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          allSupplierPayables.addAll(data['supplier_payables']?['data'] ?? []);
          supplierCurrentPage = data['supplier_payables']?['current_page'] ?? 1;
          supplierLastPage = data['supplier_payables']?['last_page'] ?? 1;
          _filterSuppliers(supplierSearchCtrl.text);
        });
      }
    } finally {
      setState(() => isSupplierFetchingMore = false);
    }
  }

  void _filterCustomers(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredCustomerDues = allCustomerDues;
      } else {
        filteredCustomerDues = allCustomerDues.where((c) {
          final name = (c['name'] ?? '').toString().toLowerCase();
          final phone = (c['phone'] ?? '').toString().toLowerCase();
          final q = query.toLowerCase();
          return name.contains(q) || phone.contains(q);
        }).toList();
      }
    });
  }

  void _filterSuppliers(String query) {
    setState(() {
      if (query.isEmpty) {
        filteredSupplierPayables = allSupplierPayables;
      } else {
        filteredSupplierPayables = allSupplierPayables.where((s) {
          final name = (s['name'] ?? '').toString().toLowerCase();
          final phone = (s['phone'] ?? '').toString().toLowerCase();
          final q = query.toLowerCase();
          return name.contains(q) || phone.contains(q);
        }).toList();
      }
    });
  }

  Future<void> processPayment(String endpoint, Map<String, dynamic> data) async {
    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
    try {
      final response = await ApiService.post(endpoint, data);
      Get.back(); // close loading
      if (response.statusCode == 200) {
        Get.back(); // close dialog
        fetchSettlements();
        Get.snackbar('Success', 'Payment processed successfully');
      } else {
        Get.snackbar('Error', 'Failed to process payment');
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed');
    }
  }

  void showPaymentDialog(bool isCustomer, Map<String, dynamic> entity) {
    if (paymentMethods.isEmpty) {
      Get.snackbar('Error', 'No payment methods available');
      return;
    }

    final amountController = TextEditingController();
    final refController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    int selectedPaymentMethodId = paymentMethods[0]['id'];

    final dueAmount = isCustomer ? entity['total_due'] : entity['total_payable'];

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Pay ${isCustomer ? 'Customer' : 'Supplier'}: ${entity['name']}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.red.shade700),
                        const SizedBox(width: 8),
                        Text('Outstanding: ৳$dueAmount', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red.shade700, fontSize: 16)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: amountController,
                    decoration: const InputDecoration(labelText: 'Amount (৳)', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                  ),
                  if (isCustomer)
                    const Padding(
                      padding: EdgeInsets.only(top: 8.0, bottom: 8.0),
                      child: Text('Any amount over the outstanding due will be securely stored as Customer Advance in their wallet.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ),
                  const SizedBox(height: 12),

                  DropdownButtonFormField<int>(
                    value: selectedPaymentMethodId,
                    decoration: const InputDecoration(labelText: 'Payment Method', border: OutlineInputBorder()),
                    items: paymentMethods.map((pm) => DropdownMenuItem<int>(value: pm['id'], child: Text(pm['name']))).toList(),
                    onChanged: (val) => setDialogState(() => selectedPaymentMethodId = val!),
                  ),
                  const SizedBox(height: 12),

                  InkWell(
                    onTap: () async {
                      DateTime? picked = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime(2000), lastDate: DateTime(2100));
                      if (picked != null) setDialogState(() => selectedDate = picked);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Date', border: OutlineInputBorder()),
                      child: Text(selectedDate.toString().split(' ')[0]),
                    ),
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: refController,
                    decoration: const InputDecoration(labelText: 'Reference Note', border: OutlineInputBorder()),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  if (amountController.text.isEmpty) {
                    Get.snackbar('Error', 'Please enter an amount');
                    return;
                  }

                  final endpoint = isCustomer ? '/admin/settlements/pay-customer' : '/admin/settlements/pay-supplier';
                  final data = {
                    if (isCustomer) 'customer_id': entity['id'] else 'supplier_id': entity['id'],
                    'amount': amountController.text,
                    'payment_method_id': selectedPaymentMethodId,
                    'date': selectedDate.toString().split(' ')[0],
                    'reference': refController.text,
                  };
                  processPayment(endpoint, data);
                },
                child: const Text('Process Payment'),
              ),
            ],
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Due Management'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Customer Dues'),
            Tab(text: 'Supplier Payables'),
          ],
        ),
      ),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : TabBarView(
            controller: _tabController,
            children: [
              // Customer Dues Tab
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: TextField(
                      controller: customerSearchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Search Customers...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      onChanged: _filterCustomers,
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: customerScrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filteredCustomerDues.length + (isCustomerFetchingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == filteredCustomerDues.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final customer = filteredCustomerDues[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: ListTile(
                            leading: const CircleAvatar(backgroundColor: Colors.red, child: Icon(Icons.person, color: Colors.white)),
                            title: Text(customer['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('Phone: ${customer['phone'] ?? 'N/A'}\nDue: ৳${customer['total_due']}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                            trailing: ElevatedButton(
                              onPressed: () => showPaymentDialog(true, customer),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                              child: const Text('Receive', style: TextStyle(color: Colors.white)),
                            ),
                            isThreeLine: true,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              
              // Supplier Payables Tab
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: TextField(
                      controller: supplierSearchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Search Suppliers...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      onChanged: _filterSuppliers,
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: supplierScrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filteredSupplierPayables.length + (isSupplierFetchingMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == filteredSupplierPayables.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        final supplier = filteredSupplierPayables[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: ListTile(
                            leading: const CircleAvatar(backgroundColor: Colors.orange, child: Icon(Icons.business, color: Colors.white)),
                            title: Text(supplier['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('Phone: ${supplier['phone'] ?? 'N/A'}\nPayable: ৳${supplier['total_payable']}', style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                            trailing: ElevatedButton(
                              onPressed: () => showPaymentDialog(false, supplier),
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                              child: const Text('Pay', style: TextStyle(color: Colors.white)),
                            ),
                            isThreeLine: true,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
    );
  }
}
