import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

Pack _makePack(String id, String language, Map<String, List<String>> passages, {String? revision}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      references: 'plain',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test',
      revision: revision,
    ),
  );
  for (final MapEntry(:key, :value) in passages.entries) {
    b.passage(key);
    for (var i = 0; i < value.length; i++) {
      b.token(value[i], after: i + 1 < value.length ? ' ' : '');
    }
  }
  return Pack.open(b.build());
}

AlignmentExchangeDocument _sampleDoc({
  AlignmentLinkOrigin origin = AlignmentLinkOrigin.automatic,
  String sourceRevision = 'rev-de-1',
  String targetRevision = 'rev-en-1',
  String modelId = 'intfloat/multilingual-e5-small',
}) => AlignmentExchangeDocument(
  provenance: AlignmentExchangeProvenance(
    sourceEditionId: 'leibniz-monadologie-de',
    targetEditionId: 'leibniz-monadology-en',
    sourceLanguage: 'de',
    targetLanguage: 'en',
    sourceRevision: sourceRevision,
    targetRevision: targetRevision,
    modelId: modelId,
    modelRevision: 'sha256:abc123',
  ),
  units: [
    AlignmentUnit(
      id: 'p1',
      granularity: AlignmentGranularity.paragraph,
      sourceSpans: const [AlignmentSpan(ref: 'Abs.1')],
      targetSpans: const [AlignmentSpan(ref: 'Sec.1')],
      origin: origin,
      confidence: 0.94,
    ),
    AlignmentUnit(
      id: 's1',
      granularity: AlignmentGranularity.sentence,
      sourceSpans: const [AlignmentSpan(ref: 'Abs.1', startToken: 0, endToken: 4)],
      targetSpans: const [AlignmentSpan(ref: 'Sec.1', startToken: 0, endToken: 4)],
      origin: origin,
      confidence: 0.92,
    ),
    AlignmentUnit(
      id: 'w1',
      granularity: AlignmentGranularity.word,
      sourceSpans: const [AlignmentSpan(ref: 'Abs.1', startToken: 1, endToken: 2)],
      targetSpans: const [AlignmentSpan(ref: 'Sec.1', startToken: 1, endToken: 2)],
      origin: origin,
      confidence: 0.91,
    ),
    AlignmentUnit(
      id: 'w2',
      granularity: AlignmentGranularity.word,
      sourceSpans: const [AlignmentSpan(ref: 'Abs.1', startToken: 3, endToken: 4)],
      targetSpans: const [AlignmentSpan(ref: 'Sec.1', startToken: 3, endToken: 4)],
      origin: origin,
      confidence: 0.45,
    ),
  ],
);

