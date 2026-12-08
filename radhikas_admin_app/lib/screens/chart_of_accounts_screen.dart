import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import '../theme/app_theme.dart';
import '../widgets/app_drawer.dart';

class ChartOfAccountsScreen extends StatefulWidget {
  const ChartOfAccountsScreen({super.key});

  @override
  State<ChartOfAccountsScreen> createState() => _ChartOfAccountsScreenState();
}

class _ChartOfAccountsScreenState extends State<ChartOfAccountsScreen> {
  bool isLoading = true;
  List<dynamic> accounts = [];

  @override
  void initState() {
    super.initState();
    fetchAccounts();
  }

  Future<void> fetchAccounts() async {
    setState(() => isLoading = true);
    try {
      final response = await ApiService.get('/admin/accounting/chart-of-accounts');
      if (response.statusCode == 200) {
        setState(() {
          accounts = jsonDecode(response.body)['accounts'];
        });
      } else {
        Get.snackbar('Error', 'Failed to load chart of accounts');
      }
    } catch (e) {
      Get.snackbar('Error', 'Connection failed');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'asset': return Colors.teal;
      case 'liability': return Colors.orange;
      case 'equity': return Colors.purple;
      case 'income': return Colors.green;
      case 'expense': return Colors.red;
      default: return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Chart of Accounts', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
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
        : accounts.isEmpty
          ? const Center(child: Text('No accounts found.'))
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: accounts.length,
              itemBuilder: (context, index) {
                final acc = accounts[index];
                final type = acc['type'] ?? 'Unknown';
                final color = _getTypeColor(type);
                
                return Card(
                  elevation: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.1),
                      child: Icon(Icons.account_balance_wallet, color: color),
                    ),
                    title: Text(acc['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(type.toUpperCase(), style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Balance', style: TextStyle(fontSize: 10, color: Colors.grey)),
                        Text(
                          'BDT ${acc['current_balance']}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: acc['current_balance'] < 0 ? Colors.red : Colors.green.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
