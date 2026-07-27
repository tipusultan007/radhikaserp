import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class BalanceSheetScreen extends StatefulWidget {
  const BalanceSheetScreen({super.key});

  @override
  State<BalanceSheetScreen> createState() => _BalanceSheetScreenState();
}

class _BalanceSheetScreenState extends State<BalanceSheetScreen> {
  bool isLoading = true;
  Map<String, dynamic> data = {};

  @override
  void initState() {
    super.initState();
    fetchBalanceSheet();
  }

  Future<void> fetchBalanceSheet() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService.get('/admin/accounting/balance-sheet');
      if (response.statusCode == 200) {
        setState(() {
          data = jsonDecode(response.body);
        });
      } else {
        Get.snackbar('Error', 'Failed to load balance sheet');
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
        title: const Text('Balance Sheet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
        : data.isEmpty
          ? const Center(child: Text('No data found.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSectionHeader('Assets', Colors.teal),
                  _buildAccountList(data['assets'] ?? []),
                  _buildTotalRow('Total Assets', data['total_assets'] ?? 0, Colors.teal),
                  
                  const SizedBox(height: 24),
                  
                  _buildSectionHeader('Liabilities', Colors.orange),
                  _buildAccountList(data['liabilities'] ?? []),
                  _buildTotalRow('Total Liabilities', data['total_liabilities'] ?? 0, Colors.orange),

                  const SizedBox(height: 24),

                  _buildSectionHeader('Equity', Colors.purple),
                  _buildAccountList(data['equity'] ?? []),
                  _buildAccountRow('Net Income (Retained)', data['net_income'] ?? 0),
                  _buildTotalRow('Total Equity', (data['total_equity'] ?? 0) + (data['net_income'] ?? 0), Colors.purple),

                  const SizedBox(height: 32),
                  const Divider(thickness: 2),

                  _buildFinalTotalRow(
                    'Assets', data['total_assets'] ?? 0, 
                    'Liab + Equity', data['total_liabilities_and_equity'] ?? 0
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 16),
      ),
    );
  }

  Widget _buildAccountList(List<dynamic> accounts) {
    if (accounts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(12.0),
        child: Text('No accounts in this category', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
      );
    }
    return Column(
      children: accounts.map((acc) => _buildAccountRow(acc['name'], acc['balance'])).toList(),
    );
  }

  Widget _buildAccountRow(String name, dynamic balance) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name, style: const TextStyle(fontSize: 15)),
          Text('BDT $balance', style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }

  Widget _buildTotalRow(String label, dynamic total, Color color) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: color.withValues(alpha: 0.3))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
          Text('BDT $total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
        ],
      ),
    );
  }

  Widget _buildFinalTotalRow(String label1, dynamic total1, String label2, dynamic total2) {
    final isBalanced = total1 == total2;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isBalanced ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isBalanced ? Colors.green : Colors.red, width: 2),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label1, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              Text('BDT $total1', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label2, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              Text('BDT $total2', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
          if (!isBalanced)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Warning: Balance Sheet is not balanced!',
                style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }
}
