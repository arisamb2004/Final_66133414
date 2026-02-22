import 'package:flutter/material.dart';
import 'dart:io';
import '../helpers/database_helper.dart';

class IncidentListScreen extends StatefulWidget {
  const IncidentListScreen({super.key});

  @override
  State<IncidentListScreen> createState() => _IncidentListScreenState();
}

class _IncidentListScreenState extends State<IncidentListScreen> {
  List<Map<String, dynamic>> incidents = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await DatabaseHelper.instance.getIncidentsList();
    setState(() => incidents = data);
  }

  void _confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm Delete"),
        content: const Text("แน่ใจหรือไม่ที่จะลบรายการนี้?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await DatabaseHelper.instance.deleteIncident(id);
              Navigator.pop(ctx);
              _loadData();
            },
            child: const Text("Delete"),
          )
        ],
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Offline Incidents")),
      body: incidents.isEmpty ? const Center(child: Text("No records")) : ListView.builder(
        itemCount: incidents.length,
        itemBuilder: (context, index) {
          final inc = incidents[index];
          return Card(
            child: ListTile(
              leading: (inc['evidence_photo'] != null && inc['evidence_photo'] != "OFFLINE_ONLY")
                  ? Image.file(File(inc['evidence_photo']), width: 50, height: 50, fit: BoxFit.cover)
                  : const Icon(Icons.broken_image, size: 50),
              title: Text("${inc['station_name'] ?? 'Unknown Station'}"),
              subtitle: Text("${inc['type_name'] ?? 'Unknown Type'} \nBy: ${inc['reporter_name']}"),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _confirmDelete(inc['report_id']),
              ),
            ),
          );
        },
      ),
    );
  }
}