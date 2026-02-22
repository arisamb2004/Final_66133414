import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';

class EditStationScreen extends StatefulWidget {
  const EditStationScreen({super.key});

  @override
  State<EditStationScreen> createState() => _EditStationScreenState();
}

class _EditStationScreenState extends State<EditStationScreen> {
  List<Map<String, dynamic>> stations = [];

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  Future<void> _loadStations() async {
    final data = await DatabaseHelper.instance.getStations();
    setState(() => stations = data);
  }

  void _showEditDialog(Map<String, dynamic> station) {
    final nameCtrl = TextEditingController(text: station['station_name']);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Station"),
        content: TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Station Name")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              String newName = nameCtrl.text.trim();
              
              final RegExp validPrefix = RegExp(r'^(โรงเรียน|วัด|เต็นท์|ศาลา|หอประชุม)');
              if (!validPrefix.hasMatch(newName)) {
                _showError("ชื่อต้องขึ้นต้นด้วย โรงเรียน, วัด, เต็นท์, ศาลา, หอประชุม เท่านั้น");
                return;
              }

              bool isDup = await DatabaseHelper.instance.isStationNameDuplicate(newName, station['station_id']);
              if (isDup) {
                _showError("ชื่อหน่วยนี้มีอยู่แล้วในระบบ");
                return;
              }

              int complaintCount = await DatabaseHelper.instance.countIncidentsByStation(station['station_id']);
              
              if (complaintCount > 0) {
                 _showWarningDialogAndSave(station['station_id'], newName, complaintCount);
              } else {
                 await _performSave(station['station_id'], newName);
              }
            }, 
            child: const Text("Save")
          )
        ],
      )
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  void _showWarningDialogAndSave(int id, String newName, int count) {
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text("Warning!"),
      content: Text("หน่วยนี้มีประวัติร้องเรียน $count เรื่อง ยืนยันการแก้ไขข้อมูลหรือไม่?"),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
        ElevatedButton(onPressed: () async {
          Navigator.pop(ctx);
          await _performSave(id, newName);
        }, child: const Text("Confirm"))
      ],
    ));
  }

  Future<void> _performSave(int id, String newName) async {
    await DatabaseHelper.instance.updateStation(id, newName);
    Navigator.pop(context); 
    _loadStations();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Updated successfully!")));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Edit Station")),
      body: ListView.builder(
        itemCount: stations.length,
        itemBuilder: (context, index) {
          final st = stations[index];
          return ListTile(
            title: Text(st['station_name']),
            subtitle: Text("${st['zone']} - ${st['province']}"),
            trailing: IconButton(icon: const Icon(Icons.edit), onPressed: () => _showEditDialog(st)),
          );
        },
      ),
    );
  }
}