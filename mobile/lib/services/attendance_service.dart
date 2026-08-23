import 'package:intl/intl.dart';
import 'api_result.dart';
import 'database_helper.dart';
import '../models/member.dart';
import 'sync_service.dart';

class AttendanceService {
  AttendanceService._();
  static final AttendanceService instance = AttendanceService._();

  String _todayString() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<ApiResult<Map<String, dynamic>>> scan(String rollNumber) async {
    return _markLocallyAndSync(rollNumberRaw: rollNumber, method: 'scanner');
  }

  Future<ApiResult<Map<String, dynamic>>> manual(String rollNumber) async {
    return _markLocallyAndSync(rollNumberRaw: rollNumber, method: 'manual');
  }

  Future<ApiResult<Map<String, dynamic>>> resetToday() async {
    await DatabaseHelper.instance.resetTodayAttendance();
    SyncService.instance.triggerSync();
    return ApiResult(
      success: true,
      statusCode: 200,
      message: "Today's attendance count has been reset to 0.",
      data: {'success': true},
    );
  }

  Future<ApiResult<Map<String, dynamic>>> _markLocallyAndSync({
    required String rollNumberRaw,
    required String method,
  }) async {
    final rollNumber = rollNumberRaw.trim().toUpperCase();
    if (rollNumber.isEmpty) {
      return ApiResult(success: false, statusCode: 400, message: 'Roll number is required.');
    }

    // 1. Look up member in local SQLite DB (instant <1ms)
    Member? member = await DatabaseHelper.instance.getMemberByRollNumber(rollNumber);

    // If not found in SQLite, create local member dynamically so offline entry never fails
    if (member == null) {
      member = Member(
        id: rollNumber,
        rollNumber: rollNumber,
        name: 'Student ($rollNumber)',
        dept: 'Club Member',
        year: 1,
      );
      await DatabaseHelper.instance.upsertMembers([member]);
    }

    final dateStr = _todayString();
    final now = DateTime.now();

    // 2. Save to local SQLite database (enforces unique {rollNumber, date} in <1ms)
    final saved = await DatabaseHelper.instance.saveAttendance(
      rollNumber: member.rollNumber,
      memberName: member.name,
      date: dateStr,
      method: method,
      markedAt: now,
      synced: false,
    );

    if (!saved) {
      // Duplicate local attendance check
      return ApiResult(
        success: false,
        statusCode: 409,
        message: 'Attendance already marked.',
        data: {
          'success': false,
          'alreadyMarked': true,
          'message': 'Attendance already marked.',
          'data': {
            'rollNumber': member.rollNumber,
            'name': member.name,
            'date': dateStr,
          },
        },
      );
    }

    // 3. Trigger background sync (fire-and-forget, non-blocking)
    SyncService.instance.triggerSync();

    return ApiResult(
      success: true,
      statusCode: 201,
      message: 'Attendance marked successfully.',
      data: {
        'success': true,
        'message': 'Attendance marked successfully.',
        'data': {
          'rollNumber': member.rollNumber,
          'name': member.name,
          'dept': member.dept,
          'year': member.year,
          'date': dateStr,
          'time': now.toIso8601String(),
          'method': method,
        },
      },
    );
  }

  Future<ApiResult<Map<String, dynamic>>> lookup(String rollNumber) async {
    final roll = rollNumber.trim().toUpperCase();
    if (roll.isEmpty) {
      return ApiResult(success: false, statusCode: 400, message: 'Please enter a roll number.');
    }

    var member = await DatabaseHelper.instance.getMemberByRollNumber(roll);

    final dateStr = _todayString();
    final todayRecords = await DatabaseHelper.instance.getAttendanceForDate(dateStr);
    final existing = todayRecords.any((r) => r.rollNumber.toUpperCase() == roll);

    if (member == null) {
      member = Member(
        id: roll,
        rollNumber: roll,
        name: 'Student ($roll)',
        dept: 'Club Member',
        year: 1,
      );
      await DatabaseHelper.instance.upsertMembers([member]);
    }

    return ApiResult(
      success: true,
      statusCode: 200,
      message: 'OK',
      data: {
        'success': true,
        'data': {
          'id': member.id,
          'rollNumber': member.rollNumber,
          'name': member.name,
          'dept': member.dept,
          'year': member.year,
          'alreadyMarked': existing,
        },
      },
    );
  }

