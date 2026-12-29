import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../communication/iai_tcp_client.dart';
import '../communication/iai_tcp_server.dart';
import '../config/iai_config.dart';
import '../controller/iai_controller.dart';
import '../models/io_point.dart';
import '../models/move_settings.dart';
import '../models/position_data.dart';
import '../models/program_status.dart';

/// 画面の状態を持ち、画面と通信・制御クラスの間をつなぐ。
class ControllerViewModel extends ChangeNotifier {
  ControllerViewModel({IaiConfig config = const IaiConfig()})
    : config = config {
    if (config.filePath != null) _log('通信設定ファイル: ${config.filePath}');
  }

  final IaiConfig config;
  final List<String> _logs = [];
  IaiTcpServer? _server;
  IaiTcpClient? _client;
  IaiController? _controller;
  Timer? _statusTimer;
  bool _starting = false;
  bool _statusCheckRunning = false;
  bool _disposed = false;
  int _connectionAttempt = 0;
  String _connectionStatus = '未起動';

  UnmodifiableListView<String> get logs => UnmodifiableListView(_logs);
  bool get isStarting => _starting;
  bool get isListening => _server?.isListening ?? false;
  bool get isConnected => _client?.isConnected ?? false;
  String get connectionStatus => _connectionStatus;

  void _log(String message) {
    if (_disposed) return;
    final now = DateTime.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}';
    _logs.insert(0, '[$time] $message');
    if (_logs.length > 300) _logs.removeLast();
    notifyListeners();
  }

  Future<void> startServer() async {
    if (_starting || isConnected || (_server?.isListening ?? false)) return;
    _starting = true;
    _connectionStatus = 'TCP接続待ち';
    notifyListeners();

    final server = IaiTcpServer(config);
    _server = server;
    try {
      await server.start(onConnection: _onConnection);
      _log('TCP待機中: ${config.pcIp}:${config.pcPort}');
    } on SocketException catch (error) {
      _log('TCP待受エラー: $error');
      _connectionStatus = '待受エラー';
      await server.close();
      if (identical(_server, server)) _server = null;
      notifyListeners();
    } finally {
      _starting = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> startConnection() async {
    if (config.connectionMode == 'server') return startServer();
    if (_starting || isConnected || isListening) return;
    if (config.controllerIp.isEmpty ||
        InternetAddress.tryParse(config.controllerIp) == null) {
      _connectionStatus = '接続設定エラー';
      _log('JSONのcontrollerIpにIAIコントローラーのIPアドレスを設定してください。');
      return;
    }
    final attempt = ++_connectionAttempt;
    _starting = true;
    _connectionStatus = 'TCP接続中';
    _log('TCP接続開始: ${config.controllerIp}:${config.controllerPort}');
    try {
      final socket = await Socket.connect(
        config.controllerIp,
        config.controllerPort,
        timeout: config.socketTimeout,
      );
      if (_disposed || attempt != _connectionAttempt) {
        socket.destroy();
        return;
      }
      _onConnection(socket);
    } catch (error) {
      if (!_disposed && attempt == _connectionAttempt) {
        _connectionStatus = '接続エラー';
        _log('TCP接続エラー: $error');
      }
    } finally {
      if (!_disposed && attempt == _connectionAttempt) {
        _starting = false;
        notifyListeners();
      }
    }
  }

  void _onConnection(Socket socket) {
    if (_disposed) {
      socket.destroy();
      return;
    }
    _connectionStatus = '接続中: ${socket.remoteAddress.address}';
    _log('TCP接続: ${socket.remoteAddress.address}:${socket.remotePort}');
    late final IaiTcpClient client;
    client = IaiTcpClient(
      socket,
      config,
      onLog: _log,
      onDisconnected: () {
        if (_disposed || !identical(_client, client)) return;
        _statusTimer?.cancel();
        _client = null;
        _controller = null;
        _connectionStatus = '切断';
        _log('TCP接続が切断されました');
      },
    );
    _client = client;
    _controller = IaiController(config, client, onLog: _log);
    _statusTimer?.cancel();
    _statusTimer = Timer.periodic(config.statusInterval, (_) => _pollMotion());

    notifyListeners();
  }

  Future<void> _pollMotion() async {
    final controller = _controller;
    if (controller == null || !controller.monitoring || _statusCheckRunning)
      return;
    _statusCheckRunning = true;
    try {
      await controller.updateMotionStatus();
    } catch (error) {
      _log('状態監視エラー: $error');
    } finally {
      _statusCheckRunning = false;
    }
  }

  Future<void> servoOn() =>
      _runControllerCommand((controller) => controller.servoCommand(true));

  Future<void> servoOff() =>
      _runControllerCommand((controller) => controller.servoCommand(false));

  Future<bool> runProgram(int programNumber) async {
    final controller = _controller;
    if (controller == null || !controller.client.isConnected) {
      _log('コントローラー未接続です。先にTCP接続してください。');
      return false;
    }
    try {
      return await controller.runProgram(programNumber);
    } catch (error) {
      _log('プログラム実行指令エラー: $error');
      return false;
    }
  }

  Future<ProgramStatus?> queryProgramStatus(int programNumber) async {
    final controller = _controller;
    if (controller == null || !controller.client.isConnected) {
      _log('コントローラー未接続です。先にTCP接続してください。');
      return null;
    }
    try {
      return await controller.queryProgramStatus(programNumber);
    } catch (error) {
      _log('プログラム状態読取りエラー: $error');
      return null;
    }
  }

  Future<List<IoPoint>?> queryIoPorts({
    required bool inputs,
    required int startPort,
    required int portCount,
  }) async {
    final controller = _controller;
    if (controller == null || !controller.client.isConnected) {
      _log('コントローラー未接続です。先にTCP接続してください。');
      return null;
    }
    try {
      return await controller.queryIoPorts(
        inputs: inputs,
        startPort: startPort,
        portCount: portCount,
      );
    } catch (error) {
      _log('I/Oポート読取りエラー: $error');
      return null;
    }
  }

  Future<bool> setOutputPort(int portNumber, {required bool turnOn}) async {
    final controller = _controller;
    if (controller == null || !controller.client.isConnected) {
      _log('コントローラー未接続です。先にTCP接続してください。');
      return false;
    }
    try {
      return await controller.setOutputPort(portNumber, turnOn: turnOn);
    } catch (error) {
      _log('出力ポート変更エラー: $error');
      return false;
    }
  }

  Future<bool?> queryGlobalFlag(int flagNumber) async {
    final controller = _controller;
    if (controller == null || !controller.client.isConnected) {
      _log('コントローラー未接続です。先にTCP接続してください。');
      return null;
    }
    try {
      return await controller.queryGlobalFlag(flagNumber);
    } catch (error) {
      _log('Global Flag読取りエラー: $error');
      return null;
    }
  }

  Future<bool> setGlobalFlag(int flagNumber, {required bool turnOn}) async {
    final controller = _controller;
    if (controller == null || !controller.client.isConnected) {
      _log('コントローラー未接続です。先にTCP接続してください。');
      return false;
    }
    try {
      return await controller.setGlobalFlag(flagNumber, turnOn: turnOn);
    } catch (error) {
      _log('Global Flag変更エラー: $error');
      return false;
    }
  }

  Future<PositionData?> queryPositionData(int positionNumber) async {
    final controller = _controller;
    if (controller == null || !controller.client.isConnected) {
      _log('コントローラー未接続です。先にTCP接続してください。');
      return null;
    }
    try {
      return await controller.queryPositionData(positionNumber);
    } catch (error) {
      _log('位置データ読取りエラー: $error');
      return null;
    }
  }

  Future<bool> setPositionData(PositionData position) async {
    final controller = _controller;
    if (controller == null || !controller.client.isConnected) {
      _log('コントローラー未接続です。先にTCP接続してください。');
      return false;
    }
    try {
      return await controller.setPositionData(position);
    } catch (error) {
      _log('位置データ更新エラー: $error');
      return false;
    }
  }

  Future<void> move(String key) async {
    final moveKey = config.moveKeys[key];
    if (moveKey == null) return;
    await _runControllerCommand(
      (controller) => controller.moveRelative(moveKey),
    );
  }

  Future<bool> sendMoveSettings(MoveSettings settings) async {
    final controller = _controller;
    if (controller == null || !controller.client.isConnected) {
      _log('コントローラー未接続です。先にTCP接続してください。');
      return false;
    }
    try {
      return await controller.moveRelativeCoordinates(settings);
    } catch (error) {
      _log('XYZ移動指令エラー: $error');
      return false;
    }
  }

  Future<void> _runControllerCommand(
    Future<void> Function(IaiController controller) command,
  ) async {
    final controller = _controller;
    if (controller == null || !controller.client.isConnected) {
      _log('コントローラー未接続です。先にTCP接続してください。');
      return;
    }
    try {
      await command(controller);
    } catch (error) {
      _log('指令エラー: $error');
    }
  }

  Future<void> stop() async {
    ++_connectionAttempt;
    _starting = false;
    _statusTimer?.cancel();
    _statusTimer = null;
    final client = _client;
    _client = null;
    _controller = null;
    await client?.close();
    await _server?.close();
    _server = null;
    _connectionStatus = '停止';
    _log('プログラム終了');
  }

  void clearLogs() {
    _logs.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _statusTimer?.cancel();
    unawaited(_client?.close());
    unawaited(_server?.close());
    super.dispose();
  }
}