void main() {
  group('PAIR-05 persistent stand-off alignment store, CLI & MCP', () {
    late Pack german;
    late Pack english;

    setUp(() {
      german = _makePack('leibniz-monadologie-de', 'de', {
        'Abs.1': ['Die', 'Monade', 'ist', 'einfach.'],
      }, revision: 'rev-de-1');
      english = _makePack('leibniz-monadology-en', 'en', {
        'Sec.1': ['The', 'Monad', 'is', 'simple.'],
      }, revision: 'rev-en-1');
    });

    tearDown(() {
      StandoffAlignment.unregister(german, english);
    });

    test('FolderStandoffAlignmentStore persists gzipped alignments across restarts and '
        'auto-hydrates read, interlinear, and renderings', () async {
      final dir = await Directory.systemTemp.createTemp('folio_standoff_test_');
      addTearDown(() => dir.delete(recursive: true));

      final lib1 = FolderLibrary(dir);
      await lib1.store(
        (PackBuilder(german.info)
              ..passage('Abs.1')
              ..token('Die', after: ' ')
              ..token('Monade', after: ' ')
              ..token('ist', after: ' ')
              ..token('einfach.', after: ''))
            .build(),
      );
      await lib1.store(
        (PackBuilder(english.info)
              ..passage('Sec.1')
              ..token('The', after: ' ')
              ..token('Monad', after: ' ')
              ..token('is', after: ' ')
              ..token('simple.', after: ''))
            .build(),
      );

      final doc = _sampleDoc();
      // Test base64-encoded gzipped .align.json.gz import path.
      final gzBytes = encodeStandoffAlignmentGzip(doc);
      final imported = await standoffAlignmentCommand(lib1, {
        'action': 'import',
        'alignment': base64Encode(gzBytes),
      });
      expect(imported['stored'], isTrue);
      expect(imported['hydrated'], isTrue);
      expect((imported['summary'] as Json)['method'], 'standoff-automatic');

      // Verify compressed file exists on disk under <FOLIO_HOME>/alignments/.
      final pairKey = standoffPairKey('leibniz-monadologie-de', 'leibniz-monadology-en');
      final storedFile = File('${dir.path}/alignments/$pairKey.align.json.gz');
      expect(await storedFile.exists(), isTrue);

      // Fresh FolderLibrary simulates a full process restart with empty Expando registry.
      final lib2 = FolderLibrary(dir);
      final listed = await standoffAlignmentCommand(lib2, {'action': 'list'});
      expect(listed['count'], 1);

      // Order-independent inspect works with reversed arguments.
      final inspected = await standoffAlignmentCommand(lib2, {
        'action': 'inspect',
        'source': 'leibniz-monadology-en',
        'target': 'leibniz-monadologie-de',
      });
      expect(inspected['hydrated'], isTrue);
      expect(inspected['stand_together'], isTrue);
      expect(inspected['has_word_links'], isTrue);

      // Auto-hydration in `folio read <src> <ref> --with=<tgt>` across distinct refs!
      final lib3 = FolderLibrary(dir);
      final readCmd = commands.firstWhere((c) => c.name == 'read');
      final readRes = await readCmd(lib3, {
        'text': 'leibniz-monadologie-de',
        'ref': 'Abs.1',
        'with': 'leibniz-monadology-en',
      });
      expect(readRes['beside_alignment'], 'standoff-automatic');
      final aligned = ((readRes['passages'] as List).single as Json)['aligned'] as List;
      expect(aligned, hasLength(1));
      expect((aligned.single as Json)['beside'], 'The Monad is simple.');

      // Auto-hydration in `folio interlinear` without even specifying `--with`!
      final lib4 = FolderLibrary(dir);
      final interCmd = commands.firstWhere((c) => c.name == 'interlinear');
      final interRes = await interCmd(lib4, {'text': 'leibniz-monadologie-de', 'ref': 'Abs.1'});
      final words = ((interRes['passages'] as List).single as Json)['words'] as List;
      final monade = words.cast<Json>().firstWhere((w) => w['text'] == 'Monade');
      expect(monade['translation'], 'Monad');
      expect(monade['doubtful'], isNull);
      final einfach = words.cast<Json>().firstWhere((w) => w['text'] == 'einfach.');
      expect(einfach['translation'], 'simple.');
      expect(einfach['doubtful'], isTrue);

      // Export & remove round-trip.
      final exported = await standoffAlignmentCommand(lib4, {
        'action': 'export',
        'source': 'leibniz-monadologie-de',
        'target': 'leibniz-monadology-en',
      });
      expect(((exported['document'] as Json)['units'] as List), hasLength(4));

      final removed = await standoffAlignmentCommand(lib4, {
        'action': 'remove',
        'source': 'leibniz-monadologie-de',
        'target': 'leibniz-monadology-en',
      });
      expect(removed['removed'], isTrue);
      expect(await storedFile.exists(), isFalse);
    });

    test('readText transparently decompresses .align.json.gz files for CLI @file', () {
      final doc = _sampleDoc(origin: AlignmentLinkOrigin.editorial);
      final gzBytes = encodeStandoffAlignmentGzip(doc);
      final text = readText('@sample.align.json.gz', gzBytes);
      final decoded = decodeStandoffAlignmentInput(text);
      expect(summarizeStandoffAlignment(decoded).methodLabel, 'standoff-editorial');
    });

    test('reports revision drift honestly without hydrating stale packs', () async {
      final lib = MemoryLibrary([german, english]);
      final staleDoc = _sampleDoc(sourceRevision: 'rev-de-OLD');
      final res = await standoffAlignmentCommand(lib, {
        'action': 'import',
        'alignment': staleDoc.encodeJson(),
      });
      expect(res['stored'], isTrue);
      expect(res['hydrated'], isFalse);
      expect(res['note'] as String, contains('revisions do not match'));
    });
  });
}
