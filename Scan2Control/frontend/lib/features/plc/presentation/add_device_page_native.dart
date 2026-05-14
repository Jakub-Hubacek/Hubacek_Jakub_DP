import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/api_client.dart';
import '../../../core/api_config.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/auth_state.dart';
import '../../aruco_scanner/data/aruco_detector_service.dart';
import '../../aruco_scanner/presentation/aruco_id_overlay_painter.dart';
import '../data/plc_repository.dart';

class AddDevicePage extends ConsumerStatefulWidget {
  const AddDevicePage({super.key});

  @override
  ConsumerState<AddDevicePage> createState() => _AddDevicePageState();
}

class _AddDevicePageState extends ConsumerState<AddDevicePage> {
  int _step = 0;
  int? _scannedArucoId;

  CameraController? _cameraController;
  bool _cameraReady = false;
  bool _isProcessing = false;
  bool _torch = false;
  List<DetectedAruco> _detectedMarkers = [];
  List<DetectedAruco> _visibleMarkers = [];
  final ArucoDetectorService _arucoService = ArucoDetectorService();
  final Map<int, DateTime> _lastSeenAt = {};
  final Map<int, DetectedAruco> _cachedMarkers = {};
  static const _markerRetainDuration = Duration(seconds: 3);
  DateTime _lastDetection = DateTime.now();
  static const _detectionInterval = Duration(milliseconds: 300);

  final Map<int, PlcDevice?> _deviceInfoCache = {};
  final Set<int> _deviceInfoLoading = {};
  late final PlcRepository _repository;

  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _descC = TextEditingController();
  final _locC = TextEditingController();
  bool _submitting = false;

  final List<VariableConfig> _variables = [];

  @override
  void initState() {
    super.initState();
    final token = ref.read(authProvider).token;
    _repository = PlcRepository(token: token);
    _initCamera();
  }

