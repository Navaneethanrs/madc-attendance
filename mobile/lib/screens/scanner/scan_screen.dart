import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../services/attendance_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/attendance_result_sheet.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  MobileScannerController? _controller;
  bool _busy = false;
  bool _hasPermission = false;
  bool _isCheckingPermission = true;
  String _lastCode = '';
  DateTime _lastScanTime = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    setState(() => _isCheckingPermission = true);
    final status = await Permission.camera.request();
    if (mounted) {
      if (status.isGranted) {
        _controller ??= MobileScannerController(
          detectionSpeed: DetectionSpeed.normal,
          facing: CameraFacing.back,
          torchEnabled: false,
        );
      }
      setState(() {
        _hasPermission = status.isGranted;
        _isCheckingPermission = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  String _extractRollNumber(String raw) {
    final clean = raw.trim().toUpperCase();
    final match = RegExp(r'[0-9]{2}[A-Z]{2,5}[0-9]{3,4}').firstMatch(clean);
    if (match != null) {
      return match.group(0)!;
    }
    return clean;
  }

  Future<void> _handleDetect(BarcodeCapture capture) async {
    if (_busy) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final raw = barcodes.first.rawValue?.trim() ?? '';
    if (raw.isEmpty) return;

    final rollNumber = _extractRollNumber(raw);

    // Debounce 3s
    final now = DateTime.now();
    if (rollNumber == _lastCode && now.difference(_lastScanTime).inSeconds < 3) return;
    _lastCode = rollNumber;
    _lastScanTime = now;

    setState(() => _busy = true);

    final result = await AttendanceService.instance.scan(rollNumber);

    if (!mounted) return;

    if (result.success) {
      final data = result.data!['data'] as Map<String, dynamic>;
      await showAttendanceResultSheet(
        context,
        kind: ResultKind.success,
        title: 'Attendance Marked',
        name: data['name'],
        rollNumber: data['rollNumber'],
      );
    } else if (result.statusCode == 409) {
      final data = result.data?['data'] as Map<String, dynamic>?;
      await showAttendanceResultSheet(
        context,
        kind: ResultKind.alreadyMarked,
        title: 'Already Marked',
        name: data?['name'],
        rollNumber: data?['rollNumber'],
        subtitle: "This member's attendance has already been marked today.",
      );
    } else if (result.statusCode == 404) {
      await showAttendanceResultSheet(
        context,
        kind: ResultKind.notFound,
        title: 'Member Not Found',
        subtitle: 'Please check the ID card or use Manual Entry.',
      );
    } else {
      await showAttendanceResultSheet(
        context,
        kind: ResultKind.error,
        title: 'Unable to Process Scan',
        subtitle: result.message,
      );
    }

    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan ID Card'),
        actions: [
          if (_hasPermission)
            IconButton(
              icon: const Icon(Icons.flash_on_rounded),
              onPressed: () => _controller?.toggleTorch(),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isCheckingPermission) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryGreen),
      );
    }

    if (!_hasPermission) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.camera_alt_outlined, color: Colors.white54, size: 64),
              const SizedBox(height: 16),
              const Text(
                'Camera Access Required',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Camera permission is required to scan member ID cards. Please allow camera access in app settings.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => openAppSettings(),
                icon: const Icon(Icons.settings_rounded),
                label: const Text('Open App Settings', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _checkPermission,
                child: const Text('Retry Permission', style: TextStyle(color: AppColors.primaryGreen)),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        MobileScanner(
          controller: _controller,
          onDetect: _handleDetect,
          errorBuilder: (context, error, child) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.videocam_off_rounded, color: Colors.redAccent, size: 54),
                    const SizedBox(height: 16),
                    Text(
                      'Camera Error: ${error.errorCode.name}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      error.errorDetails?.message ?? 'Please check app permissions or restart camera.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        Center(
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primaryGreen, width: 3),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 40,
          child: Column(
            children: [
              const Text('Align the code on the ID card within the frame', style: TextStyle(color: Colors.white70)),
              if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: CircularProgressIndicator(color: Colors.white)),
            ],
          ),
        ),
      ],
    );
  }
}
