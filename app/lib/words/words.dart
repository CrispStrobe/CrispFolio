import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:folio_core/folio_core.dart' as core;
import 'package:folio_tools/folio_tools.dart' show languageNames;

import 'french.dart';
import 'french_messages.dart';
import 'french_titles.dart';
import 'german.dart';
import 'german_messages.dart';
import 'german_titles.dart';

/// The language of the app itself: `en`, `de`, or `fr`.
String appLanguage = 'en';

const appLanguages = {'en': 'English', 'de': 'Deutsch', 'fr': 'Français'};

/// The first of the languages of a device that the app speaks.
String languageFor(Iterable<Locale> locales) =>
    locales.map((l) => l.languageCode).firstWhere(appLanguages.containsKey, orElse: () => 'en');

typedef _MessagePattern = ({
  String prefix,
  String suffix,
  String anchor,
  RegExp pattern,
  List<int> places,
  String text,
});

class _LanguageTables {
  _LanguageTables({
    required this.words,
    required this.messages,
    required this.titles,
    required this.grammar,
    required this.thousands,
    required this.decimalMark,
  });

  static const _cacheLimit = 512;

  final Map<String, String> words, messages, titles, grammar;
  final String thousands, decimalMark;
  final messageCache = <String, String>{};
  final grammarCache = <String, String>{};

  /// The messages with something in them, each as a pattern that finds it.
  late final List<_MessagePattern> patterns = [
    for (final MapEntry(key: english, value: text) in messages.entries)
      if (_place.hasMatch(english)) _compilePattern(english, text),
  ];

  static _MessagePattern _compilePattern(String english, String text) {
    final parts = english.split(_place);
    final prefix = parts.first;
    final suffix = parts.last;
    var anchor = '';
    if (prefix.length < 3 && suffix.length < 3) {
      for (var i = 1; i < parts.length - 1; i++) {
        if (parts[i].length > anchor.length) anchor = parts[i];
      }
    }
    return (
      prefix: prefix,
      suffix: suffix,
      anchor: anchor,
      pattern: RegExp(
        '^${english.splitMapJoin(_place, onMatch: (_) => '(.+?)', onNonMatch: RegExp.escape)}\$',
        dotAll: true,
      ),
      places: [for (final m in _place.allMatches(english)) int.parse(m[1]!)],
      text: text,
    );
  }

  /// The longest first, since `middle or passive` begins with `middle`.
  late final RegExp terms = RegExp(
    '(?<![\\p{L}\\d])(?:${(grammar.keys.toList()..sort((a, b) => b.length - a.length)).map(RegExp.escape).join('|')})(?!\\p{L})',
    unicode: true,
  );
}

// Native builds and flutter run keep synchronous tables. Release web builds
// generate one offline asset per language from the same Dart constants.
const _separate = bool.fromEnvironment('FOLIO_WEB_LANGUAGES');
final _tables = _separate
    ? <String, _LanguageTables>{}
    : {
        'de': _LanguageTables(
          words: german,
          messages: germanMessages,
          titles: germanTitles,
          grammar: germanGrammar,
          thousands: '.',
          decimalMark: ',',
        ),
        'fr': _LanguageTables(
          words: french,
          messages: frenchMessages,
          titles: frenchTitles,
          grammar: frenchGrammar,
          thousands: '\u202F',
          decimalMark: ',',
        ),
      };

bool languageReady(String code) => code == 'en' || _tables.containsKey(code);

/// Validate the whole table before making any translations visible. A failed
/// request leaves the previous locale intact and can be retried from the menu.
Future<void> prepareLanguage(String code) async {
  if (languageReady(code)) return;
  if (code != 'fr' && code != 'de') throw ArgumentError.value(code);
  final raw = await rootBundle.loadString('ui-$code.json', cache: false);
  final data = jsonDecode(raw) as Map<String, Object?>;
  if (data['language'] != code) throw const FormatException('Wrong UI language');
  Map<String, String> table(String key) =>
      Map<String, String>.from(data[key] as Map<String, Object?>);
  _tables[code] = _LanguageTables(
    words: table('words'),
    messages: table('messages'),
    titles: table('titles'),
    grammar: table('grammar'),
    thousands: code == 'de' ? '.' : '\u202F',
    decimalMark: ',',
  );
}

