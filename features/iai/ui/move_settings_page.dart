import 'dart:async';

import 'package:material_ui/material_ui.dart' hide Text, SelectableText;
import 'package:mars_camera_app/localization/app_language.dart';

import 'controller_view_model.dart';
import 'communication_log_page.dart';
import 'move_settings_view_model.dart';

/// XYZ移動量と速度を入力する画面。
class MoveSettingsPage extends StatefulWidget {
  const MoveSettingsPage({super.key, required this.controller});

  /// 元画面と同じ接続・ログ・動作監視を共有する。
  final ControllerViewModel controller;

  @override
  State<MoveSettingsPage> createState() => _MoveSettingsPageState();
}

class _MoveSettingsPageState extends State<MoveSettingsPage> {
  late final MoveSettingsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = MoveSettingsViewModel(
      widget.controller,
      widget.controller.config,
    )..addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _viewModel
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  Widget _numberField({
    required String label,
    required String suffix,
    required TextEditingController controller,
    bool decimal = false,
    bool signed = false,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(
        decimal: decimal,
        signed: signed,
      ),
      decoration: InputDecoration(
        label: Text(label),
        suffixText: suffix,
        border: const OutlineInputBorder(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppLanguageScope.of(context);
    final message = _viewModel.message;
    final messageColor = switch (_viewModel.lastSendAccepted) {
      true => Colors.green.shade700,
      false => Theme.of(context).colorScheme.error,
      null => Theme.of(context).colorScheme.onSurfaceVariant,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('XYZ移動設定'),
        leading: IconButton(
          tooltip: translateText('Back'),
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [CommunicationLogAction(controller: widget.controller)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '相対移動量',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    const Text('入力した量だけ、現在位置から移動します。マイナス値も入力できます。'),
                    const SizedBox(height: 16),
                    _numberField(
                      label: 'X軸',
                      suffix: 'mm',
                      controller: _viewModel.xInput,
                      decimal: true,
                      signed: true,
                    ),
                    const SizedBox(height: 12),
                    _numberField(
                      label: 'Y軸',
                      suffix: 'mm',
                      controller: _viewModel.yInput,
                      decimal: true,
                      signed: true,
                    ),
                    const SizedBox(height: 12),
                    _numberField(
                      label: 'Z軸',
                      suffix: 'mm',
                      controller: _viewModel.zInput,
                      decimal: true,
                      signed: true,
                    ),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '動作設定',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    _numberField(
                      label: '速度',
                      suffix: 'mm/s',
                      controller: _viewModel.speedInput,
                    ),
                    const SizedBox(height: 12),
                    _numberField(
                      label: '加速度',
                      suffix: '0.01G',
                      controller: _viewModel.accelerationInput,
                    ),
                    const SizedBox(height: 12),
                    _numberField(
                      label: '減速度',
                      suffix: '0.01G',
                      controller: _viewModel.decelerationInput,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '速度・加速度・減速度は0〜65535。0はコントローラー側のパラメーターを使用します。',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message, style: TextStyle(color: messageColor)),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _viewModel.isSending
                  ? null
                  : () => unawaited(_viewModel.send()),
              icon: _viewModel.isSending
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(_viewModel.isSending ? '送信中...' : 'Send'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back（元の画面へ戻る）'),
            ),
          ],
        ),
      ),
    );
  }
}
