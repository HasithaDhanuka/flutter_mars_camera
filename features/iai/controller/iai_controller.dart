import '../communication/iai_tcp_client.dart';
import '../config/iai_config.dart';
import '../models/io_point.dart';
import '../models/move_key.dart';
import '../models/move_settings.dart';
import '../models/position_data.dart';
import '../models/program_status.dart';

/// IAI Protocol Bのコマンド生成とロボット状態の解釈を担当する。
class IaiController {
  IaiController(this.config, this.client, {required this.onLog});

  final IaiConfig config;
  final IaiTcpClient client;
  final void Function(String message) onLog;

  bool monitoring = false;
  bool motionStarted = false;
  DateTime? _motionCommandTime;
  DateTime? _lastStatusCheck;

  static String relativeDistanceToHex(double mm) {
    final units = (mm * 1000).round();
    if (units < -0x80000000 || units > 0x7FFFFFFF) {
      throw RangeError('移動距離が範囲外です');
    }
    return (units & 0xFFFFFFFF).toRadixString(16).padLeft(8, '0').toUpperCase();
  }

  Future<List<int>?> queryStatus() async {
    final body =
        '!${config.station}2A1${config.statusAxes}${config.statusType}';
    final response = await client.sendCommand(body);
    if (response == null) return null;

    try {
      final line = response.trimRight();
      if (!line.startsWith('#${config.station}2A1')) {
        onLog('2A1H以外の応答です');
        return null;
      }
      if (line.length < 16) {
        onLog('2A1H応答データが不足しています');
        return null;
      }

      final payload = line.substring(0, line.length - 2);
      final pattern = int.parse(payload.substring(12, 14), radix: 16);
      final expected = int.parse(config.statusAxes, radix: 16);
      if (pattern != expected) {
        onLog(
          '軸パターン不一致: 要求=${expected.toRadixString(16)}, '
          '応答=${pattern.toRadixString(16)}',
        );
        return null;
      }

      final axisCount = pattern.toRadixString(2).replaceAll('0', '').length;
      final statuses = <int>[];
      for (var index = 0; index < axisCount; index++) {
        final start = 14 + index * 16;
        if (payload.length < start + 2) {
          onLog('軸状態データが不足しています');
          return null;
        }
        statuses.add(int.parse(payload.substring(start, start + 2), radix: 16));
      }
      return statuses;
    } on FormatException catch (error) {
      onLog('状態解析エラー: $error');
      return null;
    } on RangeError catch (error) {
      onLog('状態解析エラー: $error');
      return null;
    }
  }

  Future<bool> checkServo(bool desiredOn) async {
    final statuses = await queryStatus();
    if (statuses == null) {
      onLog('サーボ状態を確認できません');
      return false;
    }

    final servoStates = statuses.map((status) => (status & 0x08) != 0).toList();
    onLog('各軸サーボ状態: $servoStates');
    if (servoStates.every((state) => state == desiredOn)) {
      onLog('サーボ状態: ${desiredOn ? 'ON確認' : 'OFF確認'}');
      return true;
    }
    onLog('要求したサーボ状態と一致しません');
    return false;
  }

  Future<void> servoCommand(bool turnOn) async {
    final operation = turnOn ? '1' : '0';
    final body = '!${config.station}232${config.statusAxes}$operation';
    final result = await client.sendCommand(body);
    if (result == null) {
      onLog('サーボ指令の応答を確認できません');
      return;
    }

    onLog('サーボ指令を送信しました。実際の状態を確認します。');
    await Future<void>.delayed(config.servoSettleTime);
    await checkServo(turnOn);
  }

  /// 指定したプログラムNo.を実行する（Protocol B: 253H）。
  Future<bool> runProgram(int programNumber) async {
    if (programNumber < 1 || programNumber > 255) {
      onLog('プログラムNo.は1〜255で指定してください');
      return false;
    }

    final programField = programNumber
        .toRadixString(16)
        .padLeft(2, '0')
        .toUpperCase();
    final body = '!${config.station}253$programField';
    onLog('プログラムNo. $programNumber を実行します');
    final response = await client.sendCommand(body);
    if (response == null) {
      onLog('プログラム実行指令を確認できません');
      return false;
    }

    if (!response.startsWith('#${config.station}253')) {
      onLog('プログラム実行応答の伝文IDが一致しません');
      return false;
    }

    onLog('プログラムNo. $programNumber の実行指令を受け付けました');
    return true;
  }

