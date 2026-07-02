import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class JournalsScreen extends StatefulWidget {
  const JournalsScreen({super.key});

  @override
  State<JournalsScreen> createState() => _JournalsScreenState();
}

class _JournalsScreenState extends State<JournalsScreen> {
  bool isLoading = true;
  bool isFetchingMore = false;
  List<dynamic> journals = [];
  ScrollController scrollController = ScrollController();
  int currentPage = 1;
  int lastPage = 1;

  @override
  void initState() {
    super.initState();
    fetchJournals();
    scrollController.addListener(() {
      if (scrollController.position.pixels >= scrollController.position.maxScrollExtent - 200 &&
          !isFetchingMore &&
          currentPage < lastPage) {
        fetchMoreJournals();
      }
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  Future<void> fetchJournals() async {
    setState(() => isLoading = true);
    currentPage = 1;
    try {
      final response = await ApiService.get('/admin/journals?page=$currentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['journals'];
        setState(() {
          journals = data['data'] ?? [];
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
        });
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to fetch journals');
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchMoreJournals() async {
    setState(() => isFetchingMore = true);
    currentPage++;
    try {
      final response = await ApiService.get('/admin/journals?page=$currentPage');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['journals'];
        setState(() {
          journals.addAll(data['data'] ?? []);
          currentPage = data['current_page'] ?? 1;
          lastPage = data['last_page'] ?? 1;
        });
      }
    } finally {
      setState(() => isFetchingMore = false);
    }
  }

  Future<void> deleteJournal(int id) async {
    bool confirm = await Get.dialog(
      AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Delete this journal entry?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
          TextButton(onPressed: () => Get.back(result: true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm) {
      try {
        final response = await ApiService.delete('/admin/journals/$id');
        if (response.statusCode == 200) {
          fetchJournals();
          Get.snackbar('Success', 'Journal deleted');
        }
      } catch (e) {
        Get.snackbar('Error', 'Connection failed');
      }
    }
  }

  void showJournalDialog() {
    Get.dialog(
      AlertDialog(
        title: const Text('Add Journal Draft'),
        content: const Text('Use the Web Dashboard for proper double-entry accounting.'),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              try {
                final response = await ApiService.post('/admin/journals', {
                  'date': DateTime.now().toString().split(' ')[0],
                  'notes': 'Mobile API stub',
                });
                if (response.statusCode == 201 || response.statusCode == 200) {
                  Get.back();
                  fetchJournals();
                  Get.snackbar('Success', 'Journal draft created');
                }
              } catch (e) {
                Get.snackbar('Error', 'Connection failed');
              }
            },
            child: const Text('Create Stub'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Journals')),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : journals.isEmpty
          ? const Center(child: Text('No journals found.'))
          : ListView.builder(
              controller: scrollController,
              itemCount: journals.length + (isFetchingMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == journals.length) {
                  return const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final journal = journals[index];
                
                double totalDebit = 0;
                double totalCredit = 0;
                final entries = (journal['entries'] as List<dynamic>? ?? []);
                for (var entry in entries) {
                  double amount = double.tryParse(entry['amount']?.toString() ?? '0') ?? 0.0;
                  if (entry['type'] == 'debit') {
                    totalDebit += amount;
                  } else {
                    totalCredit += amount;
                  }
                }
                
                DateTime? date;
                if (journal['date'] != null) {
                  date = DateTime.tryParse(journal['date']);
                }
                String formattedDate = date != null ? DateFormat.yMMMd().format(date) : 'N/A';

                return Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.receipt_long, color: Colors.blue),
                      ),
                      title: Text('${journal['journal_no'] ?? 'Journal'}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text(formattedDate, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Text('Dr: ', style: TextStyle(color: Colors.grey, fontSize: 13)),
                                Text('৳${totalDebit.toStringAsFixed(2)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13)),
                                const SizedBox(width: 12),
                                const Text('Cr: ', style: TextStyle(color: Colors.grey, fontSize: 13)),
                                Text('৳${totalCredit.toStringAsFixed(2)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      children: [
                        const Divider(),
                        ...entries.map((entry) {
                          final isDebit = entry['type'] == 'debit';
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Icon(isDebit ? Icons.arrow_circle_down : Icons.arrow_circle_up, color: isDebit ? Colors.green : Colors.red, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(entry['account']?['name'] ?? 'Account', style: const TextStyle(fontSize: 14))),
                                    ],
                                  ),
                                ),
                                Text('৳${entry['amount']}', style: TextStyle(fontWeight: FontWeight.bold, color: isDebit ? Colors.green : Colors.red, fontSize: 14)),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => deleteJournal(journal['id']),
                              icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                              label: const Text('Delete Journal', style: TextStyle(color: Colors.red)),
                              style: TextButton.styleFrom(
                                backgroundColor: Colors.red.withOpacity(0.1),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: showJournalDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
