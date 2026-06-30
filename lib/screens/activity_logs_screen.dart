import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/api_service.dart';

class ActivityLogsScreen extends StatefulWidget {
  const ActivityLogsScreen({super.key});

  @override
  State<ActivityLogsScreen> createState() => _ActivityLogsScreenState();
}

class _ActivityLogsScreenState extends State<ActivityLogsScreen> {
  bool isLoading = true;
  List<dynamic> logs = [];

  @override
  void initState() {
    super.initState();
    fetchLogs();
  }

  Future<void> fetchLogs() async {
    try {
      final response = await ApiService.get('/admin/activity-logs');
      if (response.statusCode == 200) {
        setState(() {
          logs = jsonDecode(response.body)['activity_logs'];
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
      appBar: AppBar(title: const Text('Activity Logs')),
      body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : logs.isEmpty
          ? const Center(child: Text('No activity logs found.'))
          : ListView.builder(
              itemCount: logs.length,
              itemBuilder: (context, index) {
                final log = logs[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    leading: const CircleAvatar(backgroundColor: Colors.blueGrey, child: Icon(Icons.history, color: Colors.white)),
                    title: Text(log['action']?.toUpperCase() ?? 'ACTION', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(log['description'] ?? 'No description'),
                    trailing: Text(log['user']?['name'] ?? 'System'),
                  ),
                );
              },
            ),
    );
  }
}
