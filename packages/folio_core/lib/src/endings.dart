import 'unicode.dart';

/// Whether the last vowels of words in [language] mostly tell the case or mood,
/// so that a reader may want to do without them.
bool hasVowelEndings(String language) => const {'ar', 'ara'}.contains(language.split('-').first);

/// Short vowels, those with nun, and the sign for no vowel. The doubling of a
/// letter belongs to the word.
const _vowels = {0x64B, 0x64C, 0x64D, 0x64E, 0x64F, 0x650, 0x652};
const _an = 0x64B, _alif = 0x627, _bareYa = 0x649, _tatweel = 0x640;

/// The Arabic word [marked] without the vowel of its last letter, as in pausa.
/// What is there in [printed], the same word before, stays; and so does the
/// vowel of a word of one letter, which is all that it has.
String withoutEnding(String marked, String printed) {
  final word = marked.runes.toList(), letters = _letters(word);
  if (letters.length < 2) return marked;
  final before = printed.runes.toList(), old = _letters(before);
  bool wasThere(int fromLast, int mark) {
    if (old.length <= fromLast) return false;
    final at = old.length - 1 - fromLast;
    final end = fromLast == 0 ? before.length : old[at + 1];
    return before.sublist(old[at], end).contains(mark);
  }

  final last = letters.last, lastButOne = letters[letters.length - 2];
  // The ending -an stands on the letter before an alif that is not spoken.
  final silent = word[last] == _alif || word[last] == _bareYa;
  return String.fromCharCodes([
    for (final (i, c) in word.indexed)
      if (!(i > last && _vowels.contains(c) && !wasThere(0, c)) &&
          !(silent && i > lastButOne && i < last && c == _an && !wasThere(1, c)))
        c,
  ]);
}

/// Where the letters are.
List<int> _letters(List<int> word) => [
  for (final (i, c) in word.indexed)
    if (combiningClass(c) == 0 && c != _tatweel && c != 0x200C && c != 0x200D) i,
];
