import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import '../../../core/api_client.dart';
import '../../../core/api_config.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/auth_state.dart';

class KnowledgeBasePage extends ConsumerStatefulWidget {
  const KnowledgeBasePage({super.key});

  @override
  ConsumerState<KnowledgeBasePage> createState() => _KnowledgeBasePageState();
}

class _KnowledgeBasePageState extends ConsumerState<KnowledgeBasePage> {
  List<Map<String, dynamic>> _entries = [];
  List<Map<String, dynamic>> _devices = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  ApiClient get _client => ApiClient(token: ref.read(authProvider).token);
  String? get _token => ref.read(authProvider).token;

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _client.getAssistant('/kb'),
        _client.get('/plc/devices'),
      ]);

      final kbOk = results[0].statusCode == 200;
      final devicesOk = results[1].statusCode == 200;

      setState(() {
        _entries = kbOk
            ? (json.decode(results[0].body) as List).cast<Map<String, dynamic>>()
            : [];
        _devices = devicesOk
            ? (json.decode(results[1].body) as List).cast<Map<String, dynamic>>()
            : [];
        _error = !kbOk ? AppLocalizations.of(context)!.requestFailed(results[0].statusCode) : null;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String? _deviceNameForAruco(int? arucoId) {
    if (arucoId == null) return null;
    final device = _devices.where((d) => d['aruco_id'] == arucoId).firstOrNull;
    return device?['name'] as String?;
  }

  Future<void> _createEntry(String title, String content, int? deviceArucoId) async {
    final body = <String, dynamic>{
      'title': title,
      'content': content,
    };
    if (deviceArucoId != null) {
      body['device_aruco_id'] = deviceArucoId;
      final name = _deviceNameForAruco(deviceArucoId);
      if (name != null) body['device_name'] = name;
    }
    final response = await _client.postToAssistant('/kb', body: body);
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    if (response.statusCode == 201) {
      _showSnack(t.kbEntrySaved, Colors.green);
      _loadData();
    } else {
      _showSnack(t.requestFailed(response.statusCode), Colors.red);
    }
  }

  Future<void> _uploadFile(String title, Uint8List bytes, String fileName, int? deviceArucoId) async {
    final uri = Uri.parse('${ApiConfig.assistantUrl}/kb/upload');
    final request = http.MultipartRequest('POST', uri);
    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.fields['title'] = title;
    if (deviceArucoId != null) {
      request.fields['device_aruco_id'] = deviceArucoId.toString();
      final name = _deviceNameForAruco(deviceArucoId);
      if (name != null) request.fields['device_name'] = name;
    }
    request.files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    final streamed = await request.send().timeout(ApiConfig.timeout);
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    if (streamed.statusCode == 201) {
      _showSnack(t.kbEntrySaved, Colors.green);
      _loadData();
    } else {
      _showSnack(t.requestFailed(streamed.statusCode), Colors.red);
    }
  }

  Future<void> _updateEntry(int id, {String? title, String? content, int? deviceArucoId}) async {
    final body = <String, dynamic>{};
    if (title != null) body['title'] = title;
    if (content != null) body['content'] = content;
    if (deviceArucoId != null) {
      body['device_aruco_id'] = deviceArucoId;
      final name = _deviceNameForAruco(deviceArucoId);
      if (name != null) body['device_name'] = name;
    }
    final response = await _client.putAssistant('/kb/$id', body: body);
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    if (response.statusCode == 200) {
      _showSnack(t.kbEntrySaved, Colors.green);
      _loadData();
    } else {
      _showSnack(t.requestFailed(response.statusCode), Colors.red);
    }
  }

  Future<void> _deleteEntry(int id) async {
    final response = await _client.deleteAssistant('/kb/$id');
    if (!mounted) return;
    final t = AppLocalizations.of(context)!;
    if (response.statusCode == 204) {
      _showSnack(t.kbEntryDeleted, Colors.green);
      _loadData();
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  void _showEntryDialog({Map<String, dynamic>? entry}) {
    final t = AppLocalizations.of(context)!;
    final isEdit = entry != null;
    final titleC = TextEditingController(text: entry?['title'] ?? '');
    final contentC = TextEditingController(text: entry?['content'] ?? '');
    int? selectedArucoId = entry?['device_aruco_id'];
    Uint8List? pickedBytes;
    String? pickedFileName;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? t.kbEditEntry : t.kbAddEntry),
          content: SingleChildScrollView(
            child: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int?>(
                    initialValue: selectedArucoId,
                    decoration: InputDecoration(
                      labelText: t.kbDevice,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text(t.kbAllDevices),
                      ),
                      ..._devices.map((d) => DropdownMenuItem<int?>(
                        value: d['aruco_id'] as int,
                        child: Text('${d['name']} (ArUco ${d['aruco_id']})'),
                      )),
                    ],
                    onChanged: (v) => setDialogState(() => selectedArucoId = v),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleC,
                    decoration: InputDecoration(
                      labelText: t.kbTitle,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: contentC,
                    decoration: InputDecoration(
                      labelText: t.kbContent,
                      border: const OutlineInputBorder(),
                      isDense: true,
                      alignLabelWithHint: true,
                    ),
                    maxLines: 6,
                    minLines: 3,
                  ),
                  const SizedBox(height: 8),
                  if (!isEdit) ...[
                    OutlinedButton.icon(
                      onPressed: () async {
                        final result = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['txt'],
                          withData: true,
                        );
                        final bytes = result?.files.single.bytes;
                        if (bytes != null) {
                          setDialogState(() {
                            pickedBytes = bytes;
                            pickedFileName = result!.files.single.name;
                            contentC.text = String.fromCharCodes(bytes);
                          });
                        }
                      },
                      icon: const Icon(Icons.attach_file),
                      label: Text(pickedFileName ?? t.kbUploadTxt),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () {
                final title = titleC.text.trim();
                final content = contentC.text.trim();
                if (title.isEmpty || content.isEmpty) return;
                Navigator.pop(ctx);
                if (isEdit) {
                  _updateEntry(
                    entry['id'],
                    title: title,
                    content: content,
                    deviceArucoId: selectedArucoId,
                  );
                } else if (pickedBytes != null) {
                  _uploadFile(title, pickedBytes!, pickedFileName ?? 'file.txt', selectedArucoId);
                } else {
                  _createEntry(title, content, selectedArucoId);
                }
              },
              child: Text(t.save),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(Map<String, dynamic> entry) {
    final t = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning, color: Colors.red, size: 36),
        title: Text(t.kbDeleteEntry),
        content: Text(t.kbDeleteConfirm(entry['title'] ?? '')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              _deleteEntry(entry['id']);
            },
            child: Text(t.delete),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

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
        title: Text(t.knowledgeBase),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: t.kbAddEntry,
            onPressed: () => _showEntryDialog(),
          ),
        ],
      ),
      body: kIsWeb
          ? Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900), child: _buildBody(t, theme)))
          : _buildBody(t, theme),
    );
  }

  Widget _buildBody(AppLocalizations t, ThemeData theme) {
    return _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
              : _entries.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.menu_book, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 12),
                          Text(t.kbEmpty, style: TextStyle(color: Colors.grey[500])),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadData,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _entries.length,
                        itemBuilder: (context, index) {
                          final entry = _entries[index];
                          final deviceName = entry['device_name'];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
                                child: Icon(Icons.article, color: theme.colorScheme.primary),
                              ),
                              title: Text(
                                entry['title'] ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                deviceName ?? t.kbAllDevices,
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    _showEntryDialog(entry: entry);
                                  } else if (action == 'delete') {
                                    _showDeleteDialog(entry);
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        const Icon(Icons.edit, size: 20),
                                        const SizedBox(width: 8),
                                        Text(t.kbEditEntry),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        const Icon(Icons.delete, size: 20, color: Colors.red),
                                        const SizedBox(width: 8),
                                        Text(t.kbDeleteEntry, style: const TextStyle(color: Colors.red)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              onTap: () => _showEntryDialog(entry: entry),
                            ),
                          );
                        },
                      ),
                    );
  }
}
