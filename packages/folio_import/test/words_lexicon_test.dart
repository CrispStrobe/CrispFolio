import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo info() => PackInfo(
  id: 't',
  title: 'Test',
  language: 'la',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
  references: 'lexicon',
);

/// A dictionary line as WORDS writes it: four stem fields of 19, then the
/// part of speech at 76, the declension at 82, the gender at 86 and the
/// meaning at 110.
String entry(
  String stem, {
  String pos = 'N',
  String declension = '1',
  String gender = 'F',
  required String meaning,
}) {
  final b = StringBuffer(stem.padRight(19))
    ..write(''.padRight(19 * 3))
    ..write(pos.padRight(4))
    ..write('  ')
    ..write(declension.padLeft(2))
    ..write(' 1')
    ..write(gender.padLeft(2))
    ..write(' P')
    ..write(''.padRight(10))
    ..write('X X X B O ')
    ..write(meaning);
  return b.toString();
}

void main() {
  test('entries become passages with their headwords and meanings', () {
    final r = importWordsLexicon(
      [
        entry('puell', meaning: 'girl; maiden'),
        entry('puell', declension: '2', gender: 'M', meaning: 'boy'),
      ].join('\n'),
      info(),
    );
    final p = Pack.open(r.pack.build());
    expect([for (var i = 0; i < p.passageCount; i++) p.refs[i]], ['puella#N1', 'puellus#N2']);
    expect(p.passageText(0), 'puella girl; maiden');
    expect(p.token(0), allOf(containsPair('lemma', 'puella'), containsPair('pos', 'N')));
    final head = p.annotationsOf(0).single;
    expect(head.type, 'head');
    expect(head.data, {'text': 'puella', 'morph': 'N 1 F', 'gloss': 'girl; maiden'});
  });

  test('an entry without a stem is counted, not thrown', () {
    final r = importWordsLexicon('zzz', info());
    expect(r.warnings, {'entry without a stem': 1});
  });

  test('headwords are the forms that dictionaries have', () {
    for (final (stems, codes, word) in [
      ('am am amav amat', 'V 1 1 X', 'amo'),
      ('hort hort zzz hortat', 'V 1 1 DEP', 'hortor'),
      ('zzz zzz memin zzz', 'V 3 1 PERFDEF', 'memini'),
      ('bell bell', 'N 2 2 N', 'bellum'),
      ('ager agr', 'N 2 3 M', 'ager'),
      ('bon bon meli opti', 'ADJ 1 1 X', 'bonus'),
    ]) {
      expect(headwordOf(stems.split(' '), codes.split(' ')), word);
    }
  });
}
