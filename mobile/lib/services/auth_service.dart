import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';
import 'api_result.dart';
import 'sync_service.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _tokenKey = 'madc_token';
  static const _roleKey = 'madc_role';
  static const _usernameKey = 'madc_username';
  static const _displayNameKey = 'madc_display_name';
  static const _credHashKey = 'madc_cred_hash';

  String _hashCreds(String username, String password) {
    final bytes = utf8.encode('${username.trim().toLowerCase()}:$password');
    return md5.convert(bytes).toString();
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_roleKey);
  }

  Future<String?> getDisplayName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_displayNameKey);
  }

  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  Future<ApiResult<Map<String, dynamic>>> login(String username, String password) async {
    final cleanUser = username.trim().toLowerCase();
    final inputHash = _hashCreds(username, password);
    final prefs = await SharedPreferences.getInstance();

    // 1. Instant check: Default seed accounts or previously cached session (0ms delay)
    String? defaultRole;
    String? defaultDisplayName;

    if ((cleanUser == 'admin' || cleanUser == 'default_admin') && password == 'madc@admin123') {
      defaultRole = 'admin';
      defaultDisplayName = 'MADC Admin';
    } else if ((cleanUser == 'scanner' || cleanUser == 'default_scanner') && password == 'madc@scan123') {
      defaultRole = 'scanner';
      defaultDisplayName = 'MADC Scanner';
    }

    final cachedUsername = prefs.getString(_usernameKey);
    final cachedHash = prefs.getString(_credHashKey);
    final token = prefs.getString(_tokenKey);
    final role = prefs.getString(_roleKey);

    // If user matches previously cached online session
    if (token != null && token.isNotEmpty && cachedUsername != null && cachedUsername.toLowerCase() == cleanUser && cachedHash == inputHash) {
      SyncService.instance.start();
      return ApiResult(
        success: true,
        statusCode: 200,
        message: 'Logged in (Offline Mode)',
        data: {
          'success': true,
          'data': {
            'token': token,
            'role': role ?? 'scanner',
            'username': cachedUsername,
            'displayName': prefs.getString(_displayNameKey) ?? cachedUsername,
          }
        },
      );
    }

    // If user matches built-in default Admin / Scanner accounts, log in instantly offline
    if (defaultRole != null) {
      final offlineToken = 'offline_token_${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString(_tokenKey, offlineToken);
      await prefs.setString(_roleKey, defaultRole);
      await prefs.setString(_usernameKey, cleanUser);
      await prefs.setString(_displayNameKey, defaultDisplayName!);
      await prefs.setString(_credHashKey, inputHash);

      SyncService.instance.start();
      return ApiResult(
        success: true,
        statusCode: 200,
        message: 'Logged in (Offline Mode)',
        data: {
          'success': true,
          'data': {
            'token': offlineToken,
            'role': defaultRole,
            'username': cleanUser,
            'displayName': defaultDisplayName,
          }
        },
      );
    }

    // 2. Otherwise attempt online login
    final result = await ApiClient.instance.post('/auth/login', {
      'username': username,
      'password': password,
    });

    if (result.success && result.data != null) {
      final data = result.data!['data'] as Map<String, dynamic>;
      await prefs.setString(_tokenKey, data['token']);
      await prefs.setString(_roleKey, data['role']);
      await prefs.setString(_usernameKey, data['username']);
      await prefs.setString(_displayNameKey, data['displayName'] ?? data['username']);
      await prefs.setString(_credHashKey, inputHash);

      SyncService.instance.start();
      return result;
    }

    return result;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_roleKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_displayNameKey);
    await prefs.remove(_credHashKey);
  }
}
