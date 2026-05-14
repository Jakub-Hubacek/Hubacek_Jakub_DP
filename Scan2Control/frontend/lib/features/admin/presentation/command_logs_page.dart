import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../core/csv_export.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/auth_state.dart';

class CommandLogsPage extends ConsumerStatefulWidget {
  const CommandLogsPage({super.key});

  @override
  ConsumerState<CommandLogsPage> createState() => _CommandLogsPageState();
}

class _CommandLogsPageState extends ConsumerState<CommandLogsPage> {
  List<Map<String, dynamic>> _logs = [];
  List<Map<String, dynamic>> _devices = [];
  bool _loading = true;
  String? _error;
  int? _selectedArucoId;
  int _periodHours = 168; // 7 days default

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  ApiClient get _client => ApiClient(token: ref.read(authProvider).token);

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final devicesResponse = await _client.get('/plc/devices');
      if (devicesResponse.statusCode == 200) {
        _devices = (json.decode(devicesResponse.body) as List)
            .cast<Map<String, dynamic>>();
      }

      await _loadLogs();
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _loadLogs() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      String path = '/command-logs?limit=500';
      if (_periodHours > 0) {
        path += '&hours=$_periodHours';
      }
      if (_selectedArucoId != null) {
        path += '&aruco_id=$_selectedArucoId';
      }
      final response = await _client.get(path);
      if (!mounted) return;
      if (response.statusCode == 200) {
        setState(() {
          _logs = (json.decode(response.body) as List)
              .cast<Map<String, dynamic>>();
          _loading = false;
        });
      } else {
        setState(() {
          _error = AppLocalizations.of(context)!.requestFailed(response.statusCode);
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _formatCommand(String command) {
    return command.replaceAll('_', ' ');
  }

  Future<void> _exportCsv() async {
    if (_logs.isEmpty) return;
    final dateFormat = DateFormat('dd.MM.yyyy HH:mm:ss');
    final buf = StringBuffer();
    buf.writeln('Timestamp,Device,ArUco ID,User,Command,Success,Source');
    for (final log in _logs) {
      final ts = log['timestamp'] != null
          ? dateFormat.format(DateTime.parse(log['timestamp']).toLocal())
          : '';
      String esc(dynamic v) {
        final s = (v ?? '').toString().replaceAll('"', '""');
        return '"$s"';
      }
      buf.writeln([
        esc(ts),
        esc(log['device_name']),
        esc(log['aruco_id']),
        esc(log['user_name']),
        esc(log['command']),
        esc(log['success'] == true ? 'yes' : 'no'),
        esc(log['source']),
      ].join(','));
    }
    final filename = 'command_logs_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv';
    final path = await saveCsv(buf.toString(), filename);
    if (!mounted) return;
    if (path != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Uložené: $path'), backgroundColor: Colors.green),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final dateFormat = DateFormat('dd.MM.yyyy HH:mm:ss');

    return Scaffold(
      appBar: AppBar(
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
        title: Text(t.commandLogs),
        actions: [
          if (_logs.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.download),
              tooltip: 'Export CSV',
              onPressed: _exportCsv,
            ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadLogs),
        ],
      ),
      body: kIsWeb
          ? Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100), child: _buildBody(t, theme, dateFormat)))
          : _buildBody(t, theme, dateFormat),
    );
  }

  Widget _buildBody(AppLocalizations t, ThemeData theme, DateFormat dateFormat) {
    return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    value: _selectedArucoId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: t.commandLogsDevice,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text(t.commandLogsAllDevices),
                      ),
                      ..._devices.map((d) => DropdownMenuItem<int?>(
                        value: d['aruco_id'] as int,
                        child: Text('${d['name']}'),
                      )),
                    ],
                    onChanged: (v) {
                      setState(() => _selectedArucoId = v);
                      _loadLogs();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _periodHours,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: t.commandLogsPeriod,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(value: 1, child: Text(t.commandLogsPeriod1h)),
                      DropdownMenuItem(value: 6, child: Text(t.commandLogsPeriod6h)),
                      DropdownMenuItem(value: 12, child: Text(t.commandLogsPeriod12h)),
                      DropdownMenuItem(value: 24, child: Text(t.commandLogsPeriod1d)),
                      DropdownMenuItem(value: 72, child: Text(t.commandLogsPeriod3d)),
                      DropdownMenuItem(value: 168, child: Text(t.commandLogsPeriod7d)),
                      DropdownMenuItem(value: 336, child: Text(t.commandLogsPeriod14d)),
                      DropdownMenuItem(value: 720, child: Text(t.commandLogsPeriod30d)),
                      DropdownMenuItem(value: 0, child: Text(t.commandLogsPeriodAll)),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() => _periodHours = v);
                        _loadLogs();
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                    : _logs.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.history, size: 64, color: Colors.grey[400]),
                                const SizedBox(height: 12),
                                Text(t.commandLogsEmpty, style: TextStyle(color: Colors.grey[500])),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadLogs,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              itemCount: _logs.length,
                              itemBuilder: (context, index) {
                                final log = _logs[index];
                                final success = log['success'] == true;
                                final timestamp = DateTime.tryParse(log['timestamp'] ?? '');
                                final timeStr = timestamp != null
                                    ? dateFormat.format(timestamp.toLocal())
                                    : '';

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              success ? Icons.check_circle : Icons.error,
                                              size: 18,
                                              color: success ? Colors.green : Colors.red,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                _formatCommand(log['command'] ?? ''),
                                                style: theme.textTheme.titleSmall?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: (log['source'] == 'websocket'
                                                        ? Colors.blue
                                                        : Colors.orange)
                                                    .withValues(alpha: 0.15),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                log['source'] ?? '',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: log['source'] == 'websocket'
                                                      ? Colors.blue
                                                      : Colors.orange,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Icon(Icons.devices_other, size: 14, color: Colors.grey[500]),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${log['device_name'] ?? ''} (${log['aruco_id'] ?? ''})',
                                              style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                                            ),
                                            const SizedBox(width: 12),
                                            Icon(Icons.person, size: 14, color: Colors.grey[500]),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                log['user_name']?.toString().isNotEmpty == true
                                                    ? log['user_name']
                                                    : log['user_email'] ?? '',
                                                style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          timeStr,
                                          style: theme.textTheme.bodySmall?.copyWith(
                                            color: Colors.grey[400],
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      );
  }
}
