import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Starts the bundled camera bridge and shuts it down with the Flutter app.
class BridgeProcessManager extends ChangeNotifier {
  BridgeProcessManager._();

  static final BridgeProcessManager instance = BridgeProcessManager._();

  Process? _process;
  Completer<void>? _readyCompleter;
  bool _isStarting = false;
  bool _isRunning = false;
  bool _isStopping = false;
  String? _errorMessage;
  String? _lastStderrLine;

  bool get isStarting => _isStarting;
  bool get isRunning => _isRunning;
  String? get errorMessage => _errorMessage;

  Future<void> start() async {
    if (!Platform.isWindows || _process != null || _isStarting) return;

    _isStarting = true;
    _errorMessage = null;
    notifyListeners();

    Process? process;
    final ready = Completer<void>();
    _readyCompleter = ready;
    try {
      final bundleDirectory = _findBridgeDirectory();
      if (bundleDirectory == null) {
        throw StateError(
          'Camera Bridge folder was not found beside the app. '
          'Build with tools\\build_windows_release.ps1.',
        );
      }

      final executable = File(
        '${bundleDirectory.path}${Platform.pathSeparator}MarsCameraBridge.exe',
      );
      final config = File(
        '${bundleDirectory.path}${Platform.pathSeparator}bridge_config.json',
      );
      final logs = Directory(
        '${bundleDirectory.path}${Platform.pathSeparator}logs',
      );
      await logs.create(recursive: true);
      if (!await executable.exists()) {
        throw FileSystemException('Bridge executable was not found', executable.path);
      }
      if (!await config.exists()) {
        throw FileSystemException('Bridge config was not found', config.path);
      }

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
              StateError('Camera Bridge exited before it was ready (code $code).'),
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
      _readyCompleter = null;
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

  Directory? _findBridgeDirectory() {
    final override = Platform.environment['MARS_CAMERA_BRIDGE_DIR'];
    if (override != null && override.trim().isNotEmpty) {
      return Directory(override.trim());
    }

    final executableDirectory = File(Platform.resolvedExecutable).parent;
    final packagedDirectory = Directory(
      '${executableDirectory.path}${Platform.pathSeparator}bridge',
    );
    if (packagedDirectory.existsSync()) return packagedDirectory;
    return null;
  }
}
