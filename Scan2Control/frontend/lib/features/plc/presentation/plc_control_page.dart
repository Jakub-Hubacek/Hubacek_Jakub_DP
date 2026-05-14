import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/auth_state.dart';
import '../../../state/chat_state.dart';
import '../data/plc_repository.dart';
import 'edit_variables_page.dart';
import 'widgets/dynamic_variable_widget.dart';
import 'widgets/hmi_colors.dart';

class PlcControlPage extends ConsumerStatefulWidget {
  final int arucoId;

  const PlcControlPage({super.key, required this.arucoId});

  @override
  ConsumerState<PlcControlPage> createState() => _PlcControlPageState();
}

class _PlcControlPageState extends ConsumerState<PlcControlPage> {
  late final PlcRepository _repository;

  PlcDevice? _device;
  bool _isLoading = true;
  bool _deviceNotFound = false;
  String? _error;

  bool _isDeviceOnline = false;
  bool _isSendingCommand = false;
  DateTime? _commandSentAt;
  VariableConfig? _pendingConfig;
  dynamic _pendingValue;

  List<VariableConfig> _variablesConfig = [];
  Map<String, dynamic> _variableValues = {};
  Set<String> _changedVariables = {};

  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSubscription;

  @override
  void initState() {
    super.initState();
    final token = ref.read(authProvider).token;
    _repository = PlcRepository(token: token);
    _loadDevice();
    ref.read(chatProvider.notifier).setActiveDevice(widget.arucoId);
    _repository.loginToDevice(widget.arucoId, force: false).catchError((_) => <String, dynamic>{});
  }

  @override
  void dispose() {
    ref.read(chatProvider.notifier).setActiveDevice(null);
    _wsSubscription?.cancel();
    _wsChannel?.sink.close();
    _repository.logoutFromDevice(widget.arucoId);
    super.dispose();
  }

