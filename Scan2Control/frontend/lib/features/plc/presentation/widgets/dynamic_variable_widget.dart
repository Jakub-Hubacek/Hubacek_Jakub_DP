import 'package:flutter/material.dart';
import '../../data/plc_repository.dart';
import 'hmi_colors.dart';

class DynamicVariableWidget extends StatelessWidget {
  final VariableConfig config;
  final dynamic currentValue;
  final bool isSending;
  final void Function(String command, {dynamic value})? onCommand;
  final Map<String, dynamic> allValues;

  const DynamicVariableWidget({
    super.key,
    required this.config,
    this.currentValue,
    this.isSending = false,
    this.onCommand,
    this.allValues = const {},
  });

  @override
  Widget build(BuildContext context) {
    final enabled = config.isEnabled(allValues);
    switch (config.type) {
      case 'bool_input':
        return _BoolInputWidget(config: config, value: _boolValue);
      case 'bool_output':
        return _BoolOutputWidget(
          config: config,
          value: _boolValue,
          isSending: isSending,
          isEnabled: enabled,
          onCommand: onCommand,
        );
      case 'float_input':
        return _FloatInputWidget(config: config, value: _toDouble(currentValue));
      case 'int_output':
        return _IntOutputWidget(
          config: config,
          value: _toInt(currentValue),
          isSending: isSending,
          isEnabled: enabled,
          onCommand: onCommand,
        );
      case 'enum_input':
        return _EnumInputWidget(config: config, value: _toString(currentValue));
      case 'enum_output':
        return _EnumOutputWidget(
          config: config,
          value: _toString(currentValue),
          isSending: isSending,
          isEnabled: enabled,
          onCommand: onCommand,
        );
      default:
        return Text('Unknown type: ${config.type}');
    }
  }

  bool get _boolValue {
    final raw = currentValue == true || currentValue == 1 || currentValue == '1';
    return config.invert ? !raw : raw;
  }
  static double _toDouble(dynamic v) {
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0;
    return 0;
  }
  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is double) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }
  static String _toString(dynamic v) => v?.toString() ?? '';
}


class _BoolInputWidget extends StatelessWidget {
  final VariableConfig config;
  final bool value;

  const _BoolInputWidget({required this.config, required this.value});

  @override
  Widget build(BuildContext context) {
    final color = HmiColors.forBool(value, config.colorMap);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: HmiColors.background(color),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: HmiColors.border(color)),
      ),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(config.label, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          Text(
            value ? (config.trueLabel ?? 'ON') : (config.falseLabel ?? 'OFF'),
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }
}


class _BoolOutputWidget extends StatelessWidget {
  final VariableConfig config;
  final bool value;
  final bool isSending;
  final bool isEnabled;
  final void Function(String command, {dynamic value})? onCommand;

  const _BoolOutputWidget({
    required this.config,
    required this.value,
    required this.isSending,
    this.isEnabled = true,
    this.onCommand,
  });

  @override
  Widget build(BuildContext context) {
    final color = HmiColors.forBool(true, config.colorMap);
    final disabled = isSending || !isEnabled;

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: value
          ? FilledButton.icon(
              onPressed: disabled ? null : () => onCommand?.call(config.command, value: false),
              icon: Icon(_iconForCommand(config.command)),
              label: Text(config.label, overflow: TextOverflow.ellipsis),
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
              ),
            )
          : OutlinedButton.icon(
              onPressed: disabled ? null : () => onCommand?.call(config.command, value: true),
              icon: Icon(_iconForCommand(config.command)),
              label: Text(config.label, overflow: TextOverflow.ellipsis),
              style: OutlinedButton.styleFrom(
                foregroundColor: isEnabled ? color : Colors.grey,
                side: BorderSide(color: isEnabled ? HmiColors.border(color) : Colors.grey[300]!),
              ),
            ),
    );
  }

  IconData _iconForCommand(String cmd) {
    final c = cmd.toLowerCase();
    if (c.contains('stop')) return Icons.stop;
    if (c.contains('start') || c.contains('cycle')) return Icons.play_arrow;
    if (c.contains('forward')) return Icons.arrow_forward;
    if (c.contains('backward') || c.contains('back')) return Icons.arrow_back;
    if (c.contains('mode')) return Icons.auto_mode;
    return Icons.touch_app;
  }
}


