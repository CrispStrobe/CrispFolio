import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info(String id) => PackInfo(
  id: id,
  title: 'Test',
  language: id.split('.').last,
  licence: Licence.parse('CC-BY-SA-4.0'),
  attribution: 'Test',
  source: 'https://doi.org/10.5281/zenodo.21065898',
);

Pack _sample(String id, String chapter, int first, int last) {
  final builder = PackBuilder(_info(id));
  for (var i = first; i <= last; i++) {
    builder.passage('$chapter.$i');
    builder.token('a');
  }
  return Pack.open(builder.build());
}

void main() {
  const ar = 'alcorpus-avic-met.ar', la = 'alcorpus-avic-met.la';
  test('merged chapters keep disjoint ranges in both directions', () {
    final a = _sample(ar, '5.5', 1, 2), b = _sample(la, '5.4', 1, 12);
    expect(counterpartPassages(a, 0, b), [10, 11]);
    expect(counterpartPassages(b, 11, a), [1, 0]);
    expect(counterpartPassages(b, 9, a), isEmpty);
    expect(counterpartPassages(a, 1, _sample(la, '5.4', 1, 11)), isEmpty);
    expect(counterpartPassages(a, 1, _sample('other.la', '5.4', 1, 12)), isEmpty);
    expect(counterpartPassages(a, -1, b), isEmpty);
  });
  test('reordered chapter and unsupported chapter', () {
    final b = _sample(la, '5.5', 1, 17);
    expect(counterpartPassages(_sample(ar, '5.8', 1, 10), 0, b).first, 10);
    expect(counterpartPassages(_sample(ar, '6.1', 1, 10), 0, b), isEmpty);
  });

  final snapshot = Platform.environment['ALCORPUS_SNAPSHOT'];
  test('every reviewed paragraph maps inside its counterpart range', () {
    final file = File('../../docs/alcorpus-chapters.json');
    final data =
        jsonDecode(
              (file.existsSync() ? file : File('docs/alcorpus-chapters.json')).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final editions = data['editions'] as Map<String, dynamic>;
    final packs = <String, Pack>{};
    for (final id in editions.keys) {
      final entry = editions[id] as Map<String, dynamic>;
      final xml = File('$snapshot/${entry["path"]}').readAsStringSync();
      packs[id] = Pack.open(importTei(xml, _info(id), paragraphs: true).pack.build());
    }
    (Pack, List<int>) range(Map<String, dynamic> a) {
      final pack = packs[a['edition']]!;
      final span = (a['paragraphs'] as List<dynamic>).cast<int>();
      return (
        pack,
        [
          for (var i = span.first; i <= span.last; i++)
            pack.find('${a["division"]}.${a["chapter"]}.$i').single,
        ],
      );
    }

    for (final link in (data['links'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      for (final (x, y) in [('arabic', 'latin'), ('latin', 'arabic')]) {
        final (source, here) = range(link[x] as Map<String, dynamic>);
        final (target, there) = range(link[y] as Map<String, dynamic>);
        for (final p in here) {
          final matches = counterpartPassages(source, p, target);
          expect(matches, isNotEmpty);
          expect(matches, everyElement(isIn(there)));
        }
      }
    }
  }, skip: snapshot == null);
}
