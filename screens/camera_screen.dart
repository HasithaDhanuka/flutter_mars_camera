import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../models/camera_frame.dart';
import '../services/image_saver.dart';
import '../services/bridge_process_manager.dart';
import '../services/mars_camera_client.dart';

/// Bridge接続、複数カメラ表示、選択した画像の保存を担当します。
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final MarsCameraClient _client = MarsCameraClient();
  final ImageSaver _imageSaver = ImageSaver();
  final TextEditingController _host = TextEditingController(text: '127.0.0.1');
  final TextEditingController _port = TextEditingController(text: '8765');
  final Map<int, CameraFrame> _latest = <int, CameraFrame>{};

  StreamSubscription<CameraFrame>? _frameSubscription;
  String? _message;
  AppSettings? _settings;
  String? _settingsError;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _client.addListener(_refresh);
    _frameSubscription = _client.frames.listen(_onFrame);
    unawaited(_startBundledBridge());
  }

  Future<void> _startBundledBridge() async {
    final bridge = BridgeProcessManager.instance;
    await bridge.start();
    if (!mounted) return;
    if (bridge.isRunning) {
      await _client.connect(_host.text.trim(), int.parse(_port.text));
    } else if (bridge.errorMessage != null) {
      setState(() => _message = 'Camera Bridge: ${bridge.errorMessage}');
    }
  }

  Future<void> _loadSettings() async {
    try {
      final settings = await AppSettings.load();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _settingsError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _settingsError = error.toString());
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _onFrame(CameraFrame frame) {
    if (!mounted) {
      frame.dispose();
      return;
    }
    setState(() {
      final previous = _latest[frame.cameraIndex];
      _latest[frame.cameraIndex] = frame;
      previous?.dispose();
    });
  }

  Future<void> _toggleConnection() async {
    if (_client.connected || _client.connecting) {
      await _client.disconnect();
      return;
    }
    final host = _host.text.trim();
    final port = int.tryParse(_port.text.trim());
    if (host.isEmpty || port == null || port < 1 || port > 65535) {
      setState(() => _message = 'Enter a valid host and port.');
      return;
    }
    await _client.connect(host, port);
  }

  Future<void> _save(CameraFrame frame) async {
    try {
      final settings = _settings;
      if (settings == null) {
        throw StateError(_settingsError ?? 'App settings are still loading');
      }
      final file = await _imageSaver.save(frame, settings);
      if (mounted) setState(() => _message = 'Saved: ${file.path}');
    } catch (error) {
      if (mounted) {
        setState(() => _message = 'Save failed: $error');
      }
    }
  }

  @override
  void dispose() {
    _frameSubscription?.cancel();
    _client.removeListener(_refresh);
    _client.dispose();
    _host.dispose();
    _port.dispose();
    for (final frame in _latest.values) {
      frame.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cameras = _latest.values.toList()
      ..sort((a, b) => a.cameraNumber.compareTo(b.cameraNumber));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mars Camera'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: _StatusBadge(connected: _client.connected),
          ),
        ],
      ),
      body: Column(
        children: [
          _connectionPanel(),
          if (_settings != null)
            _settingsPanel(_settings!)
          else
            _settingsErrorPanel(),
          if (_message != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: SelectableText(_message!),
              ),
            ),
          Expanded(
            child: cameras.isEmpty
                ? _emptyState()
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 760,
                          mainAxisExtent: 520,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                    itemCount: cameras.length,
                    itemBuilder: (context, index) => _CameraTile(
                      frame: cameras[index],
                      formatLabel: _settings?.formatLabel ?? '---',
                      onSave: _save,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _settingsPanel(AppSettings settings) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Save format: ${settings.formatLabel}   Folder: ${settings.saveDirectory.path}',
          style: const TextStyle(color: Colors.white60),
        ),
      ),
    );
  }

  Widget _settingsErrorPanel() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'app_config.json: ${_settingsError ?? 'Loading settings...'}',
          style: const TextStyle(color: Colors.orangeAccent),
        ),
      ),
    );
  }

  Widget _connectionPanel() {
    return Card(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 220,
              child: TextField(
                controller: _host,
                decoration: const InputDecoration(
                  labelText: 'Bridge host',
                  hintText: '127.0.0.1',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                enabled: !_client.connected && !_client.connecting,
              ),
            ),
            SizedBox(
              width: 110,
              child: TextField(
                controller: _port,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Port',
                  hintText: '8765',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                enabled: !_client.connected && !_client.connecting,
              ),
            ),
            FilledButton.icon(
              onPressed: _client.connecting ? null : _toggleConnection,
              icon: Icon(_client.connected ? Icons.link_off : Icons.link),
              label: Text(_client.connected ? 'Disconnect' : 'Connect'),
            ),
            Text(
              _client.status,
              style: TextStyle(
                color: _client.connected
                    ? Colors.greenAccent
                    : _client.errorMessage != null
                    ? Colors.orangeAccent
                    : Colors.white60,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    final label = _client.connected
        ? 'Connected. Waiting for a PLC-triggered image...'
        : BridgeProcessManager.instance.isStarting
        ? 'Starting the bundled Python Bridge...'
        : 'Waiting for the Python Bridge connection...';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _client.connected ? Icons.sensors : Icons.photo_camera_outlined,
              size: 56,
              color: Colors.tealAccent,
            ),
            const SizedBox(height: 18),
            Text(label, textAlign: TextAlign.center),
            if (_client.errorMessage != null) ...[
              const SizedBox(height: 12),
              SelectableText(
                _client.errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.orangeAccent),
              ),
            ],
            const SizedBox(height: 18),
            const Text(
              'The bundled Bridge starts automatically with this application.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.connected});

  final bool connected;

  @override
  Widget build(BuildContext context) {
    final color = connected ? Colors.greenAccent : Colors.white54;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 8),
        Text(connected ? 'BRIDGE ONLINE' : 'BRIDGE OFFLINE'),
      ],
    );
  }
}

class _CameraTile extends StatelessWidget {
  const _CameraTile({
    required this.frame,
    required this.formatLabel,
    required this.onSave,
  });

  final CameraFrame frame;
  final String formatLabel;
  final ValueChanged<CameraFrame> onSave;

  @override
  Widget build(BuildContext context) {
    final captured = frame.capturedAt.toLocal().toString().split('.').first;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            dense: true,
            title: Text('Camera ${frame.cameraNumber}'),
            subtitle: Text(
              '${frame.width} × ${frame.height}   Frame ${frame.blockId}',
            ),
            trailing: IconButton.filledTonal(
              tooltip: 'Save this image as $formatLabel',
              onPressed: () => onSave(frame),
              icon: const Icon(Icons.save_alt),
            ),
          ),
          Expanded(
            child: ColoredBox(
              color: const Color(0xFF050A12),
              child: RawImage(
                image: frame.image,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.low,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              'Captured: $captured',
              style: const TextStyle(color: Colors.white60),
            ),
          ),
        ],
      ),
    );
  }
}
