import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'api_config.dart';

class ApiClient {
  final String? _token;

  ApiClient({String? token}) : _token = token;

  static http.Client _clientWithTimeout(Duration timeout) {
    if (kIsWeb) return http.Client();
    final ioClient = HttpClient()
      ..connectionTimeout = timeout
      ..idleTimeout = timeout;
    return IOClient(ioClient);
  }

  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<http.Response> get(String path) {
    return http
        .get(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: _headers,
        )
        .timeout(ApiConfig.timeout);
  }

  Future<http.Response> post(String path, {Object? body, Duration? timeout}) {
    final effectiveTimeout = timeout ?? ApiConfig.timeout;
    if (timeout != null) {
      final client = _clientWithTimeout(effectiveTimeout);
      return client
          .post(
            Uri.parse('${ApiConfig.baseUrl}$path'),
            headers: _headers,
            body: body != null ? json.encode(body) : null,
          )
          .timeout(effectiveTimeout)
          .whenComplete(() => client.close());
    }
    return http
        .post(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: _headers,
          body: body != null ? json.encode(body) : null,
        )
        .timeout(effectiveTimeout);
  }

  Future<http.Response> postToAssistant(String path, {Object? body, Duration? timeout}) {
    final effectiveTimeout = timeout ?? ApiConfig.timeout;
    final client = _clientWithTimeout(effectiveTimeout);
    return client
        .post(
          Uri.parse('${ApiConfig.assistantUrl}$path'),
          headers: _headers,
          body: body != null ? json.encode(body) : null,
        )
        .timeout(effectiveTimeout)
        .whenComplete(() => client.close());
  }

  Future<http.Response> postForm(String path, {required Map<String, String> fields}) {
    final headers = <String, String>{};
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return http
        .post(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: headers,
          body: fields,
          encoding: Encoding.getByName('utf-8'),
        )
        .timeout(ApiConfig.timeout);
  }

  Future<http.Response> put(String path, {Object? body}) {
    return http
        .put(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: _headers,
          body: body != null ? json.encode(body) : null,
        )
        .timeout(ApiConfig.timeout);
  }

  Future<http.Response> delete(String path) {
    return http
        .delete(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: _headers,
        )
        .timeout(ApiConfig.timeout);
  }

  Future<http.Response> getAssistant(String path) {
    return http
        .get(
          Uri.parse('${ApiConfig.assistantUrl}$path'),
          headers: _headers,
        )
        .timeout(ApiConfig.timeout);
  }

  Future<http.Response> putAssistant(String path, {Object? body}) {
    return http
        .put(
          Uri.parse('${ApiConfig.assistantUrl}$path'),
          headers: _headers,
          body: body != null ? json.encode(body) : null,
        )
        .timeout(ApiConfig.timeout);
  }

  Future<http.Response> deleteAssistant(String path) {
    return http
        .delete(
          Uri.parse('${ApiConfig.assistantUrl}$path'),
          headers: _headers,
        )
        .timeout(ApiConfig.timeout);
  }
}
