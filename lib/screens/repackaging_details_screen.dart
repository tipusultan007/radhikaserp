import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'repackaging_edit_screen.dart';

class RepackagingDetailsScreen extends StatefulWidget {
  final int orderId;

  const RepackagingDetailsScreen({super.key, required this.orderId});

  @override
  State<RepackagingDetailsScreen> createState() => _RepackagingDetailsScreenState();
}

class _RepackagingDetailsScreenState extends State<RepackagingDetailsScreen> {
  bool isLoading = true;
  Map<String, dynamic>? orderData;

  @override
  void initState() {
    super.initState();
    fetchDetails();
  }

  Future<void> fetchDetails() async {
    try {
      final res = await ApiService.get('/admin/repackaging/${widget.orderId}');
      if (res.statusCode == 200) {
        setState(() {
          orderData = jsonDecode(res.body)['repackaging_order'];
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch details');
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || orderData == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Repackaging Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final inputs = orderData!['inputs'] as List<dynamic>? ?? [];
    final outputs = orderData!['outputs'] as List<dynamic>? ?? [];
    final adjustments = orderData!['adjustments'] as List<dynamic>? ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text('Order ${orderData!['ref_no']}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final result = await Get.to(() => RepackagingEditScreen(repackagingData: orderData!));
              if (result == true) {
                fetchDetails();
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.blue,
                      child: Icon(Icons.sync, color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Warehouse: ${orderData!['warehouse']?['name']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('Date: ${orderData!['date']}'),
                          Text('Created By: ${orderData!['creator']?['name']}'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Inputs (Consumed)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
                      const SizedBox(height: 8),
                      Card(
                        color: Colors.red.shade50,
                        child: ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: inputs.length,
                          itemBuilder: (c, i) {
                            final item = inputs[i];
                            return ListTile(
                              title: Text(item['product']?['name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Batch ID: ${item['batch_id']}'),
                              trailing: Text('${item['qty_used']} kg', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Outputs (Produced)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                      const SizedBox(height: 8),
                      Card(
                        color: Colors.green.shade50,
                        child: ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: outputs.length,
                          itemBuilder: (c, i) {
                            final item = outputs[i];
                            final variant = item['product_variant'];
                            final name = variant != null ? '${variant['product']?['name']} - ${variant['color']}' : 'Unknown';
                            return ListTile(
                              title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Unit Cost: ৳${item['unit_cost']}'),
                              trailing: Text('${item['qty_produced']} pcs', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (adjustments.isNotEmpty) ...[
              const SizedBox(height: 24),
              const Text('Yield Adjustments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange)),
              const SizedBox(height: 8),
              Card(
                color: Colors.orange.shade50,
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: adjustments.length,
                  itemBuilder: (c, i) {
                    final adj = adjustments[i];
                    return ListTile(
                      leading: Icon(adj['type'] == 'gain' ? Icons.trending_up : Icons.trending_down, color: Colors.orange),
                      title: Text('Yield ${adj['type']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(adj['reason']),
                      trailing: Text('${adj['qty']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    );
                  },
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }
}
