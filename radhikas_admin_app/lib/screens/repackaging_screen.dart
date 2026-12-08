import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'repackaging_create_screen.dart';
import 'repackaging_details_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class RepackagingScreen extends StatefulWidget {
  const RepackagingScreen({super.key});

  @override
  State<RepackagingScreen> createState() => _RepackagingScreenState();
}

class _RepackagingScreenState extends State<RepackagingScreen> {
  bool isLoading = true;
  List<dynamic> allOrders = [];
  List<dynamic> filteredOrders = [];
  bool isFetchingMore = false;
  ScrollController scrollController = ScrollController();
  int currentPage = 1;
  int lastPage = 1;

  TextEditingController searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchOrders();
    scrollController.addListener(() {
      if (scrollController.position.pixels >= scrollController.position.maxScrollExtent - 200 &&
          !isFetchingMore &&
          currentPage < lastPage) {
        fetchMoreOrders();
      }
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  Future<void> fetchOrders() async {
    setState(() => isLoading = true);
    currentPage = 1;
    try {
      final response = await ApiService.get('/admin/repackaging?page=$currentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['repackaging_orders'];
        setState(() {
          allOrders = data['data'] ?? [];
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
          applyFilters();
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch repackaging orders');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchMoreOrders() async {
    setState(() => isFetchingMore = true);
    currentPage++;
    try {
      final response = await ApiService.get('/admin/repackaging?page=$currentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['repackaging_orders'];
        setState(() {
          allOrders.addAll(data['data'] ?? []);
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
          applyFilters();
        });
      }
    } finally {
      setState(() => isFetchingMore = false);
    }
  }

  void applyFilters() {
    setState(() {
      filteredOrders = allOrders.where((o) {
        final matchSearch = (o['ref_no'] ?? '').toString().toLowerCase().contains(searchCtrl.text.toLowerCase());
        return matchSearch;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Repackaging Orders', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8.0),
            color: Colors.white,
            child: TextField(
              controller: searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search Ref No...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                filled: true,
                fillColor: Colors.grey.shade100,
              ),
              onChanged: (v) => applyFilters(),
            ),
          ),
          Expanded(
            child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredOrders.isEmpty
                ? const Center(child: Text('No repackaging orders found.'))
                : ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.all(8),
                    itemCount: filteredOrders.length + (isFetchingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == filteredOrders.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final order = filteredOrders[index];
                      final inputs = (order['inputs'] as List?) ?? [];
                      final outputs = (order['outputs'] as List?) ?? [];

                      String inputStr = inputs.map((i) {
                        final p = i['product'] ?? {};
                        return '${i['qty_used']} ${p['unit']?['short_name'] ?? ''}';
                      }).join(', ');

                      String outputStr = outputs.map((o) {
                        final pv = o['product_variant'] ?? {};
                        return '${o['qty_produced']} pkg (${pv['name'] ?? ''})';
                      }).join(', ');

                      String formattedDate = '';
                      if (order['date'] != null) {
                        try {
                          formattedDate = DateFormat('MMM dd, yyyy').format(DateTime.parse(order['date']));
                        } catch (e) {
                          formattedDate = order['date'];
                        }
                      }

                      return Card(
                        elevation: 2,
                        shadowColor: Colors.black12,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            Get.to(() => RepackagingDetailsScreen(orderId: order['id']))?.then((_) => fetchOrders());
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.purple.shade50,
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: Colors.purple.shade100),
                                          ),
                                          child: Text(
                                            order['ref_no'] ?? 'RPK',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.purple.shade700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          formattedDate,
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Icon(Icons.chevron_right, color: Colors.grey.shade400),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Icon(Icons.storefront_outlined, size: 16, color: Colors.grey.shade600),
                                    const SizedBox(width: 6),
                                    Text(
                                      order['warehouse']?['name'] ?? 'Unknown Warehouse',
                                      style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(Icons.arrow_downward, size: 14, color: Colors.red),
                                                const SizedBox(width: 4),
                                                const Text('Consumed', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              inputStr.isEmpty ? '-' : inputStr,
                                              style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        height: 30,
                                        width: 1,
                                        color: Colors.grey.shade300,
                                        margin: const EdgeInsets.symmetric(horizontal: 12),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(Icons.arrow_upward, size: 14, color: Colors.green),
                                                const SizedBox(width: 4),
                                                const Text('Produced', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              outputStr.isEmpty ? '-' : outputStr,
                                              style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Get.to(() => const RepackagingCreateScreen())?.then((res) {
            if (res == true) fetchOrders();
          });
        },
        icon: const Icon(Icons.add),
        label: const Text('New Repackaging'),
      ),
    );
  }
}