  /// Protocol Bの213Hで、プログラムの開始状態・ステップ・エラーを読む。
  Future<ProgramStatus?> queryProgramStatus(int programNumber) async {
    if (programNumber < 1 || programNumber > 255) {
      onLog('プログラムNo.は1〜255で指定してください');
      return null;
    }

    final programField = programNumber
        .toRadixString(16)
        .padLeft(2, '0')
        .toUpperCase();
    final body = '!${config.station}213$programField';
    final response = await client.sendCommand(body);
    if (response == null) return null;

    try {
      final line = response.trimRight();
      if (!line.startsWith('#${config.station}213')) {
        onLog('プログラム状態応答の伝文IDが一致しません');
        return null;
      }
      if (line.length != 22) {
        onLog('プログラム状態応答のデータ長が不正です: ${line.length}文字');
        return null;
      }

      final responseProgram = int.parse(line.substring(6, 8), radix: 16);
      if (responseProgram != programNumber) {
        onLog('プログラム状態応答のプログラムNo.が一致しません');
        return null;
      }
      final flags = int.parse(line.substring(8, 9), radix: 16);
      final status = ProgramStatus(
        programNumber: responseProgram,
        isStarted: (flags & 0x01) != 0,
        stepNumber: int.parse(line.substring(9, 13), radix: 16),
        errorCode: int.parse(line.substring(13, 16), radix: 16),
        errorStepNumber: int.parse(line.substring(16, 20), radix: 16),
      );
      onLog(
        'PRG No. $programNumber 状態: ${status.isStarted ? '開始済み' : '未開始'}, '
        'ステップ=${status.stepNumber}, エラー=${status.errorCode}, '
        'エラー発生ステップ=${status.errorStepNumber}',
      );
      return status;
    } on FormatException catch (error) {
      onLog('プログラム状態応答の解析エラー: $error');
      return null;
    } on RangeError catch (error) {
      onLog('プログラム状態応答の解析エラー: $error');
      return null;
    }
  }

  /// Protocol Bの20BH/20CHで、指定範囲の入力または出力状態を読む。
  Future<List<IoPoint>?> queryIoPorts({
    required bool inputs,
    required int startPort,
    required int portCount,
  }) async {
    if (startPort < 0 || startPort > 0xFFFF) {
      onLog('I/O開始ポートは0〜65535で指定してください');
      return null;
    }
    if (portCount < 8 || portCount > 256 || portCount % 8 != 0) {
      onLog('I/O読取り数は8〜256の8点単位で指定してください');
      return null;
    }

    final messageId = inputs ? '20B' : '20C';
    final kind = inputs ? '入力' : '出力';
    final body =
        '!${config.station}$messageId'
        '${_hex4(startPort)}${_hex4(portCount)}';
    onLog('$kindポート状態を読取ります: $startPort〜${startPort + portCount - 1}');
    final response = await client.sendCommand(body);
    if (response == null) return null;

    try {
      final line = response.trimRight();
      if (!line.startsWith('#${config.station}$messageId')) {
        onLog('$kindポート読取り応答の伝文IDが一致しません');
        return null;
      }
      final expectedLength = 16 + (portCount ~/ 8) * 2;
      if (line.length != expectedLength) {
        onLog('$kindポート読取り応答のデータ長が不正です: ${line.length}文字');
        return null;
      }

      final responseStart = int.parse(line.substring(6, 10), radix: 16);
      final responseCount = int.parse(line.substring(10, 14), radix: 16);
      if (responseStart != startPort || responseCount != portCount) {
        onLog('$kindポート読取り応答の開始番号または点数が一致しません');
        return null;
      }

      final points = <IoPoint>[];
      for (var byteIndex = 0; byteIndex < portCount ~/ 8; byteIndex++) {
        final byteStart = 14 + byteIndex * 2;
        final byteValue = int.parse(
          line.substring(byteStart, byteStart + 2),
          radix: 16,
        );
        for (var bitIndex = 0; bitIndex < 8; bitIndex++) {
          points.add(
            IoPoint(
              portNumber: startPort + byteIndex * 8 + bitIndex,
              isOn: (byteValue & (1 << bitIndex)) != 0,
            ),
          );
        }
      }
      return points;
    } on FormatException catch (error) {
      onLog('$kindポート応答の解析エラー: $error');
      return null;
    } on RangeError catch (error) {
      onLog('$kindポート応答の解析エラー: $error');
      return null;
    }
  }

