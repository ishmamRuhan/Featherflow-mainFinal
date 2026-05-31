import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://127.0.0.1:8000/api/v1';
  static const String _tokenKey = 'access_token';

  static GlobalKey<ScaffoldMessengerState>? _messengerKey;
  static void Function()? _onUnauthorized;

  static void configure({
    GlobalKey<ScaffoldMessengerState>? messengerKey,
    void Function()? onUnauthorized,
  }) {
    _messengerKey = messengerKey;
    _onUnauthorized = onUnauthorized;
  }

  static void _showSnackbar(String message) {
    _messengerKey?.currentState
      ?..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  static final Dio _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    headers: {'Content-Type': 'application/json'},
  ))
    ..interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString(_tokenKey);
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final status = error.response?.statusCode;
        if (status == 401) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_tokenKey);
          await prefs.remove('refresh_token');
          await prefs.remove('user_data');
          _onUnauthorized?.call();
        } else if (status == 403) {
          _showSnackbar('Access denied.');
        } else if (status == 404) {
          _showSnackbar('Resource not found.');
        } else if (error.type == DioExceptionType.connectionError ||
            error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.receiveTimeout ||
            error.type == DioExceptionType.sendTimeout) {
          _showSnackbar('No internet connection.');
        }
        handler.next(error);
      },
    ));

  static Future<Response> get(String path, {Map<String, dynamic>? params}) =>
      _dio.get(path, queryParameters: params);

  static Future<Response> post(String path, {dynamic data}) =>
      _dio.post(path, data: data);

  static Future<Response> put(String path, {dynamic data}) =>
      _dio.put(path, data: data);

  static Future<Response> patch(String path, {dynamic data}) =>
      _dio.patch(path, data: data);

  static Future<Response> delete(String path) => _dio.delete(path);

  static String errorMessage(DioException e) {
    if (e.response?.data is Map) {
      final data = e.response!.data as Map;
      return data['message']?.toString() ??
          data['detail']?.toString() ??
          'Something went wrong';
    }
    return e.message ?? 'Network error';
  }
}
