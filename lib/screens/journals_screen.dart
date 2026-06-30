import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';
import 'package:get/get.dart';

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
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ExpansionTile(
                    leading: const CircleAvatar(backgroundColor: Colors.brown, child: Icon(Icons.book, color: Colors.white)),
                    title: Text('${journal['journal_no']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Date: ${journal['date']}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => deleteJournal(journal['id'])),
                        const Icon(Icons.expand_more),
                      ],
                    ),
                    children: (journal['entries'] as List<dynamic>? ?? []).map((entry) {
                      final isDebit = entry['type'] == 'debit';
                      return ListTile(
                        leading: Icon(isDebit ? Icons.arrow_downward : Icons.arrow_upward, color: isDebit ? Colors.green : Colors.red),
                        title: Text(entry['account']?['name'] ?? 'Account'),
                        trailing: Text('৳${entry['amount']} (${entry['type']})', style: TextStyle(fontWeight: FontWeight.bold, color: isDebit ? Colors.green : Colors.red)),
                      );
                    }).toList(),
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
