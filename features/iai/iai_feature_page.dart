import 'dart:async';

import 'package:material_ui/material_ui.dart' hide Text, SelectableText;
import 'package:mars_camera_app/localization/app_language.dart';

import 'config/iai_config_file.dart';
import 'ui/communication_log_page.dart';
import 'ui/controller_page.dart';
import 'ui/controller_view_model.dart';
import 'ui/global_flag_page.dart';
import 'ui/io_control_page.dart';
import 'ui/move_settings_page.dart';
import 'ui/position_update_page.dart';
import 'ui/program_execution_page.dart';

/// Opens the IAI screens using one shared controller connection.
class IaiFeaturePage extends StatefulWidget {
  const IaiFeaturePage({super.key});

  @override
  State<IaiFeaturePage> createState() => _IaiFeaturePageState();
}

class _IaiFeaturePageState extends State<IaiFeaturePage> {
  ControllerViewModel? _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_loadConfig());
  }

  Future<void> _loadConfig() async {
    try {
      final config = await IaiConfigFile.loadOrCreate();
      if (!mounted) return;
      final controller = ControllerViewModel(config: config)
        ..addListener(_refresh);
      setState(() {
        _controller = controller;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller
      ?..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppLanguageScope.of(context);
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(title: const Text('Feature')),
      body: controller == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SelectableText('IAI設定を読み込めませんでした。\n$_error'),
                          const SizedBox(height: 12),
                          FilledButton(
                            onPressed: () {
                              setState(() => _error = null);
                              unawaited(_loadConfig());
                            },
                            child: const Text('再読み込み'),
                          ),
                        ],
                      ),
                    ),
            )
          : _menu(context, controller),
    );
  }

  Widget _menu(BuildContext context, ControllerViewModel controller) {
    final destinations = <_IaiDestination>[
      _IaiDestination(
        'ロボット制御',
        Icons.precision_manufacturing,
        () => ControllerPage(controller: controller),
      ),
      _IaiDestination(
        '移動量・速度の設定',
        Icons.tune,
        () => MoveSettingsPage(controller: controller),
      ),
      _IaiDestination(
        'PRG No.実行',
        Icons.list_alt,
        () => ProgramExecutionPage(controller: controller),
      ),
      _IaiDestination(
        'I/O Control',
        Icons.electrical_services,
        () => IoControlPage(controller: controller),
      ),
      _IaiDestination(
        'Global Flag',
        Icons.flag,
        () => GlobalFlagPage(controller: controller),
      ),
      _IaiDestination(
        'Position Update',
        Icons.edit_location_alt,
        () => PositionUpdatePage(controller: controller),
      ),
      _IaiDestination(
        '通信ログ',
        Icons.article_outlined,
        () => CommunicationLogPage(controller: controller),
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'IAI SCARA Robot',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text('接続状態: ${controller.connectionStatus}'),
        const SizedBox(height: 16),
        for (final destination in destinations)
          Card(
            child: ListTile(
              leading: Icon(destination.icon),
              title: Text(destination.title),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(builder: (_) => destination.build()),
              ),
            ),
          ),
      ],
    );
  }
}

class _IaiDestination {
  const _IaiDestination(this.title, this.icon, this.build);
  final String title;
  final IconData icon;
  final Widget Function() build;
}
