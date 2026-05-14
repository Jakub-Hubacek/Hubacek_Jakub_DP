import 'package:flutter/material.dart';
import '../data/aruco_detector_service.dart';

class ArucoIdOverlayPainter extends CustomPainter {
  final List<DetectedAruco> markers;
  ArucoIdOverlayPainter(this.markers);

  @override
  void paint(Canvas canvas, Size size) {}

  @override
  bool shouldRepaint(ArucoIdOverlayPainter old) => false;
}
