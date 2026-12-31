import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/alcorpus_cited_data.g.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

Map<String, dynamic> obj(dynamic value) => (value as Map).cast<String, dynamic>();

void main() {
  test('TEI boundary inspection preserves bytes and exact intra-word cuts', () {
    const xml =
        '<TEI><text><body><pb n="page"/><p n="first">ab'
        '<lb n="line" break="no"/>cd <milestone n="section" unit="section"/>word'
        '<note><milestone n="ignored" unit="section"/>comment</note></p>'
        '<p n="second">last</p><pb n="end"/></body></text></TEI>';
    PackInfo info() => PackInfo(
      id: 'test.la',
      title: 'Test',
      language: 'la',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution: 'Test',
      source: 'https://example.invalid/test',
    );
    final audit = TeiBoundaryAudit();
    final normal = importTei(xml, info(), paragraphs: true).pack.build();
    final observed = importTei(
      xml,
      info(),
      paragraphs: true,
      boundaryAudit: audit,
      prepare: (text) {
        for (final e in text.descendantElements) {
          if (const {'p', 'pb', 'lb', 'milestone'}.contains(e.localName)) {
            audit.track(e, e.getAttribute('n')!);
          }
        }
      },
    ).pack.build();
    expect(observed, orderedEquals(normal));
    expect(Pack.open(normal).tokenCount, 3);
    expect(audit.places, {
      'page': (token: 0, within: 0),
      'first': (token: 0, within: 0),
      'line': (token: 0, within: 2),
      'section': (token: 1, within: 0),
      'second': (token: 2, within: 0),
      'end': (token: 3, within: 0),
    });
  });
  final local = File('docs/benchmarks/ari06-cited-reader-ranges.json');
  final data = obj(
    jsonDecode((local.existsSync() ? local : File('../../${local.path}')).readAsStringSync()),
  );
  final pins = obj(data['packs']);
  test('generated tables match all verified receipts and half-open disjoint intervals', () {
    expect(citedRangePacks.length, 17);
    expect(citedRangePairs.length, 9);
    expect(citedRangePairs.values.fold(0, (n, rows) => n + rows.length), 2503);
    for (final entry in pins.entries) {
      final p = obj(entry.value);
      expect(citedRangePacks[entry.key], (p['sha256'], p['revision'], p['tokens'], p['passages']));
    }
    for (final p in (data['pairs'] as List).map(obj)) {
      final source = p['source'] as String, target = p['target'] as String;
      final rows = citedRangePairs[(source, target)]!;
      expect(rows.length, p['readerRanges']);
      var a = 0, b = 0;
      for (final (i, row) in rows.indexed) {
        expect([
          row.$1,
          row.$2,
          row.$3,
          row.$4,
          row.$5,
          row.$6,
        ], (p['ranges'][i] as List).take(6).toList());
        expect(row.$1, greaterThanOrEqualTo(a));
        expect(row.$2, inInclusiveRange(row.$1 + 1, citedRangePacks[source]!.$3));
        expect(row.$3, greaterThanOrEqualTo(b));
        expect(row.$4, inInclusiveRange(row.$3 + 1, citedRangePacks[target]!.$3));
        a = row.$2;
        b = row.$4;
      }
    }
  });
  final snapshot = Platform.environment['ALCORPUS_CITED_SOURCE'];
  test(
    'all source-pinned real packs resolve both directions and reject gaps and altered bytes',
    () async {
      final collection = collections.singleWhere((c) => c.id == 'alcorpus');
      final works = {for (final w in await worksOf(collection)) w.id: w};
      final packs = <String, Pack>{};
      for (final entry in pins.entries) {
        final work = works[entry.key]!;
        final bytes = File('$snapshot/${work.id}.xml').readAsBytesSync();
        final pin = obj(entry.value);
        expect(sha256.convert(bytes).toString(), pin['sourceSha256']);
        final result = await collection.entry(work).build((uri, {range}) async => bytes);
        result.pack.info.revision = pin['revision'] as String;
        final pack = Pack.open(result.pack.build());
        expect(sha256.convert(pack.bytes).toString(), pin['sha256']);
        packs[work.id] = pack;
      }
      if (storeBuild) {
        for (final pack in packs.values) {
          expect(citedCounterpartEditions(pack), isEmpty);
        }
        return;
      }
      expect(
        citedCounterpartEditions(packs['alcorpus-albu-intro.ar']!),
        unorderedEquals(['alcorpus-albu-intro-her.la', 'alcorpus-albu-intro-js.la']),
      );
      for (final entry in citedRangePairs.entries) {
        final (a, b) = entry.key;
        final source = packs[a]!, target = packs[b]!;
        expect(citedCounterpartEditions(source), contains(b));
        expect(citedCounterpartEditions(target), contains(a));
        for (final reverse in [false, true]) {
          final x = reverse ? target : source, y = reverse ? source : target;
          var lastEnd = 0;
          for (final r in entry.value) {
            final (start, end, otherStart, otherEnd) = reverse
                ? (r.$3, r.$4, r.$1, r.$2)
                : (r.$1, r.$2, r.$3, r.$4);
            if (start > lastEnd) {
              expect(citedCounterpartRanges(x, x.passageOf(lastEnd), y, token: lastEnd), isEmpty);
            }
            for (final token in {start, end - 1}) {
              final p = x.passageOf(token);
              final hits = citedCounterpartRanges(x, p, y, token: token);
              expect(hits, hasLength(1), reason: '${x.info.id}:$token');
              final hit = hits.single;
              expect(
                (hit.targetFrom, hit.targetTo, hit.citationStart, hit.citationEndExclusive),
                (otherStart, otherEnd, r.$5, r.$6),
              );
              expect(hit.sourceFrom, greaterThanOrEqualTo(x.start(p)));
              expect(hit.sourceTo, lessThanOrEqualTo(x.end(p)));
              expect(citedCounterpartRanges(x, p, y), contains(hit));
            }
            lastEnd = end;
          }
          if (lastEnd < x.tokenCount) {
            expect(citedCounterpartRanges(x, x.passageOf(lastEnd), y, token: lastEnd), isEmpty);
          }
        }
        final first = entry.value.first;
        final p = source.passageOf(first.$1);
        final changed = Pack.open(
          PackBuilder.from(
            target,
            info: target.info.withNotes([...target.info.notes, 'changed']),
          ).build(),
        );
        expect(citedCounterpartEditions(changed), isEmpty);
        expect(citedCounterpartRanges(source, p, changed), isEmpty);
        expect(
          citedCounterpartRanges(
            source,
            p,
            packs.values.firstWhere(
              (x) =>
                  x.info.id != a &&
                  x.info.id != b &&
                  !citedCounterpartEditions(source).contains(x.info.id),
            ),
          ),
          isEmpty,
        );
        expect(citedCounterpartRanges(source, -1, target), isEmpty);
      }
    },
    skip: snapshot == null,
    timeout: const Timeout(Duration(minutes: 5)),
  );
  test('Anatoli Munich Cod. hebr. 106 f. 32v TEI witness imports cleanly', () {
    final direct = File('docs/witnesses/anatoli-munich-32v.xml');
    final source = (direct.existsSync() ? direct : File('../../${direct.path}')).readAsStringSync();
    final info = PackInfo(
      id: 'anatoli.munich-32v.he',
      title: 'Middle Commentary on De interpretatione (Hebrew manuscript excerpt)',
      author: 'Averroes',
      language: 'he',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: 'München, Bayerische Staatsbibliothek, Cod. hebr. 106, f. 32v',
      source: 'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00095513/manifest',
    );
    final result = importTei(source, info);
    expect(result.warnings, isEmpty);
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 1);
    expect(pack.refs[0], '32v.1');
    expect(pack.tokenCount, greaterThanOrEqualTo(60));
    expect(pack.passageText(0), startsWith('ונאמר שהתיבות'));
    expect(pack.passageText(0), endsWith('בטבע לכל'));
  });
}
