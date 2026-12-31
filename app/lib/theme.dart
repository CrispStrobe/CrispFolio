import 'dart:async';

import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:material_ui/material_ui.dart';

import 'data/arabic_letters.dart';
import 'data/diacritics_fonts.dart';
import 'data/shelf.dart';

const deferScriptFonts = bool.fromEnvironment('FOLIO_DEFER_SCRIPTS');
const _scripts = {
  'Noto Sans Syriac': 'assets/fonts/NotoSansSyriac.ttf',
  'Noto Sans Thai': 'assets/fonts/NotoSansThai.ttf',
  'Noto Sans Coptic': 'assets/fonts/NotoSansCoptic-Regular.ttf',
};
final _requested = <String>{};

Future<void> _ensureScript(String family) async {
  final asset = _scripts[family];
  if (asset == null || !_requested.add(family)) return;
  try {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  } catch (_) {
    // Let a later visit retry a transient failure.
    _requested.remove(family);
  }
}

/// A quotation or title may use any script regardless of the book's language.
/// Restore the full fallback chain after first paint, one face at a time.
/// Explicit reading styles can request their own face immediately.
Future<void> loadFallbackScripts() async {
  await WidgetsBinding.instance.endOfFrame;
  for (final family in _scripts.keys) {
    await _ensureScript(family);
  }
}

const _fallback = [
  'Gentium Plus',
  'Noto Serif Hebrew',
  'Scheherazade New',
  'Noto Sans Syriac',
  'Noto Sans Coptic',
  'Noto Sans Thai',
  'Edition Titles',
  'Edition Kana Hangul',
];

List<String> _fallbackFor(String family) => _fallbacks[family] ??= List.unmodifiable([
  for (final f in _fallback)
    if (f != family) f,
]);

final _fallbacks = <String, List<String>>{};

/// Ink on white paper with one other colour: the red in which scribes wrote
/// headings and verse numbers. Red marks references and nothing else.
ThemeData folioTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final ink = light ? const Color(0xFF1B1F23) : const Color(0xFFE4E6E8);
  final faint = light ? const Color(0xFF59616A) : const Color(0xFFA3ABB3);
  final paper = light ? Colors.white : const Color(0xFF14171A);
  final shade = light ? const Color(0xFFF1F3F5) : const Color(0xFF1F2428);
  final line = light ? const Color(0xFFD5DADF) : const Color(0xFF353C42);
  final accent = light ? const Color(0xFF26506E) : const Color(0xFF9CC7E6);
  final rubric = light ? const Color(0xFFA42A22) : const Color(0xFFF0958B);
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF26506E), brightness: brightness)
      .copyWith(
        primary: accent,
        onPrimary: paper,
        secondary: accent,
        tertiary: rubric,
        surface: paper,
        onSurface: ink,
        onSurfaceVariant: faint,
        outline: faint,
        outlineVariant: line,
        surfaceContainerLowest: paper,
        surfaceContainerLow: paper,
        surfaceContainer: shade,
        surfaceContainerHigh: shade,
        surfaceContainerHighest: shade,
        primaryContainer: light ? const Color(0xFFDCE8F1) : const Color(0xFF26445A),
        onPrimaryContainer: ink,
        secondaryContainer: light ? const Color(0xFFDCE8F1) : const Color(0xFF26445A),
        onSecondaryContainer: ink,
      );
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: 'Alegreya Sans',
    fontFamilyFallback: _fallback,
    scaffoldBackgroundColor: paper,
  );
  // Alegreya Sans is small for its size.
  final text = base.textTheme.copyWith(
    titleLarge: base.textTheme.titleLarge?.copyWith(fontSize: 23, fontWeight: FontWeight.w500),
    titleMedium: base.textTheme.titleMedium?.copyWith(fontSize: 18, fontWeight: FontWeight.w500),
    titleSmall: base.textTheme.titleSmall?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 18, letterSpacing: 0),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 16, letterSpacing: 0),
    bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 14.5, letterSpacing: 0, color: faint),
    labelLarge: base.textTheme.labelLarge?.copyWith(fontSize: 16, letterSpacing: 0),
    labelMedium: base.textTheme.labelMedium?.copyWith(fontSize: 14, letterSpacing: 0),
  );
  return base.copyWith(
    textTheme: text,
    dividerTheme: DividerThemeData(color: line, space: 1, thickness: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge?.copyWith(color: ink),
      shape: Border(bottom: BorderSide(color: line)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: shade,
      border: UnderlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: text.titleMedium?.copyWith(color: ink),
      subtitleTextStyle: text.bodySmall,
    ),
  );
}

