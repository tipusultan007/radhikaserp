import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';
import 'package:intl/intl.dart';

class CashbookScreen extends StatefulWidget {
  const CashbookScreen({super.key});

  @override
  State<CashbookScreen> createState() => _CashbookScreenState();
}

class _CashbookScreenState extends State<CashbookScreen> {
  bool isLoading = true;
  Map<String, dynamic> accountInfo = {};
  List<dynamic> ledger = [];
  DateTime selectedDate = DateTime.now();
  List<dynamic> paymentAccounts = [];
  int? selectedAccountId;

  @override
  void initState() {
    super.initState();
    fetchAccountsAndCashbook();
  }

  Future<void> fetchAccountsAndCashbook() async {
    setState(() => isLoading = true);
    try {
      final accResponse = await ApiService.get('/admin/accounting/chart-of-accounts');
      if (accResponse.statusCode == 200) {
        final data = jsonDecode(accResponse.body);
        final List accounts = data['accounts'] ?? [];
        paymentAccounts = accounts.where((a) => a['is_payment_method'] == 1 || a['is_payment_method'] == true).toList();
        if (selectedAccountId == null && paymentAccounts.isNotEmpty) {
          // Default to Cash or the first available
          final cashAcc = paymentAccounts.firstWhere((a) => a['name'].toString().toLowerCase() == 'cash', orElse: () => paymentAccounts.first);
          selectedAccountId = cashAcc['id'];
        }
      }
    } catch (e) {
      // Ignore error for accounts fetch
    }
    await fetchCashbook();
  }

  Future<void> fetchCashbook() async {
    setState(() => isLoading = true);
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
      String url = '/admin/accounting/cashbook?date=$dateStr';
      if (selectedAccountId != null) {
        url += '&account_id=$selectedAccountId';
      }
      final response = await ApiService.get(url);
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
        title: Column(
          children: [
            const Text('Cashbook', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
            Text(DateFormat('dd MMM yyyy').format(selectedDate), style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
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
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded, color: Colors.white),
            onPressed: () async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: const ColorScheme.light(primary: AppColors.primary),
                    ),
                    child: child!,
                  );
                },
              );
              if (picked != null && picked != selectedDate) {
                setState(() => selectedDate = picked);
                fetchCashbook();
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (paymentAccounts.isNotEmpty)
            Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: paymentAccounts.length,
                itemBuilder: (context, index) {
                  final acc = paymentAccounts[index];
                  final isSelected = selectedAccountId == acc['id'];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
                    child: ChoiceChip(
                      label: Text(acc['name']),
                      selected: isSelected,
                      selectedColor: AppColors.primary.withValues(alpha: 0.1),
                      labelStyle: TextStyle(
                        color: isSelected ? AppColors.primary : Colors.black87,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      onSelected: (selected) {
                        if (selected && selectedAccountId != acc['id']) {
                          setState(() => selectedAccountId = acc['id']);
                          fetchCashbook();
                        }
                      },
                    ),
                  );
                },
              ),
            ),
          Expanded(
            child: isLoading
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
                            subtitle: Text('${entry['date'] != null ? DateFormat('dd MMM yyyy').format(DateTime.parse(entry['date'].toString())) : ''} | ${entry['journal_no']}'),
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
