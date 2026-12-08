import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:convert';
import 'package:dropdown_search/dropdown_search.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class CustomerFormScreen extends StatefulWidget {
  final Map<String, dynamic>? customer;

  const CustomerFormScreen({super.key, this.customer});

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  late TextEditingController nameController;
  late TextEditingController phoneController;
  late TextEditingController emailController;
  late TextEditingController passwordController;
  late TextEditingController addressController;
  late TextEditingController companyController;
  late TextEditingController creditLimitController;
  late TextEditingController openingBalanceController;

  String selectedCustomerType = 'customer';
  String? selectedDistrict;
  List<String> districts = [];
  bool isLoading = false;
  bool isLoadingDistricts = true;

  final List<Map<String, String>> customerTypes = [
    {'value': 'customer', 'label': 'Customer'},
    {'value': 'dealer', 'label': 'Dealer'},
    {'value': 'special_dealer', 'label': 'Special Dealer'},
  ];

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.customer?['name']);
    phoneController = TextEditingController(text: widget.customer?['phone']);
    emailController = TextEditingController(text: widget.customer?['email']);
    passwordController = TextEditingController();
    addressController = TextEditingController(text: widget.customer?['address']);
    companyController = TextEditingController(text: widget.customer?['company']);
    creditLimitController = TextEditingController(text: widget.customer?['credit_limit']?.toString() ?? '0');
    openingBalanceController = TextEditingController(text: widget.customer?['opening_balance']?.toString() ?? '0');
    selectedCustomerType = widget.customer?['customer_type'] ?? 'customer';
    selectedDistrict = widget.customer?['district'];
    _loadDistricts();
  }

  Future<void> _loadDistricts() async {
    try {
      final response = await ApiService.get('/admin/districts');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final list = (data['districts'] as List).map<String>((d) => d['name'].toString()).toList();
        setState(() {
          districts = list;
          isLoadingDistricts = false;
        });
      }
    } catch (e) {
      setState(() => isLoadingDistricts = false);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    addressController.dispose();
    companyController.dispose();
    creditLimitController.dispose();
    openingBalanceController.dispose();
    super.dispose();
  }

  Future<void> saveCustomer() async {
    if (nameController.text.trim().isEmpty) {
      Get.snackbar('Error', 'Name is required', backgroundColor: Colors.red.shade50, colorText: Colors.red.shade900);
      return;
    }
    if (addressController.text.trim().isEmpty) {
      Get.snackbar('Error', 'Address is required', backgroundColor: Colors.red.shade50, colorText: Colors.red.shade900);
      return;
    }

    setState(() => isLoading = true);

    final data = {
      'name': nameController.text.trim(),
      'customer_type': selectedCustomerType,
      'phone': phoneController.text.trim(),
      'email': emailController.text.trim(),
      if (passwordController.text.isNotEmpty) 'password': passwordController.text,
      'address': addressController.text.trim(),
      'district': selectedDistrict ?? '',
      'company': companyController.text.trim(),
      'credit_limit': creditLimitController.text.trim(),
      'opening_balance': openingBalanceController.text.trim(),
    };

    try {
      final response = widget.customer == null
          ? await ApiService.post('/admin/customers', data)
          : await ApiService.put('/admin/customers/${widget.customer!['id']}', data);

      if (response.statusCode == 201 || response.statusCode == 200) {
        Get.back(result: true);
        Get.snackbar(
          'Success',
          widget.customer == null ? 'Customer created successfully' : 'Customer updated successfully',
          backgroundColor: Colors.green.shade50,
          colorText: Colors.green.shade900,
        );
      } else {
        Get.snackbar('Error', 'Failed to save customer', backgroundColor: Colors.red.shade50, colorText: Colors.red.shade900);
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed', backgroundColor: Colors.red.shade50, colorText: Colors.red.shade900);
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.customer != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Customer' : 'Add New Customer', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Basic Information ──────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, spreadRadius: 2, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Basic Information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.onSurface)),
                    const SizedBox(height: 16),
                    _buildTextField(nameController, 'Full Name *', Icons.person_outline),
                    const SizedBox(height: 16),
                    // Customer Type Dropdown
                    DropdownSearch<Map<String, String>>(
                      popupProps: PopupProps.menu(
                        showSearchBox: false,
                        fit: FlexFit.loose,
                        menuProps: MenuProps(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 4,
                        ),
                      ),
                      items: (filter, loadProps) => customerTypes,
                      itemAsString: (item) => item['label'] ?? '',
                      compareFn: (item1, item2) => item1['value'] == item2['value'],
                      selectedItem: customerTypes.firstWhere((t) => t['value'] == selectedCustomerType),
                      decoratorProps: DropDownDecoratorProps(
                        decoration: InputDecoration(
                          labelText: 'Customer Type',
                          labelStyle: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                          prefixIcon: const Icon(Icons.group_outlined, color: AppColors.primary, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: Colors.grey.shade50,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                      ),
                      onSelected: (item) {
                        if (item != null) {
                          setState(() => selectedCustomerType = item['value']!);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(phoneController, 'Phone Number', Icons.phone_outlined, keyboardType: TextInputType.phone),
                    const SizedBox(height: 16),
                    _buildTextField(emailController, 'Email Address', Icons.email_outlined, keyboardType: TextInputType.emailAddress),
                    const SizedBox(height: 16),
                    _buildTextField(passwordController, isEditing ? 'Password (optional)' : 'Password', Icons.lock_outline, obscureText: true),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Financial & Address ────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, spreadRadius: 2, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Financial & Address', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.onSurface)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(creditLimitController, 'Credit Limit (BDT)', Icons.credit_card_outlined, keyboardType: TextInputType.number),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTextField(openingBalanceController, 'Opening Balance', Icons.account_balance_wallet_outlined, keyboardType: TextInputType.number),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // District Dropdown with search
                    isLoadingDistricts
                        ? Container(
                            height: 56,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: Colors.grey.shade50,
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: const Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))),
                          )
                        : DropdownSearch<String>(
                            popupProps: PopupProps.menu(
                              showSearchBox: true,
                              fit: FlexFit.loose,
                              searchFieldProps: TextFieldProps(
                                decoration: InputDecoration(
                                  hintText: 'Search district...',
                                  prefixIcon: const Icon(Icons.search, size: 18),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                              ),
                              menuProps: MenuProps(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 4,
                              ),
                            ),
                            items: (filter, loadProps) => districts,
                            selectedItem: selectedDistrict,
                            decoratorProps: DropDownDecoratorProps(
                              decoration: InputDecoration(
                                labelText: 'District',
                                labelStyle: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                                prefixIcon: const Icon(Icons.map_outlined, color: AppColors.primary, size: 20),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                filled: true,
                                fillColor: Colors.grey.shade50,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              ),
                            ),
                            onSelected: (value) {
                              setState(() => selectedDistrict = value);
                            },
                          ),
                    const SizedBox(height: 16),
                    _buildTextField(companyController, 'Company', Icons.business_outlined),
                    const SizedBox(height: 16),
                    _buildTextField(addressController, 'Address *', Icons.location_on_outlined, maxLines: 3),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: isLoading ? null : saveCustomer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  child: isLoading
                      ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Text(isEditing ? 'Save Changes' : 'Create Customer', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {bool obscureText = false, int maxLines = 1, TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
