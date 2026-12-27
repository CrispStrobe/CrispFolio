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
    expect(counterpartPassages(_sample(ar, '11.1', 1, 10), 0, b), isEmpty);
  });

  test('optional hints handle marked words, separate occurrences and Latin forms', () {
    final a = PackBuilder(_info(ar));
    a
      ..passage('5.5.1')
      ..token('وَالمَوْجُود')
      ..token('الموجود')
      ..passage('5.5.2')
      ..token('الحق');
    final b = PackBuilder(_info(la));
    b
      ..passage('5.4.11')
      ..token('alia')
      ..token('alia')
      ..token('alia')
      ..passage('5.4.12')
      ..token('Entibus');
    final source = Pack.open(a.build()), target = Pack.open(b.build());
    expect(counterpartCues(source, 0).map((c) => c.token), [0, 1]);
    expect(counterpartPassages(source, 0, target).first, 0);
    final hits = <int, int>{};
    expect(counterpartPassages(source, 0, target, cueToken: 0, cueHits: hits).first, 1);
    expect(hits, {1: 3});
    expect(counterpartPassages(source, 0, target, cueToken: 2).first, 0);
    expect(counterpartPassages(target, 1, source, cueToken: 3).first, 0);
  });

  test('unpaired endings and compressed sections stay separate', () {
    final a = _sample(ar, '10.4', 1, 10), b = _sample(la, '10.4', 1, 5);
    for (var p = 4; p < 8; p++) {
      expect(counterpartPassages(a, p, b), [2]);
    }
    expect(counterpartPassages(b, 2, a), everyElement(inInclusiveRange(4, 7)));
    for (final (chapter, last, other) in [('7.3', 25, 11), ('10.3', 7, 5)]) {
      final source = _sample(ar, chapter, 1, last), target = _sample(la, chapter, 1, other);
      expect(counterpartPassages(source, last - 2, target), isNotEmpty);
      expect(counterpartPassages(source, last - 1, target), isEmpty);
      expect(counterpartPassages(target, other - 1, source), isNot(contains(last - 1)));
    }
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

    final arabic = packs[ar]!, latin = packs[la]!;
    void check(String here, String there, String term) {
      final p = arabic.find(here).single;
      final cue = counterpartCues(arabic, p).firstWhere((c) => c.text.contains(term));
      final choices = counterpartPassages(arabic, p, latin, cueToken: cue.token);
      expect(choices.take(2), contains(latin.find(there).single), reason: here);
    }

    final screen = data['screen'] as Map<String, dynamic>;
    for (final c in (screen['checks'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      final prefix = '${c["division"]}.${c["chapter"]}.';
      String ref(String side) => '$prefix${(c[side] as Map<String, dynamic>)["paragraph"]}';
      check(ref('arabic'), ref('latin'), c['candidate'] as String);
    }
    for (final entry in const {
      '4.1.20': '4.1.14',
      '4.2.1': '4.2.1',
      '5.1.20': '5.1.9',
      '5.1.21': '5.1.9',
      '5.1.23': '5.1.10',
      '5.1.28': '5.1.12',
      '5.8.1': '5.5.12',
    }.entries) {
      check(entry.key, entry.value, 'الموجود');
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
  test('commentary numbering skips the inserted Latin material', () {
    final ar = _sample('alcorpus-aver-mcint.ar', '1.6', 1, 24);
    final la = _sample('alcorpus-aver-mcint.la', '1.3', 1, 26);
    expect(counterpartPassages(ar, 2, la), [2]);
    expect(counterpartPassages(ar, 3, la), [5]);
    expect(counterpartPassages(la, 3, ar), isEmpty);
    expect(counterpartPassages(la, 4, ar), isEmpty);
    expect(counterpartPassages(la, 5, ar), [3]);
  });

  test('partial Logic edition never covers the later Arabic books', () {
    final a = _sample('alcorpus-gazali-maqasid.ar', '1.2.1', 1, 3);
    expect(counterpartEdition(a), 'alcorpus-gazali-maqasid-log.la');
    expect(counterpartPassages(a, 0, _sample('alcorpus-gazali-maqasid.la', '1.1', 1, 3)), isEmpty);
  });

  final extended = Platform.environment['ALCORPUS_LINK_SNAPSHOT'];
  test('pinned Logic and commentary packs map both ways', () {
    final registry = File('../../tool/alcorpus_works.json');
    final data =
        jsonDecode(
              (registry.existsSync() ? registry : File('tool/alcorpus_works.json'))
                  .readAsStringSync(),
            )
            as Map<String, dynamic>;
    Pack read(String id) {
      final work = (data['works'] as List<dynamic>).cast<Map<String, dynamic>>().singleWhere(
        (w) => w['id'] == id,
      );
      final xml = File('$extended/${work["path"]}').readAsStringSync();
      return Pack.open(importTei(xml, _info(id), paragraphs: true).pack.build());
    }

    for (final (arId, laId, n, m) in [
      ('alcorpus-gazali-maqasid.ar', 'alcorpus-gazali-maqasid-log.la', 84, 219),
      ('alcorpus-aver-mcint.ar', 'alcorpus-aver-mcint.la', 96, 96),
    ]) {
      final a = read(arId), b = read(laId);
      for (final (source, target, count) in [(a, b, n), (b, a, m)]) {
        var linked = 0;
        for (var i = 0; i < source.passageCount; i++) {
          final matches = counterpartPassages(source, i, target);
          if (matches.isEmpty) continue;
          linked++;
          expect(source.refs[i], isNot(contains('.head')));
          for (final j in matches) {
            expect(target.refs[j], isNot(contains('.head')));
            if (n == 96) {
              expect(counterpartPassages(target, j, source), [i]);
            } else {
              final ar = source == a ? source.refs[i] : target.refs[j];
              final la = source == b ? source.refs[i] : target.refs[j];
              expect(ar, startsWith('1.1.${la.split(".")[1]}.'));
            }
          }
        }
        expect(linked, count, reason: source.info.id);
      }
    }
  }, skip: extended == null);
}
