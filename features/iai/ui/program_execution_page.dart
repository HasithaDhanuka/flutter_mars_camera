import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' hide Text, SelectableText;
import 'package:mars_camera_app/localization/app_language.dart';
import 'package:flutter/services.dart';

import '../models/program_status.dart';
import 'communication_log_page.dart';
import 'controller_view_model.dart';

/// ロボットに登録済みのPRG No.を実行する画面。
class ProgramExecutionPage extends StatefulWidget {
  const ProgramExecutionPage({super.key, required this.controller});

  /// メイン画面と接続・通信ログを共有する。
  final ControllerViewModel controller;

  @override
  State<ProgramExecutionPage> createState() => _ProgramExecutionPageState();
}

class _ProgramExecutionPageState extends State<ProgramExecutionPage> {
  final _programNumberController = TextEditingController();
  bool _isSending = false;
  bool _isCheckingStatus = false;
  bool _isExportingLogs = false;
  bool _programStarted = false;
  int? _acceptedProgramNumber;
  DateTime? _programAcceptedAt;
  String? _programStatusMessage;
  Timer? _programStatusTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _programStatusTimer?.cancel();
    widget.controller.removeListener(_refresh);
    _programNumberController.dispose();
    super.dispose();
  }

  Future<void> _confirmAndRun() async {
    final programNumber = int.tryParse(_programNumberController.text.trim());
    if (programNumber == null || programNumber < 1 || programNumber > 255) {
      _showMessage('PRG No.は1〜255で入力してください');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('プログラム実行の確認'),
        content: Text(
          'PRG No. $programNumber を実行します。\n'
          'ロボットが動作する可能性があります。周囲の安全を確認してください。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('キャンセル'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.play_arrow),
            label: const Text('実行'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSending = true);
    final accepted = await widget.controller.runProgram(programNumber);
    if (!mounted) return;
    setState(() => _isSending = false);
    if (accepted) {
      _stopProgramStatusPolling();
      setState(() {
        _acceptedProgramNumber = programNumber;
        _programAcceptedAt = DateTime.now();
        _programStarted = false;
        _programStatusMessage = '実行指令を受け付けました。プログラム開始を確認しています…';
      });
      _startProgramStatusPolling(programNumber);
    }
    _showMessage(
      accepted
          ? 'PRG No. $programNumber の実行指令を送信しました。詳細は通信ログを確認してください。'
          : '実行指令を確認できませんでした。接続状態と通信ログを確認してください。',
    );
  }

  void _startProgramStatusPolling(int programNumber) {
    _stopProgramStatusPolling();
    _programStatusTimer = Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => unawaited(_checkProgramStatus(programNumber)),
    );
    unawaited(_checkProgramStatus(programNumber));
  }

  void _stopProgramStatusPolling() {
    _programStatusTimer?.cancel();
    _programStatusTimer = null;
  }

  Future<void> _checkProgramStatus([int? requestedProgramNumber]) async {
    if (_isCheckingStatus) return;
    final programNumber =
        requestedProgramNumber ??
        int.tryParse(_programNumberController.text.trim());
    if (programNumber == null || programNumber < 1 || programNumber > 255) {
      _showMessage('PRG No.は1〜255で入力してください');
      return;
    }

    setState(() => _isCheckingStatus = true);
    final status = await widget.controller.queryProgramStatus(programNumber);
    if (!mounted) return;
    setState(() => _isCheckingStatus = false);
    if (status == null) {
      setState(() => _programStatusMessage = '実行状態を取得できませんでした。通信ログを確認してください。');
      return;
    }
    _applyProgramStatus(status);
  }

  void _applyProgramStatus(ProgramStatus status) {
    if (status.errorCode != 0) {
      _stopProgramStatusPolling();
      setState(() {
        _programStatusMessage =
            'プログラムエラー: ${status.errorCode} '
            '(発生ステップ ${status.errorStepNumber})';
      });
      return;
    }

    if (status.isStarted) {
      setState(() {
        _programStarted = true;
        _acceptedProgramNumber = status.programNumber;
        _programStatusMessage = status.stepNumber == 0
            ? 'PRG No. ${status.programNumber} 実行中'
            : 'PRG No. ${status.programNumber} 実行中（ステップ ${status.stepNumber}）';
      });
      if (_programStatusTimer == null) {
        _programAcceptedAt = DateTime.now();
        _startProgramStatusPolling(status.programNumber);
      }
      return;
    }

    if (_programStarted && _acceptedProgramNumber == status.programNumber) {
      _stopProgramStatusPolling();
      setState(() {
        _programStatusMessage = 'PRG No. ${status.programNumber} の終了を確認しました';
      });
      return;
    }

    final acceptedAt = _programAcceptedAt;
    if (_acceptedProgramNumber == status.programNumber && acceptedAt != null) {
      if (DateTime.now().difference(acceptedAt) >= const Duration(seconds: 5)) {
        _stopProgramStatusPolling();
        setState(() {
          _programStatusMessage =
              '開始を確認できません。未開始、または開始後すぐ終了した可能性があります。'
              '「実行状態を確認」で再確認してください。';
        });
      } else {
        setState(
          () => _programStatusMessage = 'PRG No. ${status.programNumber} 開始待ち…',
        );
      }
      return;
    }

    setState(() {
      _programStatusMessage = 'PRG No. ${status.programNumber} は未開始です';
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  bool get _supportsSaveDialog =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.macOS);

  String _suggestedLogFileName() {
    final now = DateTime.now();
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return 'program_log_${now.year}${twoDigits(now.month)}${twoDigits(now.day)}_'
        '${twoDigits(now.hour)}${twoDigits(now.minute)}${twoDigits(now.second)}.txt';
  }

  Future<void> _exportLogs() async {
    if (widget.controller.logs.isEmpty || _isExportingLogs) return;
    if (!_supportsSaveDialog) {
      _showMessage('このOSではファイル保存に対応していません。「ログをコピー」を使用してください。');
      return;
    }

    final suggestedName = _suggestedLogFileName();
    final text = '${widget.controller.logs.reversed.join('\r\n')}\r\n';
    setState(() => _isExportingLogs = true);
    try {
      final destination = await getSaveLocation(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'Text', extensions: ['txt']),
        ],
        suggestedName: suggestedName,
        confirmButtonText: translateText('保存'),
      );
      if (!mounted) return;
      if (destination == null) {
        setState(() => _isExportingLogs = false);
        return;
      }

      final file = XFile.fromData(
        Uint8List.fromList(utf8.encode(text)),
        mimeType: 'text/plain',
        name: suggestedName,
      );
      await file.saveTo(destination.path);
      if (!mounted) return;
      setState(() => _isExportingLogs = false);
      _showMessage('ログをテキストファイルに保存しました: ${destination.path}');
    } catch (error) {
      if (!mounted) return;
      setState(() => _isExportingLogs = false);
      _showMessage('ログの保存に失敗しました: $error');
    }
  }

  Future<void> _copyLogs() async {
    if (widget.controller.logs.isEmpty) return;
    final text = widget.controller.logs.reversed.join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) _showMessage('通信ログをクリップボードにコピーしました');
  }

  @override
  Widget build(BuildContext context) {
    AppLanguageScope.of(context);
    final connected = widget.controller.isConnected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PRG No.実行'),
        actions: [CommunicationLogAction(controller: widget.controller)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        connected ? Icons.link : Icons.link_off,
                        color: connected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '接続状態: ${widget.controller.connectionStatus}',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _programNumberController,
                enabled: !_isSending,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  label: Text('PRG No.'),
                  hint: Text('1〜255'),
                  border: OutlineInputBorder(),
                  helper: Text('ロボットに登録済みのプログラム番号'),
                ),
                onSubmitted: connected && !_isSending
                    ? (_) => unawaited(_confirmAndRun())
                    : null,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: connected && !_isSending
                    ? () => unawaited(_confirmAndRun())
                    : null,
                icon: _isSending
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_arrow),
                label: Text(_isSending ? '送信中...' : 'プログラム実行'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: connected && !_isCheckingStatus
                    ? () => unawaited(_checkProgramStatus())
                    : null,
                icon: _isCheckingStatus
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: Text(_isCheckingStatus ? '確認中...' : '実行状態を確認'),
              ),
              if (_programStatusMessage != null) ...[
                const SizedBox(height: 8),
                Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _programStatusMessage!,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                '状態はIAI Protocol Bの213Hで取得します。実行指令後は自動確認し、'
                '必要なときは「実行状態を確認」を押してください。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Text(
                '実行にはTCP接続が必要です。コントローラー側の運転モードと'
                'IAI Protocol B実行チャンネル設定も確認してください。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            '通信ログ',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const Spacer(),
                          Text('${widget.controller.logs.length}件'),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: translateText('TXT書き出し'),
                            onPressed:
                                widget.controller.logs.isEmpty ||
                                    _isExportingLogs ||
                                    !_supportsSaveDialog
                                ? null
                                : () => unawaited(_exportLogs()),
                            icon: _isExportingLogs
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_alt),
                          ),
                          IconButton(
                            tooltip: translateText('ログをコピー'),
                            onPressed: widget.controller.logs.isEmpty
                                ? null
                                : () => unawaited(_copyLogs()),
                            icon: const Icon(Icons.copy),
                          ),
                          IconButton(
                            tooltip: translateText('消去'),
                            onPressed: widget.controller.logs.isEmpty
                                ? null
                                : widget.controller.clearLogs,
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 280,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: widget.controller.logs.isEmpty
                              ? const Center(child: Text('ログはまだありません'))
                              : ListView.builder(
                                  reverse: true,
                                  itemCount: widget.controller.logs.length,
                                  itemBuilder: (context, index) => Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    child: SelectableText(
                                      widget.controller.logs[index],
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(fontFamily: 'monospace'),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _supportsSaveDialog
                            ? 'TXTはUTF-8で保存します。ログは古い順に書き出します。'
                            : 'このOSではTXT保存できません。「ログをコピー」を使用してください。',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
