/// 設定画面から送るXYZ相対移動量と速度・加減速。
class MoveSettings {
  const MoveSettings({
    required this.xMm,
    required this.yMm,
    required this.zMm,
    required this.speed,
    required this.acceleration,
    required this.deceleration,
  });

  final double xMm;
  final double yMm;
  final double zMm;
  final int speed;
  final int acceleration;
  final int deceleration;
}
