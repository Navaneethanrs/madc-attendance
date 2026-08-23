import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/attendance_service.dart';
import '../../services/auth_service.dart';
import '../../services/database_helper.dart';
import '../../services/sync_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/connection_banner.dart';
import '../../widgets/stat_card.dart';
import '../auth/login_screen.dart';
import 'members_screen.dart';
import 'present_screen.dart';
import 'absent_screen.dart';
import 'history_screen.dart';
import 'import_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  Map<String, dynamic>? _stats;
  bool _loading = true;
  String? _displayName;
  final String _today = DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _displayName = await AuthService.instance.getDisplayName();

    final allMembers = await DatabaseHelper.instance.getAllMembers();
    final todayAttendance = await DatabaseHelper.instance.getAttendanceForDate(_today);
    final total = allMembers.length;
    final present = todayAttendance.length;
    final absent = total > present ? total - present : 0;
    final pct = total > 0 ? ((present / total) * 100).toStringAsFixed(1) : '0';

    if (!mounted) return;

    setState(() {
      _stats = {
        'totalMembers': total,
        'present': present,
        'absent': absent,
        'attendancePercentage': pct,
      };
      _loading = false;
    });
  }

  Future<void> _resetTodayAttendance() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Today\'s Attendance?'),
        content: const Text('This will clear today\'s attendance list and reset the marked count to 0.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('RESET TO 0'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await AttendanceService.instance.resetToday();
    await _load();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Today\'s attendance reset to 0.'),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  Future<void> _logout() async {
    await AuthService.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final total = _stats?['totalMembers'] ?? 0;
    final present = _stats?['present'] ?? 0;
    final absent = _stats?['absent'] ?? 0;
    final pct = _stats?['attendancePercentage'] ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MADC ADMIN'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cleaning_services_rounded),
            onPressed: _resetTodayAttendance,
            tooltip: 'Reset Count to 0',
          ),
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            onPressed: () async {
              await SyncService.instance.triggerSync();
              await _load();
            },
            tooltip: 'Sync Now',
          ),
          IconButton(icon: const Icon(Icons.logout_rounded), onPressed: _logout, tooltip: 'Logout'),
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
              Padding(padding: const EdgeInsets.only(bottom: 16), child: Text('Welcome, $_displayName', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
            if (_loading)
              const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: CircularProgressIndicator()))
            else ...[
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 1.3,
                children: [
                  StatCard(label: 'Total Members', value: '$total', icon: Icons.groups_rounded, color: AppColors.darkGreen),
                  StatCard(label: 'Present Today', value: '$present', icon: Icons.check_circle_rounded, color: AppColors.primaryGreen),
                  StatCard(label: 'Absent Today', value: '$absent', icon: Icons.cancel_rounded, color: AppColors.danger),
                  StatCard(label: 'Attendance %', value: '$pct%', icon: Icons.pie_chart_rounded, color: AppColors.warning),
                ],
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _resetTodayAttendance,
                icon: const Icon(Icons.restart_alt_rounded, color: AppColors.danger),
                label: const Text('Reset Today\'s Attendance (Count = 0)', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.danger),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 28),
              const Text('Manage', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              _NavTile(icon: Icons.check_circle_outline_rounded, label: 'Present Members', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PresentScreen()))),
              _NavTile(icon: Icons.highlight_off_rounded, label: 'Absent Members', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AbsentScreen()))),
              _NavTile(icon: Icons.calendar_month_rounded, label: 'Attendance History', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HistoryScreen()))),
              _NavTile(icon: Icons.groups_2_rounded, label: 'All Members', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MembersScreen()))),
              _NavTile(icon: Icons.upload_file_rounded, label: 'Import Members from Excel', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ImportScreen()))),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _NavTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: AppColors.primaryGreen.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: AppColors.primaryGreen),
        ),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
