import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB("election_v2.db");
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    // [1.3, 1.4] ตรวจสอบและสร้าง DB
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE polling_station(
        station_id INTEGER PRIMARY KEY,
        station_name TEXT,
        zone TEXT,
        province TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE violation_type(
        type_id INTEGER PRIMARY KEY,
        type_name TEXT,
        severity TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE incident_report(
        report_id INTEGER PRIMARY KEY AUTOINCREMENT,
        station_id INTEGER,
        type_id INTEGER,
        reporter_name TEXT,
        description TEXT,
        evidence_photo TEXT,
        timestamp TEXT,
        ai_result TEXT,
        ai_confidence REAL
      )
    ''');


    await db.rawInsert(
      "INSERT INTO polling_station VALUES (101, 'โรงเรียนวัดพระมหาธาตุ', 'เขต 1', 'นครศรีธรรมราช')",
    );
    await db.rawInsert(
      "INSERT INTO polling_station VALUES (102, 'เต็นท์หน้าตลาดท่าวัง', 'เขต 1', 'นครศรีธรรมราช')",
    );
    await db.rawInsert(
      "INSERT INTO polling_station VALUES (103, 'ศาลากลางหมู่บ้านคีรีวง', 'เขต 2', 'นครศรีธรรมราช')",
    );

    await db.rawInsert(
      "INSERT INTO violation_type VALUES (1, 'ซื้อสิทธิ์ขายเสียง (Buying Votes)', 'High')",
    );
    await db.rawInsert(
      "INSERT INTO violation_type VALUES (2, 'ขนคนไปลงคะแนน (Transportation)', 'High')",
    );
    await db.rawInsert(
      "INSERT INTO violation_type VALUES (3, 'หาเสียงเกินเวลา (Overtime Campaign)', 'Medium')",
    );
  }

  Future<int> countIncidents() async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) as total FROM incident_report",
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }


  Future<List<Map<String, dynamic>>> getTop3Stations() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT s.station_name, COUNT(i.report_id) as incident_count
      FROM incident_report i
      JOIN polling_station s ON i.station_id = s.station_id
      GROUP BY i.station_id
      ORDER BY incident_count DESC
      LIMIT 3
    ''');
  }

  Future<List<Map<String, dynamic>>> getStations() async =>
      await (await database).query('polling_station');
  Future<List<Map<String, dynamic>>> getViolations() async =>
      await (await database).query('violation_type');

  Future<List<Map<String, dynamic>>> getIncidentsList() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT i.*, s.station_name, v.type_name 
      FROM incident_report i
      LEFT JOIN polling_station s ON i.station_id = s.station_id
      LEFT JOIN violation_type v ON i.type_id = v.type_id
      ORDER BY i.timestamp DESC
    ''');
  }

  Future<int> deleteIncident(int id) async {
    final db = await database;
    return await db.delete(
      'incident_report',
      where: 'report_id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> searchIncidents(
    String keyword,
    String? severity,
  ) async {
    final db = await database;
    String query = '''
      SELECT i.*, s.station_name, v.type_name, v.severity
      FROM incident_report i
      LEFT JOIN polling_station s ON i.station_id = s.station_id
      LEFT JOIN violation_type v ON i.type_id = v.type_id
      WHERE (i.reporter_name LIKE ? OR i.description LIKE ?)
    ''';
    List<dynamic> args = ['%$keyword%', '%$keyword%'];

    if (severity != null && severity.isNotEmpty && severity != "All") {
      query += ' AND v.severity = ?';
      args.add(severity);
    }
    return await db.rawQuery(query, args);
  }

  Future<bool> isStationNameDuplicate(String name, int excludeId) async {
    final db = await database;
    final res = await db.query(
      'polling_station',
      where: 'station_name = ? AND station_id != ?',
      whereArgs: [name, excludeId],
    );
    return res.isNotEmpty;
  }

  Future<int> countIncidentsByStation(int stationId) async {
    final db = await database;
    final res = await db.rawQuery(
      'SELECT COUNT(*) FROM incident_report WHERE station_id = ?',
      [stationId],
    );
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<int> updateStation(int id, String name) async {
    final db = await database;
    return await db.update(
      'polling_station',
      {'station_name': name},
      where: 'station_id = ?',
      whereArgs: [id],
    );
  }
}
