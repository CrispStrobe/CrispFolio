import 'fold.dart';
import 'marks_layer.dart';
import 'unicode.dart';

const _translitCacheMax = 4096;
final _translitCache = <(String, String, bool), String>{};

/// Latin letters for [text], or null for languages without a rule. Greek
/// follows the scholarly convention (Library of Congress), Arabic and Persian
/// that of the Deutsche Morgenländische Gesellschaft. Arabic without vowel
/// signs gives only its consonants and long vowels. When [caseEndings] is false
/// for Arabic, final case and mood vowels are left out.
String? transliterate(String text, String language, {bool caseEndings = true}) {
  final family = familyOf(language);
  final isGreek = family == 'greek' && language != 'cop';
  final isArabicFamily = family == 'arabic';
  if (!isGreek && !isArabicFamily) return null;
  // Only keep short interlinear units. Long passages can be unique and
  // would otherwise keep both source and output alive after closing a text.
  final key = text.length <= 128 ? (text, language, isArabicFamily && caseEndings) : null;
  final cached = key == null ? null : _translitCache[key];
  if (cached != null) return cached;
  final String result;
  if (isGreek) {
    result = _greek(text);
  } else {
    final persian = const {'fa', 'fas', 'per'}.contains(language);
    final input = !caseEndings && hasCaseEndings(language) ? withoutArabicCaseEndings(text) : text;
    result = _arabic(input, persian: persian);
  }
  if (key == null) return result;
  if (_translitCache.length >= _translitCacheMax) {
    _translitCache.remove(_translitCache.keys.first);
  }
  return _translitCache[key] = result;
}

const _greekRough = 1;
const _greekDiaeresis = 2;

bool _isGreekVowel(int small) =>
    small == 0x03B1 || // α
    small == 0x03B5 || // ε
    small == 0x03B9 || // ι
    small == 0x03BF || // ο
    small == 0x03C5 || // υ
    small == 0x03B7 || // η
    small == 0x03C9; // ω

String? _greekLatin(int small) => switch (small) {
  0x03B1 => 'a',
  0x03B2 => 'b',
  0x03B3 => 'g',
  0x03B4 => 'd',
  0x03B5 => 'e',
  0x03B6 => 'z',
  0x03B7 => 'ē',
  0x03B8 => 'th',
  0x03B9 => 'i',
  0x03BA => 'k',
  0x03BB => 'l',
  0x03BC => 'm',
  0x03BD => 'n',
  0x03BE => 'x',
  0x03BF => 'o',
  0x03C0 => 'p',
  0x03C1 => 'r',
  0x03C2 || 0x03C3 => 's',
  0x03C4 => 't',
  0x03C5 => 'y',
  0x03C6 => 'ph',
  0x03C7 => 'ch',
  0x03C8 => 'ps',
  0x03C9 => 'ō',
  _ => null,
};

String _greek(String text) {
  // Letters with their marks: the rough breathing, iota below, diaeresis.
  final origs = <int>[];
  final smalls = <int>[];
  final marks = <int>[];
  for (final rune in decompose(text)) {
    if (isMark(rune) && origs.isNotEmpty) {
      if (rune == 0x314) {
        marks[marks.length - 1] |= _greekRough;
      } else if (rune == 0x308) {
        marks[marks.length - 1] |= _greekDiaeresis;
      }
    } else {
      origs.add(rune);
      smalls.add(rune >= 0x0391 && rune <= 0x03A9 && rune != 0x03A2 ? rune + 0x20 : rune);
      marks.add(0);
    }
  }
  final out = StringBuffer();
  final len = origs.length;
  for (var i = 0; i < len; i++) {
    final orig = origs[i], small = smalls[i], mark = marks[i];
    var latin = _greekLatin(small);
    if (latin == null) {
      out.writeCharCode(orig);
      continue;
    }
    final prevSmall = i > 0 ? smalls[i - 1] : 0;
    final nextSmall = i + 1 < len ? smalls[i + 1] : 0;
    final nextMark = i + 1 < len ? marks[i + 1] : 0;
    if (small == 0x03B3 &&
        (nextSmall == 0x03B3 ||
            nextSmall == 0x03BA ||
            nextSmall == 0x03BE ||
            nextSmall == 0x03C7)) {
      latin = 'n';
    }
    if (small == 0x03C5) {
      final afterVowel =
          (prevSmall == 0x03B1 ||
              prevSmall == 0x03B5 ||
              prevSmall == 0x03B7 ||
              prevSmall == 0x03BF) &&
          (mark & _greekDiaeresis) == 0;
      if (afterVowel || (nextSmall == 0x03B9 && (nextMark & _greekDiaeresis) == 0)) {
        latin = 'u';
      }
    }
    final vowel = _isGreekVowel(small);
    final prevVowel = _isGreekVowel(prevSmall);
    final rough =
        (mark & _greekRough) != 0 ||
        // On a diphthong the breathing stands on its second letter.
        (vowel && !prevVowel && _isGreekVowel(nextSmall) && (nextMark & _greekRough) != 0);
    final second = vowel && prevVowel && (mark & _greekRough) != 0;
    if (small == 0x03C1 && rough) {
      latin = 'rh';
    } else if (rough && !second) {
      latin = 'h$latin';
    }
    if (orig == small) {
      out.write(latin);
    } else {
      out
        ..write(latin[0].toUpperCase())
        ..write(latin.substring(1));
    }
  }
  return out.toString();
}

