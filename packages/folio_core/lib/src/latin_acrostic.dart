import 'fold.dart';
import 'pack.dart';

// Clementine spellings after Latin i/j and u/v folding.
const _letters = [
  'aleph',
  'beth',
  'ghimel',
  'daleth',
  'he',
  'uau',
  'zain',
  'heth',
  'teth',
  'iod',
  'caph',
  'lamed',
  'mem',
  'nun',
  'samech',
  'ain',
  'phe',
  'sade',
  'coph',
  'res',
  'sin',
  'tau',
];

int _index(String key) => _letters.indexOf(key == 'thau' ? 'tau' : key);

String? acrosticGloss(String word, String language) {
  final index = _index(fold(word, 'la'));
  if (index < 0) return null;
  final glyph = 'אבגדהוזחטיכלמנסעפצקרשת'[index];
  return switch (language) {
    'de' => 'hebräischer Buchstabe $glyph',
    'fr' => 'lettre hébraïque $glyph',
    _ => 'Hebrew letter $glyph',
  };
}

// Res, Sin and Nun also have ordinary lexical readings. Require both the
// stanza position and the spelling before interpreting a rubric.
bool isLatinAcrostic(Pack book, int token, String key) {
  if (book.info.references != 'bible') return false;
  final index = _index(key);
  if (index < 0) return false;
  final p = book.passageOf(token);
  final ref = book.refs[p];
  if (token != book.start(p)) {
    if (index != 0) return false;
    final previous = fold(book.layer('text')!.value(token - 1), 'la');
    return switch (ref) {
      'PSA.118.1' || 'PSA.119.1' => token == book.start(p) + 1 && previous == 'alleluia',
      'LAM.1.1' => previous == 'dixit',
      _ => false,
    };
  }
  final parts = ref.split('.');
  if (parts.length != 3) return false;
  final verse = int.tryParse(parts.last);
  if (verse == null) return false;
  if (parts.first == 'PSA' && (parts[1] == '118' || parts[1] == '119')) {
    return verse == 1 + 8 * index;
  }
  if (parts.first != 'LAM' || !const {'1', '2', '3', '4'}.contains(parts[1])) return false;
  // Pe precedes Ayin in Lamentations 2–4. Chapter 3 repeats each letter.
  final slot = parts[1] != '1' && (index == 15 || index == 16) ? 31 - index : index;
  return parts[1] == '3' ? verse > slot * 3 && verse <= slot * 3 + 3 : verse == slot + 1;
}
