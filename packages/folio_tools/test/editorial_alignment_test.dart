import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

const _greekRevision = 'f6bef505cf1e977965a31dbbe545a1c726bb13e1';
const _petersRevision = '0282c8ffd368230fd484a3d506320cf0bf39681a';
const _greekId = 'tlg0086.tlg010.reader-grc';
const _petersId = 'tlg0086.tlg010.peters-eng';
const _petersSource = 'https://dev.oll.libertyfund.org/titles/peters-the-nicomachean-ethics/read';

PackInfo _info(bool greek, {String? revision}) => PackInfo(
  id: greek ? _greekId : _petersId,
  title: 'Nicomachean Ethics',
  language: greek ? 'grc' : 'en',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'synthetic fixture',
  source: greek ? 'https://aristotle.johnhboyer.com/' : _petersSource,
  revision: revision ?? (greek ? _greekRevision : _petersRevision),
);

Pack _greek({bool omit = false, bool duplicate = false, String? revision}) {
  final placeholder = PackBuilder(_info(true))
    ..passage('1094a')
    ..token('word');
  final chapters = aristotleChapters(Pack.open(placeholder.build()));
  final b = PackBuilder(_info(true, revision: revision));
  for (var i = 0; i < 176; i++) {
    final ref = '${1094 + i ~/ 2}${i.isEven ? 'a' : 'b'}';
    final offset = b.tokenCount;
    b.passage(ref);
    for (var t = 0; t < 80; t++) {
      b.token('g${i}_$t', after: ' ');
    }
    for (final c in chapters.where((c) => c.line.startsWith(ref))) {
      if (omit && c.book == 2 && c.chapter == 1) continue;
      final token = offset + int.parse(c.line.substring(ref.length)) - 1;
      final mark = Annotation('milestone', token, token, {
        'unit': 'line',
        'n': c.line,
        'placement': 'source',
      });
      b.annotations.add(mark);
      if (duplicate && c.book == 2 && c.chapter == 1) b.annotations.add(mark);
    }
  }
  return Pack.open(b.build());
}

Pack _peters(Pack greek, {bool omit = false, String? revision}) {
  final b = PackBuilder(_info(false, revision: revision));
  for (final (i, c) in aristotleChapters(greek).indexed) {
    final paragraphs = i < 45 ? 11 : 10;
    for (var p = 1; p <= paragraphs; p++) {
      if (omit && i == 50 && p == 3) continue;
      b.passage('${c.book}.${c.chapter}.$p');
      for (var t = 0; t < 5 + (p + i) % 12; t++) {
        b.token('e${i}_${p}_$t', after: ' ');
      }
    }
  }
  return Pack.open(b.build());
}

void _partition(Pack source, Pack target) {
  var next = 0;
  for (var i = 0; i < source.passageCount; i++) {
    final parts = partBeside(source, i, target);
    final lines = alignedLines(source, i, target);
    final fromLines = [for (final l in lines) ...l.other];
    expect(
      fromLines.fold(0, (n, s) => n + s.to - s.from),
      parts.fold(0, (n, s) => n + s.to - s.from),
    );
    for (final span in parts) {
      expect(span.from, next, reason: 'gap or repeat at ${source.refs[i]}');
      expect(span.to, greaterThan(span.from));
      expect(target.passageOf(span.from), target.passageOf(span.to - 1));
      next = span.to;
    }
  }
  expect(next, target.tokenCount);
}