  @override
  void dispose() {
    _cameraController?.stopImageStream();
    _cameraController?.dispose();
    _arucoService.dispose();
    _nameC.dispose();
    _descC.dispose();
    _locC.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _cameraController!.initialize();
      if (mounted) {
        setState(() => _cameraReady = true);
        _startDetection();
      }
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  void _fetchDeviceInfo(int arucoId) {
    if (_deviceInfoCache.containsKey(arucoId) || _deviceInfoLoading.contains(arucoId)) return;
    _deviceInfoLoading.add(arucoId);
    _repository.getDevice(arucoId).then((device) {
      if (mounted) {
        setState(() {
          _deviceInfoCache[arucoId] = device;
          _deviceInfoLoading.remove(arucoId);
        });
      }
    }).catchError((_) {
      _deviceInfoLoading.remove(arucoId);
    });
  }

  void _startDetection() {
    _cameraController?.startImageStream((image) {
      if (DateTime.now().difference(_lastDetection) < _detectionInterval) return;
      if (_isProcessing || _step != 0) return;
      _lastDetection = DateTime.now();
      _processFrame(image);
    });
  }

  Future<void> _processFrame(CameraImage image) async {
    if (_isProcessing) return;
    _isProcessing = true;
    try {
      final markers = await _arucoService.detectFromCameraImage(image);
      if (mounted && _step == 0) {
        final now = DateTime.now();

        for (final m in markers) {
          _lastSeenAt[m.id] = now;
          _cachedMarkers[m.id] = m;
          _fetchDeviceInfo(m.id);
        }

        final currentIds = markers.map((m) => m.id).toSet();
        final retained = <DetectedAruco>[];
        final expiredIds = <int>[];

        for (final entry in _cachedMarkers.entries) {
          if (currentIds.contains(entry.key)) continue;
          final lastSeen = _lastSeenAt[entry.key];
          if (lastSeen != null && now.difference(lastSeen) <= _markerRetainDuration) {
            retained.add(entry.value);
          } else {
            expiredIds.add(entry.key);
          }
        }

        for (final id in expiredIds) {
          _cachedMarkers.remove(id);
          _lastSeenAt.remove(id);
        }

        setState(() {
          _visibleMarkers = markers;
          _detectedMarkers = [...markers, ...retained];
        });
      }
    } catch (_) {
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> _toggleTorch() async {
    if (_cameraController == null) return;
    try {
      _torch = !_torch;
      await _cameraController!.setFlashMode(
        _torch ? FlashMode.torch : FlashMode.off,
      );
      setState(() {});
    } catch (_) {}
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
            decoration: InputDecoration(
              hintText: t.manualEntryHint,
              border: const OutlineInputBorder(),
            ),
            validator: (v) {
              final n = int.tryParse(v ?? '');
              if (n == null || n < 0 || n > 249) return t.manualEntryInvalid;
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final id = int.parse(controller.text);
              if (!_deviceInfoCache.containsKey(id)) {
                _fetchDeviceInfo(id);
                await Future.delayed(const Duration(milliseconds: 500));
              }
              if (!context.mounted) return;
              final existingDevice = _deviceInfoCache[id];
              if (existingDevice != null) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(t.addDeviceArucoTaken(id)),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }
              Navigator.pop(ctx);
              _selectMarker(id);
            },
            child: Text(t.confirm),
          ),
        ],
      ),
    );
  }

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
        final id = json.decode(response.body)['id'] as int;
        _showGeneratedCodeSheet(id);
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.connectionError), backgroundColor: Colors.red),
      );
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
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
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
                width: 200,
                height: 200,
                fit: BoxFit.contain,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : const SizedBox(
                        width: 200,
                        height: 200,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                errorBuilder: (_, __, ___) => const SizedBox(
                  width: 200,
                  height: 200,
                  child: Icon(Icons.qr_code, size: 80, color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _downloadFile(
                      '${ApiConfig.baseUrl}/aruco/png/$id',
                      'aruco_$id.png',
                      token,
                      ctx,
                    ),
                    icon: const Icon(Icons.image_outlined),
                    label: Text(t.downloadPng),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _downloadFile(
                      '${ApiConfig.baseUrl}/aruco/stl/$id',
                      'aruco_$id.stl',
                      token,
                      ctx,
                    ),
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
                  _selectMarker(id);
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

  Future<void> _downloadFile(String url, String filename, String? token, BuildContext sheetCtx) async {
    final t = AppLocalizations.of(context)!;
    final isPng = filename.endsWith('.png');

    if (isPng) {
      final hasAccess = await Gal.requestAccess();
      if (!hasAccess) {
        _showResultDialog(t.downloadFailed, 'Gallery permission denied.', success: false);
        return;
      }
    } else {
      final status = await Permission.manageExternalStorage.request();
      if (status.isDenied || status.isPermanentlyDenied) {
        await Permission.storage.request();
      }
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('Downloading…')),
          ],
        ),
      ),
    );

    try {
      final uri = Uri.parse(url);
      final request = await HttpClient().getUrl(uri);
      if (token != null) request.headers.set('Authorization', 'Bearer $token');
      final response = await request.close();

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final bytes = Uint8List.fromList(
        await response.fold<List<int>>([], (a, b) => a..addAll(b)),
      );

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      if (isPng) {
        await Gal.putImageBytes(bytes, name: filename);
        if (!mounted) return;
        _showResultDialog(t.savedToGallery, filename, success: true);
      } else {
        // Skus public Downloads, fallback na external, potom documents
        String savePath;
        try {
          savePath = '/storage/emulated/0/Download/$filename';
          final file = File(savePath);
          await file.writeAsBytes(bytes);
        } catch (_) {
          final dir = await getExternalStorageDirectory() ??
              await getApplicationDocumentsDirectory();
          savePath = '${dir.path}/$filename';
          await File(savePath).writeAsBytes(bytes);
        }
        if (!mounted) return;
        _showResultDialog(t.savedToDownloads(savePath), savePath, success: true);
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      _showResultDialog(t.downloadFailed, e.toString(), success: false);
    }
  }

  void _showResultDialog(String title, String detail, {required bool success}) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        icon: Icon(
          success ? Icons.check_circle : Icons.error,
          color: success ? Colors.green : Colors.red,
          size: 40,
        ),
        title: Text(title),
        content: Text(detail, style: const TextStyle(fontSize: 12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _selectMarker(int id) {
    setState(() {
      _scannedArucoId = id;
      _step = 1;
    });
    _cameraController?.stopImageStream();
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
        if (_variables.isNotEmpty)
          'variables_config': _variables.map((v) => v.toJson()).toList(),
      });

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.addDeviceCreated), backgroundColor: Colors.green),
        );
        context.pop(true); // return true = created
      } else if (response.statusCode == 400) {
        final body = json.decode(response.body);
        final detail = body['detail'] ?? '';
        if (detail.toString().contains('už existuje') || detail.toString().contains('already')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t.addDeviceArucoTaken(arucoId)), backgroundColor: Colors.orange),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t.addDeviceFailed), backgroundColor: Colors.red),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.addDeviceFailed), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.connectionError), backgroundColor: Colors.red),
      );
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
              setState(() {
                _step = 0;
                _scannedArucoId = null;
              });
              _startDetection();
            } else {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                context.go('/devices');
              }
            }
          },
        ),
        title: Text(_step == 0
            ? t.addDeviceScanTitle
            : _step == 1
                ? t.addDeviceFormTitle
                : t.addDeviceVarsTitle),
        actions: [
          if (_step == 0)
            IconButton(
              onPressed: _toggleTorch,
              icon: Icon(_torch ? Icons.flash_on : Icons.flash_off),
            ),
        ],
      ),
      body: _step == 0
          ? _buildScanStep(t)
          : _step == 1
              ? _buildFormStep(t)
              : _buildVarsStep(t),
    );
  }

  Widget _buildScanStep(AppLocalizations t) {
    return Column(
      children: [
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '${t.addDeviceScanDesc}'
            '${_detectedMarkers.isEmpty ? '' : '\n${t.found(_detectedMarkers.length)}'}',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          flex: 3,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _buildCameraPreview(t),
            ),
          ),
        ),
        if (_detectedMarkers.isNotEmpty)
          Expanded(
            flex: 2,
            child: _buildMarkerList(t),
          )
        else if (_cameraReady)
          Expanded(
            flex: 2,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.qr_code_scanner, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 8),
                  Text(t.noArucoDetected, style: TextStyle(color: Colors.grey[600])),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _showManualEntryDialog,
                    icon: const Icon(Icons.keyboard),
                    label: Text(t.manualEntry),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _generateCode,
                    icon: const Icon(Icons.auto_awesome),
                    label: Text(t.generateCode),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCameraPreview(AppLocalizations t) {
    if (!_cameraReady || _cameraController == null) {
      return Container(
        color: Colors.black,
        child: const Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        CameraPreview(_cameraController!),
        Align(
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                width: 3,
                color: _detectedMarkers.isNotEmpty ? Colors.green : Colors.white,
              ),
            ),
          ),
        ),
        if (_visibleMarkers.isNotEmpty)
          Positioned.fill(
            child: CustomPaint(
              painter: ArucoIdOverlayPainter(
                markers: _visibleMarkers,
                sensorOrientation: _cameraController!.description.sensorOrientation,
                orangeIds: _deviceInfoCache.entries
                    .where((e) => e.value != null)
                    .map((e) => e.key)
                    .toSet(),
              ),
            ),
          ),
        if (_detectedMarkers.isNotEmpty)
          Positioned(
            top: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                t.found(_detectedMarkers.length),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMarkerList(AppLocalizations t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            _detectedMarkers.length > 1 ? t.selectDevice : t.detectedDevice,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _detectedMarkers.length,
            itemBuilder: (context, index) {
              final marker = _detectedMarkers[index];
              final device = _deviceInfoCache[marker.id];
              final hasInfo = _deviceInfoCache.containsKey(marker.id);
              final isAlreadyRegistered = hasInfo && device != null;
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isAlreadyRegistered
                        ? Colors.orange
                        : Colors.green,
                    child: Text(
                      '${marker.id}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(
                    isAlreadyRegistered
                        ? device.name
                        : '${t.arucoIdLabel}: ${marker.id}',
                  ),
                  subtitle: Text(
                    isAlreadyRegistered
                        ? '${t.addDeviceArucoTaken(marker.id)}'
                        : hasInfo
                            ? t.unregisteredDevice
                            : '...',
                  ),
                  trailing: isAlreadyRegistered
                      ? const Icon(Icons.lock, color: Colors.grey)
                      : const Icon(Icons.chevron_right),
                  enabled: !isAlreadyRegistered,
                  onTap: isAlreadyRegistered ? null : () => _selectMarker(marker.id),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFormStep(AppLocalizations t) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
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
                      child: Text(
                        '$_scannedArucoId',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.addDeviceArucoAssigned(_scannedArucoId!),
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'MQTT: plc/device_$_scannedArucoId',
                          style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            TextFormField(
              controller: _nameC,
              decoration: InputDecoration(
                labelText: t.addDeviceName,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.label),
              ),
              textInputAction: TextInputAction.next,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return t.addDeviceNameRequired;
                return null;
              },
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _descC,
              decoration: InputDecoration(
                labelText: t.addDeviceDescription,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.description),
              ),
              textInputAction: TextInputAction.next,
              maxLines: 2,
              minLines: 1,
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _locC,
              decoration: InputDecoration(
                labelText: t.addDeviceLocation,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.location_on),
              ),
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 32),

            FilledButton.icon(
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                setState(() => _step = 2);
              },
              icon: const Icon(Icons.arrow_forward),
              label: Text(t.nextStep),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _varTypes = [
    ('bool_input', 'typeBoolInput'),
    ('bool_output', 'typeBoolOutput'),
    ('float_input', 'typeFloatInput'),
    ('int_output', 'typeIntOutput'),
    ('enum_input', 'typeEnumInput'),
    ('enum_output', 'typeEnumOutput'),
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
                  padding: const EdgeInsets.symmetric(horizontal: 16),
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
                              icon: const Icon(Icons.edit, size: 20),
                              onPressed: () => _showAddVariableDialog(t, editIndex: index),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                              onPressed: () => setState(() => _variables.removeAt(index)),
                            ),
                            const Icon(Icons.drag_handle),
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
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check),
                label: Text(t.addDevice),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
              const SizedBox(height: 8),
              if (_variables.isEmpty)
                TextButton(
                  onPressed: _submitting ? null : _submit,
                  child: Text(t.skipVariables),
                ),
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
                    items: _varTypes.map((e) => DropdownMenuItem(
                      value: e.$1,
                      child: Text(_typeLabel(e.$1, t)),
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
                      onPressed: () => _showAddEnumValueDialog(ctx, t, enumEntries, setSheetState),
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
                        enumValues: enumEntries.isNotEmpty
                            ? Map.fromEntries(enumEntries)
                            : null,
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

  void _showAddEnumValueDialog(
    BuildContext sheetCtx,
    AppLocalizations t,
    List<MapEntry<String, String>> entries,
    void Function(void Function()) setSheetState,
  ) {
    final keyC = TextEditingController();
    final labelC = TextEditingController();

    showDialog(
      context: sheetCtx,
      builder: (ctx) => AlertDialog(
        title: Text(t.addEnumValue),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: keyC,
              decoration: InputDecoration(
                labelText: t.variableEnumKey,
                hintText: '0, 10, 20...',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: labelC,
              decoration: InputDecoration(
                labelText: t.variableEnumLabel,
                hintText: 'Idle, Running...',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (keyC.text.trim().isNotEmpty && labelC.text.trim().isNotEmpty) {
                setSheetState(() {
                  entries.add(MapEntry(keyC.text.trim(), labelC.text.trim()));
                });
                Navigator.pop(ctx);
              }
            },
            child: Text(t.addEnumValue),
          ),
        ],
      ),
    );
  }
}
