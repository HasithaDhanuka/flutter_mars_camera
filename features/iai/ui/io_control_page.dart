import 'dart:async';

import 'package:material_ui/material_ui.dart' hide Text, SelectableText;
import 'package:mars_camera_app/localization/app_language.dart';
import 'package:flutter/services.dart';

import '../models/io_point.dart';
import 'controller_view_model.dart';
import 'communication_log_page.dart';

/// IAIコントローラーの入力状態を表示し、出力状態を操作する画面。
class IoControlPage extends StatefulWidget {
  const IoControlPage({super.key, required this.controller});

  final ControllerViewModel controller;

  @override
  State<IoControlPage> createState() => _IoControlPageState();
}

class _IoControlPageState extends State<IoControlPage> {
  final _inputCategoryStartController = TextEditingController(text: '0');
  final _outputCategoryStartController = TextEditingController(text: '300');
  List<IoPoint> _inputPoints = const [];
  List<IoPoint> _outputPoints = const [];
  int _inputGroupIndex = 0;
  int _outputGroupIndex = 0;
  bool _polling = false;
  int? _changingOutputPort;
  DateTime? _lastRead;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    _pollTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(_pollGroups()),
    );
    unawaited(_pollGroups());
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller..removeListener(_refresh);
    _pollTimer?.cancel();
    _inputCategoryStartController.dispose();
    _outputCategoryStartController.dispose();
    super.dispose();
  }

  int? get _inputCategoryStart =>
      int.tryParse(_inputCategoryStartController.text.trim());
  int? get _outputCategoryStart =>
      int.tryParse(_outputCategoryStartController.text.trim());

  int _displayStart({required bool inputs}) {
    final categoryStart = inputs ? _inputCategoryStart : _outputCategoryStart;
    final groupIndex = inputs ? _inputGroupIndex : _outputGroupIndex;
    return (categoryStart ?? 0) + groupIndex * 16;
  }

  Future<List<IoPoint>?> _querySixteenPointGroup({
    required bool inputs,
    required int categoryStart,
    required int groupIndex,
  }) async {
    final displayStart = categoryStart + groupIndex * 16;
    if (categoryStart < 0 || displayStart + 15 > 0xFFFF) return null;

    // 16点単位で表示・読取りするため、開始番号は8点境界に一致する。
    final queryStart = displayStart;
    final points = await widget.controller.queryIoPorts(
      inputs: inputs,
      startPort: queryStart,
      portCount: 16,
    );
    if (points == null) return null;

    return points
        .where(
          (point) =>
              point.portNumber >= displayStart &&
              point.portNumber < displayStart + 16,
        )
        .toList(growable: false);
  }

  Future<void> _pollGroups({bool reportFailure = false}) async {
    if (!mounted || _polling || !widget.controller.isConnected) return;
    final inputStart = _inputCategoryStart;
    final outputStart = _outputCategoryStart;
    if (inputStart == null ||
        outputStart == null ||
        inputStart > 0xFFFF ||
        outputStart > 0xFFFF) {
      return;
    }

    setState(() => _polling = true);
    final inputPoints = await _querySixteenPointGroup(
      inputs: true,
      categoryStart: inputStart,
      groupIndex: _inputGroupIndex,
    );
    final outputPoints = await _querySixteenPointGroup(
      inputs: false,
      categoryStart: outputStart,
      groupIndex: _outputGroupIndex,
    );
    if (!mounted) return;

    setState(() {
      _polling = false;
      if (inputPoints != null) _inputPoints = inputPoints;
      if (outputPoints != null) _outputPoints = outputPoints;
      if (inputPoints != null && outputPoints != null)
        _lastRead = DateTime.now();
    });
    if (reportFailure && (inputPoints == null || outputPoints == null)) {
      _showMessage('I/O状態を取得できませんでした。開始番号と通信ログを確認してください。');
    }
  }

  void _changeGroup({required bool inputs, required int delta}) {
    final currentIndex = inputs ? _inputGroupIndex : _outputGroupIndex;
    final nextIndex = currentIndex + delta;
    if (nextIndex < 0) return;
    final categoryStart = inputs ? _inputCategoryStart : _outputCategoryStart;
    if (categoryStart != null && categoryStart + nextIndex * 16 + 15 > 0xFFFF)
      return;

    setState(() {
      if (inputs) {
        _inputGroupIndex = nextIndex;
        _inputPoints = const [];
      } else {
        _outputGroupIndex = nextIndex;
        _outputPoints = const [];
      }
      _lastRead = null;
    });
    unawaited(_pollGroups());
  }

  Future<void> _changeOutput(IoPoint point, bool turnOn) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('出力ポート ${point.portNumber} の確認'),
        content: Text(
          '出力ポート ${point.portNumber} を${turnOn ? 'ON' : 'OFF'}にします。\n\n'
          '接続機器が動作する可能性があります。ポート割付と周囲の安全を確認してください。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(turnOn ? 'ONにする' : 'OFFにする'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _changingOutputPort = point.portNumber);
    final accepted = await widget.controller.setOutputPort(
      point.portNumber,
      turnOn: turnOn,
    );
    if (!mounted) return;
    setState(() => _changingOutputPort = null);
    if (accepted) {
      unawaited(_pollGroups());
    } else {
      _showMessage('出力変更を確認できませんでした。通信ログを確認してください。');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _groupHeader({required bool inputs}) {
    final startController = inputs
        ? _inputCategoryStartController
        : _outputCategoryStartController;
    final groupIndex = inputs ? _inputGroupIndex : _outputGroupIndex;
    final displayStart = _displayStart(inputs: inputs);
    final connected = widget.controller.isConnected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 190,
              child: TextField(
                controller: startController,
                enabled: !_polling,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) {
                  setState(() {
                    if (inputs) {
                      _inputGroupIndex = 0;
                      _inputPoints = const [];
                    } else {
                      _outputGroupIndex = 0;
                      _outputPoints = const [];
                    }
                    _lastRead = null;
                  });
                },
                decoration: InputDecoration(
                  label: Text(inputs ? 'Inカテゴリ先頭番号' : 'Outカテゴリ先頭番号'),
                  helper: Text(inputs ? '例: 0' : '例: 300'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: groupIndex == 0 || _polling
                  ? null
                  : () => _changeGroup(inputs: inputs, delta: -1),
              icon: const Icon(Icons.chevron_left),
              label: const Text('前の16点'),
            ),
            OutlinedButton.icon(
              onPressed: !connected || _polling
                  ? null
                  : () => _changeGroup(inputs: inputs, delta: 1),
              icon: const Icon(Icons.chevron_right),
              label: const Text('次の16点'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text('表示ポート: $displayStart〜${displayStart + 15}'),
      ],
    );
  }

  Widget _inputCards() {
    final start = _displayStart(inputs: true);
    final states = {
      for (final point in _inputPoints) point.portNumber: point.isOn,
    };
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(16, (index) {
        final port = start + index;
        final isOn = states[port];
        return SizedBox(
          width: 112,
          child: Card(
            color: isOn == true
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              child: Column(
                children: [
                  Text('IN $port'),
                  const SizedBox(height: 6),
                  Text(
                    isOn == null
                        ? '—'
                        : isOn
                        ? 'ON'
                        : 'OFF',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _outputCards() {
    final start = _displayStart(inputs: false);
    final states = {
      for (final point in _outputPoints) point.portNumber: point.isOn,
    };
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(16, (index) {
        final portNumber = start + index;
        final currentState = states[portNumber];
        final point = currentState == null
            ? null
            : IoPoint(portNumber: portNumber, isOn: currentState);
        final busy = _changingOutputPort == portNumber;
        return SizedBox(
          width: 155,
          child: Card(
            child: point == null
                ? ListTile(
                    title: Text('OUT $portNumber'),
                    subtitle: const Text('—'),
                  )
                : SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                    title: Text('OUT $portNumber'),
                    subtitle: Text(
                      busy
                          ? '送信中…'
                          : point.isOn
                          ? 'ON'
                          : 'OFF',
                    ),
                    value: point.isOn,
                    onChanged:
                        busy || _polling || !widget.controller.isConnected
                        ? null
                        : (value) => unawaited(_changeOutput(point, value)),
                  ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppLanguageScope.of(context);
    final connected = widget.controller.isConnected;
    final lastRead = _lastRead;
    final updatedAt = lastRead == null
        ? '未読取'
        : '${lastRead.hour.toString().padLeft(2, '0')}:'
              '${lastRead.minute.toString().padLeft(2, '0')}:'
              '${lastRead.second.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('I/O Control'),
        actions: [CommunicationLogAction(controller: widget.controller)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text('接続状態: ${widget.controller.connectionStatus}'),
                  ),
                  Text(_polling ? '更新中…' : '更新: $updatedAt'),
                ],
              ),
            ),
          ),
          if (!connected)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('I/O状態の自動更新にはロボットとのTCP接続が必要です。'),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Text(
              '入力ポート（16点ずつ・1秒ごとに更新）',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          _groupHeader(inputs: true),
          const SizedBox(height: 8),
          _inputCards(),
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 8),
            child: Text(
              '出力ポート（16点ずつ・1秒ごとに更新）',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          _groupHeader(inputs: false),
          const SizedBox(height: 4),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                '出力を切り替える前に、対象ポートが汎用出力として割り付けられていること、'
                '接続機器とロボット周囲の安全を確認してください。',
              ),
            ),
          ),
          _outputCards(),
        ],
      ),
    );
  }
}
