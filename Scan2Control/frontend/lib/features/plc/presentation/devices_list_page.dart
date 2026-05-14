import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/auth_state.dart';
import '../data/plc_repository.dart';
import 'edit_variables_page.dart';

class DevicesListPage extends ConsumerStatefulWidget {
  const DevicesListPage({super.key});

  @override
  ConsumerState<DevicesListPage> createState() => _DevicesListPageState();
}

class _DevicesListPageState extends ConsumerState<DevicesListPage> {
  List<PlcDevice> _devices = [];
  bool _loading = true;
  String? _error;
  Timer? _refreshTimer;

  late final PlcRepository _repository;

  @override
  void initState() {
    super.initState();
    final token = ref.read(authProvider).token;
    _repository = PlcRepository(token: token);
    _loadDevices();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) => _silentRefresh());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _silentRefresh() async {
    try {
      final devices = await _repository.getAllDevices();
      if (mounted) setState(() => _devices = devices);
    } catch (_) {}
  }

  Future<void> _deleteDevice(PlcDevice device) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning, color: Colors.red, size: 36),
        title: Text(t.deleteDevice),
        content: Text(t.deleteDeviceConfirm(device.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await _repository.deleteDevice(device.arucoId);
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.deviceDeleted), backgroundColor: Colors.green),
      );
      _loadDevices();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.deviceDeleteFailed), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _openEditDevice(PlcDevice device) async {
    final fullDevice = await _repository.getDevice(device.arucoId);
    if (!mounted || fullDevice == null) return;
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditVariablesPage(
          arucoId: fullDevice.arucoId,
          initialConfig: fullDevice.variablesConfig,
          deviceName: fullDevice.name,
          deviceDescription: fullDevice.description,
          deviceLocation: fullDevice.location,
        ),
      ),
    );
    if (result == true && mounted) _loadDevices();
  }

  Future<void> _loadDevices() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final devices = await _repository.getAllDevices();
      setState(() {
        _devices = devices;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'connectionError';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.devices),
        leading: kIsWeb ? null : IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              context.go('/dashboard');
            }
          },
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadDevices),
          if (ref.watch(authProvider).user?.canManageDevices ?? false)
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: t.addDevice,
              onPressed: () async {
                final result = await context.push('/devices/add');
                if (result == true) _loadDevices();
              },
            ),
        ],
      ),
      body: kIsWeb
          ? Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900), child: _buildBody(t)))
          : _buildBody(t),
    );
  }

  Widget _buildBody(AppLocalizations t) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(t.connectionError, style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadDevices,
              icon: const Icon(Icons.refresh),
              label: Text(t.tryAgain),
            ),
          ],
        ),
      );
    }

    if (_devices.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.devices_other, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              t.noDevicesYet,
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDevices,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _devices.length,
        itemBuilder: (context, index) {
          final device = _devices[index];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: (device.isOnline ? Colors.green : Colors.grey).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.developer_board,
                  color: device.isOnline ? Colors.green : Colors.grey,
                ),
              ),
              title: Text(device.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(device.location ?? 'ArUco #${device.arucoId}'),
                  if (device.activeUserName != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        children: [
                          const Icon(Icons.person, size: 12, color: Colors.blue),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              t.activeUser(device.activeUserName!),
                              style: const TextStyle(fontSize: 11, color: Colors.blue),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: device.isOnline
                          ? Colors.green.withValues(alpha: 0.12)
                          : Colors.grey.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      device.isOnline ? t.online : t.offline,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: device.isOnline ? Colors.green[700] : Colors.grey[600],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (ref.watch(authProvider).user?.canManageDevices ?? false)
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (value) {
                        if (value == 'edit') _openEditDevice(device);
                        if (value == 'delete') _deleteDevice(device);
                      },
                      itemBuilder: (_) => [
                        if (kIsWeb)
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                const Icon(Icons.tune, size: 20),
                                const SizedBox(width: 8),
                                Text(t.addDeviceVarsTitle),
                              ],
                            ),
                          ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                              const SizedBox(width: 8),
                              Text(t.deleteDevice, style: const TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ],
                    )
                  else if (!kIsWeb)
                    const Icon(Icons.chevron_right),
                ],
              ),
              onTap: kIsWeb
                  ? ((ref.watch(authProvider).user?.canManageDevices ?? false) ? () => _openEditDevice(device) : null)
                  : () => context.push('/device/${device.arucoId}'),
            ),
          );
        },
      ),
    );
  }
}