  /// Protocol Bの24AHで、出力ポート1点の状態を変更する。
  Future<bool> setOutputPort(int portNumber, {required bool turnOn}) async {
    if (portNumber < 0 || portNumber > 0xFFFF) {
      onLog('出力ポートは0〜65535で指定してください');
      return false;
    }

    final body =
        '!${config.station}24A${_hex4(portNumber)}${turnOn ? '1' : '0'}';
    onLog('出力ポート $portNumber を${turnOn ? 'ON' : 'OFF'}にします');
    final response = await client.sendCommand(body);
    if (response == null) return false;
    if (!response.startsWith('#${config.station}24A')) {
      onLog('出力ポート変更応答の伝文IDが一致しません');
      return false;
    }
    onLog('出力ポート $portNumber の変更指令を受け付けました');
    return true;
  }

  /// Protocol Bの20DHでGlobal Flag（MSEL: 600〜899）を1点読む。
  Future<bool?> queryGlobalFlag(int flagNumber) async {
    if (flagNumber < 600 || flagNumber > 899) {
      onLog('MSELのGlobal Flag番号は600〜899で指定してください');
      return null;
    }

    // Flag Queryはカテゴリ先頭番号+8点単位で開始する必要がある。
    final startFlag = 600 + ((flagNumber - 600) ~/ 8) * 8;
    final flagCount = (900 - startFlag < 8) ? 900 - startFlag : 8;
    final body =
        '!${config.station}20D00${_hex4(startFlag)}${_hex4(flagCount)}';
    onLog('Global Flag $flagNumber を読取ります');
    final response = await client.sendCommand(body);
    if (response == null) return null;

    try {
      final line = response.trimRight();
      final expectedLength = 18 + ((flagCount + 7) ~/ 8) * 2;
      if (!line.startsWith('#${config.station}20D00')) {
        onLog('Global Flag読取り応答の伝文IDが一致しません');
        return null;
      }
      if (line.length != expectedLength) {
        onLog('Global Flag読取り応答のデータ長が不正です: ${line.length}文字');
        return null;
      }

      final responseStart = int.parse(line.substring(8, 12), radix: 16);
      final responseCount = int.parse(line.substring(12, 16), radix: 16);
      if (responseStart != startFlag || responseCount != flagCount) {
        onLog('Global Flag読取り応答の番号または点数が一致しません');
        return null;
      }
      final dataByte = int.parse(line.substring(16, 18), radix: 16);
      final bitIndex = flagNumber - startFlag;
      final isOn = (dataByte & (1 << bitIndex)) != 0;
      onLog('Global Flag $flagNumber = ${isOn ? 'ON' : 'OFF'}');
      return isOn;
    } on FormatException catch (error) {
      onLog('Global Flag応答の解析エラー: $error');
      return null;
    } on RangeError catch (error) {
      onLog('Global Flag応答の解析エラー: $error');
      return null;
    }
  }

  /// Protocol Bの24BHでGlobal Flagの状態を変更する。
  Future<bool> setGlobalFlag(int flagNumber, {required bool turnOn}) async {
    if (flagNumber < 600 || flagNumber > 899) {
      onLog('MSELのGlobal Flag番号は600〜899で指定してください');
      return false;
    }

    final body =
        '!${config.station}24B00${_hex4(flagNumber)}${turnOn ? '1' : '0'}';
    onLog('Global Flag $flagNumber を${turnOn ? 'ON' : 'OFF'}にします');
    final response = await client.sendCommand(body);
    if (response == null) return false;
    if (!response.startsWith('#${config.station}24B')) {
      onLog('Global Flag変更応答の伝文IDが一致しません');
      return false;
    }
    onLog('Global Flag $flagNumber の変更指令を受け付けました');
    return true;
  }

