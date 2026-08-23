import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../services/auth_service.dart';
import '../../services/sync_service.dart';
import '../../theme/app_theme.dart';
import '../scanner/scanner_dashboard.dart';
import '../admin/admin_dashboard.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // Load persisted server URL and any existing session. Deliberately
    // does NOT block on a server ping - if the server is unreachable the
    // app still opens straight to the login/dashboard and lets each
    // screen surface its own connection banner, per the "app should run
    // in full flow" requirement.
    await ApiConfig.instance.load();
    final loggedIn = await AuthService.instance.isLoggedIn();

    if (!mounted) return;

    if (!loggedIn) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
      return;
    }

    SyncService.instance.start();
    final role = await AuthService.instance.getRole();

    if (!mounted) return;

    if (role == 'admin') {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminDashboard()));
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const ScannerDashboard()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.primaryGreen,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 56),
            SizedBox(height: 16),
            Text('MADC', style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            SizedBox(height: 8),
            Text('Attendance Portal', style: TextStyle(color: Colors.white70, fontSize: 14)),
            SizedBox(height: 28),
            SizedBox(width: 28, height: 28, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3)),
          ],
        ),
      ),
    );
  }
}
