import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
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

/// Scoped localisation and pluralisation for the active app [language].
///
/// Widgets obtain this via `FolioWords.of(context)` so Flutter's built-in
/// `Localizations` [InheritedWidget] rebuilds dependents automatically when the
/// locale changes without walking the element tree.
class FolioWords {
  const FolioWords(this.language);

  final String language;

  static const LocalizationsDelegate<FolioWords> delegate = _FolioLocalizationsDelegate();

  /// Returns the [FolioWords] for [context], subscribing [context] to locale changes.
  /// A widget that uses [tr] and is `const` or a page has to call this or
  /// `ShelfScope.of`, or it stays in the old language.
  static FolioWords of(BuildContext context) =>
      Localizations.of<FolioWords>(context, FolioWords) ?? FolioWords(appLanguage);

  bool get _german => language == 'de';

  /// Translates [english] and fills `{0}`, `{1}`, ... with [values].
  String tr(String english, [List<Object?> values = const []]) =>
      _fill(_german ? german[english] ?? english : english, values);

  /// Selects the singular ([one]) or plural ([other]) form for [count].
  String plural(
    int count,
    String one,
    String other, {
    List<Object?>? oneValues,
    List<Object?>? otherValues,
  }) => count == 1 ? tr(one, oneValues ?? const []) : tr(other, otherValues ?? [grouped(count)]);

  /// Translates a package message into [language], if known.
  String message(String english) {
    if (!_german) return english;
    final whole = germanMessages[english] ?? german[english] ?? germanTitles[english];
    if (whole != null) return whole;
    for (final (pattern, places, text) in _patterns) {
      final m = pattern.firstMatch(english);
      if (m == null) continue;
      final values = {for (final (i, place) in places.indexed) place: message(m[i + 1]!)};
      return text.replaceAllMapped(_place, (p) => values[int.parse(p[1]!)]!);
    }
    return english;
  }

  /// Translates a catalogue title or edition into [language], if known.
  String title(String title) => _german ? germanTitles[title] ?? title : title;

  /// Translates grammar terms from `folio_core` into [language].
  String grammar(String english) =>
      !_german ? english : english.replaceAllMapped(_terms, (m) => germanGrammar[m[0]]!);

  /// Formats a reference in [language].
  String ref(String ref, String system) => core.displayRef(ref, system, language: language);

  /// Formats [n] with thousands separators for [language].
  String grouped(int n) =>
      '$n'.replaceAllMapped(RegExp(r'\d(?=(\d{3})+$)'), (m) => '${m[0]}${_german ? '.' : ','}');

  /// Formats a decimal string such as `1.5` for [language].
  String decimal(String number) => _german ? number.replaceFirst('.', ',') : number;
}

class _FolioLocalizationsDelegate extends LocalizationsDelegate<FolioWords> {
  const _FolioLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => appLanguages.containsKey(locale.languageCode);

  @override
  Future<FolioWords> load(Locale locale) =>
      SynchronousFuture<FolioWords>(FolioWords(locale.languageCode));

  @override
  bool shouldReload(_FolioLocalizationsDelegate old) => false;
}

/// The app's own words in its language. The code has them in English, with
/// `{0}`, `{1}` for [values]: `tr('{0} is ready', [title])`. A test checks that
/// `german.dart` has all of them.
String tr(String english, [List<Object?> values = const []]) =>
    FolioWords(appLanguage).tr(english, values);

/// Selects the singular ([one]) or plural ([other]) form for [count].
String trPlural(
  int count,
  String one,
  String other, {
  List<Object?>? oneValues,
  List<Object?>? otherValues,
}) =>
    FolioWords(appLanguage)
        .plural(count, one, other, oneValues: oneValues, otherValues: otherValues);

String _fill(String text, List<Object?> values) =>
    values.isEmpty ? text : text.replaceAllMapped(_place, (m) => '${values[int.parse(m[1]!)]}');

final _place = RegExp(r'\{(\d)\}');

/// A message of the packages, which only speak English, in the language of the
/// app, or as it is if nobody has translated it.
String trMessage(String english) => FolioWords(appLanguage).message(english);

/// The title or edition of a work in the language of the app, if our catalogue
/// describes it in English. The titles of other texts stay as they are.
String trTitle(String title) => FolioWords(appLanguage).title(title);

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
String trGrammar(String english) => FolioWords(appLanguage).grammar(english);

/// The longest first, since `middle or passive` begins with `middle`.
final _terms = RegExp(
  '(?<![\\p{L}\\d])(?:${(germanGrammar.keys.toList()..sort((a, b) => b.length - a.length)).map(RegExp.escape).join('|')})(?!\\p{L})',
  unicode: true,
);

/// A reference as readers of the app's language write it.
String shownRef(String ref, String system) => FolioWords(appLanguage).ref(ref, system);

/// [n] with its thousands set apart.
String grouped(int n) => FolioWords(appLanguage).grouped(n);

/// A number such as `1.5` in the way of the app's language.
String decimal(String number) => FolioWords(appLanguage).decimal(number);
