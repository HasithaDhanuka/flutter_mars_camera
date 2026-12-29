import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;

class AppFiles {
  static File config(String name, {String? overrideVariable}) {
    final override = overrideVariable == null
        ? null
        : Platform.environment[overrideVariable];
    if (override != null && override.trim().isNotEmpty)
      return File(override.trim()).absolute;
    final besideExecutable = File(
      '${File(Platform.resolvedExecutable).parent.path}${Platform.pathSeparator}$name',
    );
    if (besideExecutable.existsSync()) return besideExecutable;
    if (kDebugMode && File('pubspec.yaml').existsSync())
      return File(name).absolute;
    return besideExecutable;
  }
}
