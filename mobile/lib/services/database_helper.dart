import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/member.dart';
import '../models/attendance_record.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    await seedInitialMembersIfEmpty();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'madc_attendance.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE members (
        id TEXT PRIMARY KEY,
        rollNumber TEXT UNIQUE NOT NULL,
        name TEXT NOT NULL,
        dept TEXT,
        year INTEGER,
        phone TEXT,
        email TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE attendance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        rollNumber TEXT NOT NULL,
        memberName TEXT NOT NULL,
        date TEXT NOT NULL,
        method TEXT NOT NULL,
        markedAt TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        UNIQUE(rollNumber, date)
      )
    ''');
  }

  Future<void> seedInitialMembersIfEmpty() async {
    try {
      final db = _database;
      if (db == null) return;

      final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM members')) ?? 0;
      if (count > 0) return;

      final csvString = await rootBundle.loadString('assets/members.csv');
      final lines = csvString.split('\n');
      if (lines.length <= 1) return;

      final batch = db.batch();
      for (int i = 1; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;
        final parts = line.split(',');
        if (parts.length < 4) continue;

        final email = parts[1].trim();
        final name = parts[2].trim();
        final rollNumber = parts[3].trim().toUpperCase();
        final dept = parts.length > 4 ? parts[4].trim() : '';
        final year = parts.length > 5 ? int.tryParse(parts[5].trim()) : null;
        final phone = parts.length > 6 ? parts[6].trim() : '';

        if (rollNumber.isNotEmpty && name.isNotEmpty) {
          batch.insert(
            'members',
            {
              'id': rollNumber,
              'rollNumber': rollNumber,
              'name': name,
              'dept': dept,
              'year': year,
              'phone': phone,
              'email': email,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
      await batch.commit(noResult: true);
    } catch (_) {
      // Ignored if asset loading fails
    }
  }

  // --- MEMBER OPERATIONS ---

  Future<void> upsertMembers(List<Member> members) async {
    final db = await database;
    final batch = db.batch();
    for (final m in members) {
      batch.insert(
        'members',
        {
          'id': m.id,
          'rollNumber': m.rollNumber.trim().toUpperCase(),
          'name': m.name,
          'dept': m.dept,
          'year': m.year,
          'phone': m.phone,
          'email': m.email,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<Member?> getMemberByRollNumber(String rollNumber) async {
    final db = await database;
    final formatted = rollNumber.trim().toUpperCase();
    final maps = await db.query(
      'members',
      where: 'UPPER(rollNumber) = ?',
      whereArgs: [formatted],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      final row = maps.first;
      return Member(
        id: row['id'] as String,
        rollNumber: row['rollNumber'] as String,
        name: row['name'] as String,
        dept: (row['dept'] as String?) ?? '',
        year: row['year'] as int?,
        phone: (row['phone'] as String?) ?? '',
        email: (row['email'] as String?) ?? '',
      );
    }
    return null;
  }

  Future<List<Member>> getAllMembers({String? search}) async {
    final db = await database;
    List<Map<String, dynamic>> maps;

    if (search != null && search.trim().isNotEmpty) {
      final term = '%${search.trim().toUpperCase()}%';
      maps = await db.query(
        'members',
        where: 'UPPER(rollNumber) LIKE ? OR UPPER(name) LIKE ?',
        whereArgs: [term, term],
        orderBy: 'rollNumber ASC',
      );
    } else {
      maps = await db.query('members', orderBy: 'rollNumber ASC');
    }

    return maps
        .map((row) => Member(
              id: row['id'] as String,
              rollNumber: row['rollNumber'] as String,
              name: row['name'] as String,
              dept: (row['dept'] as String?) ?? '',
              year: row['year'] as int?,
              phone: (row['phone'] as String?) ?? '',
              email: (row['email'] as String?) ?? '',
            ))
        .toList();
  }

  // --- ATTENDANCE OPERATIONS ---

  /// Returns true if saved successfully, false if duplicate {rollNumber, date}.
  Future<bool> saveAttendance({
    required String rollNumber,
    required String memberName,
    required String date,
    required String method,
    required DateTime markedAt,
    bool synced = false,
  }) async {
    final db = await database;
    final formattedRoll = rollNumber.trim().toUpperCase();

    // Check duplicate locally first
    final existing = await db.query(
      'attendance',
      where: 'UPPER(rollNumber) = ? AND date = ?',
      whereArgs: [formattedRoll, date],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      return false; // Already marked
    }

    try {
      await db.insert('attendance', {
        'rollNumber': formattedRoll,
        'memberName': memberName,
        'date': date,
        'method': method,
        'markedAt': markedAt.toIso8601String(),
        'synced': synced ? 1 : 0,
      });
      return true;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        return false;
      }
      rethrow;
    }
  }

  Future<List<AttendanceRecord>> getAttendanceForDate(String date) async {
    final db = await database;
    final maps = await db.query(
      'attendance',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'markedAt DESC',
    );

    return maps
        .map((row) => AttendanceRecord(
              rollNumber: row['rollNumber'] as String,
              memberName: row['memberName'] as String,
              date: row['date'] as String,
              method: row['method'] as String,
              markedAt: DateTime.parse(row['markedAt'] as String),
            ))
        .toList();
  }

  Future<int> resetTodayAttendance() async {
    final db = await database;
    final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    return await db.delete('attendance', where: 'date = ?', whereArgs: [dateStr]);
  }

  Future<List<String>> getDistinctAttendanceDates() async {
    final db = await database;
    final maps = await db.rawQuery('SELECT DISTINCT date FROM attendance ORDER BY date DESC');
    return maps.map((row) => row['date'] as String).toList();
  }

  Future<List<Map<String, dynamic>>> getUnsyncedAttendance() async {
    final db = await database;
    return await db.query(
      'attendance',
      where: 'synced = 0',
      orderBy: 'id ASC',
    );
  }

  Future<void> markAttendanceSynced(String rollNumber, String date) async {
    final db = await database;
    final formattedRoll = rollNumber.trim().toUpperCase();
    await db.update(
      'attendance',
      {'synced': 1},
      where: 'UPPER(rollNumber) = ? AND date = ?',
      whereArgs: [formattedRoll, date],
    );
  }

  Future<int> getUnsyncedCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM attendance WHERE synced = 0');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
