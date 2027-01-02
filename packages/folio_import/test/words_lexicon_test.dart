import 'dart:io';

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
    expect(
      [for (var i = 0; i < p.passageCount; i++) p.refs[i]],
      ['puella#N1', 'puellus#N2', 'sum#V5'],
    );
    expect(p.passageText(0), 'puella girl; maiden');
    expect(p.token(0), allOf(containsPair('lemma', 'puella'), containsPair('pos', 'N')));
    final head = p.annotationsOf(0).singleWhere((a) => a.type == 'head');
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
      ('zzz zzz deteri deterri', 'ADJ 1 1 X', 'deterior'),
      ('poss pot potu zzz', 'V 5 2 TO_BEING', 'possum'),
      ('coepi coep coep coept', 'V 3 1 X', 'coepi'),
      ('inqui inqu zzz zzz', 'V 7 2 X', 'inquam'),
      ('inqui inqu zzz zzz', 'V 7 2 IMPERS', 'inquit'),
      ('du secund bin bis', 'NUM 1 2 X', 'duo'),
      ('tr terti tern ter', 'NUM 1 3 X', 'tres'),
      ('ducent ducentesim ducen ducent', 'NUM 1 4 X', 'ducenti'),
      ('centensim', 'NUM 2 0 ORD', 'centensimus'),
      ('ill ill', 'PRON 6 1 ADJECT', 'ille'),
      ('h hu', 'PRON 3 1 ADJECT', 'hic'),
      ('i e', 'PRON 4 1 PERS', 'is'),
      ('i e', 'PRON 4 2 DEMONS', 'idem'),
      ('n nostr', 'PRON 5 3 PERS', 'nos'),
      ('zzz s', 'PRON 5 4 REFLEX', 'sui'),
      ('qu cu', 'PRON 1 0 REL', 'qui'),
      ('qu cu', 'PRON 1 0 INTERR', 'quis'),
      ('aliqu alicu', 'PRON 1 0 INDEF', 'aliquis'),
    ]) {
      expect(headwordOf(stems.split(' '), codes.split(' ')), word);
    }
  });

  test('degrees with a stem of their own are entries too', () {
    final stems = ['bon', 'bon', 'meli', 'opti'].map((s) => s.padRight(19)).join();
    final line = '${'${stems}ADJ    1 1 X'.padRight(110)}good, honest';
    final p = Pack.open(importWordsLexicon(line, info()).pack.build());
    expect(
      [for (var i = 0; i < p.passageCount; i++) p.refs[i]],
      ['bonus#ADJ1', 'melior#ADJ1', 'optimus#ADJ1', 'sum#V5'],
    );
    expect(p.passageText(1), 'melior Comparative of bonus: good, honest');
  });

  test('derived WORDS articles preserve cardinal, ordinal, adverb and compound keys', () {
    String row(String stems, String tags, String gloss) {
      final fields = stems.split(' ').map((s) => s.padRight(19)).join().padRight(76);
      return '$fields${tags.padRight(24)}X X X A O $gloss';
    }

    final result = importWordsLexicon(
      [
        row('tr terti tern ter', 'NUM 1 3 X 3', 'three;'),
        row('septem septim septen sept', 'NUM 2 0 X 7', 'seven;'),
        row('septim', 'NUM 2 0 ORD 7', 'seven;'),
        row('un prim singul semel', 'NUM 1 1 X 1', 'one;'),
        row('uter utr', 'ADJ 1 4 POS', 'which of two;'),
        row('uter utr', 'ADJ 1 4 POS', '|(w/que) each of two;'),
        row('Thren Thren', 'N 2 1 M T', 'throne;'),
        row('thron thron', 'N 2 1 M T', 'Lamentations (pl. of Jeremiah); elegy;'),
        row('zzz zzz memin zzz', 'V 2 1 PERFDEF', 'remember;'),
        row('zzz zzz od os', 'V 3 1 PERFDEF', 'hate;'),
        row('vol vel volu zzz', 'V 6 2 X', 'wish;'),
      ].join('\n'),
      info(),
    );
    final p = Pack.open(result.pack.build());
    final articles = [for (var i = 0; i < p.passageCount; i++) p.passageText(i)];
    expect(
      articles,
      containsAll([
        'tres three;',
        'tertius 3rd',
        'ter 3 times',
        'septimus 7th',
        'semel once',
        'uter which of two;',
        'uterque each of two;',
        'thronus throne;',
        'threnus Lamentations (pl. of Jeremiah); elegy;',
        'memini remember;',
        'odi hate;',
        'volo wish;',
      ]),
    );
    expect(articles.where((a) => a.startsWith('septimus ')), hasLength(1));
  });

  // Optional integration check against the same digest-verified source the
  // reader downloads. Do not fetch a 6 MB dictionary for ordinary unit tests.
  if (Platform.environment['FOLIO_DICTLINE'] case final path?) {
    test('verified WORDS catalogue pack indexes Vulgate lemma candidates', () async {
      final result = await entryOf('whitaker-la').build((uri, {range}) => File(path).readAsBytes());
      final pack = Pack.open(result.pack.build());
      final layer = pack.layer('lemma~')!;
      final sought =
          'tertius septimus semel bis ter sexcenti uterque alter memini odi volo thronus threnus pretium holocaustum tribulatio ephi hin gomor batus anterior interior prior intimus pessimus summus proximus intra turibulum heredito superumerale Magdalena rugio pertranseo decet libet licet oportet piget pudet paenitet poenitet taedet miseret misceo stercus haereo heres reperio zelus zelo quartusdecimus quintadecimus sextusdecimus octavodecimus'
              .split(' ');
      final entries = {for (final lemma in sought) fold(lemma, 'la'): <String>[]};
      for (var p = 0; p < pack.passageCount; p++) {
        entries[layer.value(pack.start(p))]?.add(pack.passageText(p));
      }
      for (final e in entries.entries) {
        expect(e.value, isNotEmpty, reason: e.key);
      }
      expect(entries['thronus'], ['thronus throne;']);
      expect(entries['septimus'], ['septimus 7th']);
      expect(entries['tertius'], contains('tertius 3rd'));
    });
  }
}