/// Scoped localisation and pluralisation for the active app [language].
///
/// Widgets obtain this via `FolioWords.of(context)` so Flutter's built-in
/// `Localizations` [InheritedWidget] rebuilds dependents automatically when the
/// locale changes without walking the element tree.
class FolioWords {
  const FolioWords(this.language) : _resolved = false, _cachedPack = null;

  FolioWords._(this.language, this._cachedPack) : _resolved = true;

  final String language;
  final bool _resolved;
  final _LanguageTables? _cachedPack;

  static final _en = FolioWords._('en', null);
  static final _de = FolioWords._('de', _tables['de']);
  static final _fr = FolioWords._('fr', _tables['fr']);

  static FolioWords _for(String language) => switch (language) {
    'en' => _en,
    'de' => languageReady('de') ? _de : _en,
    'fr' => languageReady('fr') ? _fr : _en,
    _ => FolioWords(language),
  };

  static const LocalizationsDelegate<FolioWords> delegate = _FolioLocalizationsDelegate();

  /// Returns the [FolioWords] for [context], subscribing [context] to locale changes.
  /// A widget that uses [tr] and is `const` or a page has to call this or
  /// `ShelfScope.of`, or it stays in the old language.
  static FolioWords of(BuildContext context) =>
      Localizations.of<FolioWords>(context, FolioWords) ?? _for(appLanguage);

  _LanguageTables? get _pack => _resolved ? _cachedPack : _tables[language];

  /// Translates [english] and fills `{0}`, `{1}`, ... with [values].
  String tr(String english, [List<Object?> values = const []]) =>
      _fill(_pack?.words[english] ?? english, values);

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
    final pack = _pack;
    if (pack == null) return english;
    final whole = pack.messages[english] ?? pack.words[english] ?? pack.titles[english];
    if (whole != null) return whole;
    if (pack.messageCache[english] case final cached?) return cached;
    var result = english;
    for (final entry in pack.patterns) {
      if (entry.prefix.isNotEmpty && !english.startsWith(entry.prefix)) continue;
      if (entry.suffix.isNotEmpty && !english.endsWith(entry.suffix)) continue;
      if (entry.anchor.isNotEmpty && !english.contains(entry.anchor)) continue;
      final m = entry.pattern.firstMatch(english);
      if (m == null) continue;
      final values = {for (final (i, place) in entry.places.indexed) place: message(m[i + 1]!)};
      result = entry.text.replaceAllMapped(_place, (p) => values[int.parse(p[1]!)]!);
      break;
    }
    if (pack.messageCache.length >= _LanguageTables._cacheLimit) {
      pack.messageCache.clear();
    }
    pack.messageCache[english] = result;
    return result;
  }

  /// Translates a catalogue title or edition into [language], if known.
  String title(String title) => _pack?.titles[title] ?? title;

  /// Translates grammar terms from `folio_core` into [language].
  String grammar(String english) {
    final pack = _pack;
    if (pack == null) return english;
    if (pack.grammarCache[english] case final cached?) return cached;
    final result = english.replaceAllMapped(pack.terms, (m) => pack.grammar[m[0]]!);
    if (pack.grammarCache.length >= _LanguageTables._cacheLimit) {
      pack.grammarCache.clear();
    }
    pack.grammarCache[english] = result;
    return result;
  }

  /// Formats a reference in [language].
  String ref(String ref, String system) => core.displayRef(ref, system, language: language);

  /// Formats [n] with thousands separators for [language].
  String grouped(int n) {
    if (n > -1000 && n < 1000) return '$n';
    final sep = _pack?.thousands ?? ',';
    final raw = '$n';
    final start = raw.codeUnitAt(0) == 0x2D ? 1 : 0;
    final first = (raw.length - start) % 3;
    final out = StringBuffer();
    if (start == 1) out.writeCharCode(0x2D);
    var i = start;
    if (first > 0) {
      out.write(raw.substring(i, i + first));
      i += first;
      if (i < raw.length) out.write(sep);
    }
    while (i < raw.length) {
      out.write(raw.substring(i, i + 3));
      i += 3;
      if (i < raw.length) out.write(sep);
    }
    return out.toString();
  }

  /// Formats a decimal string such as `1.5` for [language].
  String decimal(String number) {
    final mark = _pack?.decimalMark;
    return mark == null ? number : number.replaceFirst('.', mark);
  }
}

