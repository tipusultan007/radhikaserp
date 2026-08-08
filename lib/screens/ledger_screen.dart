import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';

class LedgerScreen extends StatefulWidget {
  final bool hideAppBar;
  const LedgerScreen({super.key, this.hideAppBar = false});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  bool isLoading = true;
  List<dynamic> ledgerEntries = [];
  double totalDue = 0.0;

  @override
  void initState() {
    super.initState();
    fetchLedger();
  }

  Future<void> fetchLedger() async {
    try {
      final response = await ApiService.get('/customer/ledger');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          ledgerEntries = data['ledger'] ?? [];
          totalDue = double.tryParse(data['total_due']?.toString() ?? '0') ?? 0;
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch ledger');
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.hideAppBar
          ? null
          : AppBar(
              title: Text('Account Ledger'.tr),
              backgroundColor: const Color(0xFF0A5C36),
              foregroundColor: Colors.white,
            ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.blue.shade50,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Current Balance:'.tr,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '৳${totalDue.toStringAsFixed(2)}',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: totalDue > 0 ? Colors.red : Colors.green),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ledgerEntries.isEmpty
                      ? Center(child: Text('No transactions found'.tr))
                      : ListView.builder(
                          itemCount: ledgerEntries.length,
                          itemBuilder: (context, index) {
                            final entry = ledgerEntries[index];
                            final debit = double.tryParse(entry['debit']?.toString() ?? '0') ?? 0;
                            final credit = double.tryParse(entry['credit']?.toString() ?? '0') ?? 0;
                            final isDebit = debit > 0;
                            final amount = isDebit ? debit : credit;
                            final balance = double.tryParse(entry['balance']?.toString() ?? '0') ?? 0;
                            final date = DateTime.tryParse(entry['date']?.toString() ?? '') ?? DateTime.now();

                            return Card(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          DateFormat('MMM dd, yyyy').format(date),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.grey),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: isDebit
                                                ? Colors.red.withOpacity(0.1)
                                                : Colors.green.withOpacity(0.1),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            isDebit ? 'Charge' : 'Payment',
                                            style: TextStyle(
                                                color: isDebit
                                                    ? Colors.red
                                                    : Colors.green,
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Amount',
                                              style: TextStyle(
                                                  color: Colors.grey.shade600,
                                                  fontSize: 12),
                                            ),
                                            Text(
                                              '৳${amount.toStringAsFixed(2)}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                color: isDebit
                                                    ? Colors.red
                                                    : Colors.green,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              'Running Balance',
                                              style: TextStyle(
                                                  color: Colors.grey.shade600,
                                                  fontSize: 12),
                                            ),
                                            Text(
                                              '৳${balance.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16),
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
                        ),
                ),
              ],
            ),
    );
  }
}
