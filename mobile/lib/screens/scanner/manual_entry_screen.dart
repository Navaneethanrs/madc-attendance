import 'package:flutter/material.dart';
import '../../services/attendance_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/attendance_result_sheet.dart';

class ManualEntryScreen extends StatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  State<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends State<ManualEntryScreen> {
  final _rollCtrl = TextEditingController();
  bool _searching = false;
  bool _marking = false;
  Map<String, dynamic>? _found;
  String? _error;

  Future<void> _search() async {
    final roll = _rollCtrl.text.trim();
    if (roll.isEmpty) {
      setState(() => _error = 'Please enter a roll number.');
      return;
    }

    setState(() {
      _searching = true;
      _error = null;
      _found = null;
    });

    final result = await AttendanceService.instance.lookup(roll);

    if (!mounted) return;
    setState(() => _searching = false);

    if (result.success) {
      setState(() => _found = result.data!['data'] as Map<String, dynamic>);
    } else if (result.statusCode == 404) {
      setState(() => _error = 'Member Not Found. Please check the Roll Number.');
    } else {
      setState(() => _error = result.message);
    }
  }

  Future<void> _markAttendance() async {
    if (_found == null) return;
    setState(() => _marking = true);

    final result = await AttendanceService.instance.manual(_found!['rollNumber']);

    if (!mounted) return;
    setState(() => _marking = false);

    if (result.success) {
      final data = result.data!['data'] as Map<String, dynamic>;
      await showAttendanceResultSheet(
        context,
        kind: ResultKind.success,
        title: 'Attendance Marked',
        name: data['name'],
        rollNumber: data['rollNumber'],
      );
      setState(() {
        _found = null;
        _rollCtrl.clear();
      });
    } else if (result.statusCode == 409) {
      final data = result.data?['data'] as Map<String, dynamic>?;
      await showAttendanceResultSheet(
        context,
        kind: ResultKind.alreadyMarked,
        title: 'Attendance Already Marked',
        name: data?['name'],
        rollNumber: data?['rollNumber'],
      );
    } else {
      await showAttendanceResultSheet(context, kind: ResultKind.error, title: 'Unable to Mark Attendance', subtitle: result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manual Roll Number Entry')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Enter Roll Number', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 10),
            TextField(
              controller: _rollCtrl,
              textCapitalization: TextCapitalization.characters,
              onSubmitted: (_) => _search(),
              decoration: const InputDecoration(hintText: 'e.g. 24IT001', prefixIcon: Icon(Icons.badge_outlined)),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _searching ? null : _search,
              child: _searching
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : const Text('SEARCH'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.danger.withOpacity(0.08), borderRadius: BorderRadius.circular(14)),
                child: Text(_error!, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
              ),
            ],
            if (_found != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.primaryGreen.withOpacity(0.12),
                      child: const Icon(Icons.person_rounded, color: AppColors.primaryGreen, size: 32),
                    ),
                    const SizedBox(height: 12),
                    Text(_found!['name'] ?? '', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    Text(_found!['rollNumber'] ?? '', style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                    if ((_found!['dept'] ?? '').toString().isNotEmpty)
                      Text('${_found!['dept']} • Year ${_found!['year'] ?? '-'}', style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                    const SizedBox(height: 16),
                    if (_found!['alreadyMarked'] == true)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppColors.warning.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                        child: const Text('Attendance already marked for today.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.w700)),
                      )
                    else
                      ElevatedButton(
                        onPressed: _marking ? null : _markAttendance,
                        child: _marking
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : const Text('MARK ATTENDANCE'),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
