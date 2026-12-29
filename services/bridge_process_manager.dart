import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

class BridgeSetupIssue {
  const BridgeSetupIssue({
    required this.directoryPath,
    required this.message,
    this.missingItems = const [],
  });

  final String directoryPath;
  final String message;
  final List<String> missingItems;
}

/// Starts the bundled camera bridge and shuts it down with the Flutter app.
class BridgeProcessManager extends ChangeNotifier {
  BridgeProcessManager._();

  static final BridgeProcessManager instance = BridgeProcessManager._();

  Process? _process;
  bool _isStarting = false;
  bool _isRunning = false;
  bool _isStopping = false;
  String? _errorMessage;
  String? _lastStderrLine;
  BridgeSetupIssue? _setupIssue;

  bool get isStarting => _isStarting;
  bool get isRunning => _isRunning;
  String? get errorMessage => _errorMessage;
  BridgeSetupIssue? get setupIssue => _setupIssue;

  Future<void> start() async {
    if (!Platform.isWindows || _process != null || _isStarting) return;

    _isStarting = true;
    _errorMessage = null;
    _lastStderrLine = null;
    _setupIssue = null;
    notifyListeners();

    Process? process;
    final ready = Completer<void>();
    try {
      final bundleDirectory = _bridgeDirectory();
      try {
        await bundleDirectory.create(recursive: true);
      } on FileSystemException catch (error) {
        _setupIssue = BridgeSetupIssue(
          directoryPath: bundleDirectory.path,
          message: 'bridgeフォルダーを作成できませんでした。書き込み権限とパスを確認してください。\n$error',
        );
        _errorMessage = _setupIssue!.message;
        return;
      }

      final executable = File(
        '${bundleDirectory.path}${Platform.pathSeparator}MarsCameraBridge.exe',
      );
      final config = File(
        '${bundleDirectory.path}${Platform.pathSeparator}bridge_config.json',
      );
      final internal = Directory(
        '${bundleDirectory.path}${Platform.pathSeparator}_internal',
      );
      final missing = <String>[
        if (!await executable.exists()) 'MarsCameraBridge.exe',
        if (!await config.exists()) 'bridge_config.json',
        if (!await internal.exists()) '_internal',
      ];
      if (missing.isNotEmpty) {
        _setupIssue = BridgeSetupIssue(
          directoryPath: bundleDirectory.path,
          message:
              'Python Camera Bridgeのファイルが不足しています。Bridge一式をこのフォルダーへコピーしてください。',
          missingItems: missing,
        );
        _errorMessage = _setupIssue!.message;
        return;
      }
      final logs = Directory(
        '${bundleDirectory.path}${Platform.pathSeparator}logs',
      );
      await logs.create(recursive: true);

      process = await Process.start(
        executable.path,
        <String>[
          '--mode',
          'tcp',
          '--config',
          config.path,
          '--log-file',
          '${logs.path}${Platform.pathSeparator}mars_camera_bridge.log',
          '--parent-managed',
        ],
        workingDirectory: bundleDirectory.path,
        mode: ProcessStartMode.normal,
      );
      _process = process;

      process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
            if (line.trim() == 'BRIDGE_READY' && !ready.isCompleted) {
              ready.complete();
            }
          });
      process.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
            if (line.trim().isNotEmpty) _lastStderrLine = line.trim();
          });

      unawaited(
        process.exitCode.then((code) {
          if (identical(_process, process)) {
            _process = null;
            _isRunning = false;
            if (!_isStopping) {
              _errorMessage =
                  'Camera Bridge stopped with code $code.'
                  '${_lastStderrLine == null ? '' : ' $_lastStderrLine'}';
            }
            notifyListeners();
          }
          if (!ready.isCompleted) {
            ready.completeError(
              StateError(
                'Camera Bridge exited before it was ready (code $code).',
              ),
            );
          }
        }),
      );

      await ready.future.timeout(const Duration(seconds: 45));
      if (!identical(_process, process)) {
        throw StateError('Camera Bridge exited during startup.');
      }
      _isRunning = true;
    } catch (error) {
      _errorMessage = error.toString();
      if (process != null && identical(_process, process)) {
        process.kill();
        _process = null;
      }
    } finally {
      _isStarting = false;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    final process = _process;
    if (process == null) return;

    _isStopping = true;
    notifyListeners();
    try {
      process.stdin.writeln('STOP');
      await process.stdin.flush();
      await process.stdin.close();
      await process.exitCode.timeout(
        const Duration(seconds: 12),
        onTimeout: () {
          process.kill();
          return -1;
        },
      );
    } catch (_) {
      process.kill();
    } finally {
      if (identical(_process, process)) _process = null;
      _isRunning = false;
      _isStopping = false;
      notifyListeners();
    }
  }

  Directory _bridgeDirectory() {
    final override = Platform.environment['MARS_CAMERA_BRIDGE_DIR'];
    if (override != null && override.trim().isNotEmpty) {
      return Directory(override.trim()).absolute;
    }

    final executableDirectory = File(Platform.resolvedExecutable).parent;
    return Directory(
      '${executableDirectory.path}${Platform.pathSeparator}bridge',
    );
  }
}
