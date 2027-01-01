import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/division_alignment.dart';
import 'package:folio_tools/src/translation.dart';
import 'package:folio_tools/src/models.dart';
import 'package:folio_tools/src/parallel_navigation.dart';
import 'package:folio_tools/src/parallel_scroll.dart';
import 'package:folio_tools/src/parallel_refinement.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:test/test.dart';

import '../tool/align_passages.dart';

class _Encoder implements Encoder {
  _Encoder(this.rows);
  final List<List<double>> rows;
  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final row in rows) {
      yield Float32List.fromList(row);
    }
  }
}

void main() {
  Pack book(String lang, List<int> sizes, int parts) {
    final builder = PackBuilder(
      PackInfo(
        id: lang,
        title: lang,
        language: lang,
        source: 'test',
        attribution: 'test',
        licence: Licence.parse('CC0-1.0'),
      ),
    );
    for (final (i, size) in sizes.indexed) {
      builder.passage('$i.head1');
      builder.token(lang);
      for (var p = 0; p < parts; p++) {
        builder.passage('$i.p$p');
        for (var j = p; j < size - 1; j += parts) {
          builder.token(lang == 'ar' ? 'نور' : 'light');
        }
      }
    }
    return Pack.open(builder.build());
  }

  test('an omitted chapter stays outside adjacent previews and cached results', () {
    final short = book('en', [46, 180, 84, 310, 130, 240], 5);
    for (final gap in [1, 3, 6]) {
      final long = book('ar', [23, 90, 42, 155, 65, 120]..insert(gap, 210), 2);
      final map = compareWithMap(long, 0, short, null).replacement!;
      for (var k = 0; k < 3; k++) {
        final missing = compareWithMap(long, 3 * gap + k, short, map);
        expect(missing.replacement, isNull);
        expect(missing.result.choices, isEmpty);
      }
      for (var i = 0; i < 6; i++) {
        final j = i < gap ? i : i + 1;
        final forward = compareWithMap(long, j * 3 + 1, short, map).result;
        final reverse = suggestParallel(short, i * 6 + 1, long);
        expect(forward.choices.first.passage ~/ 6, i);
        expect(reverse.choices.first.passage ~/ 3, j);
        expect(reverse.choices.every((p) => p.passage ~/ 3 == j), isTrue);
      }
    }
  });

  test('opt-in continuous structural estimates preserve moved and omitted chapter groups', () {
    final short = book('en', [46, 180, 84, 310, 130, 240], 5);
    for (final gap in [1, 3, 6]) {
      final long = book('ar', [23, 90, 42, 155, 65, 120]..insert(gap, 210), 2);
      final forward = ParallelScrollIndex(long, short);
      final reverse = ParallelScrollIndex(short, long);
      for (var k = 0; k < 3; k++) {
        final p = gap * 3 + k;
        expect(forward.at(p, long.start(p), allowEstimated: true), isNull);
      }
      for (var i = 0; i < 6; i++) {
        final j = i < gap ? i : i + 1;
        final p = j * 3 + 1;
        expect(forward.at(p, long.start(p)), isNull);
        final first = forward.at(p, long.start(p), allowEstimated: true)!;
        final last = forward.at(p, long.end(p) - 1, allowEstimated: true)!;
        expect(first.method, 'estimated');
        expect(first.passage ~/ 6, i);
        expect(last.passage ~/ 6, i);
        expect(last.token!, greaterThan(first.token!));
        final q = i * 6 + 1;
        expect(reverse.at(q, short.start(q), allowEstimated: true)!.passage ~/ 3, j);
      }
    }
    final moved = book('en', [46, 310, 130, 180, 84, 240], 5);
    final original = book('ar', [23, 90, 42, 155, 65, 120], 2);
    final index = ParallelScrollIndex(original, moved);
    for (final (i, j) in [0, 3, 4, 1, 2, 5].indexed) {
      final p = 3 * i + 1;
      expect(index.at(p, original.start(p), allowEstimated: true)!.passage ~/ 6, j);
    }
    final uncertain = book('ar', [23, 90, 210, 210, 42, 155, 65], 2);
    final other = book('en', [46, 180, 420, 84, 310, 130], 5);
    final p = 7;
    expect(
      ParallelScrollIndex(uncertain, other).at(p, uncertain.start(p), allowEstimated: true),
      isNull,
    );
  });

  test('identical adjacent chapters do not identify which one was omitted', () {
    final long = book('ar', [23, 90, 210, 210, 42, 155, 65], 2);
    final short = book('en', [46, 180, 420, 84, 310, 130], 5);
    expect(suggestParallel(long, 7, short).method, 'position');
  });

  test('equally good chapter moves are rejected', () {
    expect(divisionPlan([1, 1, 1, 1, 2, 2], [1, 1, 2, 2, 1, 1], chapterRuns: true), isNull);
  });
  test('moved chapter runs survive different paragraph breaks in both directions', () {
    final x = book('ar', [23, 90, 42, 155, 65, 120], 2);
    final y = book('en', [46, 310, 130, 180, 84, 240], 5);
    for (final (a, b) in [(x, y), (y, x)]) {
      final stride = a == x ? 3 : 6;
      final map = compareWithMap(a, 1, b, null).replacement!;
      for (final (i, j) in [0, 3, 4, 1, 2, 5].indexed) {
        for (var k = 1; k < stride; k++) {
          final hit = compareWithMap(a, i * stride + k, b, map);
          expect(hit.replacement, isNull);
          expect(hit.result.choices, isNotEmpty);
          expect(hit.result.choices.every((p) => b.refs[p.passage].startsWith('$j.')), isTrue);
        }
      }
    }
  });

  final model = meaningModels.firstWhere((m) => m.id == 'meaning');
  final a = readEdition('a.txt', 'de', utf8.encode('Die Sonne scheint.'));
  final b = readEdition('b.txt', 'fr', utf8.encode('La lune brille.\n\nLe soleil brille.'));
  test('maps validate both editions, direction and data before reuse', () {
    for (final (language, word) in [('la', 'lux'), ('ar', 'نور'), ('grc', 'φῶς')]) {
      final left = readEdition('left.txt', language, utf8.encode('$word.\n\n$word.'));
      final right = readEdition('right.txt', 'en', utf8.encode('Light.\n\nSun.'));
      final map = compareWithMap(left, 0, right, null).replacement!;
      final warm = compareWithMap(left, 1, right, map);
      expect(warm.replacement, isNull);
      expect(warm.result.choices, suggestParallel(left, 1, right).choices);
      expect(compareWithMap(right, 0, left, map).replacement, isNotNull);
      final edited = readEdition('right.txt', 'en', utf8.encode('Night.\n\nSun.'));
      expect(compareWithMap(left, 0, edited, map).replacement, isNotNull);
      expect(compareWithMap(left, 0, right, map.sublist(1)).replacement, isNotNull);
      map.last ^= 1;
      expect(compareWithMap(left, 0, right, map).replacement, isNotNull);
    }
  });
  test('fallback and reversible semantic ordering', () async {
    final result = suggestParallel(a, 0, b);
    expect(result.method, 'position');
    expect(suggestParallel(a, -1, b).choices, isEmpty);
    final first = result.choices.first;
    final ranked = await rankParallel(
      a,
      0,
      result.choices,
      _Encoder([
        [1, 0],
        [0, 1],
        [1, 0],
      ]),
      model,
    );
    expect(ranked.last, first);
    expect(result.choices.first, first);
    expect(ranked.first, result.choices.last);
    await expectLater(
      rankParallel(
        a,
        0,
        result.choices,
        _Encoder([
          [1, 0],
        ]),
        model,
      ),
      throwsFormatException,
    );
  });
  test('long passages have distinct snippets around the predicted position', () {
    final c = readEdition('c.txt', 'en', utf8.encode(List.filled(200, 'word').join(' ')));
    final result = suggestParallel(a, 0, c);
    expect(result.choices.map((h) => h.token).toSet().length, 5);
    expect(result.choices.every((h) => h.passage == 0), isTrue);
  });
  test('shared Wroot chunk addresses constrain proposals including reordered chunks', () {
    Pack witness(String language, List<String> refs, {String rev = 'same'}) {
      final info = PackInfo(
        id: 'wroot-bonaventure.bon-a-$language',
        title: 'A',
        language: language,
        licence: Licence.parse('CC-BY-NC-4.0'),
        source: 'https://bonaventure.wrootpress.com/a',
        attribution: 'fixture',
        revision: rev,
      );
      final b = PackBuilder(info);
      for (final ref in refs) {
        b.passage(ref);
        for (var i = 0; i < 10; i++) {
          b.token(ref);
        }
      }
      return Pack.open(b.build());
    }

    final source = witness('la', ['bon-a-1', 'bon-a-2', 'bon-a-3']);
    final target = witness('en', ['bon-a-3', 'bon-a-1']);
    expect(sameWork(source.info, target.info), isTrue);
    final hit = suggestParallel(source, 0, target);
    expect(hit.method, 'address');
    expect(hit.choices.single.passage, 1);
    expect(suggestParallel(source, 1, target).choices, isEmpty);
    expect(refinementWindow(source, 0, target), (from: 0, to: 10, start: 10, end: 20));
    expect(refinementWindow(source, 1, target), isNull);
    expect(suggestParallel(target, 0, source).choices.single.passage, 2);
    expect(sameWork(source.info, witness('en', ['bon-a-1'], rev: 'other').info), isFalse);
  });
  test('same column labels in different Aristotle works are not matching evidence', () {
    Pack witness(String id, List<String> refs) {
      final b = PackBuilder(
        PackInfo(
          id: id,
          title: id,
          language: 'grc',
          licence: Licence.parse('CC0-1.0'),
          source: 'https://aristotle.johnhboyer.com/',
          attribution: 'fixture',
        ),
      );
      for (final ref in refs) {
        b.passage(ref);
        b.token('λόγος');
      }
      return Pack.open(b.build());
    }

    final a = witness('tlg0086.tlg006.reader-grc', ['1a', '1b']);
    final b = witness('tlg0086.tlg006.reader-eng', ['1b']);
    final c = witness('tlg0086.tlg017.reader-eng', ['1a', '1b']);
    expect(suggestParallel(a, 0, b).choices, isEmpty);
    expect(suggestParallel(a, 1, b).method, 'address');
    expect(refinementWindow(a, 0, b), isNull);
    expect(refinementWindow(a, 1, b), (from: 1, to: 2, start: 0, end: 1));
    expect(suggestParallel(a, 0, c).method, 'position');
  });

  final snapshot = Platform.environment['ALCORPUS_LINK_SNAPSHOT'];
  test('reader pack headings, omitted opening and displaced Isagoge chapter', () {
    final root = File('tool/alcorpus_works.json').existsSync() ? '.' : '../..';
    final registry =
        jsonDecode(File('$root/tool/alcorpus_works.json').readAsStringSync())
            as Map<String, dynamic>;
    final works = (registry['works'] as List<dynamic>).cast<Map<String, dynamic>>();
    final pair = [
      for (final language in ['ar', 'la'])
        () {
          final w = works.singleWhere((w) => w['id'] == 'alcorpus-avic-log.$language');
          final bytes = File('$snapshot/${w["path"]}').readAsBytesSync();
          expect(sha256.convert(bytes).toString(), w['sha256']);
          return readEdition('sample.xml', language, bytes);
        }(),
    ];
    final [ar, la] = pair;
    final start = ar.find('1.2.12.1').single;
    expect(suggestParallel(ar, ar.find('1.2.1.1').single, la).choices, isEmpty);
    final hits = suggestParallel(ar, start, la);
    expect(hits.method, 'lexical');
    expect(la.refs[hits.choices.first.passage], '3.1.1');
    expect(hits.choices.every((h) => la.refs[h.passage].startsWith('3.1.')), isTrue);
    final map = compareWithMap(ar, start, la, null).replacement!;
    final omitted = compareWithMap(ar, ar.find('1.2.1.1').single, la, map);
    expect(omitted.replacement, isNull);
    expect(omitted.result.choices, isEmpty);
    final warm = compareWithMap(ar, start, la, map);
    expect(warm.replacement, isNull);
    expect(warm.result.method, 'lexical');
    expect(warm.result.choices, hits.choices);
    final reverse = suggestParallel(la, hits.choices.first.passage, ar);
    expect(ar.refs[reverse.choices.first.passage], startsWith('1.2.12.'));
  }, skip: snapshot == null);
  final path = Platform.environment['FOLIO_E5_SMALL'];
  test(
    'local multilingual E5 can rerank the same previews',
    () async {
      final bytes = File(path!).readAsBytesSync();
      expect(sha256.convert(bytes).toString(), model.sha256);
      final choices = suggestParallel(a, 0, b).choices;
      final ranked = await rankParallel(a, 0, choices, DartEncoder.ofFile(bytes), model);
      expect(ranked.first.text, 'Le soleil brille.');
    },
    skip: path == null,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'registered StandoffAlignment drives ParallelIndex passage and token navigation (PAIR-05)',
    () {
      Pack make(String id, String lang, Map<String, List<String>> passages) {
        final pb = PackBuilder(
          PackInfo(
            id: id,
            title: id,
            language: lang,
            edition: 'test',
            source: 'test',
            attribution: 'test',
            licence: Licence.parse('CC0-1.0'),
          ),
        );
        for (final MapEntry(key: ref, value: words) in passages.entries) {
          pb.passage(ref);
          for (var i = 0; i < words.length; i++) {
            pb.token(words[i], after: i + 1 < words.length ? ' ' : '');
          }
        }
        return Pack.open(pb.build());
      }

      final src = make('pair.grc', 'grc', {
        'prop.1': ['Πᾶν', 'πλῆθος', 'μετέχει', 'πῃ', 'τοῦ', 'ἑνός.'],
        'prop.2': ['Πᾶν', 'τὸ', 'μετέχον', 'τοῦ', 'ἑνὸς'],
      });
      final tgt = make('pair.en', 'en', {
        'I': ['Every', 'manifold', 'in', 'some', 'way', 'participates', 'unity.'],
        'II': ['All', 'that', 'participates', 'unity'],
      });
      final doc = AlignmentExchangeDocument(
        provenance: const AlignmentExchangeProvenance(
          sourceEditionId: 'pair.grc',
          targetEditionId: 'pair.en',
          sourceLanguage: 'grc',
          targetLanguage: 'en',
        ),
        units: const [
          AlignmentUnit(
            id: 'p1',
            granularity: AlignmentGranularity.paragraph,
            sourceSpans: [AlignmentSpan(ref: 'prop.1')],
            targetSpans: [AlignmentSpan(ref: 'I')],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.92,
          ),
          AlignmentUnit(
            id: 'p2',
            granularity: AlignmentGranularity.paragraph,
            sourceSpans: [AlignmentSpan(ref: 'prop.2')],
            targetSpans: [AlignmentSpan(ref: 'II')],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.90,
          ),
          AlignmentUnit(
            id: 'w1',
            granularity: AlignmentGranularity.word,
            sourceSpans: [AlignmentSpan(ref: 'prop.1', startToken: 1, endToken: 2)],
            targetSpans: [AlignmentSpan(ref: 'I', startToken: 1, endToken: 2)],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.95,
          ),
        ],
      );
      expect(StandoffAlignment.register(src, tgt, doc), isTrue);
      addTearDown(() => StandoffAlignment.unregister(src, tgt));

      final idx = ParallelIndex(src, tgt);
      final hit = idx.at(1);
      expect(hit.method, 'standoff-automatic');
      expect(hit.choices.single.passage, 1);
      expect(hit.choices.single.text, contains('All that participates unity'));

      final tokHit = idx.atToken(1); // πλῆθος -> manifold
      expect(tokHit.method, 'standoff-automatic');
      expect(tokHit.choices.single.token, 1);

      final scroll = idx.estimatedScrollPosition(1);
      expect(scroll, (token: 1, method: 'standoff-automatic'));
    },
  );
}
