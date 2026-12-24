import 'dart:ui';

import 'package:folio_core/folio_core.dart' as core;

import 'german.dart';
import 'german_messages.dart';
import 'german_titles.dart';

/// The language of the app itself: `en` or `de`.
String appLanguage = 'en';

const appLanguages = {'en': 'English', 'de': 'Deutsch'};

/// The first of the languages of a device that the app speaks.
String languageFor(Iterable<Locale> locales) =>
    locales.map((l) => l.languageCode).firstWhere(appLanguages.containsKey, orElse: () => 'en');

/// The app's own words in its language. The code has them in English, with
/// `{0}`, `{1}` for [values]: `tr('{0} is ready', [title])`. A test checks that
/// `german.dart` has all of them.
String tr(String english, [List<Object?> values = const []]) =>
    _fill(appLanguage == 'de' ? german[english] ?? english : english, values);

String _fill(String text, List<Object?> values) =>
    values.isEmpty ? text : text.replaceAllMapped(_place, (m) => '${values[int.parse(m[1]!)]}');

final _place = RegExp(r'\{(\d)\}');

/// A message of the packages, which only speak English, in the language of the
/// app, or as it is if nobody has translated it.
String trMessage(String english) {
  if (appLanguage != 'de') return english;
  final whole = germanMessages[english] ?? german[english] ?? germanTitles[english];
  if (whole != null) return whole;
  for (final (pattern, places, text) in _patterns) {
    final m = pattern.firstMatch(english);
    if (m == null) continue;
    final values = {for (final (i, place) in places.indexed) place: trMessage(m[i + 1]!)};
    return text.replaceAllMapped(_place, (p) => values[int.parse(p[1]!)]!);
  }
  return english;
}

/// The title or edition of a work in the language of the app, if our catalogue
/// describes it in English. The titles of other texts stay as they are.
String trTitle(String title) => appLanguage == 'de' ? germanTitles[title] ?? title : title;

extension ShownInfo on core.PackInfo {
  String get shownTitle => trTitle(title);
  String? get shownEdition => edition == null ? null : trTitle(edition!);
}

/// The messages with something in them, each as a pattern that finds it.
final List<(RegExp, List<int>, String)> _patterns = [
  for (final MapEntry(key: english, value: text) in germanMessages.entries)
    if (_place.hasMatch(english))
      (
        RegExp(
          '^${english.splitMapJoin(_place, onMatch: (_) => '(.+?)', onNonMatch: RegExp.escape)}\$',
          dotAll: true,
        ),
        [for (final m in _place.allMatches(english)) int.parse(m[1]!)],
        text,
      ),
];

/// The names of grammar in [english], as `folio_core` gives them.
String trGrammar(String english) =>
    appLanguage != 'de' ? english : english.replaceAllMapped(_terms, (m) => germanGrammar[m[0]]!);

/// The longest first, since `middle or passive` begins with `middle`.
final _terms = RegExp(
  '(?<![\\p{L}\\d])(?:${(germanGrammar.keys.toList()..sort((a, b) => b.length - a.length)).map(RegExp.escape).join('|')})(?!\\p{L})',
  unicode: true,
);

/// A reference as readers of the app's language write it.
String shownRef(String ref, String system) => core.displayRef(ref, system, language: appLanguage);

/// [n] with its thousands set apart.
String grouped(int n) => '$n'.replaceAllMapped(
  RegExp(r'\d(?=(\d{3})+$)'),
  (m) => '${m[0]}${appLanguage == 'de' ? '.' : ','}',
);

/// A number such as `1.5` in the way of the app's language.
String decimal(String number) => appLanguage == 'de' ? number.replaceFirst('.', ',') : number;
