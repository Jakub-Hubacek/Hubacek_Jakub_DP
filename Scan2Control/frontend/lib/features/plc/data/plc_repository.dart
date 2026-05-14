import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/api_client.dart';
import '../../../core/api_config.dart';

class DeviceOccupancy {
  final bool isOccupied;
  final String? userEmail;
  final String? userRole;
  final int? userId;

  DeviceOccupancy({
    required this.isOccupied,
    this.userEmail,
    this.userRole,
    this.userId,
  });

  factory DeviceOccupancy.fromJson(Map<String, dynamic> json) {
    final session = json['session'] as Map<String, dynamic>?;
    return DeviceOccupancy(
      isOccupied: json['is_occupied'] ?? false,
      userEmail: session?['user_email'],
      userRole: session?['user_role'],
      userId: session?['user_id'],
    );
  }
}

class DeviceOccupiedException implements Exception {
  final String email;
  final String role;
  DeviceOccupiedException({required this.email, required this.role});
}

class MaintenanceLockedException implements Exception {}


class VariableConfig {
  final String name;
  final String label;
  final String type;
  final String group;
  final int order;
  final String? unit;
  final double? minValue;
  final double? maxValue;
  final Map<String, String>? enumValues;
  final Map<String, String>? colorMap;
  final String? commandName;
  final String? trueLabel;
  final String? falseLabel;
  final Map<String, dynamic>? enabledWhen;
  final bool invert;

  VariableConfig({
    required this.name,
    required this.label,
    required this.type,
    this.group = 'default',
    this.order = 0,
    this.unit,
    this.minValue,
    this.maxValue,
    this.enumValues,
    this.colorMap,
    this.commandName,
    this.trueLabel,
    this.falseLabel,
    this.enabledWhen,
    this.invert = false,
  });

  String get command => commandName ?? name;

  bool get isOutput => type.endsWith('_output');

  factory VariableConfig.fromJson(Map<String, dynamic> json) {
    return VariableConfig(
      name: json['name'] ?? '',
      label: json['label'] ?? json['name'] ?? '',
      type: json['type'] ?? 'bool_input',
      group: json['group'] ?? 'default',
      order: json['order'] ?? 0,
      unit: json['unit'],
      minValue: (json['min_value'] as num?)?.toDouble(),
      maxValue: (json['max_value'] as num?)?.toDouble(),
      enumValues: json['enum_values'] != null
          ? Map<String, String>.from(json['enum_values'])
          : null,
      colorMap: json['color_map'] != null
          ? Map<String, String>.from(json['color_map'])
          : null,
      commandName: json['command_name'],
      trueLabel: json['true_label'],
      falseLabel: json['false_label'],
      enabledWhen: json['enabled_when'] != null
          ? Map<String, dynamic>.from(json['enabled_when'])
          : null,
      invert: json['invert'] == true,
    );
  }

  bool isEnabled(Map<String, dynamic> allValues) {
    if (enabledWhen == null) return true;
    final varName = enabledWhen!['variable'] as String?;
    final expected = enabledWhen!['equals'];
    if (varName == null) return true;
    final actual = allValues[varName];
    if (expected is bool) {
      return (actual == true || actual == 1 || actual == '1') == expected;
    }
    return actual?.toString() == expected?.toString();
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'label': label,
    'type': type,
    'group': group,
    'order': order,
    if (unit != null) 'unit': unit,
    if (minValue != null) 'min_value': minValue,
    if (maxValue != null) 'max_value': maxValue,
    if (enumValues != null) 'enum_values': enumValues,
    if (colorMap != null) 'color_map': colorMap,
    if (commandName != null) 'command_name': commandName,
    if (trueLabel != null) 'true_label': trueLabel,
    if (falseLabel != null) 'false_label': falseLabel,
    if (enabledWhen != null) 'enabled_when': enabledWhen,
    if (invert) 'invert': true,
  };
}

class PlcDevice {
  final int id;
  final int arucoId;
  final String name;
  final String? description;
  final String? location;
  final bool isOnline;
  final String? activeUserName;
  final List<VariableConfig> variablesConfig;

  PlcDevice({
    required this.id,
    required this.arucoId,
    required this.name,
    this.description,
    this.location,
    required this.isOnline,
    this.activeUserName,
    this.variablesConfig = const [],
  });

