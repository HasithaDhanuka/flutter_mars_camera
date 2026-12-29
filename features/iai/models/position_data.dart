/// MSEL-PCXの位置データ1件（4軸、位置値は軸ごとの単位で扱う）。
class PositionData {
  const PositionData({
    required this.number,
    required this.xMm,
    required this.yMm,
    required this.zMm,
    required this.rMm,
    required this.speed,
    required this.acceleration,
    required this.deceleration,
    this.axisPattern = 0x0F,
  });

  final int number;
  final double xMm;
  final double yMm;
  final double zMm;
  final double rMm;
  final int speed;
  final int acceleration;
  final int deceleration;
  /// Bit 0..3 indicate axes 1..4 (X/Y/Z/R) included in the position record.
  final int axisPattern;

  static double decodeCoordinate(String hex) {
    final raw = int.parse(hex, radix: 16);
    final signed = raw >= 0x80000000 ? raw - 0x100000000 : raw;
    return signed / 1000;
  }

  static String encodeCoordinate(double mm) {
    if (!mm.isFinite) throw const FormatException('位置は数値で入力してください');
    final units = (mm * 1000).round();
    if (units < -0x80000000 || units > 0x7FFFFFFF) {
      throw RangeError('位置の範囲は-2147483.648〜2147483.647です');
    }
    return (units & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0').toUpperCase();
  }
}
