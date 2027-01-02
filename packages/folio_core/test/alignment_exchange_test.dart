import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(
  String id,
  String lang,
  List<(String ref, List<String> words)> passages, {
  Map<String, List<String>> layers = const {},
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: lang,
      references: 'numbers',
      revision: 'rev-$id',
      attribution: 'Test',
      source: 'test',
      licence: Licence.parse('CC0-1.0'),
    ),
  );
  for (final (ref, words) in passages) {
    b.passage(ref);
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
  }
  for (final e in layers.entries) {
    b.layer(e.key, e.value);
  }
  return Pack.open(b.build());
}

void main() {
  test(
    'EVD-02: supports many-to-many and unaligned spans across paragraph/sentence/word round trips',
    () {
      const doc = AlignmentExchangeDocument(
        provenance: AlignmentExchangeProvenance(
          sourceEditionId: 'aristotle-grc',
          targetEditionId: 'aristotle-en',
          sourceLanguage: 'grc',
          targetLanguage: 'en',
          sourceRevision: 'sha-grc-1',
          targetRevision: 'sha-en-1',
          modelId: 'e5-small',
          modelRevision: 'e5-rev-42',
          segmentation: 'word-token',
          settings: {'threshold': 0.72, 'cslsK': 10},
        ),
        units: [
          // Paragraph 1:2 split (many-to-many).
          AlignmentUnit(
            id: 'p1',
            granularity: AlignmentGranularity.paragraph,
            sourceSpans: [AlignmentSpan(ref: '1')],
            targetSpans: [
              AlignmentSpan(ref: '1a'),
              AlignmentSpan(ref: '1b'),
            ],
            origin: AlignmentLinkOrigin.editorial,
          ),
          // Sentence 2:1 merge (many-to-many).
          AlignmentUnit(
            id: 's1',
            granularity: AlignmentGranularity.sentence,
            sourceSpans: [
              AlignmentSpan(ref: '1', startToken: 0, endToken: 4, text: 'πᾶσα τέχνη καὶ μέθοδος'),
              AlignmentSpan(ref: '1', startToken: 4, endToken: 6, text: 'ὁμοίως δέ'),
            ],
            targetSpans: [AlignmentSpan(ref: '1a', startToken: 0, endToken: 6)],
            origin: AlignmentLinkOrigin.reviewed,
            editedByReader: true,
          ),
          // Unaligned target addition (0:1).
          AlignmentUnit(
            id: 'w-add',
            granularity: AlignmentGranularity.word,
            sourceSpans: [],
            targetSpans: [AlignmentSpan(ref: '1a', startToken: 0, endToken: 1, text: 'indeed')],
            origin: AlignmentLinkOrigin.reviewed,
            editedByReader: true,
            note: 'Translator gloss with no Greek counterpart',
          ),
          // Unaligned source omission (1:0).
          AlignmentUnit(
            id: 'w-omit',
            granularity: AlignmentGranularity.word,
            sourceSpans: [AlignmentSpan(ref: '1', startToken: 3, endToken: 4, text: 'μέν')],
            targetSpans: [],
            origin: AlignmentLinkOrigin.automatic,
            confidence: 0.61,
          ),
        ],
      );

      expect(doc.manyToManyCount, 2);
      expect(doc.unalignedCount, 2);
      expect(doc.readerEditedCount, 2);

      final encoded = doc.encodeJson(pretty: true);
      final decoded = AlignmentExchangeDocument.decodeJson(encoded);
      expect(decoded.schemaVersion, 2);
      expect(decoded.provenance.modelRevision, 'e5-rev-42');
      expect(decoded.provenance.settings['cslsK'], 10);
      expect(decoded.units, hasLength(4));
      expect(decoded.units[2].isUnaligned, isTrue);
      expect(decoded.units[2].editedByReader, isTrue);
      expect(decoded.units[3].isUnaligned, isTrue);
    },
  );

  test(
    'EVD-02: merge preserves reader edits on conflict and rebuilds correctedLinkLayer after reinstall',
    () {
      final source = _pack('src-grc', 'grc', [
        ('1', ['Ἐν', 'ἀρχῇ', 'ἦν', 'λόγος']),
      ]);
      // Target has automatic link layer + reader correction on token 0 (`1 2`) and unaligned token 2 (`0`).
      final target = _pack(
        'tgt-en',
        'en',
        [
          ('1', ['Initially', 'was', 'indeed', 'Word']),
        ],
        layers: {
          linkLayer('src-grc'): ['2', '3', '3?', '4'],
          correctedLinkLayer('src-grc'): ['1 2', '', '0', ''],
        },
      );

      final exported = AlignmentExchangeDocument.extractWordLinks(
        source,
        target,
        modelId: 'simalign',
        modelRevision: 'v2',
      );
      expect(exported.units, hasLength(4));
      expect(exported.units[0].editedByReader, isTrue);
      expect(exported.units[0].sourceSpans.map((s) => s.text), ['Ἐν', 'ἀρχῇ']);
      expect(exported.units[2].editedByReader, isTrue);
      expect(exported.units[2].isUnaligned, isTrue);

      // Incoming automatic alignment tries to overwrite token 0 with single word `2`.
      final incoming = AlignmentExchangeDocument(
        provenance: exported.provenance,
        units: [
          const AlignmentUnit(
            id: 'inc-0',
            granularity: AlignmentGranularity.word,
            sourceSpans: [AlignmentSpan(ref: '1', startToken: 1, endToken: 2, text: 'ἀρχῇ')],
            targetSpans: [AlignmentSpan(ref: '1', startToken: 0, endToken: 1, text: 'Initially')],
            origin: AlignmentLinkOrigin.automatic,
          ),
        ],
      );
      final merged = exported.merge(incoming, policy: AlignmentConflictResolution.keepReaderEdits);
      expect(merged.conflicts, hasLength(1));
      expect(merged.conflicts.single.kept, 'local');
      expect(merged.document.units[0].sourceSpans, hasLength(2));

      // Simulate fresh reinstall of target pack (no correctedLinkLayer yet) and re-apply reader edits.
      final reinstalledTarget = _pack(
        'tgt-en',
        'en',
        [
          ('1', ['Initially', 'was', 'indeed', 'Word']),
        ],
        layers: {
          linkLayer('src-grc'): ['2', '3', '3?', '4'],
        },
      );
      final restored = merged.document.buildCorrectedLinkLayer(source, reinstalledTarget);
      expect(restored, ['1 2', '', '0', '']);

      // Verify toLinkChanges + withLinks round-trip produces the identical corrected link layer.
      final linkMap = merged.document.toLinkChanges(
        source,
        reinstalledTarget,
        onlyReaderEdits: true,
      );
      expect(linkMap, {
        0: [0, 1],
        2: <int>[],
      });
      final rebuilt = Pack.open(withLinks(source, reinstalledTarget, linkMap));
      final rebuiltLayer = rebuilt.layer(correctedLinkLayer('src-grc'))!;
      expect(
        [for (var t = 0; t < rebuilt.tokenCount; t++) rebuiltLayer.value(t)],
        ['1 2', '', '0', ''],
      );
    },
  );
}
