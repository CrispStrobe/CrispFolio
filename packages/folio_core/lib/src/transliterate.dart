import 'fold.dart';
import 'marks_layer.dart';
import 'unicode.dart';

/// Latin letters for [text], or null for languages without a rule. Greek
/// follows the scholarly convention (Library of Congress), Arabic and Persian
/// that of the Deutsche Morgenländische Gesellschaft. Arabic without vowel
/// signs gives only its consonants and long vowels. When [caseEndings] is false
/// for Arabic, final case and mood vowels are left out.
String? transliterate(String text, String language, {bool caseEndings = true}) => switch (familyOf(
  language,
)) {
  'greek' when language != 'cop' => _greek(text),
  'arabic' => () {
    final persian = const {'fa', 'fas', 'per'}.contains(language);
    final input = !caseEndings && hasCaseEndings(language) ? withoutArabicCaseEndings(text) : text;
    return _arabic(input, persian: persian);
  }(),
  _ => null,
};

const _greekLetters = {
  'α': 'a', 'β': 'b', 'γ': 'g', 'δ': 'd', 'ε': 'e', 'ζ': 'z', 'η': 'ē', 'θ': 'th', //
  'ι': 'i', 'κ': 'k', 'λ': 'l', 'μ': 'm', 'ν': 'n', 'ξ': 'x', 'ο': 'o', 'π': 'p',
  'ρ': 'r', 'σ': 's', 'ς': 's', 'τ': 't', 'υ': 'y', 'φ': 'ph', 'χ': 'ch', 'ψ': 'ps', 'ω': 'ō',
};

String _greek(String text) {
  final out = StringBuffer();
  // Letters with their marks: the rough breathing, iota below, diaeresis.
  final letters = <(String, Set<int>)>[];
  for (final rune in decompose(text)) {
    if (isMark(rune) && letters.isNotEmpty) {
      letters.last.$2.add(rune);
    } else {
      letters.add((String.fromCharCode(rune), {}));
    }
  }
  for (final (i, (letter, marks)) in letters.indexed) {
    final small = letter.toLowerCase();
    final next = i + 1 < letters.length ? letters[i + 1] : null;
    var latin = _greekLetters[small];
    if (latin == null) {
      out.write(letter);
      continue;
    }
    bool isVowel(int at) =>
        at >= 0 && at < letters.length && 'αειουηω'.contains(letters[at].$1.toLowerCase());
    if (small == 'γ' && next != null && 'γκξχ'.contains(next.$1.toLowerCase())) latin = 'n';
    final afterVowel =
        isVowel(i - 1) &&
        'αεηο'.contains(letters[i - 1].$1.toLowerCase()) &&
        !marks.contains(0x308);
    if (small == 'υ' &&
        (afterVowel || (next?.$1.toLowerCase() == 'ι' && !next!.$2.contains(0x308)))) {
      latin = 'u';
    }
    final rough =
        marks.contains(0x314) ||
        // On a diphthong the breathing stands on its second letter.
        (isVowel(i) && !isVowel(i - 1) && isVowel(i + 1) && next!.$2.contains(0x314));
    final second = isVowel(i) && isVowel(i - 1) && marks.contains(0x314);
    if (small == 'ρ' && rough) {
      latin = 'rh';
    } else if (rough && !second) {
      latin = 'h$latin';
    }
    out.write(letter == small ? latin : latin[0].toUpperCase() + latin.substring(1));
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
const _shortVowels = {0x64E: 'a', 0x64F: 'u', 0x650: 'i', 0x64B: 'an', 0x64C: 'un', 0x64D: 'in'};

String _arabic(String text, {required bool persian}) =>
    text.split(' ').map((w) => _arabicWord(w, persian: persian)).join(' ');

bool _isSilent(Set<int> marks) => marks.contains(0x652) || marks.contains(0x6E1);

String _arabicWord(String word, {required bool persian}) {
  final letters = <(int, Set<int>)>[];
  for (final rune in word.runes) {
    if (rune == 0x640 || rune == 0x200C) continue;
    if (isMark(rune) && letters.isNotEmpty) {
      letters.last.$2.add(rune);
    } else {
      letters.add((rune, {}));
    }
  }
  final vocalised = letters.any((l) => l.$2.any(_shortVowels.containsKey));
  final out = StringBuffer();
  var vowel = '';
  var skip = false, assimilated = false;
  for (final (i, (letter, marks)) in letters.indexed) {
    if (skip) {
      skip = false;
      continue;
    }
    final last = i + 1 == letters.length;
    final short = [for (final m in marks) ?_shortVowels[m]].join();
    final long = marks.contains(0x670) ? 'ā' : '';
    final silent = _isSilent(marks);
    final next = last ? null : letters[i + 1],
        third = i + 2 < letters.length ? letters[i + 2] : null;
    final isAlif = letter == 0x627 || letter == 0x671;
    if (isAlif && vocalised && short.isEmpty && next != null) {
      // The article, which takes on the sound of some letters: ar-raḥmān.
      if (next.$1 == 0x644 &&
          third != null &&
          (_isSilent(next.$2) || (next.$2.isEmpty && third.$2.contains(0x651)))) {
        final sound = third.$2.contains(0x651) ? _arabicLetters[third.$1] ?? 'l' : 'l';
        if (i == 0) out.write('a');
        // Allāh is written as one word.
        out.write(third.$1 == 0x644 && third.$2.contains(0x651) ? 'l' : '$sound-');
        assimilated = third.$2.contains(0x651);
        skip = true;
        vowel = '';
        continue;
      }
      // An alif that only carries the first vowel of a word.
      if (_isSilent(next.$2)) {
        if (i == 0) out.write(third?.$2.contains(0x64F) ?? false ? 'u' : 'i');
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
      out.write(String.fromCharCode(letter));
      vowel = '';
      continue;
    }
    final lengthens =
        short.isEmpty &&
        long.isEmpty &&
        !marks.contains(0x651) &&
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
    if (marks.contains(0x651) && !assimilated) out.write(latin);
    assimilated = false;
    if (letter == 0x644 &&
        marks.contains(0x651) &&
        marks.contains(0x64E) &&
        next?.$1 == 0x647 &&
        (i > 0 && letters[i - 1].$1 == 0x644)) {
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
