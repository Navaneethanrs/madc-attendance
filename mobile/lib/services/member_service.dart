import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'api_client.dart';
import 'api_result.dart';
import 'auth_service.dart';
import 'database_helper.dart';
import '../models/member.dart';

class MemberService {
  MemberService._();
  static final MemberService instance = MemberService._();

  Future<ApiResult<Map<String, dynamic>>> listFromNetwork({String? search}) {
    final query = <String, String>{};
    if (search != null && search.isNotEmpty) query['search'] = search;
    return ApiClient.instance.get('/members', query: query);
  }

  Future<ApiResult<Map<String, dynamic>>> list({String? search}) async {
    final localMembers = await DatabaseHelper.instance.getAllMembers(search: search);

    return ApiResult(
      success: true,
      statusCode: 200,
      message: 'OK',
      data: {
        'success': true,
        'data': {
          'count': localMembers.length,
          'members': localMembers.map((m) => {
                'id': m.id,
                'rollNumber': m.rollNumber,
                'name': m.name,
                'dept': m.dept,
                'year': m.year,
                'phone': m.phone,
                'email': m.email,
              }).toList(),
        },
      },
    );
  }

  Future<ApiResult<Map<String, dynamic>>> create(Map<String, dynamic> memberData) async {
    final result = await ApiClient.instance.post('/members', memberData);
    if (result.success && result.data != null) {
      final m = Member.fromJson(result.data!['data']);
      await DatabaseHelper.instance.upsertMembers([m]);
    } else {
      // Create local fallback member if offline
      final roll = memberData['rollNumber']?.toString().toUpperCase() ?? '';
      if (roll.isNotEmpty) {
        final m = Member(
          id: roll,
          rollNumber: roll,
          name: memberData['name'] ?? 'Member ($roll)',
          dept: memberData['dept'] ?? '',
          year: memberData['year'] is int ? memberData['year'] : int.tryParse('${memberData['year'] ?? ''}'),
        );
        await DatabaseHelper.instance.upsertMembers([m]);
        return ApiResult(
          success: true,
          statusCode: 201,
          message: 'Member added locally.',
          data: {'success': true, 'data': memberData},
        );
      }
    }
    return result;
  }

  Future<ApiResult<Map<String, dynamic>>> update(String id, Map<String, dynamic> memberData) async {
    final result = await ApiClient.instance.put('/members/$id', memberData);
    if (result.success && result.data != null) {
      final m = Member.fromJson(result.data!['data']);
      await DatabaseHelper.instance.upsertMembers([m]);
    } else {
      final roll = memberData['rollNumber']?.toString().toUpperCase() ?? id;
      final m = Member(
        id: id,
        rollNumber: roll,
        name: memberData['name'] ?? '',
        dept: memberData['dept'] ?? '',
        year: memberData['year'] is int ? memberData['year'] : int.tryParse('${memberData['year'] ?? ''}'),
      );
      await DatabaseHelper.instance.upsertMembers([m]);
      return ApiResult(
        success: true,
        statusCode: 200,
        message: 'Member updated locally.',
        data: {'success': true, 'data': memberData},
      );
    }
    return result;
  }

  Future<ApiResult<Map<String, dynamic>>> remove(String id) {
    return ApiClient.instance.delete('/members/$id');
  }

  Future<ApiResult<Map<String, dynamic>>> importFile(File file) async {
    try {
      final uri = Uri.parse('${ApiConfig.instance.baseUrl}/members/import');
      final request = http.MultipartRequest('POST', uri);
      final token = await AuthService.instance.getToken();
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('file', file.path));

      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final res = await http.Response.fromStream(streamed);
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      
      // Refresh local DB after import
      if (body['success'] == true) {
        final refreshed = await listFromNetwork();
        if (refreshed.success && refreshed.data != null) {
          final rawList = refreshed.data!['data'] as List?;
          if (rawList != null) {
            final members = rawList.map((m) => Member.fromJson(m as Map<String, dynamic>)).toList();
            await DatabaseHelper.instance.upsertMembers(members);
          }
        }
      }

      return ApiResult(
        success: body['success'] == true,
        statusCode: res.statusCode,
        message: body['message']?.toString() ?? 'Import complete.',
        data: body,
      );
    } catch (err) {
      return ApiResult(
        success: false,
        statusCode: 0,
        message: 'Unable to upload file. Check your connection and try again.',
        data: null,
      );
    }
  }
}
