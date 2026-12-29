import 'dart:async';

import 'package:material_ui/material_ui.dart' hide Text, SelectableText;
import 'package:mars_camera_app/localization/app_language.dart';
import 'package:flutter/services.dart';

import '../models/position_data.dart';
import 'controller_view_model.dart';
import 'communication_log_page.dart';

/// MSEL-PCX4の位置テーブルを1件ずつ読取り・更新する画面。
class PositionUpdatePage extends StatefulWidget {
  const PositionUpdatePage({super.key, required this.controller});

  final ControllerViewModel controller;

  @override
  State<PositionUpdatePage> createState() => _PositionUpdatePageState();
}

class _PositionUpdatePageState extends State<PositionUpdatePage> {
  final _number = TextEditingController(text: '1');
  final _x = TextEditingController(text: '0');
  final _y = TextEditingController(text: '0');
  final _z = TextEditingController(text: '0');
  final _r = TextEditingController(text: '0');
  final _speed = TextEditingController(text: '0');
  final _acceleration = TextEditingController(text: '0');
  final _deceleration = TextEditingController(text: '0');
  bool _busy = false;
  int _axisPattern = 0x0F;
  String? _message;
  bool? _accepted;

  @override
  void dispose() {
    _number.dispose();
    _x.dispose();
    _y.dispose();
    _z.dispose();
    _r.dispose();
    _speed.dispose();
    _acceleration.dispose();
    _deceleration.dispose();
    super.dispose();
  }

  int? get _positionNumber => int.tryParse(_number.text.trim());

