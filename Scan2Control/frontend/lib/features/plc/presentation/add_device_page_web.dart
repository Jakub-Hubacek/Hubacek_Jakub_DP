import 'dart:async';
import 'dart:convert';
import 'dart:html' as html; // ignore: avoid_web_libraries_in_flutter
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api_client.dart';
import '../../../core/api_config.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/auth_state.dart';
import '../data/plc_repository.dart';

class AddDevicePage extends ConsumerStatefulWidget {
  const AddDevicePage({super.key});

  @override
  ConsumerState<AddDevicePage> createState() => _AddDevicePageState();
}

class _AddDevicePageState extends ConsumerState<AddDevicePage> {
  int _step = 0;
  int? _scannedArucoId;

  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _descC = TextEditingController();
  final _locC = TextEditingController();
  bool _submitting = false;

  final List<VariableConfig> _variables = [];

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _nameC.dispose();
    _descC.dispose();
    _locC.dispose();
    super.dispose();
  }

  void _selectId(int id) => setState(() {
        _scannedArucoId = id;
        _step = 1;
      });

  Future<void> _generateCode() async {
    final t = AppLocalizations.of(context)!;
    final client = ApiClient(token: ref.read(authProvider).token);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.generatingCode), duration: const Duration(seconds: 2)),
    );
    try {
      final response = await client.get('/aruco/next-id');
      if (!mounted) return;
      if (response.statusCode == 200) {
        _showGeneratedCodeSheet(json.decode(response.body)['id'] as int);
      } else if (response.statusCode == 409) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.noIdAvailable), backgroundColor: Colors.orange),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.connectionError), backgroundColor: Colors.red),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.connectionError), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showGeneratedCodeSheet(int id) {
    final t = AppLocalizations.of(context)!;
    final token = ref.read(authProvider).token;
    final previewUrl = '${ApiConfig.baseUrl}/aruco/preview/$id';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300], borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              t.arucoGeneratedId(id),
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                previewUrl,
                headers: token != null ? {'Authorization': 'Bearer $token'} : {},
                width: 200, height: 200, fit: BoxFit.contain,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : const SizedBox(width: 200, height: 200, child: Center(child: CircularProgressIndicator())),
                errorBuilder: (_, __, ___) =>
                    const SizedBox(width: 200, height: 200, child: Icon(Icons.qr_code, size: 80, color: Colors.grey)),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _downloadWeb('${ApiConfig.baseUrl}/aruco/png/$id', 'aruco_$id.png', token),
                    icon: const Icon(Icons.image_outlined),
                    label: Text(t.downloadPng),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _downloadWeb('${ApiConfig.baseUrl}/aruco/stl/$id', 'aruco_$id.stl', token),
                    icon: const Icon(Icons.view_in_ar_outlined),
                    label: Text(t.downloadStl),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _selectId(id);
                },
                icon: const Icon(Icons.check),
                label: Text(t.useThisCode),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _downloadWeb(String url, String filename, String? token) async {
    final t = AppLocalizations.of(context)!;
    try {
      final completer = Completer<html.Blob>();
      final request = html.HttpRequest()
        ..open('GET', url)
        ..responseType = 'blob';
      if (token != null) request.setRequestHeader('Authorization', 'Bearer $token');
      request.onLoad.listen((_) => completer.complete(request.response as html.Blob));
      request.onError.listen((_) => completer.completeError('Request failed'));
      request.send();

      final blob = await completer.future;
      final objectUrl = html.Url.createObjectUrlFromBlob(blob);
      html.AnchorElement(href: objectUrl)
        ..setAttribute('download', filename)
        ..click();
      html.Url.revokeObjectUrl(objectUrl);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.savedToDownloads(filename)), backgroundColor: Colors.green),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.downloadFailed), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showManualEntryDialog() {
    final t = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.manualEntryTitle),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(hintText: t.manualEntryHint, border: const OutlineInputBorder()),
            validator: (v) {
              final n = int.tryParse(v ?? '');
              if (n == null || n < 0 || n > 249) return t.manualEntryInvalid;
              return null;
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t.cancel)),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              _selectId(int.parse(controller.text));
            },
            child: Text(t.confirm),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (_nameC.text.trim().isEmpty) return;
    setState(() => _submitting = true);
    final t = AppLocalizations.of(context)!;
    final client = ApiClient(token: ref.read(authProvider).token);
    final arucoId = _scannedArucoId!;
    try {
      final response = await client.post('/plc/devices', body: {
        'aruco_id': arucoId,
        'name': _nameC.text.trim(),
        'description': _descC.text.trim().isEmpty ? null : _descC.text.trim(),
        'location': _locC.text.trim().isEmpty ? null : _locC.text.trim(),
        'mqtt_topic': 'plc/device_$arucoId',
        if (_variables.isNotEmpty) 'variables_config': _variables.map((v) => v.toJson()).toList(),
      });
      if (!mounted) return;
      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.addDeviceCreated), backgroundColor: Colors.green),
        );
        context.pop(true);
      } else if (response.statusCode == 400) {
        final detail = json.decode(response.body)['detail'] ?? '';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(detail.toString().contains('already') ? t.addDeviceArucoTaken(arucoId) : t.addDeviceFailed),
            backgroundColor: Colors.orange,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.addDeviceFailed), backgroundColor: Colors.red),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.connectionError), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (_step == 2) {
              setState(() => _step = 1);
            } else if (_step == 1) {
              setState(() { _step = 0; _scannedArucoId = null; });
            } else {
              if (Navigator.canPop(context)) Navigator.pop(context);
              else context.go('/devices');
            }
          },
        ),
        title: Text(_step == 0 ? t.addDeviceScanTitle : _step == 1 ? t.addDeviceFormTitle : t.addDeviceVarsTitle),
      ),
      body: _step == 0 ? _buildIdStep(t) : _step == 1 ? _buildFormStep(t) : _buildVarsStep(t),
    );
  }

  Widget _buildIdStep(AppLocalizations t) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.qr_code_2, size: 80, color: Colors.grey[400]),
              const SizedBox(height: 24),
              Text(
                t.addDeviceScanTitle,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                t.addDeviceScanDesc,
                style: TextStyle(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: _generateCode,
                  icon: const Icon(Icons.auto_awesome),
                  label: Text(t.generateCode),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: _showManualEntryDialog,
                  icon: const Icon(Icons.keyboard),
                  label: Text(t.manualEntry),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormStep(AppLocalizations t) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  color: theme.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: theme.colorScheme.primary,
                          child: Text('$_scannedArucoId',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.addDeviceArucoAssigned(_scannedArucoId!),
                                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                            Text('MQTT: plc/device_$_scannedArucoId',
                                style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600])),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameC,
                  decoration: InputDecoration(labelText: t.addDeviceName, border: const OutlineInputBorder(), prefixIcon: const Icon(Icons.label)),
                  validator: (v) => (v == null || v.trim().isEmpty) ? t.addDeviceNameRequired : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descC,
                  decoration: InputDecoration(labelText: t.addDeviceDescription, border: const OutlineInputBorder(), prefixIcon: const Icon(Icons.description)),
                  maxLines: 2, minLines: 1,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _locC,
                  decoration: InputDecoration(labelText: t.addDeviceLocation, border: const OutlineInputBorder(), prefixIcon: const Icon(Icons.location_on)),
                ),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: () {
                    if (!_formKey.currentState!.validate()) return;
                    setState(() => _step = 2);
                  },
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(t.nextStep),
                  style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _varTypes = [
    ('bool_input', 'typeBoolInput'), ('bool_output', 'typeBoolOutput'),
    ('float_input', 'typeFloatInput'), ('int_output', 'typeIntOutput'),
    ('enum_input', 'typeEnumInput'), ('enum_output', 'typeEnumOutput'),
  ];

  String _typeLabel(String type, AppLocalizations t) {
    switch (type) {
      case 'bool_input': return t.typeBoolInput;
      case 'bool_output': return t.typeBoolOutput;
      case 'float_input': return t.typeFloatInput;
      case 'int_output': return t.typeIntOutput;
      case 'enum_input': return t.typeEnumInput;
      case 'enum_output': return t.typeEnumOutput;
      default: return type;
    }
  }

  Widget _buildVarsStep(AppLocalizations t) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(t.addDeviceVarsDesc, style: Theme.of(context).textTheme.bodyMedium),
        ),
        Expanded(
          child: _variables.isEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.settings_input_component, size: 48, color: Colors.grey[400]),
                    const SizedBox(height: 8),
                    Text(t.noVariablesConfigured, style: TextStyle(color: Colors.grey[600])),
                  ]),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _variables.length,
                  itemBuilder: (context, index) {
                    final v = _variables[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(v.isOutput ? Icons.output : Icons.input,
                            color: v.isOutput ? Colors.orange : Colors.blue),
                        title: Text(v.label),
                        subtitle: Text('${v.name} · ${_typeLabel(v.type, t)} · ${v.group}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.edit, size: 20), onPressed: () => _showAddVariableDialog(t, editIndex: index)),
                            IconButton(icon: const Icon(Icons.delete, size: 20, color: Colors.red), onPressed: () => setState(() => _variables.removeAt(index))),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                onPressed: () => _showAddVariableDialog(t),
                icon: const Icon(Icons.add),
                label: Text(t.addVariable),
                style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check),
                label: Text(t.addDevice),
                style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
              ),
              if (_variables.isEmpty) ...[
                const SizedBox(height: 8),
                TextButton(onPressed: _submitting ? null : _submit, child: Text(t.skipVariables)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _showAddVariableDialog(AppLocalizations t, {int? editIndex}) {
    final isEdit = editIndex != null;
    final existing = isEdit ? _variables[editIndex] : null;

    final nameC = TextEditingController(text: existing?.name ?? '');
    final labelC = TextEditingController(text: existing?.label ?? '');
    final groupC = TextEditingController(text: existing?.group ?? '');
    final unitC = TextEditingController(text: existing?.unit ?? '');
    final minC = TextEditingController(text: existing?.minValue?.toString() ?? '');
    final maxC = TextEditingController(text: existing?.maxValue?.toString() ?? '');
    final cmdC = TextEditingController(text: existing?.commandName ?? '');
    final trueLabelC = TextEditingController(text: existing?.trueLabel ?? '');
    final falseLabelC = TextEditingController(text: existing?.falseLabel ?? '');
    String selectedType = existing?.type ?? 'bool_input';
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isOutput = selectedType.endsWith('_output');
          final isIntOutput = selectedType == 'int_output';
          final isBool = selectedType.startsWith('bool');
          return AlertDialog(
            title: Text(isEdit ? t.editVariable : t.addVariable),
            content: SizedBox(
              width: 480,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameC,
                        decoration: InputDecoration(labelText: t.variableName, hintText: t.variableNameHint, border: const OutlineInputBorder()),
                        validator: (v) => (v == null || v.trim().isEmpty) ? t.variableNameRequired : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: labelC,
                        decoration: InputDecoration(labelText: t.variableLabel, border: const OutlineInputBorder()),
                        validator: (v) => (v == null || v.trim().isEmpty) ? t.variableLabelRequired : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: selectedType,
                        decoration: InputDecoration(labelText: t.variableType, border: const OutlineInputBorder()),
                        items: _varTypes.map((e) => DropdownMenuItem(value: e.$1, child: Text(_typeLabel(e.$1, t)))).toList(),
                        onChanged: (v) { if (v != null) setDialogState(() => selectedType = v); },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: groupC,
                        decoration: InputDecoration(labelText: t.variableGroup, hintText: t.variableGroupHint, border: const OutlineInputBorder()),
                      ),
                      if (selectedType == 'float_input' || isIntOutput) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: unitC,
                          decoration: InputDecoration(labelText: t.variableUnit, hintText: t.variableUnitHint, border: const OutlineInputBorder()),
                        ),
                      ],
                      if (isIntOutput) ...[
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(child: TextFormField(controller: minC, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: t.variableMin, border: const OutlineInputBorder()))),
                          const SizedBox(width: 12),
                          Expanded(child: TextFormField(controller: maxC, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: t.variableMax, border: const OutlineInputBorder()))),
                        ]),
                      ],
                      if (isOutput) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: cmdC,
                          decoration: InputDecoration(labelText: t.variableCommandName, hintText: t.variableCommandHint, border: const OutlineInputBorder()),
                        ),
                      ],
                      if (isBool) ...[
                        const SizedBox(height: 12),
                        Row(children: [
                          Expanded(child: TextFormField(controller: trueLabelC, decoration: InputDecoration(labelText: t.trueLabelField, hintText: 'ON', border: const OutlineInputBorder()))),
                          const SizedBox(width: 12),
                          Expanded(child: TextFormField(controller: falseLabelC, decoration: InputDecoration(labelText: t.falseLabelField, hintText: 'OFF', border: const OutlineInputBorder()))),
                        ]),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t.cancel)),
              FilledButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  final variable = VariableConfig(
                    name: nameC.text.trim(),
                    label: labelC.text.trim(),
                    type: selectedType,
                    group: groupC.text.trim().isEmpty ? 'default' : groupC.text.trim(),
                    order: isEdit ? existing!.order : _variables.length,
                    unit: unitC.text.trim().isEmpty ? null : unitC.text.trim(),
                    minValue: double.tryParse(minC.text),
                    maxValue: double.tryParse(maxC.text),
                    commandName: cmdC.text.trim().isEmpty ? null : cmdC.text.trim(),
                    trueLabel: trueLabelC.text.trim().isEmpty ? null : trueLabelC.text.trim(),
                    falseLabel: falseLabelC.text.trim().isEmpty ? null : falseLabelC.text.trim(),
                  );
                  setState(() {
                    if (isEdit) _variables[editIndex] = variable;
                    else _variables.add(variable);
                  });
                  Navigator.pop(ctx);
                },
                child: Text(t.save),
              ),
            ],
          );
        },
      ),
    );
  }
}