void main() {
  test('generic structural cuts are monotone, inclusive at chapter starts and half-open', () {
    final a = [(key: '1.1', token: 0), (key: '1.2', token: 7), (key: '2.1', token: 12)];
    final b = [(key: '1.1', token: 0), (key: '1.2', token: 2), (key: '2.1', token: 80)];
    final map = EditorialAnchorMap.create(a, b, 13, 81)!;
    expect(map.project(-1), isNull);
    expect(map.project(13), isNull);
    expect(map.cut(13), 81);
    expect(map.project(7), (key: '1.2', token: 2, start: 2, end: 80));
    expect(map.project(12), (key: '2.1', token: 80, start: 80, end: 81));
    expect(map.cut(1), 0); // Legitimate empty projected row, not a forced word.
    expect(map.spans(6, 8).toList(), [
      (from: 6, to: 7, otherFrom: 1, otherTo: 2),
      (from: 7, to: 8, otherFrom: 2, otherTo: 17),
    ]);
    expect(EditorialAnchorMap.create(a, b.reversed.toList(), 13, 81), isNull);
    expect(EditorialAnchorMap.create(a, b.take(2).toList(), 13, 81), isNull);
    expect(EditorialAnchorMap.create(a, [b[0], b[0], b[2]], 13, 81), isNull);
    expect(EditorialAnchorMap.create(a, [b[0], (key: '1.2', token: 0), b[2]], 13, 81), isNull);
    expect(EditorialAnchorMap.create(a, b, 12, 81), isNull);
  });

  final greek = _greek(), peters = _peters(greek);
  test('registered pair produces reversible chapter maps and contiguous synchronized rows', () {
    expect(greek.passageCount, 176);
    expect(peters.passageCount, 1205);
    expect(registeredEditorialAlignment(greek, peters)!.source, hasLength(116));
    expect(standTogether(greek, peters), isTrue);
    expect(standTogether(peters, greek), isTrue);
    expect(linked(greek, peters), isFalse);
    expect(dividedAlike(greek, peters), isFalse);
    _partition(greek, peters);
    _partition(peters, greek);
  });

  test('explicit token selects the chapter in a crossing column; old maps are ignored', () {
    final map = registeredEditorialAlignment(greek, peters)!;
    final index = ParallelIndex(greek, peters);
    final c = map.source[1]; // Two chapters start in 1094a.
    expect(greek.passageOf(c.token), greek.passageOf(c.token - 1));
    final before = index.atToken(c.token - 1), after = index.atToken(c.token);
    expect(before.method, 'chapter');
    expect(after.method, 'chapter');
    expect(before.choices.every((p) => p.token < map.target[1].token), isTrue);
    expect(
      after.choices.every((p) => p.token >= map.target[1].token && p.token < map.target[2].token),
      isTrue,
    );
    final old = Uint8List(32 + 13 * greek.passageCount);
    final result = compareWithMap(greek, greek.passageOf(c.token), peters, old);
    expect(result.result.method, 'chapter');
    expect(result.replacement, isNull);
    expect(index.atToken(-1).choices, isEmpty);
    expect(index.atToken(greek.tokenCount).choices, isEmpty);
  });

  test('scroll uses the visible word on either side of chapter boundaries', () {
    for (final (a, b) in [(greek, peters), (peters, greek)]) {
      final map = registeredEditorialAlignment(a, b)!;
      final index = ParallelScrollIndex(a, b);
      for (final cut in map.source.skip(1)) {
        for (final token in [cut.token - 1, cut.token]) {
          final projection = map.project(token)!;
          final place = index.at(a.passageOf(token), token)!;
          expect(place.method, 'chapter');
          expect(place.token, projection.token);
          expect(place.passage, b.passageOf(projection.token));
          expect(place.token, inInclusiveRange(projection.start, projection.end - 1));
        }
      }
    }
    final incomplete = _greek(omit: true);
    expect(ParallelScrollIndex(incomplete, peters).at(0, 0, allowEstimated: true), isNull);
  });

  test('comparison exports label estimates and refuse synthetic translation coordinates', () {
    final jsonl = utf8.decode(exportText(greek, 'jsonl', beside: [peters], passages: [0]));
    final row = jsonDecode(jsonl.trim()) as Map<String, dynamic>;
    expect(row['alignment'], {_petersId: 'chapter-estimate'});
    final csv = utf8.decode(exportText(greek, 'csv', beside: [peters], passages: [0]));
    expect(csv, contains(',alignment'));
    expect(csv, contains('chapter-estimate'));
    final plain = utf8.decode(exportText(greek, 'text', beside: [peters], passages: [0]));
    expect(plain, contains('not a verified sentence or word alignment'));
    expect(
      () => exportText(greek, 'tmx', beside: [peters], passages: [0]),
      throwsA(isA<UserError>()),
    );
    for (final (a, b) in [(greek, peters), (peters, greek)]) {
      final teiText = utf8.decode(exportText(a, 'tei', beside: [b], passages: [0, 1]));
      expect(validateTeiExport(teiText).issues, isEmpty);
      final tei = XmlDocument.parse(teiText);
      final documents = tei
          .findAllElements('text')
          .where((e) => e.getAttribute('n') != null)
          .toList();
      expect(documents.map((e) => e.getAttribute('n')), [a.info.id, b.info.id]);
      expect(tei.findAllElements('licence').map((e) => e.getAttribute('corresp')), [
        '#edition0',
        '#edition1',
      ]);
      expect(documents.map((e) => e.getAttribute('xml:id')), ['edition0', 'edition1']);

      for (final (i, edition) in [a, b].indexed) {
        final refs = documents[i].findAllElements('ab').map((e) => e.getAttribute('n'));
        expect(
          refs,
          everyElement(isIn([for (var p = 0; p < edition.passageCount; p++) edition.refs[p]])),
        );
      }
      final ids = tei.findAllElements('ab').map((e) => e.getAttribute('xml:id')).toSet();
      expect(tei.findAllElements('linkGrp').single.getAttribute('type'), 'chapter-estimate');
      for (final link in tei.findAllElements('link')) {
        expect(
          link.getAttribute('target')!.split(' ').map((s) => s.substring(1)),
          everyElement(isIn(ids)),
        );
      }
    }
    final singlePetersTei = utf8.decode(exportText(peters, 'tei', passages: [0]));
    expect(validateTeiExport(singlePetersTei).issues, isEmpty);
    expect(singlePetersTei, contains('n="1.1.1"'));
  });

  test('missing, duplicate or unreviewed sources cannot create chapter alignment', () {
    for (final broken in [_greek(omit: true), _greek(duplicate: true)]) {
      expect(registeredEditorialAlignment(broken, peters), isNull);
      expect(standTogether(broken, peters), isFalse);
      expect(ParallelIndex(broken, peters).at(0).choices, isEmpty);
    }
    expect(registeredEditorialAlignment(greek, _peters(greek, omit: true)), isNull);
    expect(registeredEditorialAlignment(greek, _peters(greek, revision: 'new')), isNull);
    expect(registeredEditorialAlignment(_greek(revision: 'new'), peters), isNull);
  });

  final greekFile = Platform.environment['ETHICS_GREEK_JSON'];
  final petersFile = Platform.environment['PETERS_ETHICS_TEI'];
  test(
    'actual immutable ethics pair: all chapters, row coverage and held-out projection',
    () async {
      final collection = collections.firstWhere((c) => c.id == 'aristotle');
      final works = await worksOf(collection);
      Future<Pack> load(String id, String path, String digest) async {
        final bytes = await File(path).readAsBytes();
        expect(sha256.convert(bytes).toString(), digest);
        final entry = collection.entry(works.singleWhere((w) => w.id == id));
        final imported = await entry.build((uri, {range}) async => bytes);
        return Pack.open(imported.pack.build());
      }

      final grc = await load(
        _greekId,
        greekFile!,
        'c2a26d5c998c23a6c36395fa39956d68da8d4d6de6302effa3e92b4fa39c45ce',
      );
      final en = await load(
        _petersId,
        petersFile!,
        'ddb8168c762aae74c70183ab20b21575dd6bb204099799468bfa4f3635c891ef',
      );
      for (final (source, target) in [(en, grc), (grc, en)]) {
        final map = registeredEditorialAlignment(source, target)!;
        expect(map.source, hasLength(116));
        final index = ParallelIndex(source, target);
        final held = EditorialAnchorMap.create(
          [for (var i = 0; i < map.source.length; i += 2) map.source[i]],
          [for (var i = 0; i < map.target.length; i += 2) map.target[i]],
          source.tokenCount,
          target.tokenCount,
        )!;
        String chapter(int token) => map.target.lastWhere((c) => c.token <= token).key;
        var old = 0, improved = 0, n = 0;
        for (var p = 0; p < source.passageCount; p++) {
          final mid = (source.start(p) + source.end(p)) ~/ 2;
          final gold = map.project(mid)!;
          final result = index.at(p);
          expect(result.method, 'chapter');
          expect(result.choices.first.token, gold.token);
          expect(result.choices.every((c) => c.token >= gold.start && c.token < gold.end), isTrue);
          if (map.source.indexWhere((c) => c.key == gold.key).isEven) continue;
          n++;
          final baseline =
              ((source.start(p) + source.end(p)) / 2 * target.tokenCount / source.tokenCount)
                  .round()
                  .clamp(0, target.tokenCount - 1);
          if (chapter(baseline) == gold.key) old++;
          if (chapter(held.project(mid)!.token) == gold.key) improved++;
        }
        print(
          '${source.info.language} -> ${target.info.language}: $n held-out chapter queries; proportional $old, anchor-interpolated $improved; ${source.passageCount} bounded previews.',
        );
        expect(improved / n, greaterThan(.95));
        expect(improved, greaterThan(old));
        _partition(source, target);
        // Actual edition bytes: check conservative statistical refinement in
        // one chapter per book. This is coverage, not sentence-level gold.
        var windows = 0, accepted = 0;
        for (final anchor in map.source.where((a) => a.key.endsWith('.1'))) {
          final p = source.passageOf(anchor.token);
          final window = refinementWindow(source, p, target);
          if (window == null) continue;
          windows++;
          final result = await ParallelRefinement.build(source, target, window);
          accepted += result.spans.length;
          for (final span in result.spans) {
            expect(span.from, greaterThanOrEqualTo(window.from));
            expect(span.to, lessThanOrEqualTo(window.to));
            expect(span.start, greaterThanOrEqualTo(window.start));
            expect(span.end, lessThanOrEqualTo(window.end));
          }
        }
        print(
          '${source.info.language} -> ${target.info.language}: $windows actual chapter windows; $accepted proposed statistical spans.',
        );
      }
    },
    skip: greekFile == null || petersFile == null
        ? 'Set both verified immutable Ethics payloads.'
        : false,
  );
}
