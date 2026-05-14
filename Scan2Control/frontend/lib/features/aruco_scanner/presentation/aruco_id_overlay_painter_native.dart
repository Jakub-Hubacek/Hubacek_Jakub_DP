import 'package:flutter/material.dart';
import '../data/aruco_detector_service.dart';

class ArucoIdOverlayPainter extends CustomPainter {
  final List<DetectedAruco> markers;
  final int sensorOrientation;
  final Set<int> orangeIds;

  ArucoIdOverlayPainter({
    required this.markers,
    this.sensorOrientation = 90,
    this.orangeIds = const {},
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final marker in markers) {
      final rawX = marker.centerX;
      final rawY = marker.centerY;

      double dx, dy;
      switch (sensorOrientation) {
        case 90:
          dx = (1.0 - rawY) * size.width;
          dy = rawX * size.height;
          break;
        case 270:
          dx = rawY * size.width;
          dy = (1.0 - rawX) * size.height;
          break;
        case 180:
          dx = (1.0 - rawX) * size.width;
          dy = (1.0 - rawY) * size.height;
          break;
        default:
          dx = rawX * size.width;
          dy = rawY * size.height;
      }

      final textSpan = TextSpan(
        text: '${marker.id}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      );
      final tp = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();

      final bgRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(dx, dy),
          width: tp.width + 16,
          height: tp.height + 10,
        ),
        const Radius.circular(6),
      );

      final isOrange = orangeIds.contains(marker.id);
      canvas.drawRRect(
        bgRect,
        Paint()..color = (isOrange ? Colors.orange : Colors.green).withValues(alpha: 0.85),
      );

      tp.paint(canvas, Offset(dx - tp.width / 2, dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(ArucoIdOverlayPainter oldDelegate) {
    return oldDelegate.markers != markers || oldDelegate.orangeIds != orangeIds;
  }
}
