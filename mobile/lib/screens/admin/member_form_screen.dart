import 'package:flutter/material.dart';
import '../../models/member.dart';
import '../../services/member_service.dart';
import '../../theme/app_theme.dart';

class MemberFormScreen extends StatefulWidget {
  final Member? member; // null = create new
  const MemberFormScreen({super.key, this.member});

  @override
  State<MemberFormScreen> createState() => _MemberFormScreenState();
}

class _MemberFormScreenState extends State<MemberFormScreen> {
  late final TextEditingController _rollCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _deptCtrl;
  late final TextEditingController _yearCtrl;
  late final TextEditingController _phoneCtrl;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.member != null;

  @override
  void initState() {
    super.initState();
    _rollCtrl = TextEditingController(text: widget.member?.rollNumber ?? '');
    _nameCtrl = TextEditingController(text: widget.member?.name ?? '');
    _deptCtrl = TextEditingController(text: widget.member?.dept ?? '');
    _yearCtrl = TextEditingController(text: widget.member?.year?.toString() ?? '');
    _phoneCtrl = TextEditingController(text: widget.member?.phone ?? '');
  }

  Future<void> _save() async {
    final roll = _rollCtrl.text.trim();
    final name = _nameCtrl.text.trim();

    if (roll.isEmpty || name.isEmpty) {
      setState(() => _error = 'Roll number and name are required.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final payload = {
      'rollNumber': roll,
      'name': name,
      'dept': _deptCtrl.text.trim(),
      'year': int.tryParse(_yearCtrl.text.trim()),
      'phone': _phoneCtrl.text.trim(),
    };

    final result = _isEdit
        ? await MemberService.instance.update(widget.member!.id, payload)
        : await MemberService.instance.create(payload);

    if (!mounted) return;
    setState(() => _saving = false);

    if (result.success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Member' : 'Add Member')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: _rollCtrl, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Roll Number')),
            const SizedBox(height: 14),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
            const SizedBox(height: 14),
            TextField(controller: _deptCtrl, decoration: const InputDecoration(labelText: 'Department (optional)')),
            const SizedBox(height: 14),
            TextField(controller: _yearCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Year (optional)')),
            const SizedBox(height: 14),
            TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone (optional)')),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.danger.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
                child: Text(_error!, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
              ),
            ],
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                  : Text(_isEdit ? 'SAVE CHANGES' : 'ADD MEMBER'),
            ),
          ],
        ),
      ),
    );
  }
}
