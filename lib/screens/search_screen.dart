import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController searchCtrl = TextEditingController();
  String selectedSeverity = "All";
  List<Map<String, dynamic>> searchResults = [];

  void _performSearch() async {
    final data = await DatabaseHelper.instance.searchIncidents(searchCtrl.text, selectedSeverity);
    setState(() => searchResults = data);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Search Incidents")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchCtrl,
                    decoration: const InputDecoration(labelText: "Keyword (Name/Desc)"),
                    onChanged: (v) => _performSearch(),
                  ),
                ),
                const SizedBox(width: 10),
                DropdownButton<String>(
                  value: selectedSeverity,
                  items: ["All", "High", "Medium", "Low"]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (val) {
                    setState(() => selectedSeverity = val!);
                    _performSearch();
                  },
                )
              ],
            ),
          ),
          Expanded(
            child: searchResults.isEmpty
                ? const Center(child: Text("No records found", style: TextStyle(fontSize: 18, color: Colors.grey)))
                : ListView.builder(
                    itemCount: searchResults.length,
                    itemBuilder: (context, index) {
                      final inc = searchResults[index];
                      return ListTile(
                        title: Text("${inc['reporter_name']} - ${inc['severity']}"),
                        subtitle: Text(inc['description']),
                        trailing: Text(inc['station_name'] ?? ""),
                      );
                    },
                  ),
          )
        ],
      ),
    );
  }
}