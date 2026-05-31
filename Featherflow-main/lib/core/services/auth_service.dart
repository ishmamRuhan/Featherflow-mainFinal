import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class AuthService {
  static const _tokenKey = 'access_token';
  static const _refreshKey = 'refresh_token';
  static const _userKey = 'user_data';

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<void> _saveTokens(String access, String refresh) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, access);
    await prefs.setString(_refreshKey, refresh);
  }

  static Future<void> clearTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_refreshKey);
    await prefs.remove(_userKey);
  }

  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null;
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final res = await ApiService.post('/auth/token/', data: {
        'email': email,
        'password': password,
      });
      final data = res.data as Map<String, dynamic>;
      await _saveTokens(data['access'], data['refresh']);
      final user = await me();
      return {'success': true, 'data': data, 'user': user};
    } on DioException catch (e) {
      return {'success': false, 'message': ApiService.errorMessage(e)};
    }
  }

  static Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String role,
    Map<String, dynamic>? extra,
  }) async {
    try {
      final body = {
        'email': email,
        'password': password,
        'first_name': firstName,
        'last_name': lastName,
        'role': role,
        ...?extra,
      };
      final res = await ApiService.post('/auth/users/register/', data: body);
      return {'success': true, 'data': res.data};
    } on DioException catch (e) {
      return {'success': false, 'message': ApiService.errorMessage(e)};
    }
  }

  static Future<Map<String, dynamic>?> me() async {
    try {
      final res = await ApiService.get('/auth/users/me/');
      final body = res.data;
      if (body is Map && body['data'] is Map) {
        return Map<String, dynamic>.from(body['data'] as Map);
      }
      if (body is Map) return Map<String, dynamic>.from(body as Map);
      return null;
    } on DioException {
      return null;
    }
  }

  static Future<void> logout() async {
    await clearTokens();
  }
}
