import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' hide Text, SelectableText;
import 'package:mars_camera_app/localization/app_language.dart';
import 'package:flutter/services.dart';

import 'controller_view_model.dart';

/// Shared AppBar action for opening the application's communication log.
class CommunicationLogAction extends StatelessWidget {
  const CommunicationLogAction({super.key, required this.controller});

  final ControllerViewModel controller;

  @override
  Widget build(BuildContext context) {
    AppLanguageScope.of(context);
    return IconButton(
      tooltip: translateText('通信ログ'),
      onPressed: () {
        unawaited(
          Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => CommunicationLogPage(controller: controller),
            ),
          ),
        );
      },
      icon: const Icon(Icons.article_outlined),
    );
  }
}

/// Live shared communication log with text export and clipboard actions.
class CommunicationLogPage extends StatefulWidget {
  const CommunicationLogPage({super.key, required this.controller});

  final ControllerViewModel controller;

  @override
  State<CommunicationLogPage> createState() => _CommunicationLogPageState();
}

class _CommunicationLogPageState extends State<CommunicationLogPage> {
  bool _isExporting = false;

  bool get _supportsSaveDialog =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _suggestedFileName() {
    final now = DateTime.now();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return 'iai_communication_log_${now.year}${twoDigits(now.month)}'
        '${twoDigits(now.day)}_${twoDigits(now.hour)}${twoDigits(now.minute)}'
        '${twoDigits(now.second)}.txt';
  }

  Future<void> _exportLogs() async {
    if (widget.controller.logs.isEmpty || _isExporting) return;
    if (!_supportsSaveDialog) {
      _showMessage('このOSではTXT保存に対応していません。「ログをコピー」を使用してください。');
      return;
    }

    final fileName = _suggestedFileName();
    final text = '${widget.controller.logs.reversed.join('\r\n')}\r\n';
    setState(() => _isExporting = true);
    try {
      final destination = await getSaveLocation(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'Text', extensions: ['txt']),
        ],
        suggestedName: fileName,
        confirmButtonText: translateText('保存'),
      );
      if (!mounted) return;
      if (destination == null) {
        setState(() => _isExporting = false);
        return;
      }

      final file = XFile.fromData(
        Uint8List.fromList(utf8.encode(text)),
        mimeType: 'text/plain',
        name: fileName,
      );
      await file.saveTo(destination.path);
      if (!mounted) return;
      setState(() => _isExporting = false);
      _showMessage('ログを保存しました: ${destination.path}');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      _showMessage('ログ保存に失敗しました: $error');
    }
  }

  Future<void> _copyLogs() async {
    if (widget.controller.logs.isEmpty) return;
    final text = widget.controller.logs.reversed.join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) _showMessage('通信ログをコピーしました');
  }

  @override
  Widget build(BuildContext context) {
    AppLanguageScope.of(context);
    final logs = widget.controller.logs;
    return Scaffold(
      appBar: AppBar(
        title: const Text('通信ログ'),
        actions: [
          Center(child: Text('${logs.length}件')),
          IconButton(
            tooltip: translateText('TXT書き出し'),
            onPressed: logs.isEmpty || _isExporting || !_supportsSaveDialog
                ? null
                : () => unawaited(_exportLogs()),
            icon: _isExporting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_alt),
          ),
          IconButton(
            tooltip: translateText('ログをコピー'),
            onPressed: logs.isEmpty ? null : () => unawaited(_copyLogs()),
            icon: const Icon(Icons.copy),
          ),
          IconButton(
            tooltip: translateText('ログを消去'),
            onPressed: logs.isEmpty ? null : widget.controller.clearLogs,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!_supportsSaveDialog)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('このOSではTXT保存できません。コピー機能を使用してください。'),
              ),
            ),
          Expanded(
            child: logs.isEmpty
                ? const Center(child: Text('ログはまだありません'))
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(12),
                    itemCount: logs.length,
                    itemBuilder: (context, index) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: SelectableText(
                        logs[index],
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontFamily: 'monospace'),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
