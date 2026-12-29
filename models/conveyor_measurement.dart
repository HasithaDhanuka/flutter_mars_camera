import 'dart:ui';

/// Measurement attached to the same camera frame by the Bridge.
class ConveyorMeasurement {
  const ConveyorMeasurement({
    required this.corners,
    required this.mmPerPixel,
    required this.sampleCount,
    this.error,
    this.right,
    this.previousRight,
    this.longMm,
    this.shortMm,
    this.deltaPx,
    this.deltaMm,
    this.dtSeconds,
    this.speedMmS,
    this.averageMmS,
  });

  final List<Offset> corners;
  final double mmPerPixel;
  final int sampleCount;
  final String? error;
  final double? right, previousRight, longMm, shortMm;
  final double? deltaPx, deltaMm, dtSeconds, speedMmS, averageMmS;

  static ConveyorMeasurement? fromJson(Object? value) {
    if (value is! Map<String, dynamic>) return null;
    double? number(String key) => (value[key] as num?)?.toDouble();
    final corners = <Offset>[];
    final points = value['corners'];
    if (points is List) {
      for (final point in points) {
        if (point is List &&
            point.length == 2 &&
            point[0] is num &&
            point[1] is num) {
          corners.add(
            Offset((point[0] as num).toDouble(), (point[1] as num).toDouble()),
          );
        }
      }
    }
    return ConveyorMeasurement(
      corners: corners,
      mmPerPixel: number('mm_per_pixel') ?? 0,
      sampleCount: (value['sample_count'] as num?)?.toInt() ?? 0,
      error: value['error']?.toString(),
      right: number('right'),
      previousRight: number('previous_right'),
      longMm: number('long_mm'),
      shortMm: number('short_mm'),
      deltaPx: number('delta_px'),
      deltaMm: number('delta_mm'),
      dtSeconds: number('dt_seconds'),
      speedMmS: number('speed_mm_s'),
      averageMmS: number('average_mm_s'),
    );
  }
}
