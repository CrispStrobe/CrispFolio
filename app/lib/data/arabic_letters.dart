import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:folio_tools/folio_tools.dart';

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
  plain('Scheherazade New'),

  /// With vowel signs, which the rules of the font add to what is shown. They
  /// are not in the text, so searching and copying do not see them.
  vowels('Tashkeel Kitab'),

  /// With the name of the metre at the end of each verse that has all vowel
  /// signs. Anything else the font would call a broken verse.
  metre('Poetry Kitab');

  const ArabicLetters(this.family);

  final String family;

  static final _loaded = <ArabicLetters, Future<void>>{};

  /// Loads the font, if it is not one that is there from the start. Text on the
  /// screen is laid out again when it has come.
  Future<void> load() {
    if (this == plain) return Future.value();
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
