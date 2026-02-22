import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';
import 'report_screen.dart';
import 'incident_list_screen.dart';
import 'edit_station_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int total = 0;
  List<Map<String, dynamic>> topStations = [];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final count = await DatabaseHelper.instance.countIncidents();
    final top = await DatabaseHelper.instance.getTop3Stations();
    setState(() {
      total = count;
      topStations = top;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Election Watch Dashboard")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: ListTile(
                title: Text("Total Offline Reports: $total", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ),
            ),
            const SizedBox(height: 10),
            const Text("Top 3 Complained Stations:", style: TextStyle(fontWeight: FontWeight.bold)),
            ...topStations.map((s) => ListTile(
                  title: Text(s['station_name']),
                  trailing: Text("${s['incident_count']} issues", style: const TextStyle(color: Colors.red)),
                )),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportScreen())).then((_) => loadData()), child: const Text("1. Report Incident")),
            ElevatedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IncidentListScreen())).then((_) => loadData()), child: const Text("2. Incident List")),
            ElevatedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditStationScreen())).then((_) => loadData()), child: const Text("3. Edit Station")),
            ElevatedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen())).then((_) => loadData()), child: const Text("4. Search & Filter")),
          ],
        ),
      ),
    );
  }
}