class _FolioLocalizationsDelegate extends LocalizationsDelegate<FolioWords> {
  const _FolioLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => appLanguages.containsKey(locale.languageCode);

  @override
  Future<FolioWords> load(Locale locale) =>
      SynchronousFuture<FolioWords>(FolioWords._for(locale.languageCode));

  @override
  bool shouldReload(_FolioLocalizationsDelegate old) => false;
}

/// The app's own words in its language. The code has them in English, with
/// `{0}`, `{1}` for [values]: `tr('{0} is ready', [title])`. A test checks that
/// `german.dart` and `french.dart` have all of them.
String tr(String english, [List<Object?> values = const []]) =>
    FolioWords._for(appLanguage).tr(english, values);

/// Selects the singular ([one]) or plural ([other]) form for [count].
String trPlural(
  int count,
  String one,
  String other, {
  List<Object?>? oneValues,
  List<Object?>? otherValues,
}) {
  final words = FolioWords._for(appLanguage);
  return words.plural(count, one, other, oneValues: oneValues, otherValues: otherValues);
}

String _fill(String text, List<Object?> values) => switch (values.length) {
  0 => text,
  1 => text.replaceAll('{0}', '${values[0]}'),
  // Substitutions can themselves contain braces. Expand a pattern only once.
  _ => text.replaceAllMapped(_place, (m) => '${values[int.parse(m[1]!)]}'),
};

final _place = RegExp(r'\{(\d)\}');

/// A message of the packages, which only speak English, in the language of the
/// app, or as it is if nobody has translated it.
String trMessage(String english) => FolioWords._for(appLanguage).message(english);

/// The name of the language of a text. The packages know them in English. Of a
/// language that nobody has named, only the [code].
String trLanguage(String code) {
  final english = languageNames[code.split('-').first];
  return english == null ? code : trMessage(english);
}

/// The title or edition of a work in the language of the app, if our catalogue
/// describes it in English. The titles of other texts stay as they are.
String trTitle(String title) => FolioWords._for(appLanguage).title(title);

extension ShownInfo on core.PackInfo {
  String get shownTitle => trTitle(title);

  /// Both ILC selections have the same title but different article coverage.
  String get dictionaryCredit {
    if (id != 'qamus-ar' && id != 'qamus-ilc-pilot') return shownTitle;
    return [shownTitle, ?shownEdition].join(' · ');
  }

  String? get shownEdition {
    final label = edition;
    if (label == null) return null;
    if (id.startsWith('vetera-library-')) {
      // Earlier saved packs used the shorter wording for these AI witnesses.
      return trMessage(switch (label) {
        'Provisional working translation' => 'Provisional AI working translation',
        'Provisional working translation (partial)' =>
          'Provisional AI working translation (partial)',
        _ => label,
      });
    }
    return id.startsWith('vetera-commentaries-') ? trMessage(label) : trTitle(label);
  }
}

/// The names of grammar in [english], as `folio_core` gives them.
String trGrammar(String english) => FolioWords._for(appLanguage).grammar(english);

/// A reference as readers of the app's language write it.
String shownRef(String ref, String system) => FolioWords._for(appLanguage).ref(ref, system);

/// Use the same numbering and punctuation in the reader, study pane and search.
String shownRange(core.Pack pack, int start, int end) {
  final system = pack.info.references, from = pack.refs[start];
  if (end <= start) return shownRef(from, system);
  final to = pack.refs[end];
  if (const {'bible', 'commentary', 'crossrefs'}.contains(system)) {
    return shownRef('$from-$to', system);
  }
  return '${shownRef(from, system)}–${shownRef(to, system)}';
}

/// [n] with its thousands set apart.
String grouped(int n) => FolioWords._for(appLanguage).grouped(n);

/// A number such as `1.5` in the way of the app's language.
String decimal(String number) => FolioWords._for(appLanguage).decimal(number);