  /// Protocol Bの21FHで、MSEL-PCX4の位置データを1件読み取る。
  Future<PositionData?> queryPositionData(int positionNumber) async {
    if (positionNumber < 1 || positionNumber > 0xFFFF) {
      onLog('位置データ番号は1〜65535で指定してください');
      return null;
    }

    final body = '!${config.station}21F${_hex4(positionNumber)}0001';
    onLog('位置データ $positionNumber を読み取ります');
    final response = await client.sendCommand(body);
    if (response == null) return null;

    try {
      final line = response.trimRight();
      if (!line.startsWith('#${config.station}21F')) {
        onLog('位置データ読取り応答の伝文IDが一致しません');
        return null;
      }
      if (line.length < 30 || line.substring(6, 10) != '0001') {
        onLog('位置データ読取り応答の件数またはデータ長が不正です');
        return null;
      }
      final record = line.substring(10, line.length - 2);
      if (record.length < 18) {
        onLog('位置データ読取り応答のレコードが短すぎます');
        return null;
      }
      final number = int.parse(record.substring(0, 4), radix: 16);
      final axisPattern = int.parse(record.substring(4, 6), radix: 16);
      final axisCount = _axisCount(axisPattern);
      if (number != positionNumber || axisPattern == 0 || axisPattern > 0x0F) {
        onLog('位置番号または軸パターンが不正です');
        return null;
      }
      if (record.length != 18 + axisCount * 8 ||
          line.length != 30 + axisCount * 8) {
        onLog('位置データ読取り応答の件数またはデータ長が不正です');
        return null;
      }

      final coordinates = <double>[0, 0, 0, 0];
      var coordinateOffset = 18;
      for (var axis = 0; axis < 4; axis++) {
        if ((axisPattern & (1 << axis)) == 0) continue;
        coordinates[axis] = PositionData.decodeCoordinate(
          record.substring(coordinateOffset, coordinateOffset + 8),
        );
        coordinateOffset += 8;
      }

      return PositionData(
        number: number,
        axisPattern: axisPattern,
        acceleration: int.parse(record.substring(6, 10), radix: 16),
        deceleration: int.parse(record.substring(10, 14), radix: 16),
        speed: int.parse(record.substring(14, 18), radix: 16),
        xMm: coordinates[0],
        yMm: coordinates[1],
        zMm: coordinates[2],
        rMm: coordinates[3],
      );
    } on FormatException catch (error) {
      onLog('位置データ応答の解析エラー: $error');
      return null;
    } on RangeError catch (error) {
      onLog('位置データ応答の解析エラー: $error');
      return null;
    }
  }

  /// Protocol Bの26DHで、MSEL-PCX4の位置データ1件を書き換える。
  Future<bool> setPositionData(PositionData position) async {
    if (position.number < 1 || position.number > 0xFFFF) {
      onLog('位置データ番号は1〜65535で指定してください');
      return false;
    }
    try {
      final body =
          '!${config.station}26D0001'
          '${_hex4(position.number)}${position.axisPattern.toRadixString(16).padLeft(2, '0').toUpperCase()}'
          '${_hex4(position.acceleration)}'
          '${_hex4(position.deceleration)}'
          '${_hex4(position.speed)}'
          '${_encodeActiveCoordinates(position)}';
      if (position.axisPattern == 0 || position.axisPattern > 0x0F) {
        onLog('位置データの軸パターンが不正です');
        return false;
      }
      onLog('位置データ ${position.number} を更新します');
      final response = await client.sendCommand(body);
      if (response == null) return false;
      final line = response.trimRight();
      if (!line.startsWith('#${config.station}26D') ||
          line.length != 12 ||
          line.substring(6, 10) != '0001') {
        onLog('位置データ更新応答が不正です');
        return false;
      }
      onLog('位置データ ${position.number} の更新指令を受け付けました');
      return true;
    } on FormatException catch (error) {
      onLog('位置データ入力エラー: $error');
      return false;
    } on RangeError catch (error) {
      onLog('位置データ入力エラー: $error');
      return false;
    }
  }

