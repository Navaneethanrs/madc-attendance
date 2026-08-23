import 'package:flutter/material.dart';
import 'services/database_helper.dart';
import 'theme/app_theme.dart';
import 'screens/auth/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.seedInitialMembersIfEmpty();
  runApp(const MadcApp());
}

class MadcApp extends StatelessWidget {
  const MadcApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MADC Attendance',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const SplashScreen(),
    );
  }
}
