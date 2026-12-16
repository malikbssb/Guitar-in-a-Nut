import 'package:flutter/material.dart';

import 'translations_fr.dart';

/// The two languages the interface ships in.
enum AppLang { en, fr }

/// Interface strings, English on one side and French on the other.
///
/// The English text is its own key, so a screen reads naturally in the source
/// language and a missing translation falls back to English instead of
/// showing a blank. Only the chrome is listed: chord stories, tuning hints,
/// scale blurbs, lesson bodies and quiz questions stay in English.
class L extends InheritedWidget {
  final AppLang lang;

  const L({super.key, required this.lang, required super.child});

  static AppLang of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<L>()?.lang ?? AppLang.en;

  static String t(BuildContext context, String key) =>
      of(context) == AppLang.fr ? (frStrings[key] ?? key) : key;

  /// [t] with `{placeholders}` filled in, for sentences built around numbers
  /// and note names.
  static String f(BuildContext context, String key, Map<String, String> args) {
    var out = t(context, key);
    for (final entry in args.entries) {
      out = out.replaceAll('{${entry.key}}', entry.value);
    }
    return out;
  }

  @override
  bool updateShouldNotify(L oldWidget) => oldWidget.lang != lang;
}