  void _showMessage(String message, {bool? accepted}) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _accepted = accepted;
    });
  }

  void _fill(PositionData position) {
    _axisPattern = position.axisPattern;
    _x.text = position.xMm.toStringAsFixed(3);
    _y.text = position.yMm.toStringAsFixed(3);
    _z.text = position.zMm.toStringAsFixed(3);
    _r.text = position.rMm.toStringAsFixed(3);
    _speed.text = '${position.speed}';
    _acceleration.text = '${position.acceleration}';
    _deceleration.text = '${position.deceleration}';
  }

  void _toggleAxis(int bit, bool selected) {
    setState(() {
      _axisPattern = selected ? _axisPattern | bit : _axisPattern & ~bit;
    });
  }

  Future<void> _read() async {
    final number = _positionNumber;
    if (number == null || number < 1 || number > 0xFFFF) {
      _showMessage('位置データ番号は1〜65535で入力してください', accepted: false);
      return;
    }
    setState(() => _busy = true);
    final position = await widget.controller.queryPositionData(number);
    if (!mounted) return;
    setState(() => _busy = false);
    if (position == null) {
      _showMessage('読取りに失敗しました。接続状態と位置番号を確認してください', accepted: false);
      return;
    }
    _fill(position);
    _showMessage('位置データ $number を読み取りました', accepted: true);
  }

  Future<void> _write() async {
    final number = _positionNumber;
    final x = double.tryParse(_x.text.trim());
    final y = double.tryParse(_y.text.trim());
    final z = double.tryParse(_z.text.trim());
    final r = double.tryParse(_r.text.trim());
    final speed = int.tryParse(_speed.text.trim());
    final acceleration = int.tryParse(_acceleration.text.trim());
    final deceleration = int.tryParse(_deceleration.text.trim());
    if (number == null || number < 1 || number > 0xFFFF) {
      _showMessage('位置データ番号は1〜65535で入力してください', accepted: false);
      return;
    }
    if (_axisPattern == 0) {
      _showMessage('使用する軸を1つ以上選択してください', accepted: false);
      return;
    }
    if (x == null ||
        y == null ||
        z == null ||
        r == null ||
        !x.isFinite ||
        !y.isFinite ||
        !z.isFinite ||
        !r.isFinite) {
      _showMessage('X・Y・Z・Rは有効な数値で入力してください', accepted: false);
      return;
    }
    if (speed == null ||
        acceleration == null ||
        deceleration == null ||
        [
          speed,
          acceleration,
          deceleration,
        ].any((value) => value < 0 || value > 0xFFFF)) {
      _showMessage('速度・加速度・減速度は0〜65535で入力してください', accepted: false);
      return;
    }
    try {
      for (final value in [x, y, z, r]) {
        PositionData.encodeCoordinate(value);
      }
    } on RangeError catch (error) {
      _showMessage(error.message.toString(), accepted: false);
      return;
    }

    setState(() => _busy = true);
    final accepted = await widget.controller.setPositionData(
      PositionData(
        number: number,
        axisPattern: _axisPattern,
        xMm: x,
        yMm: y,
        zMm: z,
        rMm: r,
        speed: speed,
        acceleration: acceleration,
        deceleration: deceleration,
      ),
    );
    if (!mounted) return;
    if (!accepted) {
      setState(() => _busy = false);
      _showMessage('位置データ更新に失敗しました。接続状態とコントローラー応答を確認してください', accepted: false);
      return;
    }

    final updated = await widget.controller.queryPositionData(number);
    if (!mounted) return;
    setState(() => _busy = false);
    if (updated == null) {
      _showMessage('更新指令は受け付けられましたが、読戻しに失敗しました', accepted: false);
      return;
    }
    _fill(updated);
    _showMessage('位置データ $number を更新し、コントローラーから読み戻しました', accepted: true);
  }

  Widget _numberField({
    required String label,
    required TextEditingController controller,
    required String suffix,
    bool decimal = false,
    bool signed = false,
  }) {
    return TextField(
      controller: controller,
      enabled: !_busy,
      keyboardType: TextInputType.numberWithOptions(
        decimal: decimal,
        signed: signed,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          decimal ? RegExp(r'^-?\d*\.?\d*') : RegExp(r'^\d*'),
        ),
      ],
      decoration: InputDecoration(
        label: Text(label),
        suffixText: suffix,
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppLanguageScope.of(context);
    final connected = widget.controller.isConnected;
    final messageColor = switch (_accepted) {
      true => Colors.green.shade700,
      false => Theme.of(context).colorScheme.error,
      null => Theme.of(context).colorScheme.onSurfaceVariant,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Position Update'),
        actions: [CommunicationLogAction(controller: widget.controller)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('接続状態: ${widget.controller.connectionStatus}'),
                  const SizedBox(height: 8),
                  const Text(
                    'MSEL-PCX4の位置データを1件ずつ読取り・更新します。'
                    '更新値はX/Y/Zがmm、Rが度、位置分解能は0.001です。',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '位置データの書込みはロボットの後続動作に影響します。'
                    '番号と座標を確認してから更新してください。'
                    '電源断後も保持する場合は、コントローラー側でフラッシュ保存が必要です。',
                  ),
                  if (!connected) ...[
                    const SizedBox(height: 8),
                    Text(
                      '読取り・更新にはホーム画面でTCP接続してください。',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _numberField(
                    label: '位置データ番号',
                    controller: _number,
                    suffix: 'No.',
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: connected && !_busy
                        ? () => unawaited(_read())
                        : null,
                    icon: const Icon(Icons.download),
                    label: const Text('コントローラーから読取り'),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('位置データ', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  const Text('使用軸'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final axis in const [
                        (bit: 0x01, label: '軸1 (X)'),
                        (bit: 0x02, label: '軸2 (Y)'),
                        (bit: 0x04, label: '軸3 (Z)'),
                        (bit: 0x08, label: '軸4 (R)'),
                      ])
                        FilterChip(
                          label: Text(axis.label),
                          selected: (_axisPattern & axis.bit) != 0,
                          onSelected: _busy
                              ? null
                              : (selected) => _toggleAxis(axis.bit, selected),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _numberField(
                    label: 'X',
                    controller: _x,
                    suffix: 'mm',
                    decimal: true,
                    signed: true,
                  ),
                  const SizedBox(height: 12),
                  _numberField(
                    label: 'Y',
                    controller: _y,
                    suffix: 'mm',
                    decimal: true,
                    signed: true,
                  ),
                  const SizedBox(height: 12),
                  _numberField(
                    label: 'Z',
                    controller: _z,
                    suffix: 'mm',
                    decimal: true,
                    signed: true,
                  ),
                  const SizedBox(height: 12),
                  _numberField(
                    label: 'R',
                    controller: _r,
                    suffix: '°',
                    decimal: true,
                    signed: true,
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('動作設定', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  _numberField(label: '速度', controller: _speed, suffix: 'mm/s'),
                  const SizedBox(height: 12),
                  _numberField(
                    label: '加速度',
                    controller: _acceleration,
                    suffix: '0.01G',
                  ),
                  const SizedBox(height: 12),
                  _numberField(
                    label: '減速度',
                    controller: _deceleration,
                    suffix: '0.01G',
                  ),
                ],
              ),
            ),
          ),
          if (_message != null) ...[
            const SizedBox(height: 8),
            Text(_message!, style: TextStyle(color: messageColor)),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: connected && !_busy ? () => unawaited(_write()) : null,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
            label: Text(_busy ? '通信中...' : '位置データを更新'),
          ),
        ],
      ),
    );
  }
}
