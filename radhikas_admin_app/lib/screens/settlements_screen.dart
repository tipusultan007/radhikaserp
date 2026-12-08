import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class SettlementsScreen extends StatefulWidget {
  const SettlementsScreen({super.key});

  @override
  State<SettlementsScreen> createState() => _SettlementsScreenState();
}

class _SettlementsScreenState extends State<SettlementsScreen>
    with SingleTickerProviderStateMixin {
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

  // Colors
  static const Color _primary = Color(0xFF6366F1);
  static const Color _success = Color(0xFF10B981);
  static const Color _warning = Color(0xFFF59E0B);
  static const Color _danger = Color(0xFFEF4444);
  static const Color _surface = Color(0xFFF8FAFC);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _textDark = Color(0xFF1E293B);
  static const Color _textMuted = Color(0xFF64748B);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchSettlements();
    customerScrollController.addListener(() {
      if (customerScrollController.position.pixels >=
              customerScrollController.position.maxScrollExtent - 200 &&
          !isCustomerFetchingMore &&
          customerCurrentPage < customerLastPage) {
        fetchMoreCustomers();
      }
    });
    supplierScrollController.addListener(() {
      if (supplierScrollController.position.pixels >=
              supplierScrollController.position.maxScrollExtent - 200 &&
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
      final response = await ApiService.get(
        '/admin/settlements?customer_page=$customerCurrentPage&supplier_page=$supplierCurrentPage',
      );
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
      final response = await ApiService.get(
        '/admin/settlements?customer_page=$customerCurrentPage&supplier_page=$supplierCurrentPage',
      );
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
      final response = await ApiService.get(
        '/admin/settlements?customer_page=$customerCurrentPage&supplier_page=$supplierCurrentPage',
      );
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

  Future<void> processPayment(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await ApiService.post(endpoint, data);
      if (response.statusCode == 200) {
        Navigator.of(context).pop(); // close sheet
        fetchSettlements();
        Get.snackbar(
          'Success',
          'Payment processed successfully',
          backgroundColor: _success,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
        );
      } else {
        Get.snackbar(
          'Error',
          'Failed to process payment',
          backgroundColor: _danger,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Connection failed',
        backgroundColor: _danger,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  InputDecoration _fieldDecor(String label, {IconData? prefixIcon}) =>
      InputDecoration(
        labelText: label,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, size: 18, color: _textMuted)
            : null,
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _primary, width: 2),
        ),
        labelStyle: const TextStyle(color: _textMuted, fontSize: 14),
      );

  void showPaymentSheet(bool isCustomer, Map<String, dynamic> entity) {
    if (paymentMethods.isEmpty) {
      Get.snackbar(
        'Error',
        'No payment methods available',
        backgroundColor: _danger,
        colorText: Colors.white,
      );
      return;
    }

    final amountController = TextEditingController();
    final refController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    int selectedPaymentMethodId = paymentMethods[0]['id'];

    final dueAmount = isCustomer
        ? entity['total_due']
        : entity['total_payable'];
    bool isProcessing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          final headerColor = isCustomer ? _success : const Color(0xFF3B82F6);
          return Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  Container(
                    margin: const EdgeInsets.all(20),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isCustomer
                            ? [const Color(0xFF10B981), const Color(0xFF059669)]
                            : [
                                const Color(0xFF3B82F6),
                                const Color(0xFF2563EB),
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: headerColor.withOpacity(0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            isCustomer ? Icons.person : Icons.business,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isCustomer ? 'Receive Payment' : 'Make Payment',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                entity['name'] ?? 'Unknown',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(ctx).pop(),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _danger.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _danger.withOpacity(0.2)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _danger.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.warning_rounded,
                                  color: _danger,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Outstanding Balance',
                                      style: TextStyle(
                                        color: _danger,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'BDT ' + dueAmount.toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _danger,
                                        fontSize: 18,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        TextField(
                          controller: amountController,
                          decoration: _fieldDecor(
                            'Amount (T)',
                            prefixIcon: Icons.payments_outlined,
                          ),
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                        if (isCustomer)
                          Padding(
                            padding: const EdgeInsets.only(top: 8, left: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 14,
                                  color: Colors.grey.shade500,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Any amount over the outstanding due will be added as Advance in wallet.',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 16),

                        DropdownButtonFormField<int>(
                          value: selectedPaymentMethodId,
                          decoration: _fieldDecor(
                            'Payment Method',
                            prefixIcon: Icons.account_balance_wallet_outlined,
                          ),
                          items: paymentMethods
                              .map(
                                (pm) => DropdownMenuItem<int>(
                                  value: pm['id'],
                                  child: Text(pm['name']),
                                ),
                              )
                              .toList(),
                          onChanged: (val) => setSheetState(
                            () => selectedPaymentMethodId = val!,
                          ),
                        ),
                        const SizedBox(height: 16),

                        GestureDetector(
                          onTap: () async {
                            DateTime? picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null)
                              setSheetState(() => selectedDate = picked);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: _surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _border),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                  color: _textMuted,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Payment Date',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: _textMuted,
                                        ),
                                      ),
                                      Text(
                                        selectedDate.toString().split(' ')[0],
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: _textDark,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        TextField(
                          controller: refController,
                          decoration: _fieldDecor(
                            'Reference Note',
                            prefixIcon: Icons.notes_outlined,
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: isProcessing
                            ? null
                            : () async {
                                if (amountController.text.trim().isEmpty) {
                                  Get.snackbar(
                                    'Validation',
                                    'Please enter an amount',
                                    backgroundColor: _warning,
                                    colorText: Colors.white,
                                    snackPosition: SnackPosition.BOTTOM,
                                  );
                                  return;
                                }
                                setSheetState(() => isProcessing = true);
                                final endpoint = isCustomer
                                    ? '/admin/settlements/pay-customer'
                                    : '/admin/settlements/pay-supplier';
                                final data = {
                                  if (isCustomer)
                                    'customer_id': entity['id']
                                  else
                                    'supplier_id': entity['id'],
                                  'amount': amountController.text.trim(),
                                  'payment_method_id': selectedPaymentMethodId,
                                  'date': selectedDate.toString().split(' ')[0],
                                  'reference': refController.text.trim(),
                                };
                                await processPayment(endpoint, data);
                                if (mounted)
                                  setSheetState(() => isProcessing = false);
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isCustomer
                              ? _success
                              : const Color(0xFF3B82F6),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: isProcessing
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.check_circle_outline,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Confirm Payment',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      appBar: AppBar(
        title: const Text(
          'Due Management',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            indicatorSize: TabBarIndicatorSize.tab,
            tabs: const [
              Tab(text: 'Customer Dues'),
              Tab(text: 'Supplier Payables'),
            ],
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: _primary))
          : TabBarView(
              controller: _tabController,
              children: [_buildCustomerList(), _buildSupplierList()],
            ),
    );
  }

  Widget _buildCustomerList() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: customerSearchCtrl,
            decoration: _fieldDecor(
              'Search Customers...',
              prefixIcon: Icons.search,
            ),
            onChanged: _filterCustomers,
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: fetchSettlements,
            color: _primary,
            child: ListView.builder(
              controller: customerScrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount:
                  filteredCustomerDues.length +
                  (isCustomerFetchingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == filteredCustomerDues.length)
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(color: _primary),
                    ),
                  );
                final c = filteredCustomerDues[index];
                return _buildEntityCard(c, true);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSupplierList() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: supplierSearchCtrl,
            decoration: _fieldDecor(
              'Search Suppliers...',
              prefixIcon: Icons.search,
            ),
            onChanged: _filterSuppliers,
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: fetchSettlements,
            color: _primary,
            child: ListView.builder(
              controller: supplierScrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount:
                  filteredSupplierPayables.length +
                  (isSupplierFetchingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == filteredSupplierPayables.length)
                  return const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: CircularProgressIndicator(color: _primary),
                    ),
                  );
                final s = filteredSupplierPayables[index];
                return _buildEntityCard(s, false);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEntityCard(Map<String, dynamic> entity, bool isCustomer) {
    final amount = isCustomer ? entity['total_due'] : entity['total_payable'];
    final color = isCustomer ? _success : const Color(0xFF3B82F6);
    final icon = isCustomer ? Icons.person : Icons.business;
    final label = isCustomer ? 'Receive' : 'Pay';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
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
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => showPaymentSheet(isCustomer, entity),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color.withOpacity(0.8), color],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: color.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entity['name'] ?? 'Unknown',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: _textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.phone_outlined,
                            size: 14,
                            color: _textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            entity['phone'] ?? 'N/A',
                            style: const TextStyle(
                              color: _textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            isCustomer ? 'Due:' : 'Payable:',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            amount.toString(),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: _danger,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => showPaymentSheet(isCustomer, entity),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color.withOpacity(0.1),
                        foregroundColor: color,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
