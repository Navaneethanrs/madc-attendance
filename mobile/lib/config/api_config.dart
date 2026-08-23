import 'package:shared_preferences/shared_preferences.dart';

/// Holds the backend base URL. Stored in SharedPreferences so an operator
/// can change it from the Settings screen (e.g. switching from a laptop's
/// local IP to a deployed server) without needing a new APK build.
class ApiConfig {
  ApiConfig._();
  static final ApiConfig instance = ApiConfig._();

  static const _prefKey = 'madc_api_base_url';

  // Change this to your deployed backend URL before building the release
  // APK, e.g. https://madc-api.onrender.com/api
  // For local development on a physical Android phone, use your
  // computer's LAN IP, e.g. http://192.168.1.20:5000/api
  // (10.0.2.2 is the special alias for "host machine" on the Android emulator).
  static const String defaultBaseUrl = 'https://madc-attendance.onrender.com/api';

  String _baseUrl = defaultBaseUrl;
  String get baseUrl => _baseUrl;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(_prefKey) ?? defaultBaseUrl;
  }

  Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = url.trim();
    await prefs.setString(_prefKey, _baseUrl);
  }
}
