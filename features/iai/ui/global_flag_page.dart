import 'dart:async';

import 'package:material_ui/material_ui.dart' hide Text, SelectableText;
import 'package:mars_camera_app/localization/app_language.dart';
import 'package:flutter/services.dart';

import 'controller_view_model.dart';
import 'communication_log_page.dart';

/// Global Flagの状態確認とON/OFFを行う専用画面。
class GlobalFlagPage extends StatefulWidget {
  const GlobalFlagPage({super.key, required this.controller});

  final ControllerViewModel controller;

  @override
  State<GlobalFlagPage> createState() => _GlobalFlagPageState();
}

class _GlobalFlagPageState extends State<GlobalFlagPage> {
  final _flagNumberController = TextEditingController(text: '600');
  static const int _outputStart = 360;
  static const int _outputCount = 11;
  static const int _outputQueryStart = 356;
  static const List<int> _pollingIntervalsMs = [
    100,
    200,
    500,
    1000,
    2000,
    5000,
  ];
  bool? _flagValue;
  bool _busy = false;
  bool _readingOutputs = false;
  int _pollingIntervalMs = 1000;
  List<bool?> _outputStates = List<bool?>.filled(_outputCount, null);
  DateTime? _lastOutputRead;
  Timer? _outputPollTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
    _startOutputPolling();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    _outputPollTimer?.cancel();
    _flagNumberController.dispose();
    super.dispose();
  }

  int? get _flagNumber => int.tryParse(_flagNumberController.text.trim());

  void _startOutputPolling() {
    _outputPollTimer?.cancel();
    _outputPollTimer = Timer.periodic(
      Duration(milliseconds: _pollingIntervalMs),
      (_) => unawaited(_pollOutputGroup()),
    );
    unawaited(_pollOutputGroup());
  }

  void _changePollingInterval(int? intervalMs) {
    if (intervalMs == null || intervalMs == _pollingIntervalMs) return;
    setState(() {
      _pollingIntervalMs = intervalMs;
      _outputStates = List<bool?>.filled(_outputCount, null);
      _lastOutputRead = null;
    });
    _startOutputPolling();
  }

  Future<void> _pollOutputGroup() async {
    if (!mounted || _readingOutputs || !widget.controller.isConnected) return;
    setState(() => _readingOutputs = true);
    final points = await widget.controller.queryIoPorts(
      inputs: false,
      // 20CHの開始番号は出力カテゴリ先頭(300) + 8の倍数。
      // OUT 360はこの条件を満たさないため、OUT 356から読み取って必要点を抽出する。
      startPort: _outputQueryStart,
      portCount: 16,
    );
    if (!mounted) return;
    if (points == null) {
      setState(() => _readingOutputs = false);
      return;
    }

    final outputStates = List<bool?>.generate(_outputCount, (index) {
      final matchingPoints = points.where(
        (point) => point.portNumber == _outputStart + index,
      );
      return matchingPoints.isEmpty ? null : matchingPoints.first.isOn;
    });
    setState(() {
      _readingOutputs = false;
      _outputStates = outputStates;
      _lastOutputRead = DateTime.now();
    });
  }

  Widget _outputMonitorCard(bool connected) {
    final lastRead = _lastOutputRead;
    final timeLabel = lastRead == null
        ? '未読取'
        : '${lastRead.hour.toString().padLeft(2, '0')}:'
              '${lastRead.minute.toString().padLeft(2, '0')}:'
              '${lastRead.second.toString().padLeft(2, '0')}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.electrical_services,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  '(I/O) Out',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                Text(_readingOutputs ? '更新中…' : '更新: $timeLabel'),
              ],
            ),
            const SizedBox(height: 8),
            const Text('OUT 360〜370 の状態を自動読取りします。'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 190,
                  child: DropdownButtonFormField<int>(
                    value: _pollingIntervalMs,
                    decoration: const InputDecoration(
                      label: Text('ポーリング間隔'),
                      border: OutlineInputBorder(),
                    ),
                    items: _pollingIntervalsMs
                        .map(
                          (ms) => DropdownMenuItem<int>(
                            value: ms,
                            child: Text(
                              ms < 1000 ? '$ms ms' : '${ms ~/ 1000} 秒',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: connected ? _changePollingInterval : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('表示ポート: OUT $_outputStart〜${_outputStart + _outputCount - 1}'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(_outputCount, (index) {
                final port = _outputStart + index;
                final state = _outputStates[index];
                final isOn = state == true;
                return SizedBox(
                  width: 112,
                  child: Card(
                    color: isOn
                        ? Theme.of(context).colorScheme.primaryContainer
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      child: Column(
                        children: [
                          Text('OUT $port'),
                          const SizedBox(height: 6),
                          Text(
                            state == null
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
            ),
            if (!connected)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('出力状態の自動更新にはTCP接続が必要です。'),
              ),
          ],
        ),
      ),
    );
  }

  bool _validateFlagNumber() {
    final number = _flagNumber;
    if (number == null || number < 600 || number > 899) {
      _showMessage('MSELのGlobal Flag番号は600〜899で入力してください。');
      return false;
    }
    return true;
  }

  Future<void> _readFlag() async {
    if (!_validateFlagNumber()) return;
    setState(() => _busy = true);
    final value = await widget.controller.queryGlobalFlag(_flagNumber!);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _flagValue = value;
    });
    if (value == null) {
      _showMessage('Global Flagを取得できませんでした。通信ログを確認してください。');
    }
  }

  Future<void> _setFlag(bool turnOn) async {
    if (!_validateFlagNumber()) return;
    final number = _flagNumber!;
    setState(() => _busy = true);
    final accepted = await widget.controller.setGlobalFlag(
      number,
      turnOn: turnOn,
    );
    final value = accepted
        ? await widget.controller.queryGlobalFlag(number)
        : null;
    if (!mounted) return;
    setState(() {
      _busy = false;
      _flagValue = value;
    });
    if (!accepted) {
      _showMessage('Global Flag変更を確認できませんでした。通信ログを確認してください。');
    } else if (value == null) {
      _showMessage('変更指令は受け付けられましたが、状態を再読取りできませんでした。');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    AppLanguageScope.of(context);
    final connected = widget.controller.isConnected;
    final statusText = _flagValue == null
        ? '未読取'
        : _flagValue!
        ? 'ON'
        : 'OFF';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Global Flag'),
        actions: [CommunicationLogAction(controller: widget.controller)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '接続状態: ${widget.controller.connectionStatus}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _flagNumberController,
                    enabled: !_busy,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: (_) => setState(() => _flagValue = null),
                    decoration: const InputDecoration(
                      label: Text('Global Flag No. (600〜899)'),
                      helper: Text('IAI MSELのGlobal Flag番号を入力してください。'),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        '現在の状態',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      Chip(
                        avatar: Icon(
                          _flagValue == true
                              ? Icons.check_circle
                              : Icons.circle_outlined,
                          color: _flagValue == true
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.outline,
                        ),
                        label: Text(statusText),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: !connected || _busy
                            ? null
                            : () => unawaited(_readFlag()),
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh),
                        label: const Text('状態読取り'),
                      ),
                      FilledButton.tonal(
                        onPressed: !connected || _busy
                            ? null
                            : () => unawaited(_setFlag(true)),
                        child: const Text('ON'),
                      ),
                      FilledButton.tonal(
                        onPressed: !connected || _busy
                            ? null
                            : () => unawaited(_setFlag(false)),
                        child: const Text('OFF'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (!connected)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('操作にはロボットとのTCP接続が必要です。'),
            ),
          const SizedBox(height: 8),
          _outputMonitorCard(connected),
          const SizedBox(height: 8),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Global Flagはコントローラー内部のフラグです。物理入力ポートは変化しません。'
                'SELプログラムが使用中の番号を確認してください。',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
