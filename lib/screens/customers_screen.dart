import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:async';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'customer_details_screen.dart';
import '../theme/app_theme.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  bool isLoading = true;
  bool isFetchingMore = false;
  List<dynamic> customers = [];
  TextEditingController searchController = TextEditingController();
  ScrollController scrollController = ScrollController();
  int currentPage = 1;
  int lastPage = 1;
  String searchQuery = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    fetchCustomers();
    scrollController.addListener(() {
      if (scrollController.position.pixels >= scrollController.position.maxScrollExtent - 200 && !isFetchingMore && currentPage < lastPage) {
        fetchMoreCustomers();
      }
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> fetchCustomers() async {
    setState(() => isLoading = true);
    currentPage = 1;
    try {
      final response = await ApiService.get('/admin/customers?page=$currentPage&search=$searchQuery');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['customers'];
        setState(() {
          customers = data['data'] ?? [];
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch customers');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchMoreCustomers() async {
    setState(() => isFetchingMore = true);
    currentPage++;
    try {
      final response = await ApiService.get('/admin/customers?page=$currentPage&search=$searchQuery');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['customers'];
        setState(() {
          customers.addAll(data['data'] ?? []);
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
        });
      }
    } finally {
      setState(() => isFetchingMore = false);
    }
  }

  Future<void> saveCustomer(Map<String, dynamic> data, {int? id}) async {
    try {
      final response = id == null
          ? await ApiService.post('/admin/customers', data)
          : await ApiService.put('/admin/customers/$id', data);
      
      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back();
        fetchCustomers();
        Get.snackbar('Success', 'Customer saved successfully');
      } else {
        Get.snackbar('Error', 'Failed to save customer');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    }
  }

  Future<void> deleteCustomer(int id) async {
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
        final response = await ApiService.delete('/admin/customers/$id');
        if (response.statusCode == 200) {
          fetchCustomers();
          Get.snackbar('Success', 'Customer deleted');
        } else {
          Get.snackbar('Error', 'Failed to delete customer');
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  void showCustomerDialog({Map<String, dynamic>? customer}) {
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
                    child: Icon(customer == null ? Icons.person_add : Icons.edit, color: Colors.blue),
                  ),
                  const SizedBox(width: 16),
                  Text(customer == null ? 'Add Customer' : 'Edit Customer', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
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
                      _buildTextField(passwordController, customer == null ? 'Password' : 'Password (leave blank to keep unchanged)', Icons.lock, obscureText: true),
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
                      }, id: customer?['id']);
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Customers', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade200, height: 1),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or phone...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                if (_debounce?.isActive ?? false) _debounce!.cancel();
                _debounce = Timer(const Duration(milliseconds: 500), () {
                  searchQuery = value;
                  fetchCustomers();
                });
              },
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : customers.isEmpty
                    ? const Center(child: Text('No customers found'))
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        itemCount: customers.length + (isFetchingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == customers.length) {
                            return const Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final customer = customers[index];
                          return Card(
                            elevation: 0,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                            margin: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                Get.to(() => CustomerDetailsScreen(customerId: customer['id']))?.then((_) => fetchCustomers());
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 24,
                                      backgroundColor: const Color(0xFFC62828).withOpacity(0.1),
                                      child: Text(
                                        (customer['name'] ?? 'U')[0].toUpperCase(), 
                                        style: const TextStyle(color: Color(0xFFC62828), fontWeight: FontWeight.bold, fontSize: 18)
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(customer['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                                              ),
                                              const SizedBox(width: 8),
                                              Builder(
                                                builder: (context) {
                                                  final type = customer['customer_type'] ?? 'customer';
                                                  final color = type == 'dealer' ? Colors.green : type == 'special_dealer' ? Colors.purple : Colors.blue;
                                                  return Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: color.withOpacity(0.1),
                                                      borderRadius: BorderRadius.circular(8),
                                                    ),
                                                    child: Text(
                                                      type.toString().replaceAll('_', ' ').toUpperCase(),
                                                      style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
                                                    ),
                                                  );
                                                }
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              const Icon(Icons.phone, size: 14, color: Colors.grey),
                                              const SizedBox(width: 4),
                                              Text('${customer['phone'] ?? 'N/A'}', style: const TextStyle(color: Colors.grey)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              const Icon(Icons.location_on, size: 14, color: Colors.grey),
                                              const SizedBox(width: 4),
                                              Expanded(child: Text('${customer['address'] ?? 'N/A'}', style: const TextStyle(color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text('Due', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                                    Text('৳${customer['total_due'] ?? 0}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                                                  ],
                                                ),
                                              ),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text('Wallet', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                                    Text('৳${customer['wallet_balance'] ?? 0}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right, color: Colors.grey),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showCustomerDialog(),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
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
