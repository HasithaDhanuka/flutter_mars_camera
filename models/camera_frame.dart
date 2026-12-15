import 'dart:ui' as ui;

/// 画像とカメラの識別情報をまとめるモデルです。
class CameraFrame {
  const CameraFrame({
    required this.cameraIndex,
    required this.cameraNumber,
    required this.width,
    required this.height,
    required this.blockId,
    required this.capturedAt,
    required this.image,
  });

  final int cameraIndex;
  final int cameraNumber;
  final int width;
  final int height;
  final int blockId;
  final DateTime capturedAt;
  final ui.Image image;

  void dispose() => image.dispose();
}