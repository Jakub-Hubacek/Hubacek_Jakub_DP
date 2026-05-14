import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/auth_state.dart';
import '../data/plc_repository.dart';

class EditVariablesPage extends ConsumerStatefulWidget {
  final int arucoId;
  final List<VariableConfig> initialConfig;
  final String? deviceName;
  final String? deviceDescription;
  final String? deviceLocation;

  const EditVariablesPage({
    super.key,
    required this.arucoId,
    required this.initialConfig,
    this.deviceName,
    this.deviceDescription,
    this.deviceLocation,
  });

  @override
  ConsumerState<EditVariablesPage> createState() => _EditVariablesPageState();
}

class _EditVariablesPageState extends ConsumerState<EditVariablesPage> {
  late final List<VariableConfig> _variables;
  late final TextEditingController _nameC;
  late final TextEditingController _descC;
  late final TextEditingController _locC;
  final _deviceFormKey = GlobalKey<FormState>();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _variables = List.from(widget.initialConfig);
    _nameC = TextEditingController(text: widget.deviceName ?? '');
    _descC = TextEditingController(text: widget.deviceDescription ?? '');
    _locC = TextEditingController(text: widget.deviceLocation ?? '');
  }

  @override
  void dispose() {
    _nameC.dispose();
    _descC.dispose();
    _locC.dispose();
    super.dispose();
  }

  static const _varTypes = [
    'bool_input',
    'bool_output',
    'float_input',
    'int_output',
    'enum_input',
    'enum_output',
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

  Future<void> _save() async {
    if (!_deviceFormKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final t = AppLocalizations.of(context)!;
    final client = ApiClient(token: ref.read(authProvider).token);

    try {
      final response = await client.put(
        '/plc/devices/${widget.arucoId}',
        body: {
          'name': _nameC.text.trim(),
          'description': _descC.text.trim().isEmpty ? null : _descC.text.trim(),
          'location': _locC.text.trim().isEmpty ? null : _locC.text.trim(),
          'variables_config': _variables.map((v) => v.toJson()).toList(),
        },
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.saved), backgroundColor: Colors.green),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.connectionError), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.connectionError), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !kIsWeb,
        title: Text(t.editDeviceSettings),
        actions: [
          IconButton(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
          ),
        ],
      ),
      body: Form(
        key: _deviceFormKey,
        child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: Text(
                        '${widget.arucoId}',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'ArUco ID: ${widget.arucoId}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameC,
                  decoration: InputDecoration(
                    labelText: t.addDeviceName,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.label),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return t.addDeviceNameRequired;
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descC,
                  decoration: InputDecoration(
                    labelText: t.addDeviceDescription,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.description),
                  ),
                  maxLines: 2,
                  minLines: 1,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _locC,
                  decoration: InputDecoration(
                    labelText: t.addDeviceLocation,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.location_on),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(t.addDeviceVarsTitle, style: Theme.of(context).textTheme.titleSmall),
                ),
              ],
            ),
          ),
          Expanded(
            child: _variables.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.settings_input_component, size: 48, color: Colors.grey[400]),
                        const SizedBox(height: 8),
                        Text(t.noVariablesConfigured, style: TextStyle(color: Colors.grey[600])),
                      ],
                    ),
                  )
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: _variables.length,
                    onReorder: (oldIdx, newIdx) {
                      setState(() {
                        if (newIdx > oldIdx) newIdx--;
                        final item = _variables.removeAt(oldIdx);
                        _variables.insert(newIdx, item);
                        for (int i = 0; i < _variables.length; i++) {
                          _variables[i] = VariableConfig(
                            name: _variables[i].name,
                            label: _variables[i].label,
                            type: _variables[i].type,
                            group: _variables[i].group,
                            order: i,
                            unit: _variables[i].unit,
                            minValue: _variables[i].minValue,
                            maxValue: _variables[i].maxValue,
                            enumValues: _variables[i].enumValues,
                            colorMap: _variables[i].colorMap,
                            commandName: _variables[i].commandName,
                            trueLabel: _variables[i].trueLabel,
                            falseLabel: _variables[i].falseLabel,
                            enabledWhen: _variables[i].enabledWhen,
                            invert: _variables[i].invert,
                          );
                        }
                      });
                    },
                    itemBuilder: (context, index) {
                      final v = _variables[index];
                      return Card(
                        key: ValueKey('${v.name}_$index'),
                        child: ListTile(
                          leading: Icon(
                            v.isOutput ? Icons.output : Icons.input,
                            color: v.isOutput ? Colors.orange : Colors.blue,
                          ),
                          title: Text(v.label),
                          subtitle: Text('${v.name} · ${_typeLabel(v.type, t)} · ${v.group}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.edit, size: 18),
                                onPressed: () => _showVariableDialog(t, editIndex: index),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                                onPressed: () => setState(() => _variables.removeAt(index)),
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                child: const Icon(Icons.drag_handle, size: 18),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              onPressed: () => _showVariableDialog(t),
              icon: const Icon(Icons.add),
              label: Text(t.addVariable),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  void _showVariableDialog(AppLocalizations t, {int? editIndex}) {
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
    final enumEntries = <MapEntry<String, String>>[
      ...?existing?.enumValues?.entries,
    ];
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isEnum = selectedType.startsWith('enum');
          final isIntOutput = selectedType == 'int_output';
          final isOutput = selectedType.endsWith('_output');

          return Padding(
            padding: EdgeInsets.only(
              left: 16, right: 16, top: 16,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
            ),
            child: Form(
              key: formKey,
              child: ListView(
                shrinkWrap: true,
                children: [
                  Text(
                    isEdit ? t.editVariable : t.addVariable,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameC,
                    decoration: InputDecoration(
                      labelText: t.variableName,
                      hintText: t.variableNameHint,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? t.variableNameRequired : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: labelC,
                    decoration: InputDecoration(
                      labelText: t.variableLabel,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? t.variableLabelRequired : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    decoration: InputDecoration(
                      labelText: t.variableType,
                      border: const OutlineInputBorder(),
                    ),
                    items: _varTypes.map((type) => DropdownMenuItem(
                      value: type,
                      child: Text(_typeLabel(type, t)),
                    )).toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => selectedType = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: groupC,
                    decoration: InputDecoration(
                      labelText: t.variableGroup,
                      hintText: t.variableGroupHint,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (selectedType == 'float_input' || isIntOutput)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextFormField(
                        controller: unitC,
                        decoration: InputDecoration(
                          labelText: t.variableUnit,
                          hintText: t.variableUnitHint,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  if (isIntOutput)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: minC,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: t.variableMin,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: maxC,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: t.variableMax,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (isOutput)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: TextFormField(
                        controller: cmdC,
                        decoration: InputDecoration(
                          labelText: t.variableCommandName,
                          hintText: t.variableCommandHint,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  if (selectedType.startsWith('bool'))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: trueLabelC,
                              decoration: InputDecoration(
                                labelText: t.trueLabelField,
                                hintText: 'ON',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: falseLabelC,
                              decoration: InputDecoration(
                                labelText: t.falseLabelField,
                                hintText: 'OFF',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (isEnum) ...[
                    Text(t.variableEnumValues, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    ...List.generate(enumEntries.length, (i) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 80,
                              child: Text(enumEntries[i].key, style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(enumEntries[i].value)),
                            IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () => setSheetState(() => enumEntries.removeAt(i)),
                            ),
                          ],
                        ),
                      );
                    }),
                    OutlinedButton.icon(
                      onPressed: () {
                        final keyC2 = TextEditingController();
                        final labelC2 = TextEditingController();
                        showDialog(
                          context: ctx,
                          builder: (dCtx) => AlertDialog(
                            title: Text(t.addEnumValue),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextField(
                                  controller: keyC2,
                                  decoration: InputDecoration(
                                    labelText: t.variableEnumKey,
                                    hintText: '0, 10, 20...',
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: labelC2,
                                  decoration: InputDecoration(
                                    labelText: t.variableEnumLabel,
                                    hintText: 'Idle, Running...',
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(dCtx), child: Text(t.cancel)),
                              FilledButton(
                                onPressed: () {
                                  if (keyC2.text.trim().isNotEmpty && labelC2.text.trim().isNotEmpty) {
                                    setSheetState(() {
                                      enumEntries.add(MapEntry(keyC2.text.trim(), labelC2.text.trim()));
                                    });
                                    Navigator.pop(dCtx);
                                  }
                                },
                                child: Text(t.addEnumValue),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(t.addEnumValue),
                    ),
                    const SizedBox(height: 12),
                  ],
                  FilledButton(
                    onPressed: () {
                      if (!formKey.currentState!.validate()) return;
                      final variable = VariableConfig(
                        name: nameC.text.trim(),
                        label: labelC.text.trim(),
                        type: selectedType,
                        group: groupC.text.trim().isEmpty ? 'default' : groupC.text.trim(),
                        order: isEdit ? editIndex : _variables.length,
                        unit: unitC.text.trim().isEmpty ? null : unitC.text.trim(),
                        minValue: double.tryParse(minC.text),
                        maxValue: double.tryParse(maxC.text),
                        enumValues: enumEntries.isNotEmpty ? Map.fromEntries(enumEntries) : null,
                        commandName: cmdC.text.trim().isEmpty ? null : cmdC.text.trim(),
                        trueLabel: trueLabelC.text.trim().isEmpty ? null : trueLabelC.text.trim(),
                        falseLabel: falseLabelC.text.trim().isEmpty ? null : falseLabelC.text.trim(),
                      );
                      setState(() {
                        if (isEdit) {
                          _variables[editIndex] = variable;
                        } else {
                          _variables.add(variable);
                        }
                      });
                      Navigator.pop(ctx);
                    },
                    child: Text(isEdit ? t.save : t.addVariable),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
