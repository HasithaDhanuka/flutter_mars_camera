import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../models/camera_frame.dart';
import '../models/conveyor_measurement.dart';

/// Python BridgeのTCP接続とRGB8画像の受信を担当します。
/// パケット形式: 4 byte big-endian header長 | JSON header | RGB8 pixels
class MarsCameraClient extends ChangeNotifier {
  final StreamController<CameraFrame> _frames =
      StreamController<CameraFrame>.broadcast(sync: true);
  final Uint8List _lengthBytes = Uint8List(4);
  final Set<int> _decoding = <int>{};
  final Map<int, _PendingFrame> _pending = <int, _PendingFrame>{};

  Socket? _socket;
  StreamSubscription<Uint8List>? _subscription;
  int _lengthUsed = 0;
  int? _headerLength;
  BytesBuilder? _headerBuilder;
  Map<String, dynamic>? _header;
  Uint8List? _pixels;
  int _pixelsUsed = 0;
  bool _disposed = false;
  bool _conveyorEnabled = false;

  bool connected = false;
  bool connecting = false;
  String status = 'Not connected';
  String? errorMessage;

  Stream<CameraFrame> get frames => _frames.stream;

  Future<void> connect(String host, int port) async {
    if (connected || connecting) return;
    connecting = true;
    errorMessage = null;
    status = 'Connecting to $host:$port';
    notifyListeners();
    try {
      final socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(seconds: 4),
      );
      _socket = socket;
      socket.setOption(SocketOption.tcpNoDelay, true);
      if (_conveyorEnabled) _sendConveyorCommand('START');
      connected = true;
      connecting = false;
      status = 'Connected to $host:$port';
      notifyListeners();
      _subscription = socket.listen(
        _consume,
        onError: _onSocketError,
        onDone: _onSocketDone,
        cancelOnError: true,
      );
    } catch (error) {
      connecting = false;
      connected = false;
      errorMessage = error.toString();
      status = 'Connection failed';
      notifyListeners();
    }
  }

  void setConveyorEnabled(bool enabled) {
    _conveyorEnabled = enabled;
    _sendConveyorCommand(enabled ? 'START' : 'STOP');
  }

  void resetConveyor() => _sendConveyorCommand('RESET');

  void _sendConveyorCommand(String command) {
    try {
      _socket?.write('CONVEYOR $command\n');
    } on SocketException catch (error) {
      errorMessage = error.toString();
    } on StateError catch (error) {
      errorMessage = error.toString();
    }
  }

  Future<void> disconnect() async {
    final socket = _socket;
    _socket = null;
    connected = false;
    connecting = false;
    status = 'Disconnected';
    notifyListeners();
    await _subscription?.cancel();
    _subscription = null;
    socket?.destroy();
    _resetParser();
    _pending.clear();
  }

  void _consume(Uint8List bytes) {
    var offset = 0;
    while (offset < bytes.length) {
      if (_headerLength == null) {
        final count = _copy(_lengthBytes, _lengthUsed, bytes, offset);
        _lengthUsed += count;
        offset += count;
        if (_lengthUsed == 4) {
          _headerLength = ByteData.sublistView(_lengthBytes)
              .getUint32(0, Endian.big);
          if (_headerLength! < 2 || _headerLength! > 65536) {
            _protocolError('Invalid header length: $_headerLength');
            return;
          }
          _headerBuilder = BytesBuilder(copy: false);
        }
        continue;
      }

      if (_header == null) {
        final needed = _headerLength! - _headerBuilder!.length;
        final count = needed < bytes.length - offset
            ? needed
            : bytes.length - offset;
        _headerBuilder!.add(bytes.sublist(offset, offset + count));
        offset += count;
        if (_headerBuilder!.length == _headerLength) {
          try {
            final value = jsonDecode(utf8.decode(_headerBuilder!.takeBytes()));
            if (value is! Map<String, dynamic>) {
              throw const FormatException('Header must be a JSON object');
            }
            _header = value;
            final width = (_header!['width'] as num).toInt();
            final height = (_header!['height'] as num).toInt();
            final length = (_header!['data_length'] as num).toInt();
            if (width <= 0 || height <= 0 || length != width * height * 3) {
              throw const FormatException(
                'Invalid RGB8 dimensions or data length',
              );
            }
            if (_header!['pixel_format'] != 'RGB8') {
              throw FormatException(
                'Unsupported format: ${_header!['pixel_format']}',
              );
            }
            _pixels = Uint8List(length);
            _pixelsUsed = 0;
          } catch (error) {
            _protocolError('Could not read image header: $error');
            return;
          }
        }
        continue;
      }

      final target = _pixels!;
      final remaining = target.length - _pixelsUsed;
      final count = remaining < bytes.length - offset
          ? remaining
          : bytes.length - offset;
      target.setRange(_pixelsUsed, _pixelsUsed + count, bytes, offset);
      _pixelsUsed += count;
      offset += count;
      if (_pixelsUsed == target.length) {
        _queueFrame(_header!, target);
        _resetParser();
      }
    }
  }

  int _copy(
    Uint8List target,
    int targetOffset,
    Uint8List source,
    int sourceOffset,
  ) {
    final remaining = target.length - targetOffset;
    final available = source.length - sourceOffset;
    final count = remaining < available ? remaining : available;
    target.setRange(targetOffset, targetOffset + count, source, sourceOffset);
    return count;
  }

  void _queueFrame(Map<String, dynamic> header, Uint8List rgb) {
    final index = ((header['camera_index'] ?? 0) as num).toInt();
    final number = ((header['camera_number'] ?? index + 1) as num).toInt();
    // 高速カメラでは表示待ちを積み上げず、各カメラの最新画像を残します。
    _pending[index] = _PendingFrame(header, rgb, index, number);
    _decodeNext(index);
  }

  void _decodeNext(int index) {
    if (_decoding.contains(index)) return;
    final frame = _pending.remove(index);
    if (frame == null) return;
    _decoding.add(index);
    try {
      final width = (frame.header['width'] as num).toInt();
      final height = (frame.header['height'] as num).toInt();
      final rgba = Uint8List(width * height * 4);
      var source = 0;
      var target = 0;
      while (source < frame.rgb.length) {
        rgba[target] = frame.rgb[source];
        rgba[target + 1] = frame.rgb[source + 1];
        rgba[target + 2] = frame.rgb[source + 2];
        rgba[target + 3] = 255;
        source += 3;
        target += 4;
      }
      ui.decodeImageFromPixels(rgba, width, height, ui.PixelFormat.rgba8888, (
        image,
      ) {
        _decoding.remove(index);
        if (!_disposed && _frames.hasListener) {
          final capturedMs =
              (frame.header['captured_unix_ms'] as num?)?.toInt() ??
              DateTime.now().millisecondsSinceEpoch;
          final blockId = (frame.header['block_id'] as num?)?.toInt() ?? 0;
          _frames.add(
            CameraFrame(
              cameraIndex: frame.cameraIndex,
              cameraNumber: frame.cameraNumber,
              width: width,
              height: height,
              blockId: blockId,
              capturedAt: DateTime.fromMillisecondsSinceEpoch(capturedMs),
              image: image,
              conveyor: ConveyorMeasurement.fromJson(frame.header['conveyor']),
            ),
          );
        } else {
          image.dispose();
        }
        _decodeNext(index);
      }, rowBytes: width * 4);
    } catch (error) {
      _decoding.remove(index);
      errorMessage = 'Image decode failed: $error';
      status = 'Image decode error';
      notifyListeners();
      _decodeNext(index);
    }
  }

  void _resetParser() {
    _lengthUsed = 0;
    _headerLength = null;
    _headerBuilder = null;
    _header = null;
    _pixels = null;
    _pixelsUsed = 0;
  }

  void _protocolError(String message) {
    errorMessage = message;
    status = 'Bridge protocol error';
    connected = false;
    notifyListeners();
    _socket?.destroy();
    _socket = null;
  }

  void _onSocketError(Object error) {
    errorMessage = error.toString();
    status = 'Socket error';
    connected = false;
    _socket = null;
    notifyListeners();
  }

  void _onSocketDone() {
    connected = false;
    connecting = false;
    status = 'Bridge disconnected';
    _socket = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    _socket?.destroy();
    _frames.close();
    super.dispose();
  }
}

class _PendingFrame {
  const _PendingFrame(
    this.header,
    this.rgb,
    this.cameraIndex,
    this.cameraNumber,
  );

  final Map<String, dynamic> header;
  final Uint8List rgb;
  final int cameraIndex;
  final int cameraNumber;
}
