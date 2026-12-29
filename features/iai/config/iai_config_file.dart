import 'dart:convert';
import 'dart:io';

import 'iai_config.dart';

/// Creates and loads the editable communication configuration beside the executable.
class IaiConfigFile {
  static const fileName = 'iai_controller_config.json';

  static const _template = <String, Object>{
    "_comment": "Edit values in this file, save it, then restart the app.",
    "connectionMode": "client",
    "_comment_connectionMode":
        "client: connect to IAI server. server: wait for IAI client.",
    "controllerIp": "",
    "_comment_controllerIp":
        "IAI controller Ethernet IP address (required in client mode).",
    "controllerPort": 64516,
    "_comment_controllerPort":
        "IAI controller server port (required in client mode).",
    "pcIp": "192.168.0.100",
    "_comment_pcIp": "Local PC IP address used for listening in server mode.",
    "pcPort": 64611,
    "_comment_pcPort": "Local PC listening port in server mode.",
    "station": "99",
    "_comment_station": "Two-character IAI station number, written as text.",
    "statusAxes": "0F",
    "_comment_statusAxes":
        "Axis bit pattern used for status monitoring; 0F means axes 1 to 4.",
    "statusType": "1",
    "_comment_statusType": "Status query type used by the application.",
    "statusIntervalMilliseconds": 200,
    "_comment_statusIntervalMilliseconds":
        "Interval between motion status checks in milliseconds.",
    "socketTimeoutSeconds": 2,
    "_comment_socketTimeoutSeconds":
        "Maximum wait for a controller response in seconds.",
    "servoSettleTimeMilliseconds": 300,
    "_comment_servoSettleTimeMilliseconds":
        "Wait after a servo command before checking servo state.",
    "speed": 200,
    "_comment_speed": "Default manual movement speed in mm/s.",
    "acceleration": 0,
    "_comment_acceleration": "Default acceleration setting in 0.01G units.",
    "deceleration": 0,
    "_comment_deceleration": "Default deceleration setting in 0.01G units.",
    "distanceMm": 50.0,
    "_comment_distanceMm": "Default manual movement distance in mm.",
    "positioningType": "03",
    "_comment_positioningType":
        "Default positioning type code used by movement commands.",
  };

  static Future<IaiConfig> loadOrCreate() async {
    final executableDirectory = File(Platform.resolvedExecutable).parent;
    final besideExecutable = File(
      '${executableDirectory.path}${Platform.pathSeparator}$fileName',
    );
    final inCurrentDirectory = File(
      '${Directory.current.path}${Platform.pathSeparator}$fileName',
    );
    final file = await besideExecutable.exists()
        ? besideExecutable
        : await inCurrentDirectory.exists()
        ? inCurrentDirectory
        : besideExecutable;
    if (!await file.exists()) {
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(_template),
      );
    }

    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Configuration root must be a JSON object.');
    }
    final mode = decoded['connectionMode'] ?? 'server';
    if (mode != 'client' && mode != 'server') {
      throw const FormatException('connectionMode must be client or server.');
    }
    final controllerIp = decoded['controllerIp'] ?? '';
    if (controllerIp is! String) {
      throw const FormatException('controllerIp must be a string.');
    }
    return IaiConfig(
      connectionMode: mode as String,
      controllerIp: controllerIp,
      controllerPort: decoded.containsKey('controllerPort')
          ? _int(decoded, 'controllerPort', min: 1, max: 65535)
          : 64516,
      pcIp: _string(decoded, 'pcIp'),
      pcPort: _int(decoded, 'pcPort', min: 1, max: 65535),
      station: _string(decoded, 'station'),
      statusAxes: _string(decoded, 'statusAxes'),
      statusType: _string(decoded, 'statusType'),
      statusInterval: Duration(
        milliseconds: _int(
          decoded,
          'statusIntervalMilliseconds',
          min: 50,
          max: 60000,
        ),
      ),
      socketTimeout: Duration(
        seconds: _int(decoded, 'socketTimeoutSeconds', min: 1, max: 120),
      ),
      servoSettleTime: Duration(
        milliseconds: _int(
          decoded,
          'servoSettleTimeMilliseconds',
          min: 0,
          max: 10000,
        ),
      ),
      speed: _number(decoded, 'speed'),
      acceleration: _int(decoded, 'acceleration', min: 0, max: 65535),
      deceleration: _int(decoded, 'deceleration', min: 0, max: 65535),
      distanceMm: _number(decoded, 'distanceMm'),
      positioningType: _string(decoded, 'positioningType'),
      filePath: file.path,
    );
  }

  static String _string(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! String || value.isEmpty)
      throw FormatException('$key must be a non-empty string.');
    return value;
  }

  static int _int(
    Map<String, dynamic> data,
    String key, {
    required int min,
    required int max,
  }) {
    final value = data[key];
    if (value is! int || value < min || value > max) {
      throw FormatException('$key must be an integer from $min to $max.');
    }
    return value;
  }

  static double _number(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! num || !value.toDouble().isFinite || value < 0) {
      throw FormatException('$key must be a non-negative number.');
    }
    return value.toDouble();
  }
}
