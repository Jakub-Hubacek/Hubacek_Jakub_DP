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

class ArucoDetectorService {
  Future<void> initialize() async {}
  Future<List<DetectedAruco>> detectFromCameraImage(dynamic image) async => [];
  void dispose() {}
}
