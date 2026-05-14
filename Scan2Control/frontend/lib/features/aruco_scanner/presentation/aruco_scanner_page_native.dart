import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../state/auth_state.dart';
import '../../plc/data/plc_repository.dart';
import '../data/aruco_detector_service.dart';
import 'aruco_id_overlay_painter.dart';

class ArucoScannerPage extends ConsumerStatefulWidget {
  const ArucoScannerPage({super.key});

  @override
  ConsumerState<ArucoScannerPage> createState() => _ArucoScannerPageState();
}

class _ArucoScannerPageState extends ConsumerState<ArucoScannerPage> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;
  bool _isProcessing = false;
  bool _torch = false;
  bool _isCheckingDevice = false;

  List<DetectedAruco> _detectedMarkers = [];
  List<DetectedAruco> _visibleMarkers = []; // only currently visible (for overlay)
  int? _selectedMarkerId;
  final ArucoDetectorService _arucoService = ArucoDetectorService();
  final Map<int, DateTime> _lastSeenAt = {};
  final Map<int, DetectedAruco> _cachedMarkers = {};
  static const _markerRetainDuration = Duration(seconds: 3);

  final Map<int, PlcDevice?> _deviceInfoCache = {};
  final Set<int> _deviceInfoLoading = {};

  late final PlcRepository _repository;

  DateTime _lastDetectionTime = DateTime.now();
  static const _detectionInterval = Duration(milliseconds: 300);

  @override
  void initState() {
    super.initState();
    final token = ref.read(authProvider).token;
    _repository = PlcRepository(token: token);
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras == null || _cameras!.isEmpty) {
        _showError(AppLocalizations.of(context)!.noCamera);
        return;
      }

      final backCamera = _cameras!.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras!.first,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _cameraController!.initialize();

      if (mounted) {
        setState(() => _isInitialized = true);
        _startDetection();
      }
    } catch (e) {
      _showError(AppLocalizations.of(context)!.cameraError(e.toString()));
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
    _cameraController?.startImageStream((CameraImage image) {
      final now = DateTime.now();
      if (now.difference(_lastDetectionTime) < _detectionInterval) return;
      if (_isProcessing || _isCheckingDevice) return;

      _lastDetectionTime = now;
      _processFrame(image);
    });
  }

  Future<void> _processFrame(CameraImage image) async {
    if (_isProcessing) return;
    _isProcessing = true;

    try {
      final markers = await _arucoService.detectFromCameraImage(image);

      if (mounted) {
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

        final allMarkers = [...markers, ...retained];
        allMarkers.sort((a, b) {
          final aRegistered = _deviceInfoCache[a.id] != null ? 0 : 1;
          final bRegistered = _deviceInfoCache[b.id] != null ? 0 : 1;
          final cmp = aRegistered.compareTo(bRegistered);
          return cmp != 0 ? cmp : a.id.compareTo(b.id);
        });

        setState(() {
          _visibleMarkers = markers;
          _detectedMarkers = allMarkers;
          if (_detectedMarkers.length == 1) {
            _selectedMarkerId = _detectedMarkers.first.id;
          }
        });
      }
    } catch (e) {
      debugPrint('Frame processing error: $e');
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> _selectMarker(int markerId) async {
    if (_isCheckingDevice) return;

    setState(() {
      _selectedMarkerId = markerId;
      _isCheckingDevice = true;
    });

    try {
      final device = await _repository.getDevice(markerId);

      if (!mounted) return;

      if (device == null) {
        _showDeviceNotRegistered(markerId);
        return;
      }

      final occupancy = await _repository.checkOccupancy(markerId);

      if (!mounted) return;

      if (occupancy == null) {
        _showError(AppLocalizations.of(context)!.connectionError);
        return;
      }

      final currentUserId = ref.read(authProvider).user?.id;
      if (!occupancy.isOccupied || occupancy.userId == currentUserId) {
        _showLoginDialog(device, markerId);
      } else {
        _showOccupiedDialog(device, markerId, occupancy);
      }
    } catch (e) {
      if (!mounted) return;
      _showError(AppLocalizations.of(context)!.connectionError);
    } finally {
      if (mounted) {
        setState(() => _isCheckingDevice = false);
      }
    }
  }

  void _showLoginDialog(PlcDevice device, int markerId) {
    final t = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.login, color: Colors.green, size: 40),
        title: Text(t.loginToDevice),
        content: Text('${device.name} (ID: $markerId)'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _loginAndNavigate(markerId);
            },
            child: Text(t.loginToDevice),
          ),
        ],
      ),
    );
  }

  void _showOccupiedDialog(PlcDevice device, int markerId, DeviceOccupancy occupancy) {
    final t = AppLocalizations.of(context)!;
    final roleLocalized = _localizedRole(occupancy.userRole ?? '', t);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.person, color: Colors.orange[700], size: 40),
        title: Text(t.deviceOccupied),
        content: Text(t.deviceOccupiedBy(occupancy.userEmail ?? '?', roleLocalized)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              _loginAndNavigate(markerId, force: true);
            },
            child: Text(t.overrideSession),
          ),
        ],
      ),
    );
  }

  String _localizedRole(String role, AppLocalizations t) {
    switch (role) {
      case 'admin': return t.roleAdmin;
      case 'operator': return t.roleOperator;
      case 'manager': return t.roleManager;
      case 'maintenance': return t.roleMaintenance;
      default: return role;
    }
  }

  Future<void> _loginAndNavigate(int markerId, {bool force = false}) async {
    setState(() => _isCheckingDevice = true);

    try {
      await _repository.loginToDevice(markerId, force: force);

      if (!mounted) return;

      final t = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.loginToDeviceSuccess), backgroundColor: Colors.green),
      );
      context.push('/device/$markerId');
    } on MaintenanceLockedException {
      if (!mounted) return;
      final t = AppLocalizations.of(context)!;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.lock, color: Colors.red, size: 40),
          title: Text(t.maintenanceLocked),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t.cancel),
            ),
          ],
        ),
      );
    } on DeviceOccupiedException catch (e) {
      if (!mounted) return;
      final t = AppLocalizations.of(context)!;
      final roleLocalized = _localizedRole(e.role, t);
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Icon(Icons.person, color: Colors.orange[700], size: 40),
          title: Text(t.deviceOccupied),
          content: Text(t.deviceOccupiedBy(e.email, roleLocalized)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _loginAndNavigate(markerId, force: true);
              },
              child: Text(t.overrideSession),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showError(AppLocalizations.of(context)!.loginToDeviceFailed);
    } finally {
      if (mounted) {
        setState(() => _isCheckingDevice = false);
      }
    }
  }

  void _showDeviceNotRegistered(int markerId) {
    final t = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.info_outline, color: Colors.orange[700], size: 40),
        title: Text(t.deviceNotRegistered(markerId)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go('/dashboard');
            },
            child: Text(t.backToDashboard),
          ),
        ],
      ),
    );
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
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              final id = int.parse(controller.text);
              Navigator.pop(ctx);
              _selectMarker(id);
            },
            child: Text(t.confirm),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleTorch() async {
    if (_cameraController == null) return;

    try {
      _torch = !_torch;
      await _cameraController!.setFlashMode(
        _torch ? FlashMode.torch : FlashMode.off,
      );
      setState(() {});
    } catch (e) {
      debugPrint('Torch toggle error: $e');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  @override
  void dispose() {
    _cameraController?.stopImageStream();
    _cameraController?.dispose();
    _arucoService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              context.go('/dashboard');
            }
          },
        ),
        title: Text(t.arucoScanner),
        actions: [
          IconButton(
            onPressed: _toggleTorch,
            icon: Icon(_torch ? Icons.flash_on : Icons.flash_off),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '${t.pointAtAruco}'
                  '${_detectedMarkers.isEmpty ? '' : t.found(_detectedMarkers.length)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 12),

              Expanded(
                flex: 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _buildCameraPreview(),
                ),
              ),

              if (_detectedMarkers.isNotEmpty)
                Expanded(
                  flex: 2,
                  child: _buildMarkersList(t),
                )
              else if (_isInitialized)
                Expanded(
                  flex: 2,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.qr_code_scanner,
                          size: 48,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t.noArucoDetected,
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _showManualEntryDialog,
                          icon: const Icon(Icons.keyboard),
                          label: Text(t.manualEntry),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),

          if (_isCheckingDevice)
            Container(
              color: Colors.black54,
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(t.checkingDevice),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    if (!_isInitialized || _cameraController == null) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    final t = AppLocalizations.of(context)!;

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
                color: _detectedMarkers.isNotEmpty
                    ? Colors.green
                    : Colors.white,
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
                    .where((e) => e.value == null)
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
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMarkersList(AppLocalizations t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            _detectedMarkers.length > 1
                ? t.selectDevice
                : t.detectedDevice,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _detectedMarkers.length,
            itemBuilder: (context, index) {
              final marker = _detectedMarkers[index];
              final isSelected = marker.id == _selectedMarkerId;
              final device = _deviceInfoCache[marker.id];
              final hasInfo = _deviceInfoCache.containsKey(marker.id);

              return Card(
                color: isSelected
                    ? Theme.of(context).colorScheme.primaryContainer
                    : null,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: hasInfo && device != null
                        ? Colors.green
                        : hasInfo
                            ? Colors.orange
                            : Theme.of(context).colorScheme.primary,
                    child: Text(
                      '${marker.id}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    device != null
                        ? device.name
                        : '${t.arucoIdLabel}: ${marker.id}',
                  ),
                  subtitle: Text(
                    device != null
                        ? [
                            if (device.location != null && device.location!.isNotEmpty) device.location!,
                            device.isOnline ? t.online : t.offline,
                          ].join(' · ')
                        : hasInfo
                            ? t.unregisteredDevice
                            : '...',
                  ),
                  trailing: _isCheckingDevice && isSelected
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                  onTap: _isCheckingDevice
                      ? null
                      : () => _selectMarker(marker.id),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
