import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crispfolio/data/local_scans.dart';
import 'package:crispfolio/data/ocr_cache.dart';
import 'package:crispfolio/data/ocr_compare.dart';
import 'package:crispfolio/data/ocr_weights.dart';
import 'package:crispfolio/data/ocr_weights_io.dart' show saveWeight;
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/parts/folio_scan.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';

HtrPageResult page(List<String> labels, {String model = 'one'}) => HtrPageResult(
  width: 400,
  height: 600,
  regions: const [],
  recognizer: model,
  lines: [
    for (final (i, text) in labels.indexed)
      HtrLine(
        id: 'line$i',
        type: 'text',
        regionId: 'a',
        column: 1,
        baseline: const [],
        boundary: const [],
        bbox: [1, 10.0 + i * 50, 100, 50.0 + i * 50],
        score: 1,
        text: text,
        confidence: 0.91,
      ),
  ],
);

void main() {
  test('flag replacement characters independently of OCR confidence', () {
    final primary = page(['good', 'd�mage']);
    final rows = reviewEvidence(primary.lines, (
      primary: primary,
      second: page(['g�od', 'damage']),
    ));
    expect(rows.map((r) => r['reason']), ['encoding', 'encoding']);
  });
  test('flag reversed lines without moving them or losing another review reason', () {
    final source = page(['first', 'second']);
    final lines = source.lines.reversed.toList();
    final rows = reviewEvidence(lines, (primary: source, second: null));
    expect(rows.map((r) => r['original']), ['second', 'first']);
    expect(rows.last['reason'], 'order');
    final paired = reviewEvidence(lines, (primary: source, second: page(['second', 'other'])));
    expect(paired.last['orderWarning'], 'true');
    expect(paired.last['reason'], 'disagreement');
  });

  test('page comparisons preserve physical lines and isolate punctuation', () {
    final primary = page(['Das iſt', 'ſein Werk.', 'Ende']);
    final secondary = page(['Das ist sein Werk! Endo'], model: 'two');
    final json = secondary.toJson();
    final line = (json['lines'] as List<Object?>).single as Map<String, Object?>;
    line['type'] = 'page';
    final rows = reviewEvidence(primary.lines, (
      primary: primary,
      second: HtrPageResult.fromJson(json),
    ));
    expect(rows.map((r) => r['original']), ['Das iſt', 'ſein Werk.', 'Ende']);
    expect(rows.map((r) => r['alternative']), ['Das ist', 'sein Werk!', 'Endo']);
    expect(rows.map((r) => r['reason']), [null, 'punctuation', 'disagreement']);
    expect(rows[1]['bbox'], '1.0,60.0,99.0,40.0');
    line['text'] = 'unrelated contents';
    final rejected = reviewEvidence(primary.lines, (
      primary: primary,
      second: HtrPageResult.fromJson(json),
    ));
    expect(
      rejected.every((e) => e['projection'] == 'unavailable' && !e.containsKey('alternative')),
      isTrue,
    );
  });

  test('checkpoints bind both input and settings and survive restart', () async {
    final storage = MemoryStorage();
    int calls = 0;
    Future<HtrPageResult> run(String data, String path) =>
        OcrCache(storage).run(3, data, path, () async {
          calls++;
          return page(['ſein']);
        });
    await run('a', '1');
    expect((await run('a', '1')).lines.single.text, 'ſein');
    expect(calls, 1);
    await run('b', '1');
    await run('b', '2');
    expect(calls, 3);
    await OcrCache(storage).clear();
    expect(storage.files, isEmpty);
  });
  test('paired editions retain geometry, secondary omissions and original text', () async {
    final store = LocalScans(MemoryStorage());
    final packs = await store.create(
      id: 'scan-202',
      title: 'Scan',
      language: 'de',
      author: '',
      source: '',
      licence: 'LicenseRef-Unknown',
      scans: historicalOcrScans(['a.png', 'b.png'], firstPage: 1, pageOrder: true),
      records: const [],
      progress: (_) {},
      render: (i) async => Uint8List.fromList([i]),
      recognize: (i, _, _) async => i == 0
          ? (primary: page(['ſein', 'fehlt', 'Ende']), second: page(['ſein', 'Ende'], model: 'two'))
          : (primary: page([]), second: null),
    );
    final lines = Pack.open(packs.first), reading = Pack.open(packs.last);
    expect(lines.passageCount, 4);
    expect(reading.passageCount, 2);
    expect(lines.passageText(0).trim(), 'ſein');
    final proof = await store.index(lines);
    expect(proof!.matches(reading), isTrue);
    expect(proof.at(false, 3).first.page, '2');
    expect(proofreadStateOf(lines, 1).status, ProofreadStatus.problematic);
    expect(proofreadStateOf(lines, 2).status, ProofreadStatus.unproofread);
    expect(folioPagesOf(lines).first.lines.first.bounds!.width, 99);
    final data = lines.annotationsOf(1).firstWhere((a) => a.type == 'line').data;
    expect(data['comparison'], 'two');
    expect(data['alternative'], '');
    expect(data['original'], 'fehlt');
  });
  test('secondary insertions remain reviewable and VLM rows have no invented boxes', () {
    final a = printedLines(page(['a\nb']));
    expect(a.first.bbox, isEmpty);
    final b = page(['0', 'a', 'b', 'c']).lines;
    expect(alignReadings(a, b).expand((l) => l), orderedEquals(b));
  });
  test('all downloads pinned, only verified bytes become visible', () async {
    expect(ocrWeights.length, 10);
    for (final m in ocrWeights) {
      expect(m.uri.path, contains('/resolve/${m.file.revision}/'));
      expect(m.file.revision, matches(RegExp('^[a-f0-9]{40}\$')));
      expect(m.file.sha256, matches(RegExp('^[a-f0-9]{64}\$')));
    }
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final model = OcrWeight(
      'test',
      OcrGguf('test', 'rev', 3, sha256.convert(utf8.encode('abc')).toString()),
      null,
    );
    Future<void> save(String text, {bool cancel = false}) =>
        saveWeight(model, dir.path, Stream.value(utf8.encode(text)), (_) => !cancel);
    for (final value in ['abcd', 'a', 'bad']) {
      await expectLater(save(value), throwsFormatException);
    }
    await expectLater(save('abc', cancel: true), throwsA(isA<UserError>()));
    expect(dir.listSync(), isEmpty);
    await save('abc');
    expect(await File(model.path(dir.path)).readAsString(), 'abc');
  });
}
