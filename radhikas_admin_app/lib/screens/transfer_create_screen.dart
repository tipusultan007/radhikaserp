import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';

class TransferCreateScreen extends StatefulWidget {
  const TransferCreateScreen({super.key});

  @override
  State<TransferCreateScreen> createState() => _TransferCreateScreenState();
}

class _TransferCreateScreenState extends State<TransferCreateScreen> {
  bool isLoading = true;
  List<dynamic> warehouses = [];
  List<dynamic> variants = [];
  List<dynamic> stocks = [];

  int? fromWarehouseId;
  int? toWarehouseId;

  List<Map<String, dynamic>> cartItems = [];

  @override
  void initState() {
    super.initState();
    fetchFormData();
  }

  Future<void> fetchFormData() async {
    try {
      final res = await ApiService.get('/admin/transfer-form-data');
      if (res.statusCode == 200) {
        final d = jsonDecode(res.body);
        setState(() {
          warehouses = d['warehouses'] ?? [];
          variants = d['variants'] ?? [];
          stocks = d['stocks'] ?? [];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load form data');
    } finally {
      setState(() => isLoading = false);
    }
  }

  void addToCart(dynamic variant) {
    setState(() {
      cartItems.add({
        'product_variant_id': variant['id'],
        'name': '${variant['product']?['name']} - ${variant['name']}',
        'qty': 1.0,
      });
    });
  }

  void updateCartItem(int index, String field, String value) {
    double? val = double.tryParse(value);
    if (val != null) {
      setState(() {
        cartItems[index][field] = val;
      });
    }
  }

  Future<void> saveTransfer() async {
    if (fromWarehouseId == null || toWarehouseId == null || cartItems.isEmpty) {
      Get.snackbar('Error', 'Please select warehouses and add items.');
      return;
    }
    if (fromWarehouseId == toWarehouseId) {
      Get.snackbar(
        'Error',
        'Source and destination warehouses must be different.',
      );
      return;
    }

    final data = {
      'from_warehouse_id': fromWarehouseId,
      'to_warehouse_id': toWarehouseId,
      'items': cartItems
          .map(
            (i) => {
              'product_variant_id': i['product_variant_id'],
              'qty': i['qty'],
            },
          )
          .toList(),
    };

    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    try {
      final res = await ApiService.post('/admin/stock-transfers', data);
      Get.back(); // close loading

      if (res.statusCode == 201) {
        Get.back(); // close bottom sheet
        Get.back(result: true); // return to transfers list
        Get.snackbar('Success', 'Transfer Draft created successfully!');
      } else {
        Get.snackbar('Error', 'Failed to create transfer.');
      }
    } catch (e) {
      Get.back();
      Get.snackbar('Error', 'Connection failed');
    }
  }

  int get totalItems => cartItems.length;

  void showTransferSheet() {
    Get.bottomSheet(
      StatefulBuilder(
        builder: (context, setSheetState) {
          return Container(
            color: Colors.grey.shade100,
            height: MediaQuery.of(context).size.height * 0.9,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.orange.shade700,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Transfer Details',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Get.back(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Warehouse Selection Card
                        Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                DropdownButtonFormField<int>(
                                  value: fromWarehouseId,
                                  decoration: InputDecoration(
                                    labelText: 'From Warehouse',
                                    prefixIcon: const Icon(Icons.store),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  items: warehouses
                                      .map(
                                        (w) => DropdownMenuItem<int>(
                                          value: w['id'],
                                          child: Text(w['name']),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: null, // Locked from main screen
                                ),
                                const SizedBox(height: 16),
                                const Icon(
                                  Icons.arrow_downward,
                                  color: Colors.grey,
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<int>(
                                  value: toWarehouseId,
                                  decoration: InputDecoration(
                                    labelText: 'To Warehouse',
                                    prefixIcon: const Icon(Icons.storefront),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  items: warehouses
                                      .map(
                                        (w) => DropdownMenuItem<int>(
                                          value: w['id'],
                                          child: Text(w['name']),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    setState(() => toWarehouseId = val);
                                    setSheetState(() {});
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Items List
                        const Text(
                          'Selected Items',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (cartItems.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Text(
                                'No items added yet.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                          ),
                        ...cartItems.asMap().entries.map((entry) {
                          int index = entry.key;
                          var item = entry.value;
                          return Card(
                            elevation: 1,
                            margin: const EdgeInsets.only(bottom: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      item['name'],
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: TextFormField(
                                      initialValue: item['qty'].toString(),
                                      decoration: const InputDecoration(
                                        labelText: 'Qty',
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                      keyboardType: TextInputType.number,
                                      onChanged: (val) {
                                        updateCartItem(index, 'qty', val);
                                      },
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete,
                                      color: Colors.red,
                                    ),
                                    onPressed: () {
                                      setState(() => cartItems.removeAt(index));
                                      setSheetState(() {});
                                      if (cartItems.isEmpty) Get.back();
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 24),

                        // Submit Button
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton.icon(
                            onPressed: cartItems.isEmpty ? null : saveTransfer,
                            icon: const Icon(Icons.save),
                            label: const Text(
                              'Create Draft Transfer',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange.shade600,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      isScrollControlled: true,
    );
  }

  String searchQuery = '';
  void filterVariants(String query) {
    setState(() {
      searchQuery = query;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));

    List<dynamic> filteredVariants = [];
    if (fromWarehouseId != null) {
      filteredVariants = variants.where((v) {
        final stockItem = stocks.firstWhere(
          (s) =>
              s['product_variant_id'] == v['id'] &&
              s['warehouse_id'] == fromWarehouseId,
          orElse: () => null,
        );
        final double qty = stockItem != null
            ? (double.tryParse(stockItem['stock'].toString()) ?? 0.0)
            : 0.0;
        if (qty <= 0) return false;

        if (searchQuery.isNotEmpty) {
          final name = '${v['product']?['name']} - ${v['name']}';
          if (!name.toLowerCase().contains(searchQuery.toLowerCase()))
            return false;
        }
        return true;
      }).toList();
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text(
          'Select Transfer Items',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Get.back(),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              onChanged: filterVariants,
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: DropdownButtonFormField<int>(
              value: fromWarehouseId,
              decoration: InputDecoration(
                labelText: 'Select From Warehouse',
                prefixIcon: const Icon(Icons.store),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              items: warehouses
                  .map(
                    (w) => DropdownMenuItem<int>(
                      value: w['id'],
                      child: Text(w['name']),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                setState(() {
                  fromWarehouseId = val;
                  cartItems
                      .clear(); // Clear cart when changing source warehouse
                });
              },
            ),
          ),
          Expanded(
            child: fromWarehouseId == null
                ? const Center(
                    child: Text(
                      'Please select a warehouse first',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  )
                : filteredVariants.isEmpty
                ? const Center(
                    child: Text(
                      'No available products in this warehouse.',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: filteredVariants.length,
                    itemBuilder: (context, index) {
                      final variant = filteredVariants[index];
                      final stockItem = stocks.firstWhere(
                        (s) =>
                            s['product_variant_id'] == variant['id'] &&
                            s['warehouse_id'] == fromWarehouseId,
                        orElse: () => null,
                      );
                      final qty = stockItem != null
                          ? (double.tryParse(stockItem['stock'].toString()) ??
                                0.0)
                          : 0.0;
                      final name =
                          '${variant['product']?['name']} - ${variant['name']} (Qty: ${qty.toStringAsFixed(2)})';

                      // check if already added
                      bool isAdded = cartItems.any(
                        (item) => item['product_variant_id'] == variant['id'],
                      );

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 4,
                        ),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.orange.shade100,
                            child: Icon(
                              Icons.inventory_2,
                              color: Colors.orange.shade800,
                            ),
                          ),
                          title: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text('SKU: ${variant['sku'] ?? 'N/A'}'),
                          trailing: isAdded
                              ? const Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                  size: 32,
                                )
                              : IconButton(
                                  icon: const Icon(
                                    Icons.add_circle,
                                    color: Colors.orange,
                                    size: 32,
                                  ),
                                  onPressed: () => addToCart(variant),
                                ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: totalItems > 0
          ? Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade300,
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$totalItems Items Selected',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: showTransferSheet,
                    icon: const Icon(Icons.shopping_cart_checkout),
                    label: const Text(
                      'Review Transfer',
                      style: TextStyle(fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}
