import 'dart:io';

import 'package:crispfolio/parts/latin_bert.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';

// Run with --dart-define=LATIN_LS_PACK=/path/to/lewis-short.folio
// and the CrispNLP latin_wsd.py helper running on loopback.
void main() {
  test('Georges differentiates creation and election and abstains on weak evidence', () async {
    Future<List<GeorgesHint>> read(String text) {
      final at = text.indexOf('creavit');
      return queryGeorges(text, [
        {
          'text': 'creavit',
          'lemma': 'creo',
          'pos': 'VERB',
          'start': at,
          'end': at + 7,
          'position': 2,
        },
      ]);
    }

    expect(
      (await read('In principio creavit Deus caelum et terram.')).single.definition,
      contains('erschaffen'),
    );
    expect((await read('Consulem creavit.')).single.definition, contains('erwählen'));
    expect(await read('Liberos creavit.'), isEmpty);
  }, skip: !const bool.fromEnvironment('GEORGES_LIVE'));

  const path = String.fromEnvironment('LATIN_LS_PACK');
  test('local BERT to installed LS', () async {
    final lines = await queryLatinBert('In urbe manet et in urbem venit.', [
      {'text': 'In', 'lemma': 'in', 'start': 0, 'end': 2, 'position': 1},
      {'text': 'in', 'lemma': 'in', 'start': 17, 'end': 19, 'position': 5},
    ], () async => Pack.open(File(path).readAsBytesSync()));
    expect(lines, ['In (#1) · I. With abl.', 'in (#5) · II. With acc.']);
  }, skip: path.isEmpty);
}
