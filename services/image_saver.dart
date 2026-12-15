import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

import '../models/app_settings.dart';
import '../models/camera_frame.dart';

class ImageSaver {
  Future<File> save(CameraFrame frame, AppSettings settings) async {
    final raw = await frame.image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    if (raw == null) throw StateError('Could not read image pixels');

    final pixels = img.Image.fromBytes(
      width: frame.width,
      height: frame.height,
      bytes: raw.buffer,
      bytesOffset: raw.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    final Uint8List encoded = switch (settings.imageFormat) {
      SavedImageFormat.png => img.encodePng(pixels),
      SavedImageFormat.jpg => img.encodeJpg(
        pixels,
        quality: settings.jpegQuality,
      ),
      SavedImageFormat.bmp => img.encodeBmp(pixels),
    };

    await settings.saveDirectory.create(recursive: true);
    final name =
        'cam${frame.cameraNumber.toString().padLeft(2, '0')}_'
        '${_timestamp(frame.capturedAt.toLocal())}_'
        'frame${frame.blockId.toString().padLeft(10, '0')}.${settings.extension}';
    final file = File(
      '${settings.saveDirectory.path}${Platform.pathSeparator}$name',
    );
    await file.writeAsBytes(encoded, flush: true);
    return file;
  }

  String _timestamp(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    String three(int value) => value.toString().padLeft(3, '0');
    return '${date.year}${two(date.month)}${two(date.day)}_'
        '${two(date.hour)}${two(date.minute)}${two(date.second)}_'
        '${three(date.millisecond)}';
  }
}
