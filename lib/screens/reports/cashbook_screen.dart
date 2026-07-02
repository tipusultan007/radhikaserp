import 'package:flutter/material.dart';
import 'dart:convert';
import '../../services/api_service.dart';
import 'package:intl/intl.dart';

class CashbookScreen extends StatefulWidget {
  const CashbookScreen({super.key});

  @override
  State<CashbookScreen> createState() => _CashbookScreenState();
}

class _CashbookScreenState extends State<CashbookScreen> {
  bool isLoading = true;
  List<dynamic> entries = [];
  DateTime? selectedDate;

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    try {
      String url = '/admin/reports/financial/cashbook';
      if (selectedDate != null) {
        url += '?date=${selectedDate!.toIso8601String().split('T')[0]}';
      }
      final response = await ApiService.get(url);
      if (response.statusCode == 200) {
        setState(() {
          entries = jsonDecode(response.body)['entries'] ?? [];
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
      initialDate: selectedDate ?? DateTime.now(),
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
      appBar: AppBar(
        title: const Text('Cashbook'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: _pickDate,
          ),
          if (selectedDate != null)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                setState(() => selectedDate = null);
                fetchData();
              },
            ),
        ],
      ),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : entries.isEmpty
          ? const Center(child: Text('No transactions found.'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: entries.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final entry = entries[index];
                final isDebit = entry['type'] == 'debit';
                // Cashbook concept: debit to cash account is IN (Receipt). Credit is OUT (Payment).
                // Usually Cash is an Asset. Increase = Debit, Decrease = Credit.
                
                DateTime? date;
                if (entry['journal']?['date'] != null) {
                  date = DateTime.tryParse(entry['journal']['date']);
                }
                String formattedDate = date != null ? DateFormat.yMMMd().format(date) : 'N/A';
                
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isDebit ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                    child: Icon(
                      isDebit ? Icons.arrow_downward : Icons.arrow_upward,
                      color: isDebit ? Colors.green : Colors.red,
                    ),
                  ),
                  title: Text(entry['journal']?['notes'] ?? entry['journal']?['journal_no'] ?? 'Transaction'),
                  subtitle: Text(formattedDate),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        isDebit ? 'IN' : 'OUT',
                        style: TextStyle(color: isDebit ? Colors.green : Colors.red, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '৳${entry['amount']}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isDebit ? Colors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
