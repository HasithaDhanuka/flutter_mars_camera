import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Text, SelectableText;
import 'package:mars_camera_app/localization/app_language.dart';

import '../../models/camera_frame.dart';
import '../../models/conveyor_measurement.dart';
import '../../services/mars_camera_client.dart';
import 'conveyor_travel_time_panel.dart';

/// Live camera 2 view. Images stay in memory and are never saved here.
class ConveyorSpeedPage extends StatefulWidget {
  const ConveyorSpeedPage({super.key, required this.client});

  final MarsCameraClient client;

  @override
  State<ConveyorSpeedPage> createState() => _ConveyorSpeedPageState();
}

class _ConveyorSpeedPageState extends State<ConveyorSpeedPage> {
  StreamSubscription<CameraFrame>? _subscription;
  Timer? _freshnessTimer;
  CameraFrame? _frame;
  DateTime? _lastReceived;
  DateTime? _lastAnalysisAt;
  ConveyorMeasurement? _lastMeasurement;
  bool _stale = false;

  @override
  void initState() {
    super.initState();
    widget.client.addListener(_connectionChanged);
    _subscription = widget.client.frames.listen(_onFrame);
    widget.client.setConveyorEnabled(true);
    _freshnessTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final stale = _lastReceived == null
          ? _frame != null
          : DateTime.now().difference(_lastReceived!) >
                const Duration(seconds: 2);
      if (mounted && stale != _stale) setState(() => _stale = stale);
    });
  }

  void _connectionChanged() {
    if (!mounted) return;
    setState(() {
      if (!widget.client.connected) {
        _lastReceived = null;
        _lastAnalysisAt = null;
        _lastMeasurement = null;
        _stale = _frame != null;
      }
    });
  }

  void _onFrame(CameraFrame frame) {
    if (!mounted || frame.cameraNumber != 2) return;
    final copy = frame.clone();
    setState(() {
      _frame?.dispose();
      _frame = copy;
      _lastReceived = DateTime.now();
      // Raw camera frames can arrive between analyzed frames.
      // Keep the latest analysis until a newer analysis arrives.
      if (frame.conveyor != null) {
        _lastMeasurement = frame.conveyor;
        _lastAnalysisAt = _lastReceived;
      }
      _stale = false;
    });
  }

  @override
  void dispose() {
    widget.client.setConveyorEnabled(false);
    widget.client.removeListener(_connectionChanged);
    _subscription?.cancel();
    _freshnessTimer?.cancel();
    _frame?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppLanguageScope.of(context);
    final frame = _frame;
    final measurement = frame?.conveyor;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conveyor Speed'),
        actions: [
          TextButton.icon(
            onPressed: widget.client.connected ? _resetConveyor : null,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Reset'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ConveyorTravelTimePanel(
              speedMmS: _travelSpeed,
              usesAverage: _usesAverage,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final image = _image(frame, measurement);
                  final details = _details(
                    _analysisIsFresh ? _lastMeasurement : null,
                  );
                  if (constraints.maxWidth >= 850) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: image),
                        const SizedBox(width: 16),
                        SizedBox(width: 280, child: details),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      Expanded(child: image),
                      const SizedBox(height: 8),
                      SizedBox(height: 220, child: details),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _analysisIsFresh =>
      widget.client.connected &&
      !_stale &&
      _lastAnalysisAt != null &&
      DateTime.now().difference(_lastAnalysisAt!) <= const Duration(seconds: 2);

  double? _positiveMagnitude(double? value) =>
      value != null && value.isFinite && value != 0 ? value.abs() : null;

  bool get _usesAverage =>
      _analysisIsFresh &&
      _lastMeasurement?.error == null &&
      _positiveMagnitude(_lastMeasurement?.averageMmS) != null;

  double? get _travelSpeed {
    if (!_analysisIsFresh || _lastMeasurement?.error != null) return null;
    return _positiveMagnitude(_lastMeasurement?.averageMmS) ??
        _positiveMagnitude(_lastMeasurement?.speedMmS);
  }

  void _resetConveyor() {
    setState(() {
      _lastAnalysisAt = null;
      _lastMeasurement = null;
    });
    widget.client.resetConveyor();
  }

  Widget _image(CameraFrame? frame, ConveyorMeasurement? measurement) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: frame == null
          ? Center(
              child: Text(
                widget.client.connected
                    ? 'カメラ2の画像を待っています'
                    : 'Camera Bridgeに接続してください',
              ),
            )
          : Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: const Color(0xFF050A12),
                  child: RawImage(image: frame.image, fit: BoxFit.contain),
                ),
                if (measurement != null && measurement.corners.isNotEmpty)
                  CustomPaint(
                    painter: _ConveyorOverlay(
                      frame.width,
                      frame.height,
                      measurement,
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _details(ConveyorMeasurement? measurement) {
    String number(double? value, [int digits = 1]) =>
        value?.toStringAsFixed(digits) ?? '—';
    final speed = measurement?.speedMmS;
    final average = measurement?.averageMmS;
    return Card(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('カメラ2', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(
              speed == null ? '— mm/s' : '${number(speed)} mm/s',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Text('${number(speed == null ? null : speed * 0.06, 2)} m/min'),
            const Divider(height: 24),
            if (!widget.client.connected)
              const Text('Bridge未接続')
            else if (_stale)
              const Text('カメラ2の画像受信が停止しています。')
            else if (measurement?.error != null)
              SelectableText('OpenCV処理エラー: ${measurement!.error}')
            else if (measurement == null)
              const Text('計測データを待っています。Bridgeの更新版を使用してください。')
            else if (measurement.corners.isEmpty)
              const Text('四角いワークを検出していません')
            else if (speed == null)
              const Text('ワークを検出しました。次の画像で速度を計算します。')
            else ...[
              Text('移動量  ${number(measurement.deltaPx, 0)} px'),
              Text('移動距離  ${number(measurement.deltaMm, 2)} mm'),
              Text(
                '経過時間  ${number(measurement.dtSeconds == null ? null : measurement.dtSeconds! * 1000, 1)} ms',
              ),
            ],
            const SizedBox(height: 10),
            Text('長辺  ${number(measurement?.longMm)} mm'),
            Text('短辺  ${number(measurement?.shortMm)} mm'),
            Text('平均  ${number(average)} mm/s'),
            Text('計測数  ${measurement?.sampleCount ?? 0}'),
            Text('換算  ${number(measurement?.mmPerPixel, 4)} mm/px'),
            const SizedBox(height: 8),
            const Text('右から左へ移動するワークを計測します。'),
          ],
        ),
      ),
    );
  }
}

class _ConveyorOverlay extends CustomPainter {
  const _ConveyorOverlay(this.width, this.height, this.measurement);

  final int width, height;
  final ConveyorMeasurement measurement;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final scale = math.min(size.width / width, size.height / height);
    final dx = (size.width - width * scale) / 2;
    final dy = (size.height - height * scale) / 2;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);
    canvas.clipRect(Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()));
    final points = measurement.corners;
    final outline = Paint()
      ..color = Colors.greenAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4 / scale;
    if (points.isNotEmpty) {
      final path = Path()..addPolygon(points, true);
      canvas.drawPath(path, outline);
    }
    void line(double x, Color color) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, height.toDouble()),
        Paint()
          ..color = color
          ..strokeWidth = 2 / scale,
      );
    }

    final right = measurement.right;
    final previous = measurement.previousRight;
    if (previous != null) line(previous, Colors.amber);
    if (right != null) line(right, Colors.redAccent);
    if (previous != null && right != null) {
      final y = height * 0.9;
      final paint = Paint()
        ..color = Colors.cyanAccent
        ..strokeWidth = 4 / scale;
      canvas.drawLine(Offset(previous, y), Offset(right, y), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ConveyorOverlay oldDelegate) => true;
}
