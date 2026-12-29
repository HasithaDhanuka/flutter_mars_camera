import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:window_manager/legacy.dart';

import 'localization/app_language.dart';
import 'screens/camera_screen.dart';
import 'services/bridge_process_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows) {
    await windowManager.ensureInitialized();
    await windowManager.setPreventClose(true);
    windowManager.addListener(_AppWindowListener());
  }
  await AppLanguage.instance.load();
  runApp(AppLanguageScope(child: const MarsCameraApp()));
}

class MarsCameraApp extends StatelessWidget {
  const MarsCameraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mars Camera',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF28D7B0),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF08111F),
      ),
      home: const CameraScreen(),
    );
  }
}

class _AppWindowListener extends WindowListener {
  @override
  Future<void> onWindowClose() async {
    await BridgeProcessManager.instance.stop();
    await windowManager.destroy();
  }
}