  Map<String, List<VariableConfig>> get groupedVariables {
    final map = <String, List<VariableConfig>>{};
    for (final v in variablesConfig) {
      map.putIfAbsent(v.group, () => []).add(v);
    }
    for (final list in map.values) {
      list.sort((a, b) => a.order.compareTo(b.order));
    }
    return map;
  }

  factory PlcDevice.fromJson(Map<String, dynamic> json) {
    final configList = json['variables_config'];
    return PlcDevice(
      id: json['id'],
      arucoId: json['aruco_id'],
      name: json['name'],
      description: json['description'],
      location: json['location'],
      isOnline: json['is_online'] ?? false,
      activeUserName: json['active_user_name'] as String?,
      variablesConfig: configList is List
          ? configList.map((v) => VariableConfig.fromJson(v as Map<String, dynamic>)).toList()
          : [],
    );
  }
}

class PlcRepository {
  final ApiClient _client;

  PlcRepository({required String? token}) : _client = ApiClient(token: token);

  Future<PlcDevice?> getDevice(int arucoId) async {
    try {
      final response = await _client.get('/plc/devices/$arucoId');

      if (response.statusCode == 200) {
        return PlcDevice.fromJson(json.decode(response.body));
      } else if (response.statusCode == 404) {
        return null;
      }
      throw Exception('Failed to load device: ${response.statusCode}');
    } catch (e) {
      print('Error getting device: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getDeviceData(int arucoId) async {
    try {
      final response = await _client.get('/plc/devices/$arucoId/data');

      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      print('Error getting device data: $e');
      return null;
    }
  }

  Future<bool> sendCommand(int arucoId, String command, {Map<String, dynamic>? value}) async {
    try {
      final response = await _client.post(
        '/plc/devices/$arucoId/command/$command',
        body: value ?? {},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      print('Error sending command: $e');
      return false;
    }
  }

  Future<DeviceOccupancy?> checkOccupancy(int arucoId) async {
    try {
      final response = await _client.get('/devices/$arucoId/occupancy');
      if (response.statusCode == 200) {
        return DeviceOccupancy.fromJson(json.decode(response.body));
      }
      return null;
    } catch (e) {
      print('Error checking occupancy: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> loginToDevice(int arucoId, {bool force = false}) async {
    final url = '/devices/$arucoId/login${force ? '?force=true' : ''}';
    final response = await _client.post(url, body: {});

    if (response.statusCode == 200) {
      return json.decode(response.body);
    }

    final body = json.decode(response.body);
    final detail = body['detail'] ?? '';

    if (response.statusCode == 409) {
      if (detail == 'maintenance_locked') {
        throw MaintenanceLockedException();
      }
      throw DeviceOccupiedException(
        email: response.headers['x-occupant-email'] ?? '',
        role: response.headers['x-occupant-role'] ?? '',
      );
    }

    throw Exception('Login failed: ${response.statusCode}');
  }

  Future<bool> logoutFromDevice(int arucoId) async {
    try {
      final response = await _client.post('/devices/$arucoId/logout', body: {});
      return response.statusCode == 200;
    } catch (e) {
      print('Error logging out from device: $e');
      return false;
    }
  }

  WebSocketChannel connectWebSocket(int arucoId, {String? token}) {
    final httpUrl = ApiConfig.baseUrl;
    final wsUrl = httpUrl
        .replaceFirst('https://', 'wss://')
        .replaceFirst('http://', 'ws://');
    final tokenParam = token != null ? '?token=$token' : '';
    return WebSocketChannel.connect(Uri.parse('$wsUrl/plc/ws/$arucoId$tokenParam'));
  }

  Future<bool> checkHealth() async {
    try {
      final response = await _client.get('/plc/health');
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteDevice(int arucoId) async {
    final response = await _client.delete('/plc/devices/$arucoId');
    return response.statusCode == 200 || response.statusCode == 204;
  }

  Future<List<PlcDevice>> getAllDevices() async {
    try {
      final response = await _client.get('/plc/devices');

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((j) => PlcDevice.fromJson(j)).toList();
      }
      return [];
    } catch (e) {
      print('Error getting devices: $e');
      rethrow;
    }
  }
}
