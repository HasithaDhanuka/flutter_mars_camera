import 'package:material_ui/material_ui.dart' hide Text, SelectableText;

import '../config/iai_config.dart';
import '../models/move_settings.dart';
import 'controller_view_model.dart';

/// 数値入力の検証と設定値送信を担当する画面用ViewModel。
class MoveSettingsViewModel extends ChangeNotifier {
  MoveSettingsViewModel(this.controller, IaiConfig config)
    : xInput = TextEditingController(text: '0'),
      yInput = TextEditingController(text: '0'),
      zInput = TextEditingController(text: '0'),
      speedInput = TextEditingController(text: config.speed.toInt().toString()),
      accelerationInput = TextEditingController(
        text: config.acceleration.toString(),
      ),
      decelerationInput = TextEditingController(
        text: config.deceleration.toString(),
      );

  final ControllerViewModel controller;
  final TextEditingController xInput;
  final TextEditingController yInput;
  final TextEditingController zInput;
  final TextEditingController speedInput;
  final TextEditingController accelerationInput;
  final TextEditingController decelerationInput;

  bool isSending = false;
  String? message;
  bool? lastSendAccepted;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<bool> send() async {
    if (isSending) return false;

    final x = double.tryParse(xInput.text.trim());
    final y = double.tryParse(yInput.text.trim());
    final z = double.tryParse(zInput.text.trim());
    final speed = int.tryParse(speedInput.text.trim());
    final acceleration = int.tryParse(accelerationInput.text.trim());
    final deceleration = int.tryParse(decelerationInput.text.trim());

    if (x == null ||
        y == null ||
        z == null ||
        speed == null ||
        acceleration == null ||
        deceleration == null) {
      return _reject('各項目に有効な数値を入力してください。');
    }
    if (!x.isFinite || !y.isFinite || !z.isFinite) {
      return _reject('X・Y・Zには有限の数値を入力してください。');
    }
    if (x == 0 && y == 0 && z == 0) {
      return _reject('X・Y・Zのうち、少なくとも1軸に移動量を入力してください。');
    }
    if (!_isValidRelativeDistance(x) ||
        !_isValidRelativeDistance(y) ||
        !_isValidRelativeDistance(z)) {
      return _reject('各軸の移動量がプロトコルの範囲外です。');
    }
    if (!_isHex16(acceleration) ||
        !_isHex16(deceleration) ||
        !_isHex16(speed)) {
      return _reject('速度・加速度・減速度は0〜65535で入力してください。');
    }

    isSending = true;
    message = '指令を送信しています...';
    lastSendAccepted = null;
    _notify();
    try {
      final accepted = await controller.sendMoveSettings(
        MoveSettings(
          xMm: x,
          yMm: y,
          zMm: z,
          speed: speed,
          acceleration: acceleration,
          deceleration: deceleration,
        ),
      );
      lastSendAccepted = accepted;
      message = accepted
          ? 'コントローラーから応答を受信しました。動作状態は元画面のログで確認できます。'
          : '指令を送信できませんでした。接続状態と元画面のログを確認してください。';
      return accepted;
    } finally {
      isSending = false;
      _notify();
    }
  }

  bool _isValidRelativeDistance(double mm) {
    final units = (mm * 1000).round();
    return units >= -0x80000000 && units <= 0x7FFFFFFF;
  }

  bool _isHex16(int value) => value >= 0 && value <= 0xFFFF;

  bool _reject(String reason) {
    message = reason;
    lastSendAccepted = false;
    _notify();
    return false;
  }

  @override
  void dispose() {
    _disposed = true;
    xInput.dispose();
    yInput.dispose();
    zInput.dispose();
    speedInput.dispose();
    accelerationInput.dispose();
    decelerationInput.dispose();
    super.dispose();
  }
}
