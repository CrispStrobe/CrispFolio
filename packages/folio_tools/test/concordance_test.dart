import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  Pack edition(String id, {bool tagged = false, String refs = 'plain'}) {
    final b = PackBuilder(
      PackInfo(
        id: id,
        title: id,
        language: 'grc',
        licence: Licence.parse('CC-BY-4.0'),
        attribution: 'Editor',
        source: 'source',
        edition: '1900',
        revision: 'r1',
        references: refs,
      ),
    );
    b.passage('1.1:u1');
    b.token('πρῶτον');
    b.passage('1.2:u2');
    for (final form in ['λόγος', 'λογος', 'λόγον']) {
      b.token(
        form,
        layers: tagged
            ? {'lemma': 'λόγος', 'strong': 'G03056+G1', 'morph': form == 'λόγον' ? 'ACC' : 'NOM'}
            : {},
      );
    }
    b.annotations.add(Annotation('reading', 1, 2, {'text': 'λόγος'}));
    b.passage('2.1:u3');
    b.token('ἄλλο');
    return Pack.open(b.build());
  }

  final library = MemoryLibrary([
    edition('a', tagged: true),
    edition('b'),
    edition('notes', refs: 'commentary'),
  ]);
  final cmd = commands.singleWhere((c) => c.name == 'kwic');
  Future<Json> query(Json a) async => cmd(library, {'text': 'all', 'word': 'λογος', ...a});
  test('edition counts, bounded context, duplicate ids and apparatus exclusion', () async {
    final r = await query({'text': 'a,b,a,notes', 'limit': 1});
    expect(r['occurrences'], 4);
    expect(r['passages'], 2);
    expect((r['skipped'] as Map).keys, contains('notes'));
    final first = (r['editions'] as List).first as Json;
    expect((first['source'] as Json)['revision'], 'r1');
    final hit = (first['samples'] as List).single as Json;
    expect(hit['left'], '');
    expect(hit['right'], isNot(contains('ἄλλο')));
    expect(hit['ref'], '1.2:u2');
    expect(cmd.show(r), contains('[λόγος]'));
    expect((await query({'mode': 'exact'}))['occurrences'], 2);
  });
  test('missing layers stay explicit, pagination leaves counts intact', () async {
    final r = await query({'mode': 'lemma', 'offset': 2});
    expect(r['occurrences'], 3);
    expect((r['skipped'] as Map)['b'], 'Missing lemma');
    final e = (r['editions'] as List).single as Json;
    expect(e['covered_tokens'], 3);
    expect(((e['samples'] as List).single as Json)['form'], 'λόγον');
    expect((await query({'mode': 'strong', 'word': 'g3056', 'morph': 'ACC'}))['occurrences'], 1);
    expect((await query({'mode': 'lemma', 'limit': 0}))['occurrences'], 3);
    expect((await query({'language': 'syc'}))['editions'], isEmpty);
  });
  test('section filters the numerator and denominator, unknown coverage has no rate', () async {
    final r = await query({'section': '1', 'text': 'a,missing'});
    final e = (r['editions'] as List).single as Json;
    expect((r['skipped'] as Map).keys, contains('missing'));
    expect(e['tokens'], 4);
    expect(e['per_10000_covered_tokens'], 5000);
    expect(cmd.show(r), contains('5000.00 per 10,000'));
    final empty = await query({'section': '2', 'mode': 'lemma'});
    expect(((empty['editions'] as List).single as Json)['per_10000_covered_tokens'], isNull);
  });
  test('reject malformed or ambiguous searches', () async {
    for (final a in <Json>[
      {'mode': 'strong', 'word': '3056'},
      {'text': 'a,all'},
      {'mode': 'other'},
      {'word': ' '},
      {'limit': 101},
      {'offset': -1},
    ]) {
      await expectLater(query(a), throwsA(isA<UserError>()));
    }
  });
}