const _arabicLetters = {
  0x621: 'ʾ', 0x623: 'ʾ', 0x624: 'ʾ', 0x625: 'ʾ', 0x626: 'ʾ', 0x628: 'b', 0x67E: 'p', //
  0x62A: 't', 0x62B: 'ṯ', 0x62C: 'ǧ', 0x686: 'č', 0x62D: 'ḥ', 0x62E: 'ḫ', 0x62F: 'd',
  0x630: 'ḏ', 0x631: 'r', 0x632: 'z', 0x698: 'ž', 0x633: 's', 0x634: 'š', 0x635: 'ṣ',
  0x636: 'ḍ', 0x637: 'ṭ', 0x638: 'ẓ', 0x639: 'ʿ', 0x63A: 'ġ', 0x641: 'f', 0x642: 'q',
  0x643: 'k', 0x6A9: 'k', 0x6AF: 'g', 0x644: 'l', 0x645: 'm', 0x646: 'n', 0x647: 'h',
  0x648: 'w', 0x64A: 'y', 0x6CC: 'y', 0x629: 'h',
};

const _arSilent = 1 << 0;
const _arShadda = 1 << 1;
const _arLong = 1 << 2;
const _arFatha = 1 << 3;
const _arDamma = 1 << 4;
const _arKasra = 1 << 5;
const _arFathatan = 1 << 6;
const _arDammatan = 1 << 7;
const _arKasratan = 1 << 8;
const _arAnyMark = 1 << 9;

String _arabic(String text, {required bool persian}) => text.contains(' ')
    ? text.split(' ').map((w) => _arabicWord(w, persian: persian)).join(' ')
    : _arabicWord(text, persian: persian);

