import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import 'sale_details_screen.dart';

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

  Future<void> saveCustomer(Map<String, dynamic> data) async {
    try {
      final response = await ApiService.put('/admin/customers/${widget.customerId}', data);
      
      if (response.statusCode == 200) {
        Get.back();
        fetchCustomerData();
        Get.snackbar('Success', 'Customer updated successfully');
      } else {
        Get.snackbar('Error', 'Failed to update customer');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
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

  void showCustomerDialog() {
    final nameController = TextEditingController(text: customer?['name']);
    final phoneController = TextEditingController(text: customer?['phone']);
    final emailController = TextEditingController(text: customer?['email']);
    final passwordController = TextEditingController();
    final addressController = TextEditingController(text: customer?['address']);
    final creditLimitController = TextEditingController(text: customer?['credit_limit']?.toString() ?? '0');
    final openingBalanceController = TextEditingController(text: customer?['opening_balance']?.toString() ?? '0');
    String selectedCustomerType = customer?['customer_type'] ?? 'customer';

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: StatefulBuilder(
          builder: (context, setDialogState) {
            return Container(
              width: 400,
              padding: const EdgeInsets.all(24),
              child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), shape: BoxShape.circle),
                    child: const Icon(Icons.edit, color: Colors.blue),
                  ),
                  const SizedBox(width: 16),
                  const Text('Edit Customer', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 24),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildTextField(nameController, 'Name', Icons.person),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: selectedCustomerType,
                        decoration: InputDecoration(
                          labelText: 'Customer Type',
                          prefixIcon: const Icon(Icons.group, color: Colors.blue),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: Colors.grey.withOpacity(0.05),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'customer', child: Text('Customer')),
                          DropdownMenuItem(value: 'dealer', child: Text('Dealer')),
                          DropdownMenuItem(value: 'special_dealer', child: Text('Special Dealer')),
                        ],
                        onChanged: (value) {
                          if (value != null) setDialogState(() => selectedCustomerType = value);
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(phoneController, 'Phone', Icons.phone),
                      const SizedBox(height: 16),
                      _buildTextField(emailController, 'Email', Icons.email),
                      const SizedBox(height: 16),
                      _buildTextField(passwordController, 'Password (leave blank to keep unchanged)', Icons.lock, obscureText: true),
                      const SizedBox(height: 16),
                      _buildTextField(addressController, 'Address', Icons.location_on, maxLines: 2),
                      const SizedBox(height: 16),
                      _buildTextField(creditLimitController, 'Credit Limit', Icons.credit_card, keyboardType: TextInputType.number),
                      const SizedBox(height: 16),
                      _buildTextField(openingBalanceController, 'Opening Balance (Due)', Icons.account_balance_wallet, keyboardType: TextInputType.number),
                    ],
                  ),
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
                    onPressed: () {
                      saveCustomer({
                        'name': nameController.text,
                        'customer_type': selectedCustomerType,
                        'phone': phoneController.text,
                        'email': emailController.text,
                        'password': passwordController.text,
                        'address': addressController.text,
                        'credit_limit': creditLimitController.text,
                        'opening_balance': openingBalanceController.text,
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || customer == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Customer Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(customer!['name'] ?? 'Customer Details'),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit Customer',
              onPressed: showCustomerDialog,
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
                      Icon(Icons.delete, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete Customer', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Overview', icon: Icon(Icons.person)),
              Tab(text: 'Ledger', icon: Icon(Icons.account_balance_wallet)),
              Tab(text: 'Sales', icon: Icon(Icons.shopping_cart)),
              Tab(text: 'Payments', icon: Icon(Icons.receipt_long)),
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
        final isDebit = (entry['debit'] ?? 0) > 0;
        final amount = isDebit ? entry['debit'] : entry['credit'];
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
                        color: isDebit ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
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
                          '৳${amount.toStringAsFixed(2)}',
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
                          '৳${balance.toStringAsFixed(2)}',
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
                  _infoRow('Credit Limit', '৳${customer!['credit_limit'] ?? '0.00'}'),
                  _infoRow('Opening Balance', '৳${customer!['opening_balance'] ?? '0.00'}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _statCard('Total Due', '৳${customer!['total_due'] ?? '0.00'}', Colors.red.shade50, Colors.red.shade700),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _statCard('Wallet Balance', '৳${customer!['wallet_balance'] ?? '0.00'}', Colors.green.shade50, Colors.green.shade700),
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
      return const Center(child: Text('No sales found for this customer.', style: TextStyle(color: Colors.grey)));
    }
    return ListView.builder(
      controller: salesScrollController,
      padding: const EdgeInsets.all(8),
      itemCount: sales.length + (isSalesFetchingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == sales.length) {
          return const Padding(
            padding: EdgeInsets.all(16.0),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final sale = sales[index];
        return Card(
          elevation: 1,
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: InkWell(
            onTap: () => Get.to(() => SaleDetailsScreen(sale: sale)),
            child: ListTile(
              leading: const CircleAvatar(backgroundColor: Colors.purple, child: Icon(Icons.shopping_cart, color: Colors.white, size: 20)),
              title: Text('${sale['invoice_no'] ?? 'INV'}', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Date: ${sale['date']}\nItems: ${(sale['items'] as List?)?.length ?? 0} | Status: ${sale['payment_status']}'),
              trailing: Text('৳${sale['total']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              isThreeLine: true,
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaymentsTab() {
    if (isPaymentsLoading) return const Center(child: CircularProgressIndicator());
    if (payments.isEmpty) {
      return const Center(child: Text('No payments found for this customer.', style: TextStyle(color: Colors.grey)));
    }
    return ListView.builder(
      controller: paymentsScrollController,
      padding: const EdgeInsets.all(8),
      itemCount: payments.length + (isPaymentsFetchingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == payments.length) {
          return const Padding(
            padding: EdgeInsets.all(16.0),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final payment = payments[index];
        return Card(
          elevation: 1,
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: ListTile(
            leading: const CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.payment, color: Colors.white, size: 20)),
            title: Text('Amount: ৳${payment['amount']}', style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Date: ${payment['date']}\nRef: ${payment['reference'] ?? 'N/A'}'),
            trailing: Text(payment['sale']?['invoice_no'] ?? 'INV', style: const TextStyle(color: Colors.grey)),
            isThreeLine: true,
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

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool obscureText = false, int maxLines = 1, TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.blue),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.grey.withOpacity(0.05),
      ),
    );
  }
}
