/// キー操作に対応する軸パターンと移動方向。
class MoveKey {
  const MoveKey({
    required this.pattern,
    required this.direction,
    required this.axis,
  });

  final String pattern;
  final int direction;
  final String axis;
}