/// The style for reading [language]. Scripts look equally large at different
/// sizes, and pointed Hebrew and Arabic need more room between lines.
///
/// Arabic, Hebrew, and Ancient Greek use the Crisp Diacritics font chosen by
/// the reader, but not in fields to write in, where what is [typed] should look
/// as it is. The Arabic metre is shown for a [verse] only.
TextStyle readingStyle(
  BuildContext context,
  String language,
  double size, {
  bool typed = false,
  bool verse = false,
}) {
  final needsShelf =
      !typed && (isArabic(language) || isHebrew(language) || isAncientGreek(language));
  final shelf = needsShelf ? ShelfScope.maybeOf(context) : null;
  final arabic = switch (shelf?.arabicLetters) {
    final chosen? when chosen.scansMetre && !verse => ArabicLetters.plain,
    final chosen => chosen ?? ArabicLetters.plain,
  };
  final hebrew = shelf?.hebrewLetters ?? HebrewLetters.plain;
  final greek = shelf?.greekLetters ?? GreekLetters.plain;
  final dash = language.indexOf('-');
  final baseLang = dash < 0 ? language : language.substring(0, dash);
  final (family, scale, height) = switch (baseLang) {
    'hbo' || 'he' || 'arc' => (hebrew.family, 1.1, 1.85),
    'yi' => ('Noto Serif Hebrew', 1.1, 1.85),
    'ar' => (arabic.family, 1.3, 1.75),
    'fa' || 'ota' || 'ur' => ('Scheherazade New', 1.3, 1.75),
    'syc' || 'syr' => ('Noto Sans Syriac', 1.15, 1.75),
    'cop' => ('Noto Sans Coptic', 1.0, 1.6),
    'th' || 'tha' => ('Noto Sans Thai', 1.0, 1.6),
    'grc' => (greek.family, 1.0, 1.55),
    _ => ('Gentium Plus', 1.0, 1.55),
  };
  final features = switch (baseLang) {
    'ar' when arabic.addsVowels && shelf != null && !shelf.showCaseEndings => [
      FontFeature.stylisticSet(1),
    ],
    'hbo' || 'he' || 'arc' when shelf != null => hebrewFontFeatures(
      letters: hebrew,
      noDagesh: shelf.hebrewNoDagesh,
      knownOnly: shelf.hebrewKnownOnly,
      bareYhwh: shelf.hebrewBareYhwh,
      dotsOnly: shelf.hebrewDotsOnly,
      mishnah: shelf.hebrewMishnah,
    ),
    'grc' when shelf != null => greekFontFeatures(
      letters: greek,
      breathingsOnly: shelf.greekBreathingsOnly,
      acuteOnly: shelf.greekAcuteOnly,
      bareOnly: shelf.greekBareOnly,
    ),
    _ => const <FontFeature>[],
  };
  if (deferScriptFonts && _scripts.containsKey(family) && !_requested.contains(family)) {
    unawaited(_ensureScript(family));
  }
  return TextStyle(
    fontFamily: family,
    fontFamilyFallback: _fallbackFor(family),
    fontSize: size * scale,
    height: height,
    fontFeatures: features.isEmpty ? null : features,
    letterSpacing: 0,
    color: Theme.of(context).colorScheme.onSurface,
  );
}

/// Behind words that a search found.
Color markColor(BuildContext context) => Theme.of(context).brightness == Brightness.light
    ? const Color(0xFFFFE58A)
    : const Color(0xFF665312);
