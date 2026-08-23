import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _urlCtrl;
  bool _checking = false;
  bool? _reachable;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: ApiConfig.instance.baseUrl);
  }

  Future<void> _save() async {
    await ApiConfig.instance.setBaseUrl(_urlCtrl.text.trim());
    await _test();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Server address saved.')));
    }
  }

  Future<void> _test() async {
    setState(() => _checking = true);
    final ok = await ApiClient.instance.ping();
    setState(() {
      _checking = false;
      _reachable = ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Server Settings')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Backend server address', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text(
              'Example: http://192.168.1.20:5000/api (your computer\'s local IP while developing) '
              'or your deployed server URL, e.g. https://madc-api.onrender.com/api',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _urlCtrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'Base URL', prefixIcon: Icon(Icons.link_rounded)),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _checking ? null : _test,
                    child: _checking
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Test Connection'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(onPressed: _save, child: const Text('Save')),
                ),
              ],
            ),
            if (_reachable != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(_reachable! ? Icons.check_circle_rounded : Icons.error_rounded, color: _reachable! ? AppColors.primaryGreen : AppColors.danger, size: 18),
                  const SizedBox(width: 8),
                  Text(_reachable! ? 'Server reachable' : 'Server not reachable', style: TextStyle(color: _reachable! ? AppColors.primaryGreen : AppColors.danger, fontWeight: FontWeight.w600)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
