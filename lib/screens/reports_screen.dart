import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool isLoading = true;
  Map<String, dynamic> reports = {};

  @override
  void initState() {
    super.initState();
    fetchReports();
  }

  Future<void> fetchReports() async {
    try {
      final response = await ApiService.get('/admin/reports');
      if (response.statusCode == 200) {
        setState(() {
          reports = jsonDecode(response.body);
        });
      }
    } catch (e) {
      // ignore
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Financial Reports')),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildReportCard('Profit & Loss', [
                {'title': 'Total Income', 'value': reports['income'] ?? 0, 'color': Colors.green},
                {'title': 'Total Expenses', 'value': reports['expenses'] ?? 0, 'color': Colors.red},
                {'title': 'Net Profit', 'value': reports['profit'] ?? 0, 'color': Colors.blue},
              ]),
              const SizedBox(height: 16),
              _buildReportCard('Balance Sheet Basics', [
                {'title': 'Total Assets', 'value': reports['assets'] ?? 0, 'color': Colors.teal},
                {'title': 'Total Liabilities', 'value': reports['liabilities'] ?? 0, 'color': Colors.orange},
              ]),
            ],
          ),
    );
  }

  Widget _buildReportCard(String title, List<Map<String, dynamic>> items) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Divider(),
            ...items.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(item['title'], style: const TextStyle(fontSize: 16)),
                  Text(
                    '৳${item['value']}',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: item['color']),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }
}
