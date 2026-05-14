import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/api_client.dart';

class AccountNotApprovedException implements Exception {}

class AuthRepository {
  Future<Map<String, dynamic>?> login(String email, String password) async {
    final client = ApiClient();
    final response = await client.postForm(
      '/auth/login',
      fields: {'username': email, 'password': password},
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else if (response.statusCode == 401) {
      return null;
    } else if (response.statusCode == 403) {
      throw AccountNotApprovedException();
    }
    throw Exception('Login failed: ${response.statusCode}');
  }

  Future<String> register(String email, String password, {String? name, String? surname}) async {
    final client = ApiClient();
    final body = <String, dynamic>{
      'email': email,
      'password': password,
    };
    if (name != null && name.isNotEmpty) body['name'] = name;
    if (surname != null && surname.isNotEmpty) body['surname'] = surname;

    final response = await client.post('/auth/register', body: body);
    debugPrint('[AUTH] register response: ${response.statusCode} ${response.body}');
    if (response.statusCode == 201) return 'success';
    if (response.statusCode == 400) return 'exists';
    return 'error';
  }

  Future<Map<String, dynamic>?> getMe(String token) async {
    final client = ApiClient(token: token);
    final response = await client.get('/auth/me');

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }
    return null;
  }

  Future<void> serverLogout(String token) async {
    try {
      final client = ApiClient(token: token);
      final response = await client.post('/auth/logout');
      debugPrint('[AUTH] serverLogout status: ${response.statusCode}');
    } catch (e) {
      debugPrint('[AUTH] serverLogout error: $e');
    }
  }

  Future<bool> changePassword(String token, String newPassword) async {
    final client = ApiClient(token: token);
    final response = await client.post('/auth/change-password', body: {
      'new_password': newPassword,
    });
    return response.statusCode == 200;
  }
}
