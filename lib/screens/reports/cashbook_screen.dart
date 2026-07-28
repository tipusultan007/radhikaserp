import 'package:flutter/material.dart';
import 'dart:convert';
import '../../services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_drawer.dart';

class CashbookScreen extends StatefulWidget {
  const CashbookScreen({super.key});

  @override
  State<CashbookScreen> createState() => _CashbookScreenState();
}

class _CashbookScreenState extends State<CashbookScreen> {
  bool isLoading = true;
  List<dynamic> entries = [];
  DateTime selectedDate = DateTime.now();
  
  double openingBalance = 0;
  double totalIn = 0;
  double totalOut = 0;
  double closingBalance = 0;

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    try {
      String url = '/admin/reports/financial/cashbook?date=${selectedDate.toIso8601String().split('T')[0]}';
      final response = await ApiService.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          openingBalance = double.tryParse((data['opening_balance'] ?? 0).toString()) ?? 0;
          totalIn = double.tryParse((data['total_in'] ?? 0).toString()) ?? 0;
          totalOut = double.tryParse((data['total_out'] ?? 0).toString()) ?? 0;
          closingBalance = double.tryParse((data['closing_balance'] ?? 0).toString()) ?? 0;
          entries = data['entries'] ?? [];
        });
      }
    } catch (e) {
      // ignore
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (date != null) {
      setState(() {
        selectedDate = date;
      });
      fetchData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Cashbook Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: AppColors.heroGradient)),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: Colors.white),
            onPressed: () => Get.back(),
          ),
        ),
      ),
      body: Column(
        children: [
          _buildSummaryCard(),
          Expanded(
            child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : entries.isEmpty
                ? const Center(child: Text('No transactions for this date.'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final isDebit = entry['type'] == 'debit';
                      final accountName = entry['account']?['name'] ?? 'Unknown Account';
                      
                      DateTime? date;
                      if (entry['journal']?['date'] != null) {
                        date = DateTime.tryParse(entry['journal']['date']);
                      }
                      String formattedTime = date != null ? DateFormat.jm().format(date) : '';
                      
                      return Card(
                        elevation: 1,
                        shadowColor: Colors.black12,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isDebit ? Colors.green.shade50 : Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  isDebit ? Icons.arrow_downward : Icons.arrow_upward,
                                  color: isDebit ? Colors.green : Colors.red,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry['journal']?['notes'] ?? entry['journal']?['journal_no'] ?? 'Transaction',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(Icons.account_balance_wallet, size: 12, color: Colors.grey.shade600),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            accountName,
                                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (formattedTime.isNotEmpty) ...[
                                          const SizedBox(width: 8),
                                          Icon(Icons.access_time, size: 12, color: Colors.grey.shade400),
                                          const SizedBox(width: 2),
                                          Text(formattedTime, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
                                        ]
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${isDebit ? '+' : '-'} BDT ${double.tryParse(entry['amount'].toString())?.toStringAsFixed(2) ?? '0.00'}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: isDebit ? Colors.green : Colors.red,
                                    ),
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

  Widget _buildSummaryCard() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat('EEEE, MMM d, yyyy').format(selectedDate),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              TextButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_month, size: 18),
                label: const Text('Change Date'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatBox('Opening', openingBalance, Colors.grey.shade800, Colors.grey.shade100),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatBox('Total IN', totalIn, Colors.green.shade800, Colors.green.shade50),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatBox('Total OUT', totalOut, Colors.red.shade800, Colors.red.shade50),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade800, Colors.blue.shade600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4)),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Closing Balance', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                Text('BDT ${closingBalance.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatBox(String title, double amount, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Colors.grey.shade600, fontSize: 11, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'BDT ${amount.toStringAsFixed(2)}',
              style: TextStyle(color: textColor, fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