  void _connectWebSocket() {
    final token = ref.read(authProvider).token;
    _wsChannel = _repository.connectWebSocket(widget.arucoId, token: token);
    _wsSubscription = _wsChannel!.stream.listen(
      (message) {
        if (!mounted) return;
        final data = json.decode(message as String);
        if (data is Map && data.containsKey('heartbeat')) return;
        if (data is Map && data.containsKey('command_ack')) {
          _handleCommandAck(data);
          return;
        }
        _updateFromWsData(data);
      },
      onError: (error) {
        debugPrint('WebSocket error: $error');
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted && !_deviceNotFound) _connectWebSocket();
        });
      },
      onDone: () {
        debugPrint('WebSocket closed');
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted && !_deviceNotFound) _connectWebSocket();
        });
      },
    );
  }

  void _updateFromWsData(dynamic data) {
    if (data is! Map) return;
    final newlyChanged = <String>{};
    setState(() {
      if (data.containsKey('variables_config') && data['variables_config'] is List) {
        _variablesConfig = (data['variables_config'] as List)
            .map((v) => VariableConfig.fromJson(v as Map<String, dynamic>))
            .toList();
      }

      if (data.containsKey('is_online')) {
        _isDeviceOnline = _toBool(data['is_online']);
      }

      final variables = data['variables'];
      if (variables != null && variables is Map) {
        for (final entry in variables.entries) {
          final key = entry.key as String;
          if (_variableValues[key]?.toString() != entry.value?.toString()) {
            newlyChanged.add(key);
          }
          _variableValues[key] = entry.value;
        }
      }

      if (newlyChanged.isNotEmpty) {
        _changedVariables = {..._changedVariables, ...newlyChanged};
      }

      // PLC potvrdil zmenu — zobraz toast s reálnou latenciou
      if (_pendingConfig != null && newlyChanged.contains(_pendingConfig!.name)) {
        final config = _pendingConfig!;
        final value = _pendingValue;
        final latencyMs = _commandSentAt != null
            ? DateTime.now().difference(_commandSentAt!).inMilliseconds
            : 0;
        _isSendingCommand = false;
        _commandSentAt = null;
        _pendingConfig = null;
        _pendingValue = null;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final t = AppLocalizations.of(context)!;
          ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(
            SnackBar(
              content: Text(_buildAckMessage(config, value, latencyMs, t)),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
            ),
          );
        });
      }
    });

    if (newlyChanged.isNotEmpty) {
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) setState(() => _changedVariables = {});
      });
    }
  }

  Future<void> _loadDevice() async {
    _wsSubscription?.cancel();
    _wsChannel?.sink.close();

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final device = await _repository.getDevice(widget.arucoId);

      if (device == null) {
        setState(() {
          _deviceNotFound = true;
          _isLoading = false;
        });
        return;
      }

      ref.read(chatProvider.notifier).setActiveDevice(
        widget.arucoId,
        deviceName: device.name,
      );
      setState(() {
        _device = device;
        _isDeviceOnline = device.isOnline;
        if (device.variablesConfig.isNotEmpty) {
          _variablesConfig = device.variablesConfig;
        }
        _isLoading = false;
      });

      _connectWebSocket();
    } catch (e) {
      setState(() {
        _error = 'connectionError';
        _isLoading = false;
      });
    }
  }

  bool _toBool(dynamic v) => v == true || v == 1 || v == '1';

  void _sendCommand(String command, {dynamic value}) {
    if (_isSendingCommand || _wsChannel == null) return;

    VariableConfig? config;
    try {
      config = _variablesConfig.firstWhere((v) => v.command == command);
    } catch (_) {}

    setState(() {
      _isSendingCommand = true;
      _commandSentAt = DateTime.now();
      _pendingConfig = config;
      _pendingValue = value;
    });

    final msg = <String, dynamic>{'command': command};
    if (value != null) msg['value'] = value;
    _wsChannel!.sink.add(json.encode(msg));

    // Timeout — PLC neodpovedal do 5 sekúnd
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted && _isSendingCommand) {
        setState(() {
          _isSendingCommand = false;
          _commandSentAt = null;
          _pendingConfig = null;
          _pendingValue = null;
        });
        ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.commandError),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });
  }

  void _handleCommandAck(Map data) {
    if (!mounted) return;
    final success = data['success'] == true;
    if (!success) {
      setState(() {
        _isSendingCommand = false;
        _commandSentAt = null;
        _pendingConfig = null;
        _pendingValue = null;
      });
      ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.commandError),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
    }
    // success == true: čakáme na zmenu hodnoty z PLC (v _updateFromWsData)
  }

  String _buildAckMessage(VariableConfig config, dynamic value, int latencyMs, AppLocalizations t) {
    String base;
    switch (config.type) {
      case 'bool_output':
        final isTrue = value == true || value == 1 || value == '1';
        base = '${config.label}: ${isTrue ? (config.trueLabel ?? 'ON') : (config.falseLabel ?? 'OFF')}';
        break;
      case 'int_output':
        final unit = config.unit != null ? ' ${config.unit}' : '';
        base = '${config.label}: $value$unit';
        break;
      case 'enum_output':
        final enumLabel = config.enumValues?[value?.toString()] ?? value?.toString() ?? '';
        base = '${config.label}: $enumLabel';
        break;
      default:
        base = t.commandSent(config.command);
    }
    return '$base  ($latencyMs ms)';
  }

  void _confirmDeviceLogout(AppLocalizations t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.logoutFromDevice),
        content: Text(t.logoutFromDeviceConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _doDeviceLogout();
            },
            child: Text(t.logoutFromDevice),
          ),
        ],
      ),
    );
  }

  Future<void> _doDeviceLogout() async {
    final success = await _repository.logoutFromDevice(widget.arucoId);
    if (!mounted) return;

    final t = AppLocalizations.of(context)!;
    if (success) {
      ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(
        SnackBar(content: Text(t.logoutFromDeviceSuccess), backgroundColor: Colors.green),
      );
    }
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      context.go('/dashboard');
    }
  }

  void _openEditConfig() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditVariablesPage(
          arucoId: widget.arucoId,
          initialConfig: _variablesConfig,
          deviceName: _device?.name,
          deviceDescription: _device?.description,
          deviceLocation: _device?.location,
        ),
      ),
    );
    if (result == true && mounted) {
      _loadDevice(); // Reload to get updated config
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDeviceLogout(t);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _confirmDeviceLogout(t),
          ),
          title: Text(_device?.name ?? 'PLC #${widget.arucoId}'),
          actions: [
            if (ref.read(authProvider).user?.canManageDevices ?? false)
              IconButton(
                onPressed: () => _openEditConfig(),
                icon: const Icon(Icons.settings),
                tooltip: t.addDeviceVarsTitle,
              ),
            IconButton(
              onPressed: _loadDevice,
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: t.logoutFromDevice,
              onPressed: () => _confirmDeviceLogout(t),
            ),
          ],
        ),
        body: _buildBody(t),
      ),
    );
  }

  Widget _buildBody(AppLocalizations t) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
            const SizedBox(height: 16),
            Text(t.connectionError, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _loadDevice,
              icon: const Icon(Icons.refresh),
              label: Text(t.tryAgain),
            ),
          ],
        ),
      );
    }

    if (_deviceNotFound) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.device_unknown, size: 64, color: Colors.orange[300]),
            const SizedBox(height: 16),
            Text(
              t.deviceNotRegistered(widget.arucoId),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.go('/dashboard'),
              icon: const Icon(Icons.home),
              label: Text(t.backToDashboard),
            ),
          ],
        ),
      );
    }

    if (_variablesConfig.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadDevice,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildDeviceInfoCard(t),
            const SizedBox(height: 48),
            Center(
              child: Column(
                children: [
                  Icon(Icons.settings_suggest, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    t.noVariablesConfigured,
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDevice,
      child: _buildDynamicBody(t),
    );
  }

  Widget _buildDynamicBody(AppLocalizations t) {
    final grouped = <String, List<VariableConfig>>{};
    for (final v in _variablesConfig) {
      grouped.putIfAbsent(v.group, () => []).add(v);
    }
    for (final list in grouped.values) {
      list.sort((a, b) => a.order.compareTo(b.order));
    }

    final groupOrder = grouped.keys.toList();

    final groupSpacing =
        (MediaQuery.sizeOf(context).height * 0.012).clamp(6.0, 10.0);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildDeviceInfoCard(t),
        ...groupOrder.map((group) => Padding(
          padding: EdgeInsets.only(top: groupSpacing),
          child: _buildGroupCard(group, grouped[group]!),
        )),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildGroupCard(String groupName, List<VariableConfig> variables) {
    final hasOutputs = variables.any((v) => v.isOutput);
    final hasInputs = variables.any((v) => !v.isOutput);

    IconData groupIcon;
    switch (groupName.toLowerCase()) {
      case 'mode':
        groupIcon = Icons.tune;
        break;
      case 'status':
        groupIcon = Icons.info_outline;
        break;
      case 'belt':
        groupIcon = Icons.conveyor_belt;
        break;
      case 'sensors':
        groupIcon = Icons.sensors;
        break;
      case 'control':
        groupIcon = Icons.gamepad;
        break;
      default:
        groupIcon = hasOutputs && !hasInputs ? Icons.touch_app : Icons.monitor;
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(groupIcon, size: 20, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Text(
                  _groupLabel(groupName, AppLocalizations.of(context)!),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const Divider(height: 24),
            ...variables.map((v) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: _changedVariables.contains(v.name)
                      ? Colors.green.withValues(alpha: 0.10)
                      : Colors.transparent,
                ),
                child: DynamicVariableWidget(
                  config: v,
                  currentValue: _variableValues[v.name],
                  isSending: _isSendingCommand,
                  onCommand: _sendCommand,
                  allValues: _variableValues,
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }

  String _groupLabel(String group, AppLocalizations t) {
    switch (group.toLowerCase()) {
      case 'mode':
        return t.groupMode;
      case 'status':
        return t.groupStatus;
      case 'belt':
        return t.groupBelt;
      case 'sensors':
        return t.groupSensors;
      case 'control':
        return t.groupControl;
    }
    if (group.isEmpty) return group;
    return group[0].toUpperCase() + group.substring(1);
  }

  Widget _buildDeviceInfoCard(AppLocalizations t) {
    final statusColor = _isDeviceOnline ? HmiColors.running : HmiColors.alarm;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(
                  _isDeviceOnline ? t.online : t.offline,
                  style: TextStyle(fontWeight: FontWeight.bold, color: statusColor),
                ),
              ],
            ),
            const Divider(height: 24),
            _infoRow(t.arucoIdLabel, '${widget.arucoId}'),
            if (_device?.description != null && _device!.description!.isNotEmpty)
              _infoRow(t.descriptionLabel, _device!.description!),
            if (_device?.location != null && _device!.location!.isNotEmpty)
              _infoRow(t.locationLabel, _device!.location!),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: TextStyle(color: Colors.grey[600])),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
