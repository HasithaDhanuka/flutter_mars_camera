import 'dart:async';

import 'package:material_ui/material_ui.dart' hide Text, SelectableText;
import 'package:mars_camera_app/localization/app_language.dart';
import 'package:flutter/services.dart';

import 'controller_view_model.dart';
import 'communication_log_page.dart';
import 'global_flag_page.dart';
import 'io_control_page.dart';
import 'move_settings_page.dart';
import 'position_update_page.dart';
import 'program_execution_page.dart';

/// 画面描画とユーザー入力を担当する。制御ロジックはViewModelに委譲する。
class ControllerPage extends StatefulWidget {
  const ControllerPage({super.key, required this.controller});

  final ControllerViewModel controller;

  @override
  State<ControllerPage> createState() => _ControllerPageState();
}

class _ControllerPageState extends State<ControllerPage> {
  late final ControllerViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = widget.controller..addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _viewModel.removeListener(_refresh);
    super.dispose();
  }

  String? _keyName(LogicalKeyboardKey key) {
    if (key == LogicalKeyboardKey.digit4 || key == LogicalKeyboardKey.numpad4)
      return '4';
    if (key == LogicalKeyboardKey.digit6 || key == LogicalKeyboardKey.numpad6)
      return '6';
    if (key == LogicalKeyboardKey.digit2 || key == LogicalKeyboardKey.numpad2)
      return '2';
    if (key == LogicalKeyboardKey.digit8 || key == LogicalKeyboardKey.numpad8)
      return '8';
    if (key == LogicalKeyboardKey.digit3 || key == LogicalKeyboardKey.numpad3)
      return '3';
    if (key == LogicalKeyboardKey.digit9 || key == LogicalKeyboardKey.numpad9)
      return '9';
    if (key == LogicalKeyboardKey.keyS) return 's';
    if (key == LogicalKeyboardKey.keyO) return 'o';
    if (key == LogicalKeyboardKey.escape) return 'escape';
    return null;
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    // 子画面の入力中にホーム画面の移動ショートカットを発火させない。
    if (ModalRoute.of(context)?.isCurrent == false)
      return KeyEventResult.ignored;
    final name = _keyName(event.logicalKey);
    if (name == null) return KeyEventResult.ignored;

    if (event is KeyDownEvent) {
      _dispatchKey(name);
    }
    // 押しっぱなしのKeyRepeatEventでは移動指令を繰り返さない。
    return KeyEventResult.handled;
  }

  void _dispatchKey(String key) {
    switch (key) {
      case 'escape':
        unawaited(_viewModel.stop());
        return;
      case 's':
        unawaited(_viewModel.servoOn());
        return;
      case 'o':
        unawaited(_viewModel.servoOff());
        return;
      default:
        unawaited(_viewModel.move(key));
        return;
    }
  }

  void _openMoveSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MoveSettingsPage(controller: _viewModel),
      ),
    );
  }

  void _openProgramExecution() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProgramExecutionPage(controller: _viewModel),
      ),
    );
  }

  void _openIoControl() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => IoControlPage(controller: _viewModel),
      ),
    );
  }

  void _openGlobalFlags() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GlobalFlagPage(controller: _viewModel),
      ),
    );
  }

  void _openPositionUpdate() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PositionUpdatePage(controller: _viewModel),
      ),
    );
  }

  Widget _controlButton(String label, String key, {bool enabled = true}) {
    return FilledButton.tonal(
      onPressed: enabled ? () => _dispatchKey(key) : null,
      child: Text('$label  [$key]'),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppLanguageScope.of(context);
    final config = _viewModel.config;
    final connected = _viewModel.isConnected;

    return Focus(
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('IAI SCARA Robot Controller'),
          actions: [CommunicationLogAction(controller: _viewModel)],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '接続状態: ${_viewModel.connectionStatus}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        config.connectionMode == 'client'
                            ? 'TCP Client → ${config.controllerIp}:${config.controllerPort}'
                            : 'TCP Server ${config.pcIp}:${config.pcPort}',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed:
                                (_viewModel.isStarting ||
                                    _viewModel.isListening ||
                                    connected)
                                ? null
                                : () => unawaited(_viewModel.startConnection()),
                            icon: const Icon(Icons.play_arrow),
                            label: Text(
                              _viewModel.isStarting
                                  ? '起動中...'
                                  : _viewModel.isListening
                                  ? '接続待ち...'
                                  : config.connectionMode == 'client'
                                  ? 'TCP接続'
                                  : 'TCP待受開始',
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => unawaited(_viewModel.stop()),
                            icon: const Icon(Icons.stop),
                            label: const Text('停止 / Esc'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _openMoveSettings,
                            icon: const Icon(Icons.tune),
                            label: const Text('移動量・速度の設定'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _openProgramExecution,
                            icon: const Icon(Icons.list_alt),
                            label: const Text('PRG No.実行'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _openIoControl,
                            icon: const Icon(Icons.electrical_services),
                            label: const Text('I/O Control'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _openGlobalFlags,
                            icon: const Icon(Icons.flag),
                            label: const Text('Global Flag'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _openPositionUpdate,
                            icon: const Icon(Icons.edit_location_alt),
                            label: const Text('Position Update'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '操作',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _controlButton('サーボ ON', 's', enabled: connected),
                          _controlButton('サーボ OFF', 'o', enabled: connected),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _controlButton('X−', '4', enabled: connected),
                          _controlButton('X＋', '6', enabled: connected),
                          _controlButton('Y−', '2', enabled: connected),
                          _controlButton('Y＋', '8', enabled: connected),
                          _controlButton('Z−', '3', enabled: connected),
                          _controlButton('Z＋', '9', enabled: connected),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '移動距離: ${config.distanceMm} mm / 速度: ${config.speed.toInt()}',
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  Text('通信ログ', style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  TextButton(
                    onPressed: _viewModel.clearLogs,
                    child: const Text('ログ消去'),
                  ),
                ],
              ),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _viewModel.logs.isEmpty
                      ? const Center(child: Text('ログはまだありません'))
                      : ListView.builder(
                          reverse: true,
                          itemCount: _viewModel.logs.length,
                          itemBuilder: (context, index) => Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 3,
                            ),
                            child: SelectableText(_viewModel.logs[index]),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
