import 'dart:async';
import 'dart:io';

import '../config/iai_config.dart';

/// ロボットからの TCP 接続を1台だけ受け付ける待受クラス。
class IaiTcpServer {
  IaiTcpServer(this.config);

  final IaiConfig config;
  ServerSocket? _server;
  StreamSubscription<Socket>? _subscription;
  bool _accepted = false;

  bool get isListening => _server != null;

  Future<void> start({required void Function(Socket socket) onConnection}) async {
    if (_server != null) return;

    _server = await ServerSocket.bind(
      InternetAddress(config.pcIp),
      config.pcPort,
      shared: false,
    );
    _subscription = _server!.listen((socket) {
      if (_accepted) {
        socket.destroy();
        return;
      }
      _accepted = true;
      onConnection(socket);
      unawaited(close());
    });
  }

  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    await _server?.close();
    _server = null;
  }
}
