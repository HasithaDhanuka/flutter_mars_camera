/// IAIコントローラーの1点分のI/O状態。
class IoPoint {
  const IoPoint({required this.portNumber, required this.isOn});

  final int portNumber;
  final bool isOn;
}
