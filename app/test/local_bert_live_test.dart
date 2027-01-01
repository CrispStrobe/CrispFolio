import 'dart:convert';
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

    final creation = (await read('In principio creavit Deus caelum et terram.')).single;
    expect(creation.definition, contains('erschaffen'));
    expect(creation.examples, hasLength(2));
    expect(creation.examples.first.cosine, greaterThanOrEqualTo(creation.examples.last.cosine));
    expect((await read('Consulem creavit.')).single.definition, contains('erwählen'));
    expect(await read('Liberos creavit.'), isEmpty);
  }, skip: !const bool.fromEnvironment('GEORGES_LIVE'));

  const fixture = String.fromEnvironment('GEORGES_PASSAGES_BASE64');
  if (fixture.isNotEmpty && const bool.fromEnvironment('GEORGES_LIVE')) {
    final cases = (jsonDecode(utf8.decode(base64Decode(fixture))) as List)
        .cast<Map<String, dynamic>>();
    for (final row in cases.where(
      (r) => r['matched'] == true || r['category'] == 'mismatch' || r['abstained'] == true,
    )) {
      test('Live Georges target ${row['ref']}', () async {
        final token = row['token'] as Map<String, dynamic>;
        final hints = await queryGeorges(row['text'] as String, [
          {...token, 'position': 1},
        ]);
        if (row['category'] == 'mismatch' || row['abstained'] == true) {
          expect(hints, isEmpty);
        } else {
          expect(hints.single.reviewed, isTrue);
          expect(hints.single.definition, row['definition']);
        }
      });
    }
  }

  const path = String.fromEnvironment('LATIN_LS_PACK');
  test('local BERT to installed LS', () async {
    final lines = await queryLatinBert('In urbe manet et in urbem venit.', [
      {'text': 'In', 'lemma': 'in', 'start': 0, 'end': 2, 'position': 1},
      {'text': 'in', 'lemma': 'in', 'start': 17, 'end': 19, 'position': 5},
    ], () async => Pack.open(File(path).readAsBytesSync()));
    expect(lines, ['In (#1) · I. With abl.', 'in (#5) · II. With acc.']);
  }, skip: path.isEmpty);
}
