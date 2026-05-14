import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String _key = 'backend_url';
  static const String _assistantKey = 'assistant_url';
  static const String defaultUrl = 'http://192.168.1.142:8000';
  static const String defaultAssistantUrl = 'http://192.168.1.142:8100';

  static String get _webDefaultUrl => '${Uri.base.origin}/api';
  static String get _webDefaultAssistantUrl => '${Uri.base.origin}/assistant';

  static String _baseUrl = defaultUrl;
  static String _assistantUrl = defaultAssistantUrl;

  static String get baseUrl => _baseUrl;
  static String get assistantUrl => _assistantUrl;

  static const Duration timeout = Duration(seconds: 10);

  static Future<void> init() async {
    if (kIsWeb) {
      _baseUrl = _webDefaultUrl;
      _assistantUrl = _webDefaultAssistantUrl;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    _baseUrl = prefs.getString(_key) ?? defaultUrl;
    _assistantUrl = prefs.getString(_assistantKey) ?? defaultAssistantUrl;
  }

  static Future<void> setBaseUrl(String url) async {
    final clean = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    _baseUrl = clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, clean);
  }

  static Future<void> setAssistantUrl(String url) async {
    final clean = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    _assistantUrl = clean;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_assistantKey, clean);
  }
}
