import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/attendance_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/connection_banner.dart';
import '../../widgets/stat_card.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime _date = DateTime.now();
  Map<String, dynamic>? _stats;
  List<String> _sessionDates = [];
  bool _loading = true;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _dateStr => DateFormat('yyyy-MM-dd').format(_date);

  Future<void> _load() async {
    setState(() => _loading = true);
    final statsResult = await AttendanceService.instance.history(date: _dateStr);
    final sessionsResult = await AttendanceService.instance.sessions();

    if (!mounted) return;

    if (statsResult.success) {
      setState(() {
        _stats = statsResult.data!['data'] as Map<String, dynamic>;
        _offline = false;
      });
    } else {
      setState(() => _offline = statsResult.isNetworkError);
    }

    if (sessionsResult.success) {
      setState(() => _sessionDates = List<String>.from(sessionsResult.data!['data'] as List));
    }

    setState(() => _loading = false);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2024, 1, 1), lastDate: DateTime.now());
    if (picked != null) {
      setState(() => _date = picked);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _stats?['totalMembers'] ?? 0;
    final present = _stats?['present'] ?? 0;
    final absent = _stats?['absent'] ?? 0;
    final pct = _stats?['attendancePercentage'] ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance History'),
        actions: [IconButton(icon: const Icon(Icons.calendar_today_rounded), onPressed: _pickDate)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (_offline) Padding(padding: const EdgeInsets.only(bottom: 14), child: ConnectionBanner(onRetry: _load)),
                Text(DateFormat('EEEE, d MMM yyyy').format(_date), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.3,
                  children: [
                    StatCard(label: 'Total Members', value: '$total', icon: Icons.groups_rounded, color: AppColors.darkGreen),
                    StatCard(label: 'Present', value: '$present', icon: Icons.check_circle_rounded, color: AppColors.primaryGreen),
                    StatCard(label: 'Absent', value: '$absent', icon: Icons.cancel_rounded, color: AppColors.danger),
                    StatCard(label: 'Attendance %', value: '$pct%', icon: Icons.pie_chart_rounded, color: AppColors.warning),
                  ],
                ),
                if (_sessionDates.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  const Text('Recent Sessions', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  ..._sessionDates.take(20).map((d) {
                    final isSelected = d == _dateStr;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primaryGreen.withOpacity(0.1) : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: isSelected ? Border.all(color: AppColors.primaryGreen) : null,
                      ),
                      child: ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        title: Text(DateFormat('EEEE, d MMM yyyy').format(DateTime.parse(d)), style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: AppColors.primaryGreen) : null,
                        onTap: () {
                          setState(() => _date = DateTime.parse(d));
                          _load();
                        },
                      ),
                    );
                  }),
                ],
              ],
            ),
    );
  }
}