  Future<void> moveRelative(MoveKey move) async {
    if (monitoring) {
      onLog('前の移動を監視中です。新しい指令は受け付けません。');
      return;
    }

    final distance = config.distanceMm * move.direction;
    final distanceField = relativeDistanceToHex(distance);
    final body =
        '!${config.station}2D5${move.pattern}'
        '${config.acceleration.toRadixString(16).padLeft(4, '0').toUpperCase()}'
        '${config.deceleration.toRadixString(16).padLeft(4, '0').toUpperCase()}'
        '${config.speed.toInt().toRadixString(16).padLeft(4, '0').toUpperCase()}'
        '${config.positioningType}$distanceField';

    onLog('${move.axis}軸 相対移動: ${distance.toStringAsFixed(3)} mm');
    final result = await client.sendCommand(body);
    if (result == null) {
      onLog('移動指令が確認できません');
      return;
    }

    monitoring = true;
    motionStarted = false;
    _motionCommandTime = DateTime.now();
    _lastStatusCheck = null;
    onLog('状態: 指令送信済み。軸状態を確認します。');
  }

  /// XYZの相対移動量を1つの2D5Hコマンドで送る。
  Future<bool> moveRelativeCoordinates(MoveSettings settings) async {
    if (monitoring) {
      onLog('前の移動を監視中です。新しい指令は受け付けません。');
      return false;
    }

    final x = relativeDistanceToHex(settings.xMm);
    final y = relativeDistanceToHex(settings.yMm);
    final z = relativeDistanceToHex(settings.zMm);
    final body =
        '!${config.station}2D5'
        '07' // X=01、Y=02、Z=04を同時に指定
        '${_hex4(settings.acceleration)}'
        '${_hex4(settings.deceleration)}'
        '${_hex4(settings.speed)}'
        '${config.positioningType}'
        '$x$y$z';

    onLog(
      'XYZ相対移動: X=${settings.xMm} mm, Y=${settings.yMm} mm, '
      'Z=${settings.zMm} mm / 速度=${settings.speed}',
    );
    final result = await client.sendCommand(body);
    if (result == null) {
      onLog('XYZ移動指令を確認できません');
      return false;
    }

    monitoring = true;
    motionStarted = false;
    _motionCommandTime = DateTime.now();
    _lastStatusCheck = null;
    onLog('状態: XYZ移動指令を送信しました。軸状態を確認します。');
    return true;
  }

  String _hex4(int value) {
    if (value < 0 || value > 0xFFFF) {
      throw RangeError('速度・加速度・減速度は0〜65535で指定してください');
    }
    return value.toRadixString(16).padLeft(4, '0').toUpperCase();
  }

  int _axisCount(int pattern) {
    var value = pattern & 0x0F;
    var count = 0;
    while (value != 0) {
      count += value & 1;
      value >>= 1;
    }
    return count;
  }

  String _encodeActiveCoordinates(PositionData position) {
    final coordinates = [position.xMm, position.yMm, position.zMm, position.rMm];
    final buffer = StringBuffer();
    for (var axis = 0; axis < 4; axis++) {
      if ((position.axisPattern & (1 << axis)) != 0) {
        buffer.write(PositionData.encodeCoordinate(coordinates[axis]));
      }
    }
    return buffer.toString();
  }

  Future<void> updateMotionStatus() async {
    if (!monitoring) return;
    final now = DateTime.now();
    if (_lastStatusCheck != null &&
        now.difference(_lastStatusCheck!) < config.statusInterval) {
      return;
    }
    _lastStatusCheck = now;

    final statuses = await queryStatus();
    if (statuses == null) {
      onLog('状態取得エラー。完了とは判断しません。');
      return;
    }

    final busy = statuses.any((status) => (status & 0x01) != 0);
    final complete = statuses.every((status) => (status & 0x10) != 0);
    final pushError = statuses.any((status) => (status & 0x20) != 0);
    if (pushError) {
      onLog('状態: 押付け異常');
      monitoring = false;
      return;
    }
    if (busy) {
      motionStarted = true;
      onLog('状態: 軸使用中（移動中またはサーボ切替中）');
      return;
    }
    if (motionStarted && complete) {
      onLog('状態: 正常完了');
      monitoring = false;
      return;
    }
    if (motionStarted) {
      onLog('停止しましたが、正常完了を確認できません');
      monitoring = false;
      return;
    }

    if (now.difference(_motionCommandTime!) > const Duration(seconds: 3)) {
      onLog('動作開始を確認できません。応答と軸設定を確認してください。');
      _motionCommandTime = now;
    }
  }
}
