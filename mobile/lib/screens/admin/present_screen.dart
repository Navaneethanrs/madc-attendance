import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/attendance_record.dart';
import '../../services/attendance_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/connection_banner.dart';

class PresentScreen extends StatefulWidget {
  const PresentScreen({super.key});

  @override
  State<PresentScreen> createState() => _PresentScreenState();
}

class _PresentScreenState extends State<PresentScreen> {
  DateTime _date = DateTime.now();
  List<AttendanceRecord> _records = [];
  bool _loading = true;
  bool _offline = false;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  String get _dateStr => DateFormat('yyyy-MM-dd').format(_date);

  Future<void> _load() async {
    setState(() => _loading = true);
    final result = await AttendanceService.instance.present(date: _dateStr, search: _searchCtrl.text.trim());
    if (!mounted) return;
    if (result.success) {
      final records = (result.data!['data']['records'] as List).map((e) => AttendanceRecord.fromJson(e)).toList();
      setState(() {
        _records = records;
        _offline = false;
        _loading = false;
      });
    } else {
      setState(() {
        _offline = result.isNetworkError;
        _loading = false;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _date = picked);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Present Members'),
        actions: [IconButton(icon: const Icon(Icons.calendar_today_rounded), onPressed: _pickDate)],
      ),
      body: Column(
        children: [
          if (_offline) ConnectionBanner(onRetry: _load),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(DateFormat('EEEE, d MMM yyyy').format(_date), style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => _load(),
                  decoration: InputDecoration(
                    hintText: 'Search by roll number or name',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward_rounded), onPressed: _load),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _records.isEmpty
                    ? const Center(child: Text('No members present on this date.', style: TextStyle(color: AppColors.textMuted)))
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _records.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final r = _records[i];
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                              child: Row(
                                children: [
                                  const CircleAvatar(backgroundColor: Color(0x1F17B84E), child: Icon(Icons.check_rounded, color: AppColors.primaryGreen)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(r.memberName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                        Text(r.rollNumber, style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                                      ],
                                    ),
                                  ),
                                  Text(DateFormat('h:mm a').format(r.markedAt.toLocal()), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
