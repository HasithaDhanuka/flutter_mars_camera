import 'dart:convert';
import 'dart:io';

enum SavedImageFormat { png, jpg, bmp }

class AppSettings {
  const AppSettings({
    required this.imageFormat,
    required this.saveDirectory,
    required this.jpegQuality,
    required this.configFile,
  });

  final SavedImageFormat imageFormat;
  final Directory saveDirectory;
  final int jpegQuality;
  final File configFile;

  String get extension => switch (imageFormat) {
    SavedImageFormat.png => 'png',
    SavedImageFormat.jpg => 'jpg',
    SavedImageFormat.bmp => 'bmp',
  };

  String get formatLabel => extension.toUpperCase();

  static Future<AppSettings> load() async {
    final overridePath = Platform.environment['MARS_CAMERA_CONFIG'];
    final executableConfig = File(
      '${File(Platform.resolvedExecutable).parent.path}${Platform.pathSeparator}app_config.json',
    );
    final currentDirectoryConfig = File(
      '${Directory.current.path}${Platform.pathSeparator}app_config.json',
    );
    final configFile = overridePath != null && overridePath.trim().isNotEmpty
        ? File(overridePath.trim())
        : await executableConfig.exists()
        ? executableConfig
        : currentDirectoryConfig;
    if (!await configFile.exists()) {
      throw FileSystemException(
        'App config file was not found',
        configFile.path,
      );
    }

    final source = await configFile.readAsString();
    final decoded = jsonDecode(_removeComments(source));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Config root must be a JSON object');
    }

    final rawFormat = (decoded['image_format'] ?? 'png')
        .toString()
        .toLowerCase();
    final format = switch (rawFormat) {
      'png' => SavedImageFormat.png,
      'jpg' || 'jpeg' => SavedImageFormat.jpg,
      'bmp' || 'bitmap' => SavedImageFormat.bmp,
      _ => throw FormatException('Unsupported image_format: $rawFormat'),
    };

    final rawDirectory = (decoded['save_directory'] ?? '').toString().trim();
    if (rawDirectory.isEmpty) {
      throw const FormatException('save_directory must not be empty');
    }
    final expandedDirectory = _expandEnvironmentVariables(rawDirectory);
    final saveDirectory = _resolveSaveDirectory(configFile, expandedDirectory);
    final jpegQuality = (decoded['jpeg_quality'] as num?)?.toInt() ?? 92;
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw const FormatException('jpeg_quality must be between 1 and 100');
    }

    return AppSettings(
      imageFormat: format,
      saveDirectory: saveDirectory,
      jpegQuality: jpegQuality,
      configFile: configFile,
    );
  }

  /// Resolves relative save paths beside app_config.json so copied builds stay portable.
  static Directory _resolveSaveDirectory(File configFile, String path) {
    final isAbsolute = Platform.isWindows
        ? RegExp(r'^(?:[A-Za-z]:[\\/]|\\\\|//)').hasMatch(path)
        : path.startsWith('/');
    if (isAbsolute) return Directory(path);

    final configDirectory = configFile.absolute.parent.path;
    return Directory(
      '$configDirectory${Platform.pathSeparator}$path',
    ).absolute;
  }

  static String _expandEnvironmentVariables(String path) {
    return path.replaceAllMapped(RegExp(r'%([^%]+)%'), (match) {
      final key = match.group(1)!;
      return Platform.environment[key] ?? match.group(0)!;
    });
  }

  /// Removes JSONC comments while leaving comment-like text inside strings intact.
  static String _removeComments(String source) {
    final output = StringBuffer();
    var inString = false;
    var escaped = false;
    var index = 0;

    while (index < source.length) {
      final current = source[index];
      final next = index + 1 < source.length ? source[index + 1] : '';

      if (inString) {
        output.write(current);
        if (escaped) {
          escaped = false;
        } else if (current == r'\') {
          escaped = true;
        } else if (current == '"') {
          inString = false;
        }
        index++;
        continue;
      }

      if (current == '"') {
        inString = true;
        output.write(current);
        index++;
      } else if (current == '/' && next == '/') {
        index += 2;
        while (index < source.length && source[index] != '\n') {
          index++;
        }
      } else if (current == '/' && next == '*') {
        index += 2;
        var closed = false;
        while (index + 1 < source.length) {
          if (source[index] == '*' && source[index + 1] == '/') {
            index += 2;
            closed = true;
            break;
          }
          if (source[index] == '\n') output.write('\n');
          index++;
        }
        if (!closed) throw const FormatException('Unterminated block comment');
      } else {
        output.write(current);
        index++;
      }
    }
    return output.toString();
  }
}