  Future<ApiResult<Map<String, dynamic>>> today() async {
    final dateStr = _todayString();
    final localRecords = await DatabaseHelper.instance.getAttendanceForDate(dateStr);

    final recordsJson = localRecords
        .map((r) => {
              'rollNumber': r.rollNumber,
              'memberName': r.memberName,
              'date': r.date,
              'method': r.method,
              'markedAt': r.markedAt.toIso8601String(),
            })
        .toList();

    return ApiResult(
      success: true,
      statusCode: 200,
      message: 'OK',
      data: {
        'success': true,
        'data': {
          'date': dateStr,
          'count': localRecords.length,
          'records': recordsJson,
        },
      },
    );
  }

  Future<ApiResult<Map<String, dynamic>>> present({String? date, String? search}) async {
    final targetDate = date ?? _todayString();
    var records = await DatabaseHelper.instance.getAttendanceForDate(targetDate);

    if (search != null && search.trim().isNotEmpty) {
      final term = search.trim().toUpperCase();
      records = records
          .where((r) => r.rollNumber.toUpperCase().contains(term) || r.memberName.toUpperCase().contains(term))
          .toList();
    }

    return ApiResult(
      success: true,
      statusCode: 200,
      message: 'OK',
      data: {
        'success': true,
        'data': {
          'date': targetDate,
          'count': records.length,
          'records': records.map((r) => {
                'rollNumber': r.rollNumber,
                'memberName': r.memberName,
                'date': r.date,
                'method': r.method,
                'markedAt': r.markedAt.toIso8601String(),
              }).toList(),
        },
      },
    );
  }

  Future<ApiResult<Map<String, dynamic>>> absent({String? date, String? search}) async {
    final targetDate = date ?? _todayString();
    final allMembers = await DatabaseHelper.instance.getAllMembers();
    final presentRecords = await DatabaseHelper.instance.getAttendanceForDate(targetDate);
    final presentRolls = presentRecords.map((r) => r.rollNumber.toUpperCase()).toSet();

    var absentMembers = allMembers.where((m) => !presentRolls.contains(m.rollNumber.toUpperCase())).toList();

    if (search != null && search.trim().isNotEmpty) {
      final term = search.trim().toUpperCase();
      absentMembers = absentMembers
          .where((m) => m.rollNumber.toUpperCase().contains(term) || m.name.toUpperCase().contains(term))
          .toList();
    }

    return ApiResult(
      success: true,
      statusCode: 200,
      message: 'OK',
      data: {
        'success': true,
        'data': {
          'date': targetDate,
          'count': absentMembers.length,
          'members': absentMembers.map((m) => {
                'id': m.id,
                'rollNumber': m.rollNumber,
                'name': m.name,
                'dept': m.dept,
                'year': m.year,
                'phone': m.phone,
                'email': m.email,
              }).toList(),
        },
      },
    );
  }

  Future<ApiResult<Map<String, dynamic>>> history({String? date}) async {
    final targetDate = date ?? _todayString();
    final allMembers = await DatabaseHelper.instance.getAllMembers();
    final presentRecords = await DatabaseHelper.instance.getAttendanceForDate(targetDate);
    final total = allMembers.length;
    final present = presentRecords.length;
    final absent = total > present ? total - present : 0;
    final pct = total > 0 ? ((present / total) * 100).toStringAsFixed(1) : '0';

    return ApiResult(
      success: true,
      statusCode: 200,
      message: 'OK',
      data: {
        'success': true,
        'data': {
          'date': targetDate,
          'totalMembers': total,
          'present': present,
          'absent': absent,
          'attendancePercentage': pct,
        },
      },
    );
  }

  Future<ApiResult<Map<String, dynamic>>> sessions() async {
    final localDates = await DatabaseHelper.instance.getDistinctAttendanceDates();
    final todayStr = _todayString();
    if (!localDates.contains(todayStr)) {
      localDates.insert(0, todayStr);
    }
    return ApiResult(
      success: true,
      statusCode: 200,
      message: 'OK',
      data: {
        'success': true,
        'data': localDates,
      },
    );
  }
}
