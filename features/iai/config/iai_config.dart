import '../models/move_key.dart';

/// アプリ全体で使う接続・動作設定。
class IaiConfig {
  const IaiConfig({
    this.connectionMode = 'server',
    this.controllerIp = '',
    this.controllerPort = 64516,
    this.pcIp = '192.168.0.100',
    this.pcPort = 64611,
    this.station = '99',
    this.statusAxes = '0F',
    this.statusType = '1',
    this.statusInterval = const Duration(milliseconds: 200),
    this.socketTimeout = const Duration(seconds: 2),
    this.servoSettleTime = const Duration(milliseconds: 300),
    this.speed = 200,
    this.acceleration = 0,
    this.deceleration = 0,
    this.distanceMm = 50,
    this.positioningType = '03',
    this.filePath,
  });

  final String connectionMode;
  final String controllerIp;
  final int controllerPort;
  final String pcIp;
  final int pcPort;
  final String station;
  final String statusAxes;
  final String statusType;
  final Duration statusInterval;
  final Duration socketTimeout;
  final Duration servoSettleTime;
  final double speed;
  final int acceleration;
  final int deceleration;
  final double distanceMm;
  final String positioningType;
  final String? filePath;

  Map<String, MoveKey> get moveKeys => const {
    '4': MoveKey(pattern: '01', direction: -1, axis: 'X'),
    '6': MoveKey(pattern: '01', direction: 1, axis: 'X'),
    '2': MoveKey(pattern: '02', direction: -1, axis: 'Y'),
    '8': MoveKey(pattern: '02', direction: 1, axis: 'Y'),
    '3': MoveKey(pattern: '04', direction: -1, axis: 'Z'),
    '9': MoveKey(pattern: '04', direction: 1, axis: 'Z'),
  };
}
