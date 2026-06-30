import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'repackaging_create_screen.dart';
import 'repackaging_details_screen.dart';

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
      appBar: AppBar(title: const Text('Repackaging Orders')),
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
                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            Get.to(() => RepackagingDetailsScreen(orderId: order['id']))?.then((_) => fetchOrders());
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  backgroundColor: Colors.purple,
                                  child: Icon(Icons.sync_alt, color: Colors.white),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(order['ref_no'] ?? 'RPK', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                      const SizedBox(height: 4),
                                      Text('Warehouse: ${order['warehouse']?['name']}', style: const TextStyle(color: Colors.grey)),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(order['date'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                                  ],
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
