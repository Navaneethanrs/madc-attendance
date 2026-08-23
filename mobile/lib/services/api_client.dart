import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'api_result.dart';
import 'auth_service.dart';

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static const Duration _timeout = Duration(seconds: 2);

  Future<Map<String, String>> _headers({bool json = true}) async {
    final headers = <String, String>{};
    if (json) headers['Content-Type'] = 'application/json';
    final token = await AuthService.instance.getToken();
    if (token != null) headers['Authorization'] = 'Bearer $token';
    return headers;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    return Uri.parse('${ApiConfig.instance.baseUrl}$path').replace(queryParameters: query);
  }

  ApiResult<Map<String, dynamic>> _parse(http.Response res) {
    try {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      return ApiResult(
        success: body['success'] == true,
        statusCode: res.statusCode,
        message: body['message']?.toString() ?? (body['success'] == true ? 'OK' : 'Something went wrong.'),
        data: body,
      );
    } catch (_) {
      return ApiResult(
        success: false,
        statusCode: res.statusCode,
        message: 'Unexpected server response. Please try again.',
        data: null,
      );
    }
  }

  ApiResult<Map<String, dynamic>> _networkError(Object err) {
    String message = 'Unable to connect to server. Please check your connection and try again.';
    if (err is SocketException) {
      message = 'Cannot reach the server. Check the server address in Settings or your network connection.';
    } else if (err is HttpException) {
      message = 'Server error. Please try again.';
    } else if (err.toString().contains('TimeoutException')) {
      message = 'The server took too long to respond. Please try again.';
    }
    return ApiResult(success: false, statusCode: 0, message: message, data: null);
  }

  Future<ApiResult<Map<String, dynamic>>> get(String path, {Map<String, String>? query}) async {
    try {
      final res = await http
          .get(_uri(path, query), headers: await _headers())
          .timeout(_timeout);
      return _parse(res);
    } catch (err) {
      return _networkError(err);
    }
  }

  Future<ApiResult<Map<String, dynamic>>> post(String path, Map<String, dynamic> body) async {
    try {
      final res = await http
          .post(_uri(path), headers: await _headers(), body: jsonEncode(body))
          .timeout(_timeout);
      return _parse(res);
    } catch (err) {
      return _networkError(err);
    }
  }

  Future<ApiResult<Map<String, dynamic>>> put(String path, Map<String, dynamic> body) async {
    try {
      final res = await http
          .put(_uri(path), headers: await _headers(), body: jsonEncode(body))
          .timeout(_timeout);
      return _parse(res);
    } catch (err) {
      return _networkError(err);
    }
  }

  Future<ApiResult<Map<String, dynamic>>> delete(String path) async {
    try {
      final res = await http.delete(_uri(path), headers: await _headers()).timeout(_timeout);
      return _parse(res);
    } catch (err) {
      return _networkError(err);
    }
  }

  Future<bool> ping() async {
    try {
      final res = await http.get(_uri('/health')).timeout(const Duration(seconds: 1));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
