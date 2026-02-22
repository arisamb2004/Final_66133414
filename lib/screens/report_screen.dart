import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import '../helpers/database_helper.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final nameController = TextEditingController();
  final descController = TextEditingController();

  List<Map<String, dynamic>> stations = [];
  List<Map<String, dynamic>> violations = [];
  int? selectedStation;
  int? selectedViolation;

  File? _image;
  String aiLabel = "N/A";
  double aiConf = 0.0;

  @override
  void initState() {
    super.initState();
    _loadDropdowns();
  }

  Future<void> _loadDropdowns() async {
    final s = await DatabaseHelper.instance.getStations();
    final v = await DatabaseHelper.instance.getViolations();
    setState(() {
      stations = s;
      violations = v;
    });
  }

  Future<void> _pickImage() async {
    final pickedFile =
        await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _image = File(pickedFile.path));
      _runMockAIModel(pickedFile.path);
    }
  }

  void _runMockAIModel(String path) {
    String lowerPath = path.toLowerCase();

    String detectedLabel = "N/A";
    double confidence = 0.0;
    int? violationIdToSelect;

    if (lowerPath.contains("money") || lowerPath.contains("cash")) {
      detectedLabel = "Money";
      confidence = 0.95;
      violationIdToSelect =
          1;
    } else if (lowerPath.contains("crowd") ||
        lowerPath.contains("people") ||
        lowerPath.contains("transport")) {
      detectedLabel = "Crowd";
      confidence = 0.92;
      violationIdToSelect = 2; 
    } else if (lowerPath.contains("poster") ||
        lowerPath.contains("sign") ||
        lowerPath.contains("banner")) {
      detectedLabel = "Poster";
      confidence = 0.98;
      violationIdToSelect =
          3;
    } else {

      detectedLabel = "Unsure";
      confidence = 0.55;

    }

    setState(() {
      aiLabel = detectedLabel;
      aiConf = confidence;

      if (violationIdToSelect != null) {
        selectedViolation = violationIdToSelect;
      }
    });
  }

  Future<void> _saveData() async {
    if (selectedStation == null ||
        selectedViolation == null ||
        nameController.text.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("กรอกข้อมูลให้ครบ")));
      return;
    }

    final db = await DatabaseHelper.instance.database;
    final timestamp = DateTime.now().toString();

    await db.insert("incident_report", {
      "station_id": selectedStation,
      "type_id": selectedViolation,
      "reporter_name": nameController.text,
      "description": descController.text,
      "evidence_photo": _image?.path,
      "timestamp": timestamp,
      "ai_result": aiLabel,
      "ai_confidence": aiConf,
    });

    String? firebaseImage = "OFFLINE_ONLY";
    try {
      await FirebaseFirestore.instance.collection('incident_reports').add({
        "station_id": selectedStation,
        "type_id": selectedViolation,
        "reporter_name": nameController.text,
        "description": descController.text,
        "evidence_photo": firebaseImage,
        "timestamp": timestamp,
        "ai_result": aiLabel,
        "ai_confidence": aiConf,
      });
    } catch (e) {
      // ignore
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Saved Offline & Online!")));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Report Incident")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: "Reporter Name")),
            TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: "Description")),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              value: selectedStation,
              hint: const Text("Select Station"),
              items: stations
                  .map((s) => DropdownMenuItem<int>(
                      value: s['station_id'], child: Text(s['station_name'])))
                  .toList(),
              onChanged: (val) => setState(() => selectedStation = val),
            ),
            DropdownButtonFormField<int>(
              value: selectedViolation,
              hint: const Text("Select Violation"),
              items: violations
                  .map((v) => DropdownMenuItem<int>(
                      value: v['type_id'], child: Text(v['type_name'])))
                  .toList(),
              onChanged: (val) => setState(() => selectedViolation = val),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.image),
                label: const Text("Pick Image")),
            if (_image != null) ...[
              Image.file(_image!, height: 100),
              Text(
                  "AI Result: $aiLabel (${(aiConf * 100).toStringAsFixed(1)}%)",
                  style: const TextStyle(
                      color: Colors.green, fontWeight: FontWeight.bold)),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
                onPressed: _saveData, child: const Text("Save Data")),
          ],
        ),
      ),
    );
  }
}
