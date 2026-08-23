import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../models/member.dart';
import 'api_client.dart';
import 'database_helper.dart';
import 'member_service.dart';

class SyncService {
  SyncService._();
  static final SyncService instance = SyncService._();

  Timer? _timer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  final ValueNotifier<int> unsyncedCount = ValueNotifier<int>(0);
  final ValueNotifier<bool> isSyncing = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isOffline = ValueNotifier<bool>(false);

  void start() {
    _updateUnsyncedCount();
    syncAll();

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      syncAll();
    });

    _connectivitySubscription?.cancel();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      final offline = results.every((r) => r == ConnectivityResult.none);
      isOffline.value = offline;
      if (!offline) {
        syncAll();
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _connectivitySubscription?.cancel();
  }

  Future<void> _updateUnsyncedCount() async {
    final count = await DatabaseHelper.instance.getUnsyncedCount();
    unsyncedCount.value = count;
  }

  Future<bool> triggerSync() async {
    return await syncAll();
  }

  Future<bool> syncAll() async {
    if (isSyncing.value) return false;

    final reachable = await ApiClient.instance.ping();
    isOffline.value = !reachable;

    if (!reachable) {
      await _updateUnsyncedCount();
      return false;
    }

    isSyncing.value = true;

    try {
      await syncMemberList();
      await syncAttendance();
      return true;
    } catch (e) {
      debugPrint('Sync error: $e');
      return false;
    } finally {
      await _updateUnsyncedCount();
      isSyncing.value = false;
    }
  }

  Future<void> syncMemberList() async {
    final result = await MemberService.instance.listFromNetwork();
    if (result.success && result.data != null) {
      final rawList = result.data!['data'] as List?;
      if (rawList != null) {
        final members = rawList.map((m) => Member.fromJson(m as Map<String, dynamic>)).toList();
        await DatabaseHelper.instance.upsertMembers(members);
      }
    }
  }

  Future<void> syncAttendance() async {
    final unsynced = await DatabaseHelper.instance.getUnsyncedAttendance();
    for (final row in unsynced) {
      final rollNumber = row['rollNumber'] as String;
      final method = row['method'] as String;
      final date = row['date'] as String;
      final markedAt = row['markedAt'] as String;

      final path = method == 'scanner' ? '/attendance/scan' : '/attendance/manual';
      final body = {
        'rollNumber': rollNumber,
        'date': date,
        'markedAt': markedAt,
      };

      final res = await ApiClient.instance.post(path, body);

      // Reconcile: success (201/200) or already marked (409) both mean synced!
      if (res.success || res.statusCode == 409 || (res.data != null && res.data!['alreadyMarked'] == true)) {
        await DatabaseHelper.instance.markAttendanceSynced(rollNumber, date);
      }
    }
  }
}
