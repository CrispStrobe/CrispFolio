import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:folio_tools/folio_tools.dart';

import 'diacritics_fonts.dart';

/// Whether [language] is Arabic, and not another that is written like it.
bool isArabic(String language) => language.split('-').first == 'ar';

final _vowels = RegExp('[\u064B-\u0652\u0670]'), _letters = RegExp('[\u0621-\u064A]');

/// Whether [text] has its vowel signs. Long vowels have none, so half as many
/// as letters are all.
bool hasVowelSigns(String text) =>
    _vowels.allMatches(text).length * 2 >= _letters.allMatches(text).length &&
    _vowels.hasMatch(text);

/// The letters in which Arabic texts are shown.
enum ArabicLetters {
  /// As the text has them.
  plain('Scheherazade New', null, null, null, null),

  /// With vowel signs, which the rules of the font add to what is shown. They
  /// are not in the text, so searching and copying do not see them.
  vowels('Tashkeel Kitab', null, null, null, null),

  /// Crisp Tashkeel Prose — extends Tashkeel Kitab with 2,850 contextual
  /// substitutions for classical Arabic prose (downloaded once, cached locally).
  prose(
    'Crisp Tashkeel Prose',
    '0.200',
    'CrispTashkeelProse.ttf',
    '$crispDiacriticsBaseUrl/CrispTashkeelProse.ttf',
    'b0235c5b60907f04afdc2a130c74d477d67f47c68f67e83a4ed8939ed16ca561',
  ),

  /// With the name of the metre at the end of each verse that has all vowel
  /// signs. Anything else the font would call a broken verse.
  metre('Poetry Kitab', null, null, null, null),

  /// Crisp Arud — adapts Poetry Kitab for `#`-separated and three-space
  /// classical Arabic verse (downloaded once, cached locally).
  arud(
    'Crisp Arud',
    '1.001',
    'CrispArud.ttf',
    '$crispDiacriticsBaseUrl/CrispArud.ttf',
    'af5253e9d54217bff17440034a27e892c494cd111f335905cb004d3dbf75dfa6',
  );

  const ArabicLetters(this.family, this.version, this.fileName, this.downloadUrl, this.sha256);

  final String family;
  final String? version;
  final String? fileName;
  final String? downloadUrl;
  final String? sha256;

  /// Whether this font adds vowel signs to unvowelled Arabic prose (supports `ss01`).
  bool get addsVowels => this == vowels || this == prose;

  /// Whether this font scans classical Arabic verse metre.
  bool get scansMetre => this == metre || this == arud;

  static final _loaded = <ArabicLetters, Future<void>>{};

  /// Loads a bundled font (`vowels` / `metre`) from app assets. On-demand
  /// fonts (`prose` / `arud`) are loaded via [DiacriticsFontLoader].
  Future<void> load() {
    if (this == plain || downloadUrl != null) return Future.value();
    return _loaded[this] ??=
        (FontLoader(family)
              ..addFont(rootBundle.load('assets/fonts/${family.replaceAll(' ', '')}.ttf')))
            .load()
            .catchError((Object error, StackTrace stack) {
              _loaded.remove(this);
              Error.throwWithStackTrace(error, stack);
            });
  }
}

/// The reader of Arabic in Latin letters, with its list of words.
Future<LatinToArabic> loadArabicReader() async {
  final list = await rootBundle.load('packages/folio_tools/arabic_words.xz');
  return compute(LatinToArabic.read, Uint8List.sublistView(list));
}