String _arabicWord(String word, {required bool persian}) {
  final letters = <int>[];
  final flags = <int>[];
  final shorts = <String>[];
  var vocalised = false;
  for (final rune in word.runes) {
    if (rune == 0x640 || rune == 0x200C) continue;
    if (isMark(rune) && letters.isNotEmpty) {
      final idx = letters.length - 1;
      var f = flags[idx] | _arAnyMark;
      switch (rune) {
        case 0x652 || 0x6E1:
          f |= _arSilent;
        case 0x651:
          f |= _arShadda;
        case 0x670:
          f |= _arLong;
        case 0x64E:
          if ((f & _arFatha) == 0) {
            f |= _arFatha;
            shorts[idx] = shorts[idx].isEmpty ? 'a' : '${shorts[idx]}a';
            vocalised = true;
          }
        case 0x64F:
          if ((f & _arDamma) == 0) {
            f |= _arDamma;
            shorts[idx] = shorts[idx].isEmpty ? 'u' : '${shorts[idx]}u';
            vocalised = true;
          }
        case 0x650:
          if ((f & _arKasra) == 0) {
            f |= _arKasra;
            shorts[idx] = shorts[idx].isEmpty ? 'i' : '${shorts[idx]}i';
            vocalised = true;
          }
        case 0x64B:
          if ((f & _arFathatan) == 0) {
            f |= _arFathatan;
            shorts[idx] = shorts[idx].isEmpty ? 'an' : '${shorts[idx]}an';
            vocalised = true;
          }
        case 0x64C:
          if ((f & _arDammatan) == 0) {
            f |= _arDammatan;
            shorts[idx] = shorts[idx].isEmpty ? 'un' : '${shorts[idx]}un';
            vocalised = true;
          }
        case 0x64D:
          if ((f & _arKasratan) == 0) {
            f |= _arKasratan;
            shorts[idx] = shorts[idx].isEmpty ? 'in' : '${shorts[idx]}in';
            vocalised = true;
          }
      }
      flags[idx] = f;
    } else {
      letters.add(rune);
      flags.add(0);
      shorts.add('');
    }
  }
  final out = StringBuffer();
  final len = letters.length;
  var vowel = '';
  var skip = false, assimilated = false;
  for (var i = 0; i < len; i++) {
    if (skip) {
      skip = false;
      continue;
    }
    final letter = letters[i], f = flags[i], short = shorts[i];
    final last = i + 1 == len;
    final long = (f & _arLong) != 0 ? 'ā' : '';
    final silent = (f & _arSilent) != 0;
    final hasNext = !last;
    final nextLetter = hasNext ? letters[i + 1] : 0;
    final nextFlags = hasNext ? flags[i + 1] : 0;
    final hasThird = i + 2 < len;
    final thirdLetter = hasThird ? letters[i + 2] : 0;
    final thirdFlags = hasThird ? flags[i + 2] : 0;
    final isAlif = letter == 0x627 || letter == 0x671;
    if (isAlif && vocalised && short.isEmpty && hasNext) {
      // The article, which takes on the sound of some letters: ar-raḥmān.
      if (nextLetter == 0x644 &&
          hasThird &&
          ((nextFlags & _arSilent) != 0 ||
              ((nextFlags & _arAnyMark) == 0 && (thirdFlags & _arShadda) != 0))) {
        final thirdShadda = (thirdFlags & _arShadda) != 0;
        final sound = thirdShadda ? _arabicLetters[thirdLetter] ?? 'l' : 'l';
        if (i == 0) out.write('a');
        // Allāh is written as one word.
        out.write(thirdLetter == 0x644 && thirdShadda ? 'l' : '$sound-');
        assimilated = thirdShadda;
        skip = true;
        vowel = '';
        continue;
      }
      // An alif that only carries the first vowel of a word.
      if ((nextFlags & _arSilent) != 0) {
        if (i == 0) out.write(hasThird && (thirdFlags & _arDamma) != 0 ? 'u' : 'i');
        vowel = '';
        continue;
      }
    }
    if (isAlif) {
      // Alif lengthens the vowel before it, or carries one at the start.
      if (i == 0) {
        out.write(short.isNotEmpty ? short : 'a');
      } else if (short.isNotEmpty) {
        // Many editions write the ending of šukran on the alif itself.
        out.write(vowel == 'a' && short == 'an' ? 'n' : short);
      } else if (vowel == 'a' || !vocalised) {
        final said = out.toString();
        out.clear();
        out.write(vowel == 'a' ? '${said.substring(0, said.length - 1)}ā' : '$said\u0101');
      }
      vowel = '';
      continue;
    }
    if (letter == 0x622) {
      out.write(i == 0 ? 'ā' : 'ʾā');
      vowel = '';
      continue;
    }
    if (letter == 0x649) {
      final said = out.toString();
      final before = vowel.isEmpty ? said : said.substring(0, said.length - vowel.length);
      out.clear();
      out.write(switch ((vowel, short)) {
        // Older print also writes a final ya like this.
        ('i', '') => '$beforeī',
        ('i', _) => '${said}y$short',
        // The ending of hudan stands before this letter or on it.
        ('an', _) || (_, 'an') => '${before}an',
        ('a', _) => '$beforeā',
        _ => '$said\u0101',
      });
      vowel = '';
      continue;
    }
    var latin = _arabicLetters[letter];
    if (latin == null) {
      out.writeCharCode(letter);
      vowel = '';
      continue;
    }
    final lengthens =
        short.isEmpty &&
        long.isEmpty &&
        (f & _arShadda) == 0 &&
        !silent &&
        ((letter == 0x648 && vowel == 'u') ||
            ((letter == 0x64A || letter == 0x6CC) && vowel == 'i'));
    if (lengthens) {
      final said = out.toString();
      out.clear();
      out.write('${said.substring(0, said.length - 1)}${vowel == 'u' ? 'ū' : 'ī'}');
      vowel = '';
      continue;
    }
    if (persian) latin = const {0x648: 'v', 0x62B: 's̱', 0x630: 'ẕ', 0x636: 'ż'}[letter] ?? latin;
    if (letter == 0x629) latin = short.isEmpty ? (vocalised ? 'h' : 'a') : 't';
    out.write(latin);
    if ((f & _arShadda) != 0 && !assimilated) out.write(latin);
    assimilated = false;
    if (letter == 0x644 &&
        (f & _arShadda) != 0 &&
        (f & _arFatha) != 0 &&
        hasNext &&
        nextLetter == 0x647 &&
        (i > 0 && letters[i - 1] == 0x644)) {
      out.write('ā');
      vowel = '';
      continue;
    }
    // The pause form drops nothing: every written vowel is shown.
    out
      ..write(long.isEmpty ? short : '')
      ..write(long);
    vowel = long.isEmpty && !last ? short : '';
  }
  return out.toString();
}
