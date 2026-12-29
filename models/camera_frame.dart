import 'dart:ui' as ui;

import 'conveyor_measurement.dart';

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
    this.conveyor,
  });

  final int cameraIndex;
  final int cameraNumber;
  final int width;
  final int height;
  final int blockId;
  final DateTime capturedAt;
  final ui.Image image;
  final ConveyorMeasurement? conveyor;

  CameraFrame clone() => CameraFrame(
    cameraIndex: cameraIndex,
    cameraNumber: cameraNumber,
    width: width,
    height: height,
    blockId: blockId,
    capturedAt: capturedAt,
    image: image.clone(),
    conveyor: conveyor,
  );

  void dispose() => image.dispose();
}
