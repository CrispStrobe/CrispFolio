import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

const witnesses = [
  ('rouse', 'gltp-rouse-greek-boy-1909', 'rouse-greek-boy-at-home-exocortex', 2518, 638),
  ('edwards', 'gltp-edwards-salamis-1913', 'edwards-salamis-exocortex', 636, 0),
  ('morice', 'morice-attic-stories-1883', 'morice-stories-in-attic-greek-exocortex', 2175, 0),
  ('farnell', 'farnell-tales-herodotus-1895', 'farnell-tales-from-herodotus-exocortex', 1007, 0),
];

Pack changed(String id) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: 'Changed',
      language: 'grc',
      source: 'fixture',
      attribution: 'synthetic',
      licence: Licence.parse('CC0-1.0'),
    ),
  );
  b.passage('1.1');
  b.token('λόγος', after: '');
  return Pack.open(b.build());
}

void main() {
  test('known pairs abstain for replacement texts and stale caches', () {
    for (final (_, a, b, _, _) in witnesses) {
      final x = changed(a), y = changed(b);
      expect(teachingReaderPair(x.info, y.info), !storeBuild);
      if (storeBuild) continue;
      for (final (source, target) in [(x, y), (y, x)]) {
        final index = ParallelIndex(source, target);
        expect(index.at(0).choices, isEmpty);
        expect(index.hasReferenceEvidence, isTrue);
        expect(index.estimatedScrollPosition(0), isNull);
        final cached = compareWithMap(source, 0, target, Uint8List(45));
        expect(cached.result.choices, isEmpty);
        expect(cached.replacement, isNull);
        expect(refinementWindow(source, 0, target), isNull);
        final scroll = ParallelScrollIndex(source, target);
        expect(scroll.at(0, 0, allowEstimated: true), isNull);
        expect(scroll.at(0, 0, saved: {0})?.method, 'saved');
      }
    }
  });

  final root = Platform.environment['LEARNING_WITNESSES'];
  for (final (name, a, b, count, splits) in witnesses) {
    test(
      'reopen $name and verify all reciprocal suggestions',
      () async {
        Future<Pack> load(String id) async {
          final entry = catalogue.singleWhere((e) => e.info().id == id);
          final result = await entry.build(
            (uri, {range}) async => File('$root/$name/${uri.pathSegments.last}').readAsBytesSync(),
          );
          return Pack.open(result.pack.build());
        }

        final original = await load(a), reader = await load(b);
        final forward = ParallelIndex(reader, original), reverse = ParallelIndex(original, reader);
        final scroll = ParallelScrollIndex(reader, original);
        final reverseScroll = ParallelScrollIndex(original, reader);
        final expected = <int, List<int>>{};
        var mapped = 0, split = 0;
        for (var i = 0; i < reader.passageCount; i++) {
          final result = forward.at(i);
          final choices = result.choices;
          if (name == 'rouse' && {'6.118', '83.3029'}.contains(reader.refs[i])) {
            expect(choices, isEmpty);
          }
          final hit = scroll.at(i, reader.start(i), allowEstimated: true);
          if (choices.isEmpty) {
            expect(hit, isNull);
            continue;
          }
          expect(result.method, 'review-candidate');
          mapped++;
          if (choices.length == 2) {
            split++;
            expect(choices.last.passage, choices.first.passage + 1);
            expect(hit, isNull);
          } else {
            expect(hit?.passage, choices.single.passage);
            expect(hit?.token, isNull);
          }
          for (final choice in choices) {
            expect(choice.text, isNotEmpty);
            (expected[choice.passage] ??= []).add(i);
          }
        }
        expect(mapped, count);
        expect(split, splits);
        for (var i = 0; i < original.passageCount; i++) {
          final indices = expected[i] ?? <int>[];
          expect(reverse.at(i).choices.map((e) => e.passage), indices);
          final hit = reverseScroll.at(i, null);
          expect(hit?.passage, indices.length == 1 ? indices.single : null);
        }
      },
      skip: root == null || storeBuild ? 'Requires local Tier B witnesses' : false,
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }
}