class _FloatInputWidget extends StatelessWidget {
  final VariableConfig config;
  final double value;

  const _FloatInputWidget({required this.config, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: HmiColors.background(HmiColors.info),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: HmiColors.border(HmiColors.info)),
      ),
      child: Row(
        children: [
          const Icon(Icons.straighten, color: HmiColors.info, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(config.label, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          Text(
            '${value.toStringAsFixed(1)}${config.unit != null ? ' ${config.unit}' : ''}',
            style: const TextStyle(
              color: HmiColors.info,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}


class _IntOutputWidget extends StatefulWidget {
  final VariableConfig config;
  final int value;
  final bool isSending;
  final bool isEnabled;
  final void Function(String command, {dynamic value})? onCommand;

  const _IntOutputWidget({
    required this.config,
    required this.value,
    required this.isSending,
    this.isEnabled = true,
    this.onCommand,
  });

  @override
  State<_IntOutputWidget> createState() => _IntOutputWidgetState();
}

class _IntOutputWidgetState extends State<_IntOutputWidget> {
  late double _sliderValue;

  @override
  void initState() {
    super.initState();
    _sliderValue = widget.value.toDouble();
  }

  @override
  void didUpdateWidget(_IntOutputWidget old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _sliderValue = widget.value.toDouble();
    }
  }

  @override
  Widget build(BuildContext context) {
    final min = widget.config.minValue ?? 0;
    final max = widget.config.maxValue ?? 100;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(widget.config.label, style: const TextStyle(fontWeight: FontWeight.w500)),
            ),
            Text(
              '${_sliderValue.round()}${widget.config.unit != null ? ' ${widget.config.unit}' : ''}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        Slider(
          value: _sliderValue.clamp(min, max),
          min: min,
          max: max,
          divisions: (max - min).round(),
          onChanged: (widget.isSending || !widget.isEnabled) ? null : (v) => setState(() => _sliderValue = v),
          onChangeEnd: (widget.isSending || !widget.isEnabled)
              ? null
              : (v) => widget.onCommand?.call(widget.config.command, value: v.round()),
        ),
      ],
    );
  }
}


class _EnumInputWidget extends StatelessWidget {
  final VariableConfig config;
  final String value;

  const _EnumInputWidget({required this.config, required this.value});

  @override
  Widget build(BuildContext context) {
    final label = config.enumValues?[value] ?? value;
    final color = HmiColors.forValue(value, config.colorMap);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: HmiColors.background(color),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: HmiColors.border(color)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                value,
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(config.label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


class _EnumOutputWidget extends StatelessWidget {
  final VariableConfig config;
  final String value;
  final bool isSending;
  final bool isEnabled;
  final void Function(String command, {dynamic value})? onCommand;

  const _EnumOutputWidget({
    required this.config,
    required this.value,
    required this.isSending,
    this.isEnabled = true,
    this.onCommand,
  });

  @override
  Widget build(BuildContext context) {
    final entries = config.enumValues ?? {};
    final currentLabel = entries[value] ?? value;

    return Row(
      children: [
        Expanded(
          child: Text(config.label, style: const TextStyle(fontWeight: FontWeight.w500)),
        ),
        DropdownButton<String>(
          value: entries.containsKey(value) ? value : null,
          hint: Text(currentLabel),
          items: entries.entries.map((e) {
            return DropdownMenuItem(value: e.key, child: Text(e.value));
          }).toList(),
          onChanged: (isSending || !isEnabled)
              ? null
              : (newValue) {
                  if (newValue != null) {
                    onCommand?.call(config.command, value: newValue);
                  }
                },
        ),
      ],
    );
  }
}
