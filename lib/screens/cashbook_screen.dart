import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class CashbookScreen extends StatefulWidget {
  const CashbookScreen({super.key});

  @override
  State<CashbookScreen> createState() => _CashbookScreenState();
}

class _CashbookScreenState extends State<CashbookScreen> {
  bool isLoading = true;
  Map<String, dynamic> accountInfo = {};
  List<dynamic> ledger = [];

  @override
  void initState() {
    super.initState();
    fetchCashbook();
  }

  Future<void> fetchCashbook() async {
    setState(() => isLoading = true);
    try {
      // By default hits cash account ledger
      final response = await ApiService.get('/admin/accounting/cashbook');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          accountInfo = {
            'name': data['account']['name'],
            'opening_balance': data['opening_balance'],
            'current_balance': data['current_balance'],
          };
          ledger = data['ledger'];
        });
      } else {
        Get.snackbar('Error', 'Failed to load cashbook');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Cashbook', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              _buildSummaryHeader(),
              const Divider(height: 1),
              Expanded(
                child: ledger.isEmpty
                  ? const Center(child: Text('No transactions found.'))
                  : ListView.builder(
                      itemCount: ledger.length,
                      itemBuilder: (context, index) {
                        final entry = ledger[index];
                        final isDebit = entry['type'] == 'debit';
                        return Container(
                          decoration: BoxDecoration(
                            border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isDebit ? Colors.green.shade50 : Colors.red.shade50,
                              child: Icon(
                                isDebit ? Icons.arrow_downward : Icons.arrow_upward,
                                color: isDebit ? Colors.green : Colors.red,
                              ),
                            ),
                            title: Text(entry['notes'] ?? 'Transaction', maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text('${entry['date']} | ${entry['journal_no']}'),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${isDebit ? '+' : '-'}BDT ${entry['amount']}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDebit ? Colors.green : Colors.red,
                                  ),
                                ),
                                Text(
                                  'Bal: BDT ${entry['balance']}',
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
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

  Widget _buildSummaryHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.blueGrey.shade50,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryBox('Account', accountInfo['name'] ?? 'Cash'),
          _buildSummaryBox('Opening', 'BDT ${accountInfo['opening_balance']}'),
          _buildSummaryBox('Closing', 'BDT ${accountInfo['current_balance']}', isHighlight: true),
        ],
      ),
    );
  }

  Widget _buildSummaryBox(String label, String value, {bool isHighlight = false}) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isHighlight ? Colors.blue.shade800 : Colors.black87,
          ),
        ),
      ],
    );
  }
}
