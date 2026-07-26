import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'sale_details_screen.dart';
import 'sale_create_screen.dart';
import '../theme/app_theme.dart';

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
      final res = await ApiService.get('/admin/customers');
      if (res.statusCode == 200) {
        setState(() => customers = jsonDecode(res.body)['customers'] ?? []);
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
                    DropdownMenu<int?>(
                      expandedInsets: EdgeInsets.zero,
                      initialSelection: tempCustomerId,
                      enableFilter: true,
                      label: const Text('Customer'),
                      onSelected: (val) => setModalState(() => tempCustomerId = val),
                      dropdownMenuEntries: [
                        const DropdownMenuEntry<int?>(value: null, label: 'All Customers'),
                        ...customers.map((c) => DropdownMenuEntry<int?>(value: c['id'] as int, label: c['name'].toString()))
                      ],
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

  Widget _buildStatusBadge(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'paid':
        color = Colors.green;
        break;
      case 'partial':
        color = Colors.orange;
        break;
      case 'unpaid':
      case 'due':
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Sales (POS)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.onSurface,
        elevation: 0,
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade200, height: 1),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.filter_list_rounded,
              color: (filterInvoiceNo != null || filterCustomerId != null || filterPaymentStatus != null || filterDeliveryStatus != null || filterStartDate != null)
                  ? AppColors.primary
                  : AppColors.onSurface,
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
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Get.to(() => SaleDetailsScreen(sale: sale)),
                        child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${sale['invoice_no'] ?? 'INV'}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.indigo),
                              ),
                              _buildStatusBadge(sale['payment_status'] ?? 'unpaid'),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.person, size: 16, color: Colors.grey),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            sale['customer']?['name'] ?? 'Walk-in',
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                                        const SizedBox(width: 6),
                                        Text(
                                          _formatDate(sale['created_at'] ?? sale['date']),
                                          style: const TextStyle(fontSize: 13, color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                    if (sale['source'] != 'customer' && sale['source'] != 'customer_app' && sale['creator'] != null) ...[
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          const Icon(Icons.support_agent, size: 16, color: Colors.grey),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              'By: ${sale['creator']['name']}',
                                              style: const TextStyle(fontSize: 13, color: Colors.grey),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '৳${sale['total'] ?? sale['total_amount'] ?? '0'}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.green),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${(sale['items'] as List?)?.length ?? 0} Items',
                                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => deleteSale(sale['id']),
                                icon: const Icon(Icons.delete, size: 16, color: Colors.red),
                                label: const Text('Delete', style: TextStyle(color: Colors.red)),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: Colors.red),
                                  visualDensity: VisualDensity.compact,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
