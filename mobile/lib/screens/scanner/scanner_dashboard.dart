import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/attendance_record.dart';
import '../../services/attendance_service.dart';
import '../../services/auth_service.dart';
import '../../services/sync_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/connection_banner.dart';
import '../auth/login_screen.dart';
import 'scan_screen.dart';
import 'manual_entry_screen.dart';

class ScannerDashboard extends StatefulWidget {
  const ScannerDashboard({super.key});

  @override
  State<ScannerDashboard> createState() => _ScannerDashboardState();
}

class _ScannerDashboardState extends State<ScannerDashboard> {
  List<AttendanceRecord> _recent = [];
  bool _loading = true;
  String? _displayName;

  @override
  void initState() {
    super.initState();
    _load();
    SyncService.instance.unsyncedCount.addListener(_onSyncUpdate);
  }

  @override
  void dispose() {
    SyncService.instance.unsyncedCount.removeListener(_onSyncUpdate);
    super.dispose();
  }

  void _onSyncUpdate() {
    _load();
  }

  Future<void> _load() async {
    _displayName = await AuthService.instance.getDisplayName();
    final result = await AttendanceService.instance.today();

    if (!mounted) return;

    if (result.success && result.data != null) {
      final records = (result.data!['data']['records'] as List)
          .map((e) => AttendanceRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      setState(() {
        _recent = records;
        _loading = false;
      });
    } else {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
    await AuthService.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MADC SCANNER'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            onPressed: () => SyncService.instance.triggerSync(),
            tooltip: 'Sync Now',
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await SyncService.instance.triggerSync();
          await _load();
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const ConnectionBanner(),
            const SizedBox(height: 10),
            if (_displayName != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text('Welcome, $_displayName', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    icon: Icons.qr_code_scanner_rounded,
                    label: 'Scan ID Card',
                    color: AppColors.primaryGreen,
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScanScreen()));
                      _load();
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.edit_note_rounded,
                    label: 'Manual Entry',
                    color: AppColors.darkGreen,
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ManualEntryScreen()));
                      _load();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Today's Attendance", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text('${_recent.length} marked', style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: CircularProgressIndicator()))
            else if (_recent.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: Text('No attendance marked yet today.', style: TextStyle(color: AppColors.textMuted))),
              )
            else
              ..._recent.map((r) => _RecentTile(record: r)),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 26),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 14, offset: const Offset(0, 8))],
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 34),
            const SizedBox(height: 10),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

class _RecentTile extends StatelessWidget {
  final AttendanceRecord record;
  const _RecentTile({required this.record});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primaryGreen.withOpacity(0.12),
            child: const Icon(Icons.check_rounded, color: AppColors.primaryGreen),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(record.memberName, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(record.rollNumber, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(DateFormat('h:mm a').format(record.markedAt.toLocal()), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
              Text(record.method == 'scanner' ? 'Scanned' : 'Manual', style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}
