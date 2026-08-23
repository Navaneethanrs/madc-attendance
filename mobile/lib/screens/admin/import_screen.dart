import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../services/member_service.dart';
import '../../theme/app_theme.dart';

class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  String? _fileName;
  File? _file;
  bool _uploading = false;
  Map<String, dynamic>? _result;
  String? _error;

  Future<void> _pickFile() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'xls', 'csv'],
    );
    if (res == null || res.files.single.path == null) return;
    setState(() {
      _fileName = res.files.single.name;
      _file = File(res.files.single.path!);
      _result = null;
      _error = null;
    });
  }

  Future<void> _upload() async {
    if (_file == null) return;
    setState(() {
      _uploading = true;
      _error = null;
      _result = null;
    });

    final result = await MemberService.instance.importFile(_file!);

    if (!mounted) return;
    setState(() => _uploading = false);

    if (result.success) {
      setState(() => _result = result.data!['data'] as Map<String, dynamic>);
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Import Members from Excel')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select a .xlsx, .xls, or .csv file with Roll Number and Name columns. '
              'Existing members will be updated; new roll numbers will be added.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: _pickFile,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                ),
                child: Column(
                  children: [
                    Icon(_fileName == null ? Icons.upload_file_rounded : Icons.description_rounded, color: AppColors.primaryGreen, size: 36),
                    const SizedBox(height: 10),
                    Text(_fileName ?? 'Tap to choose a file', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: (_file == null || _uploading) ? null : _upload,
              child: _uploading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : const Text('IMPORT MEMBERS'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.danger.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
                child: Text(_error!, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
              ),
            ],
            if (_result != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Import Complete', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 10),
                    _ResultRow(label: 'New members added', value: '${_result!['imported']}', color: AppColors.primaryGreen),
                    _ResultRow(label: 'Existing members updated', value: '${_result!['updated']}', color: AppColors.darkGreen),
                    _ResultRow(label: 'Invalid rows skipped', value: '${(_result!['invalid'] as List).length}', color: AppColors.warning),
                    _ResultRow(label: 'Duplicate rows in file', value: '${_result!['duplicatesInFile']}', color: AppColors.danger),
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

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _ResultRow({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
          Text(value, style: TextStyle(fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}
