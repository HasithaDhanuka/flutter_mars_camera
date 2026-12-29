import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart' hide Text, SelectableText;
import 'package:material_ui/material_ui.dart' as ui;

import 'app_files.dart';
import 'default_language.dart';

class AppLanguage extends ChangeNotifier {
  AppLanguage._();
  static final instance = AppLanguage._();

  String language = 'en';
  String? lastError;
  late File file;
  Map<String, dynamic> _document = {};
  final Map<String, Map<String, String>> _translations = {};
  final List<({String key, RegExp pattern, int weight})> _patterns = [];

  Future<void> load() async {
    file = AppFiles.config('lang.json', overrideVariable: 'MARS_CAMERA_LANG');
    lastError = null;
    try {
      if (!await file.exists()) {
        await file.parent.create(recursive: true);
        await file.writeAsString(defaultLanguageJson, flush: true);
      }
      final data = jsonDecode(await file.readAsString());
      if (data is! Map<String, dynamic> || data['translations'] is! Map) {
        throw const FormatException('Expected a translations object');
      }
      _document = data;
    } catch (error) {
      lastError = error.toString();
      _document = jsonDecode(defaultLanguageJson) as Map<String, dynamic>;
    }
    language = _document['language'] == 'ja' ? 'ja' : 'en';
    final defaults = jsonDecode(defaultLanguageJson) as Map<String, dynamic>;
    _translations.clear();
    void merge(dynamic entries) {
      if (entries is! Map) return;
      for (final entry in entries.entries) {
        if (entry.key is! String || entry.value is! Map) continue;
        final values = _translations.putIfAbsent(entry.key as String, () => {});
        for (final lang in ['en', 'ja']) {
          final value = (entry.value as Map)[lang];
          if (value is String) values[lang] = value;
        }
      }
    }

    merge(defaults['translations']);
    merge(_document['translations']);
    _patterns.clear();
    final placeholder = RegExp(r'\{(\d+)\}');
    for (final key in _translations.keys) {
      final matches = placeholder.allMatches(key).toList();
      if (matches.isEmpty) continue;
      final parts = StringBuffer('^');
      var end = 0;
      var weight = 0;
      for (final match in matches) {
        final literal = key.substring(end, match.start);
        weight += literal.length;
        parts.write(RegExp.escape(literal));
        parts.write('(.*?)');
        end = match.end;
      }
      final tail = key.substring(end);
      weight += tail.length;
      if (weight == 0) continue;
      parts.write(RegExp.escape(tail));
      parts.write(r'$');
      _patterns.add((
        key: key,
        pattern: RegExp(parts.toString(), dotAll: true),
        weight: weight,
      ));
    }
    _patterns.sort((a, b) => b.weight.compareTo(a.weight));
    notifyListeners();
  }

  String translate(String source) {
    final direct = _translations[source]?[language];
    if (direct != null) return direct;
    // Log lines can include a timestamp before the message.
    final prefix = RegExp(r'^\[[^\]]+\] ').firstMatch(source);
    if (prefix != null) {
      final rest = source.substring(prefix.end);
      final translated = translate(rest);
      if (translated != rest) return '${prefix.group(0)}$translated';
    }
    for (final item in _patterns) {
      final match = item.pattern.firstMatch(source);
      if (match == null) continue;
      final target = _translations[item.key]?[language];
      if (target == null) continue;
      final indices = RegExp(r'\{(\d+)\}').allMatches(item.key).toList();
      final values = <int, String>{};
      for (var i = 0; i < indices.length; i++) {
        final value = match.group(i + 1) ?? '';
        values[int.parse(indices[i].group(1)!)] =
            _translations[value]?[language] ?? value;
      }
      return target.replaceAllMapped(
        RegExp(r'\{(\d+)\}'),
        (m) => values[int.parse(m.group(1)!)] ?? m.group(0)!,
      );
    }
    return source;
  }

  Future<void> select(String value) async {
    if (value != 'en' && value != 'ja') return;
    language = value;
    notifyListeners();
    try {
      // Read the latest file so edits made outside the app are preserved.
      final dynamic current = await file.exists()
          ? jsonDecode(await file.readAsString())
          : jsonDecode(defaultLanguageJson);
      if (current is! Map<String, dynamic> || current['translations'] is! Map) {
        throw const FormatException('Expected a translations object');
      }
      current['language'] = value;
      await file.parent.create(recursive: true);
      await file.writeAsString(
        '${const JsonEncoder.withIndent('  ').convert(current)}\n',
        flush: true,
      );
      _document = current;
      lastError = null;
    } catch (error) {
      lastError = error.toString();
    }
    notifyListeners();
  }
}

class AppLanguageScope extends InheritedNotifier<AppLanguage> {
  AppLanguageScope({super.key, required super.child})
    : super(notifier: AppLanguage.instance);

  static AppLanguage of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLanguageScope>()!.notifier!;
}

String translateText(String value) => AppLanguage.instance.translate(value);

/// Drop-in text widget for application labels.
class Text extends StatelessWidget {
  const Text(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.textDirection,
    this.softWrap,
    this.overflow,
    this.maxLines,
    this.semanticsLabel,
    this.locale,
    this.strutStyle,
    this.textWidthBasis,
    this.textHeightBehavior,
  });
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final bool? softWrap;
  final TextOverflow? overflow;
  final int? maxLines;
  final String? semanticsLabel;
  final Locale? locale;
  final StrutStyle? strutStyle;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;

  @override
  Widget build(BuildContext context) => ui.Text(
    AppLanguageScope.of(context).translate(data),
    style: style,
    textAlign: textAlign,
    textDirection: textDirection,
    softWrap: softWrap,
    overflow: overflow,
    maxLines: maxLines,
    semanticsLabel: semanticsLabel,
    locale: locale,
    strutStyle: strutStyle,
    textWidthBasis: textWidthBasis,
    textHeightBehavior: textHeightBehavior,
  );
}

class SelectableText extends StatelessWidget {
  const SelectableText(this.data, {super.key, this.style, this.textAlign});
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => ui.SelectableText(
    AppLanguageScope.of(context).translate(data),
    style: style,
    textAlign: textAlign,
  );
}
