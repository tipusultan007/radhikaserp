import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:dropdown_search/dropdown_search.dart';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'sale_details_screen.dart';
import 'sale_create_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  bool isLoading = true;
  bool isFetchingMore = false;
  List<dynamic> sales = [];
  ScrollController scrollController = ScrollController();
  int currentPage = 1;
  int lastPage = 1;

  List<dynamic> customers = [];
  String? filterInvoiceNo;
  int? filterCustomerId;
  String? filterPaymentStatus;
  String? filterDeliveryStatus;
  DateTime? filterStartDate;
  DateTime? filterEndDate;

  @override
  void initState() {
    super.initState();
    fetchCustomers();
    fetchSales();
    scrollController.addListener(() {
      if (scrollController.position.pixels >= scrollController.position.maxScrollExtent - 200 &&
          !isFetchingMore &&
          currentPage < lastPage) {
        fetchMoreSales();
      }
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  Future<void> fetchCustomers() async {
    try {
      final res = await ApiService.get('/admin/customers?all=1');
      if (res.statusCode == 200) {
        final cBody = jsonDecode(res.body)['customers'];
        setState(() => customers = cBody is List ? cBody : (cBody['data'] ?? []));
      }
    } catch (e) {}
  }

  Future<void> fetchSales() async {
    setState(() => isLoading = true);
    currentPage = 1;
    try {
      List<String> queryParams = ['page=$currentPage'];
      if (filterInvoiceNo != null && filterInvoiceNo!.isNotEmpty) queryParams.add('invoice_no=$filterInvoiceNo');
      if (filterCustomerId != null) queryParams.add('customer_id=$filterCustomerId');
      if (filterPaymentStatus != null && filterPaymentStatus!.isNotEmpty) queryParams.add('payment_status=$filterPaymentStatus');
      if (filterDeliveryStatus != null && filterDeliveryStatus!.isNotEmpty) queryParams.add('delivery_status=$filterDeliveryStatus');
      if (filterStartDate != null) queryParams.add('start_date=${filterStartDate!.toIso8601String().substring(0, 10)}');
      if (filterEndDate != null) queryParams.add('end_date=${filterEndDate!.toIso8601String().substring(0, 10)}');
      
      String qs = '?${queryParams.join('&')}';
      final response = await ApiService.get('/admin/sales$qs');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['sales'];
        setState(() {
          sales = data['data'] ?? [];
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch sales');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchMoreSales() async {
    setState(() => isFetchingMore = true);
    currentPage++;
    try {
      List<String> queryParams = ['page=$currentPage'];
      if (filterInvoiceNo != null && filterInvoiceNo!.isNotEmpty) queryParams.add('invoice_no=$filterInvoiceNo');
      if (filterCustomerId != null) queryParams.add('customer_id=$filterCustomerId');
      if (filterPaymentStatus != null && filterPaymentStatus!.isNotEmpty) queryParams.add('payment_status=$filterPaymentStatus');
      if (filterDeliveryStatus != null && filterDeliveryStatus!.isNotEmpty) queryParams.add('delivery_status=$filterDeliveryStatus');
      if (filterStartDate != null) queryParams.add('start_date=${filterStartDate!.toIso8601String().substring(0, 10)}');
      if (filterEndDate != null) queryParams.add('end_date=${filterEndDate!.toIso8601String().substring(0, 10)}');
      
      String qs = '?${queryParams.join('&')}';
      final response = await ApiService.get('/admin/sales$qs');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['sales'];
        setState(() {
          sales.addAll(data['data'] ?? []);
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
        });
      }
    } finally {
      setState(() => isFetchingMore = false);
    }
  }

  Future<void> deleteSale(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Delete this sale/invoice?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(onPressed: () => Get.back(result: true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm) {
      try {
        final response = await ApiService.delete('/admin/sales/$id');
        if (response.statusCode == 200) {
          fetchSales();
          Get.snackbar('Success', 'Sale deleted');
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  void showSaleDialog() {
    Get.to(() => const SaleCreateScreen())?.then((_) => fetchSales());
  }

  void _showFilterBottomSheet() {
    final invoiceCtrl = TextEditingController(text: filterInvoiceNo);
    int? tempCustomerId = filterCustomerId;
    String? tempPaymentStatus = filterPaymentStatus;
    String? tempDeliveryStatus = filterDeliveryStatus;
    DateTime? tempStart = filterStartDate;
    DateTime? tempEnd = filterEndDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 16, right: 16, top: 16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Filter Sales', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.close), onPressed: () => Get.back()),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: invoiceCtrl,
                      decoration: const InputDecoration(labelText: 'Invoice ID', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    DropdownSearch<dynamic>(
                      popupProps: const PopupProps.menu(
                        showSearchBox: true,
                        searchFieldProps: TextFieldProps(
                          decoration: InputDecoration(
                            hintText: "Search customer",
                            prefixIcon: Icon(Icons.search),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      items: (filter, props) => [{'id': null, 'name': 'All Customers'}, ...customers].where((c) => c['name'].toString().toLowerCase().contains(filter.toLowerCase())).toList(),
                      itemAsString: (item) => item['name']?.toString() ?? '',
                      compareFn: (item1, item2) => item1['id'] == item2['id'],
                      selectedItem: tempCustomerId == null 
                        ? {'id': null, 'name': 'All Customers'}
                        : customers.firstWhere((c) => c['id'] == tempCustomerId, orElse: () => {'id': null, 'name': 'All Customers'}),
                      onSelected: (val) {
                        if (val != null) {
                          setModalState(() => tempCustomerId = val['id'] as int?);
                        }
                      },
                      decoratorProps: const DropDownDecoratorProps(
                        decoration: InputDecoration(
                          labelText: "Customer",
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Payment Status', border: OutlineInputBorder()),
                      value: tempPaymentStatus,
                      items: const [
                        DropdownMenuItem(value: null, child: Text('All')),
                        DropdownMenuItem(value: 'paid', child: Text('Paid')),
                        DropdownMenuItem(value: 'due', child: Text('Due')),
                        DropdownMenuItem(value: 'partial', child: Text('Partial')),
                      ],
                      onChanged: (val) => setModalState(() => tempPaymentStatus = val),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Delivery Status', border: OutlineInputBorder()),
                      value: tempDeliveryStatus,
                      items: const [
                        DropdownMenuItem(value: null, child: Text('All')),
                        DropdownMenuItem(value: 'pending', child: Text('Pending')),
                        DropdownMenuItem(value: 'processing', child: Text('Processing')),
                        DropdownMenuItem(value: 'delivered', child: Text('Delivered')),
                        DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
                      ],
                      onChanged: (val) => setModalState(() => tempDeliveryStatus = val),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final picked = await showDateRangePicker(
                                context: context,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                                initialDateRange: (tempStart != null && tempEnd != null) ? DateTimeRange(start: tempStart!, end: tempEnd!) : null,
                              );
                              if (picked != null) {
                                setModalState(() {
                                  tempStart = picked.start;
                                  tempEnd = picked.end;
                                });
                              }
                            },
                            child: Text(tempStart == null ? 'Select Date Range' : '${tempStart!.toIso8601String().substring(0, 10)} - ${tempEnd!.toIso8601String().substring(0, 10)}'),
                          ),
                        ),
                        if (tempStart != null)
                          IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => setModalState(() {
                              tempStart = null;
                              tempEnd = null;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setState(() {
                                filterInvoiceNo = null;
                                filterCustomerId = null;
                                filterPaymentStatus = null;
                                filterDeliveryStatus = null;
                                filterStartDate = null;
                                filterEndDate = null;
                              });
                              Get.back();
                              fetchSales();
                            },
                            child: const Text('Clear All'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
                            onPressed: () {
                              setState(() {
                                filterInvoiceNo = invoiceCtrl.text;
                                filterCustomerId = tempCustomerId;
                                filterPaymentStatus = tempPaymentStatus;
                                filterDeliveryStatus = tempDeliveryStatus;
                                filterStartDate = tempStart;
                                filterEndDate = tempEnd;
                              });
                              Get.back();
                              fetchSales();
                            },
                            child: const Text('Apply Filters'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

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

  Widget _buildPaymentBadge(String? status) {
    String s = (status ?? 'unpaid').toLowerCase();
    Color color;
    switch (s) {
      case 'paid':
        color = const Color(0xFF10B981); // Emerald 500
        break;
      case 'partial':
        color = const Color(0xFFF59E0B); // Amber 500
        break;
      case 'unpaid':
      case 'due':
        color = const Color(0xFFEF4444); // Red 500
        break;
      default:
        color = const Color(0xFF64748B); // Slate 500
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        s.toUpperCase(),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.5),
      ),
    );
  }

  Widget _buildDeliveryBadge(String? status) {
    String s = (status ?? 'pending').toLowerCase();
    Color color;
    switch (s) {
      case 'delivered':
        color = const Color(0xFF0EA5E9); // Sky 500
        break;
      case 'shipped':
      case 'dispatched':
        color = const Color(0xFF8B5CF6); // Violet 500
        break;
      case 'processing':
        color = const Color(0xFFF59E0B); // Amber 500
        break;
      case 'returned':
      case 'cancelled':
        color = const Color(0xFFEF4444); // Red 500
        break;
      case 'pending':
      default:
        color = const Color(0xFFF97316); // Orange 500
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        s.toUpperCase(),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: AppDrawer(),
      appBar: AppBar(
        title: const Text('Sales (POS)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
            icon: Icon(
              Icons.filter_list_rounded,
              color: (filterInvoiceNo != null || filterCustomerId != null || filterPaymentStatus != null || filterDeliveryStatus != null || filterStartDate != null)
                  ? AppColors.secondaryContainer
                  : Colors.white,
            ),
            onPressed: _showFilterBottomSheet,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : sales.isEmpty
              ? const Center(child: Text('No sales found.'))
              : ListView.builder(
                  controller: scrollController,
                  itemCount: sales.length + (isFetchingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == sales.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final sale = sales[index];
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Get.to(() => SaleDetailsScreen(sale: sale)),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top Section
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  // Left side
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          sale['customer']?['name'] ?? 'Walk-in Customer',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0F172A),
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'INV: ${sale['invoice_no'] ?? 'N/A'}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            const Icon(Icons.calendar_today_outlined, size: 14, color: Color(0xFF64748B)),
                                            const SizedBox(width: 4),
                                            Text(
                                              _formatDate(sale['created_at'] ?? sale['date']),
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Right side (Price)
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text(
                                        'TOTAL AMOUNT',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF64748B),
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          const Text(
                                            'BDT ',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF059669),
                                            ),
                                          ),
                                          Text(
                                            '${sale['total'] ?? sale['total_amount'] ?? '0'}',
                                            style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF059669),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Divider(height: 1),
                              ),
                              
                              // Bottom Row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  // Badges
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      _buildPaymentBadge(sale['payment_status']),
                                      _buildDeliveryBadge(sale['delivery_status']),
                                    ],
                                  ),
                                  // Right actions
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE2E8F0).withOpacity(0.5),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.shopping_bag_outlined, size: 14, color: Color(0xFF334155)),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${(sale['items'] as List?)?.length ?? 0} Items',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFF334155),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626), size: 20),
                                        onPressed: () => deleteSale(sale['id']),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(0xFF94A3B8)),
                                    ],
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
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final res = await Get.to(() => const SaleCreateScreen());
          if (res == true) fetchSales();
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }
}
