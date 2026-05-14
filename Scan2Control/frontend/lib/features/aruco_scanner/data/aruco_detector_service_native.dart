import 'dart:isolate';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:opencv_dart/opencv_dart.dart' as cv;

class DetectedAruco {
  final int id;
  final double area;
  final double centerX;
  final double centerY;

  DetectedAruco({
    required this.id,
    required this.area,
    this.centerX = 0.5,
    this.centerY = 0.5,
  });
}

class _DetectionParams {
  final Uint8List bytes;
  final int width;
  final int height;
  final int bytesPerRow;

  _DetectionParams({
    required this.bytes,
    required this.width,
    required this.height,
    required this.bytesPerRow,
  });
}

class _DetectionResult {
  final List<int> ids;
  final List<double> areas;
  final List<double> centersX;
  final List<double> centersY;

  _DetectionResult({
    required this.ids,
    required this.areas,
    required this.centersX,
    required this.centersY,
  });
}

_DetectionResult _detectInIsolate(_DetectionParams params) {
  try {
    final mat = cv.Mat.fromList(
      params.height,
      params.width,
      cv.MatType.CV_8UC1,
      params.bytes,
    );

    final dictionary = cv.ArucoDictionary.predefined(
      cv.PredefinedDictionaryType.DICT_5X5_250,
    );
    final parameters = cv.ArucoDetectorParameters.empty();
    final detector = cv.ArucoDetector.create(dictionary, parameters);

    final (corners, ids, _) = detector.detectMarkers(mat);

    final resultIds = <int>[];
    final resultAreas = <double>[];
    final resultCentersX = <double>[];
    final resultCentersY = <double>[];

    if (ids.isNotEmpty) {
      for (int i = 0; i < ids.length; i++) {
        resultIds.add(ids[i]);

        final markerCorners = corners[i];
        final points = markerCorners.toList();
        double area = 0.0;
        double cx = 0.0;
        double cy = 0.0;
        final n = points.length;
        for (int j = 0; j < n; j++) {
          final k = (j + 1) % n;
          area += points[j].x * points[k].y;
          area -= points[k].x * points[j].y;
          cx += points[j].x;
          cy += points[j].y;
        }
        resultAreas.add(area.abs() / 2.0);
        resultCentersX.add((cx / n) / params.width);
        resultCentersY.add((cy / n) / params.height);
      }
    }

    mat.dispose();

    return _DetectionResult(
      ids: resultIds,
      areas: resultAreas,
      centersX: resultCentersX,
      centersY: resultCentersY,
    );
  } catch (e) {
    print('ArUco detection error in isolate: $e');
    return _DetectionResult(ids: [], areas: [], centersX: [], centersY: []);
  }
}

class ArucoDetectorService {
  bool _isProcessing = false;

  Future<List<DetectedAruco>> detectFromCameraImage(CameraImage image) async {
    if (_isProcessing) return [];
    _isProcessing = true;

    try {
      if (image.planes.isEmpty) {
        _isProcessing = false;
        return [];
      }

      final yPlane = image.planes[0];
      final int width = image.width;
      final int height = image.height;
      final int bytesPerRow = yPlane.bytesPerRow;

      Uint8List grayscaleBytes;

      if (bytesPerRow == width) {
        grayscaleBytes = yPlane.bytes;
      } else {
        grayscaleBytes = Uint8List(width * height);
        for (int row = 0; row < height; row++) {
          final srcOffset = row * bytesPerRow;
          final dstOffset = row * width;
          grayscaleBytes.setRange(
            dstOffset,
            dstOffset + width,
            yPlane.bytes,
            srcOffset,
          );
        }
      }

      final params = _DetectionParams(
        bytes: grayscaleBytes,
        width: width,
        height: height,
        bytesPerRow: width,
      );

      final result = await Isolate.run(() => _detectInIsolate(params));

      final markers = <DetectedAruco>[];
      for (int i = 0; i < result.ids.length; i++) {
        markers.add(DetectedAruco(
          id: result.ids[i],
          area: result.areas[i],
          centerX: result.centersX[i],
          centerY: result.centersY[i],
        ));
      }

      markers.sort((a, b) => b.area.compareTo(a.area));

      _isProcessing = false;
      return markers;
    } catch (e) {
      print('ArUco detection error: $e');
      _isProcessing = false;
      return [];
    }
  }

  void dispose() {}
}
