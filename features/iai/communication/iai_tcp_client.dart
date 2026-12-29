import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import '../config/iai_config.dart';

/// TCPコマンドを送り、応答を1行ずつ受け取るクラス。
class IaiTcpClient {
  IaiTcpClient(
    this._socket,
    this.config, {
    required this.onLog,
    this.onDisconnected,
  }) {
    _subscription = _socket
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
          _receiveLine,
          onError: (Object error) {
            onLog('TCP受信エラー: $error');
            _finish();
          },
          onDone: _finish,
          cancelOnError: true,
        );
  }

  final Socket _socket;
  final IaiConfig config;
  final void Function(String message) onLog;
  final void Function()? onDisconnected;
  final Queue<String> _receivedLines = Queue<String>();
  final Queue<Completer<String>> _lineWaiters = Queue<Completer<String>>();
  StreamSubscription<String>? _subscription;
  Future<void> _queueTail = Future<void>.value();
  bool _connected = true;

  bool get isConnected => _connected;

  void _receiveLine(String line) {
    if (_lineWaiters.isNotEmpty) {
      _lineWaiters.removeFirst().complete(line);
    } else {
      _receivedLines.addLast(line);
    }
  }

  void _finish() {
    if (!_connected) return;
    _connected = false;
    while (_lineWaiters.isNotEmpty) {
      final waiter = _lineWaiters.removeFirst();
      if (!waiter.isCompleted) waiter.complete('');
    }
    onDisconnected?.call();
  }

  /// 応答待ち中に別コマンドを送らないよう、通信を直列化する。
  Future<T> _serialized<T>(Future<T> Function() operation) {
    final result = Completer<T>();
    final previous = _queueTail;
    final next = Completer<void>();
    _queueTail = next.future;

    unawaited(() async {
      await previous;
      try {
        result.complete(await operation());
      } catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      } finally {
        next.complete();
      }
    }());

    return result.future;
  }

  Future<String?> sendCommand(String body) => _serialized(() async {
    if (!_connected) {
      onLog('TCP接続がありません');
      return null;
    }

    final frame = _makeCommand(body);
    onLog('SEND: ${_visible(frame)}');
    final waiter = _receivedLines.isEmpty ? Completer<String>() : null;
    if (waiter != null) _lineWaiters.addLast(waiter);

    try {
      _socket.add(ascii.encode(frame));
      await _socket.flush();
      final line = waiter == null
          ? _receivedLines.removeFirst()
          : await waiter.future.timeout(config.socketTimeout);
      final response = '$line\r\n';
      onLog('RECV: ${_visible(response)}');
      if (line.startsWith('&')) {
        onLog('コントローラーのエラー応答です');
        return null;
      }
      if (!line.startsWith('#')) {
        onLog('応答形式が不正です');
        return null;
      }
      return response;
    } on TimeoutException {
      if (waiter != null) _lineWaiters.remove(waiter);
      onLog('通信タイムアウト（${config.socketTimeout.inSeconds}秒）');
      _finish();
      _socket.destroy();
      return null;
    } on SocketException catch (error) {
      if (waiter != null) _lineWaiters.remove(waiter);
      onLog('通信エラー: $error');
      _finish();
      return null;
    } on OSError catch (error) {
      if (waiter != null) _lineWaiters.remove(waiter);
      onLog('通信エラー: $error');
      _finish();
      return null;
    }
  });

  String _makeCommand(String body) {
    final checksum =
        ascii.encode(body).fold<int>(0, (sum, byte) => sum + byte) & 0xFF;
    return '$body${checksum.toRadixString(16).padLeft(2, '0').toUpperCase()}\r\n';
  }

  String _visible(String value) => value
      .replaceAll('\\', r'\\')
      .replaceAll('\r', r'\r')
      .replaceAll('\n', r'\n');

  Future<void> close() async {
    _finish();
    await _subscription?.cancel();
    await _socket.close();
  }
}
