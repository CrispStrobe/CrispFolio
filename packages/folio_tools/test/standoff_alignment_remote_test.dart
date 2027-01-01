import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

Pack _makePack({
  required String id,
  required String language,
  required String revision,
  required Map<String, List<String>> passages,
}) {
  final builder = PackBuilder(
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
    builder.passage(key);
    for (var i = 0; i < value.length; i++) {
      builder.token(value[i], after: i + 1 < value.length ? ' ' : '');
    }
  }
  return Pack.open(builder.build());
}

AlignmentExchangeDocument _sampleDoc() => AlignmentExchangeDocument(
  provenance: AlignmentExchangeProvenance(
    sourceEditionId: 'ghazali-ar',
    targetEditionId: 'ghazali-en',
    sourceLanguage: 'ar',
    targetLanguage: 'en',
    sourceRevision: 'rev-ar-1',
    targetRevision: 'rev-en-1',
    modelId: 'pair04-hierarchical-csls:intfloat/multilingual-e5-small',
    modelRevision: '2027-01-01',
  ),
  units: [
    AlignmentUnit(
      id: 'p1',
      granularity: AlignmentGranularity.paragraph,
      sourceSpans: const [AlignmentSpan(ref: '1')],
      targetSpans: const [AlignmentSpan(ref: '1.p1')],
      origin: AlignmentLinkOrigin.automatic,
      confidence: 0.91,
    ),
    AlignmentUnit(
      id: 's1',
      granularity: AlignmentGranularity.sentence,
      sourceSpans: const [AlignmentSpan(ref: '1', startToken: 0, endToken: 2)],
      targetSpans: const [AlignmentSpan(ref: '1.p1', startToken: 0, endToken: 2)],
      origin: AlignmentLinkOrigin.automatic,
      confidence: 0.88,
    ),
    AlignmentUnit(
      id: 'w1',
      granularity: AlignmentGranularity.word,
      sourceSpans: const [AlignmentSpan(ref: '1', startToken: 0, endToken: 1)],
      targetSpans: const [AlignmentSpan(ref: '1.p1', startToken: 0, endToken: 1)],
      origin: AlignmentLinkOrigin.automatic,
      confidence: 0.85,
    ),
    AlignmentUnit(
      id: 'w2',
      granularity: AlignmentGranularity.word,
      sourceSpans: const [AlignmentSpan(ref: '1', startToken: 1, endToken: 2)],
      targetSpans: const [AlignmentSpan(ref: '1.p1', startToken: 1, endToken: 2)],
      origin: AlignmentLinkOrigin.automatic,
      confidence: 0.82,
    ),
  ],
);

void main() {
  group('RemoteStandoffAlignment catalog and SHA-256 verification (PAIR-05B)', () {
    const rev = '1111111111111111111111111111111111111111';

    test('validates immutable commit revision and builds pinned HF URIs', () {
      final base = standoffCatalogBaseUri(revision: rev);
      expect(
        base.toString(),
        'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$rev/',
      );
      expect(() => standoffCatalogBaseUri(revision: 'main'), throwsFormatException);
      expect(() => standoffCatalogBaseUri(revision: 'not-a-sha'), throwsFormatException);
    });

    test('rejects unsafe paths, invalid digests, and malformed entries', () {
      final validEntry = <String, Object?>{
        'id': 'ghazali-munqidh-ar-en',
        'author': 'Al-Ghazali',
        'work': 'al-Munqidh',
        'sourceId': 'ghazali-ar',
        'targetId': 'ghazali-en',
        'sourceLanguage': 'ar',
        'targetLanguage': 'en',
        'path': 'alignments/ghazali-munqidh-ar-en.align.json.gz',
        'bytes': 123,
        'sha256': 'a' * 64,
        'encoder': 'intfloat/multilingual-e5-small',
      };

      expect(RemoteStandoffAlignmentEntry.fromJson(validEntry).pairKey, 'ghazali-ar__ghazali-en');

      expect(
        () =>
            RemoteStandoffAlignmentEntry.fromJson({...validEntry, 'path': '../secrets/keys.json'}),
        throwsFormatException,
      );
      expect(
        () => RemoteStandoffAlignmentEntry.fromJson({...validEntry, 'sha256': 'short'}),
        throwsFormatException,
      );
      expect(
        () => RemoteStandoffAlignmentEntry.fromJson({...validEntry, 'bytes': 0}),
        throwsFormatException,
      );
      expect(
        () => RemoteStandoffAlignmentEntry.fromJson({...validEntry, 'targetId': 'ghazali-ar'}),
        throwsFormatException,
      );
    });

    test(
      'fetches, SHA-256 verifies, persists, and hydrates all 4 reader views via CLI/MCP',
      () async {
        final doc = _sampleDoc();
        final gzBytes = encodeStandoffAlignmentGzip(doc);
        final digest = sha256.convert(gzBytes).toString();
        final indexJson = jsonEncode({
          'schemaVersion': 1,
          'updated': '2027-01-01',
          'alignments': [
            {
              'id': 'ghazali-munqidh-ar-en',
              'author': 'Al-Ghazali',
              'work': 'al-Munqidh',
              'sourceId': 'ghazali-ar',
              'targetId': 'ghazali-en',
              'sourceLanguage': 'ar',
              'targetLanguage': 'en',
              'path': 'alignments/ghazali-munqidh-ar-en.align.json.gz',
              'bytes': gzBytes.length,
              'sha256': digest,
              'encoder': 'intfloat/multilingual-e5-small',
              'paragraphUnitsAligned': 1,
              'sentenceUnitsAligned': 1,
              'wordLinksTotal': 2,
              'wordLinksSure': 2,
            },
          ],
        });

        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/alignments/index.json')) {
            return http.Response.bytes(utf8.encode(indexJson), 200);
          }
          if (request.url.path.endsWith('/alignments/ghazali-munqidh-ar-en.align.json.gz')) {
            return http.Response.bytes(gzBytes, 200);
          }
          return http.Response('Not Found', 404);
        });

        final src = _makePack(
          id: 'ghazali-ar',
          language: 'ar',
          revision: 'rev-ar-1',
          passages: const {
            '1': ['الحق', 'نور.'],
          },
        );
        final tgt = _makePack(
          id: 'ghazali-en',
          language: 'en',
          revision: 'rev-en-1',
          passages: const {
            '1.p1': ['Truth', 'light.'],
          },
        );
        final library = MemoryLibrary([src, tgt]);

        standoffRemoteClientOverride = mockClient;
        try {
          // 1. Browse remote catalog via CLI/MCP command
          final catalogResult = await standoffAlignmentCommand.run(library, {
            'action': 'catalog',
            'revision': rev,
          });
          expect(catalogResult['count'], 1);
          final rows = catalogResult['alignments'] as List;
          expect((rows.first as Map)['installed_locally'], isFalse);
          expect((rows.first as Map)['source_installed'], isTrue);
          expect((rows.first as Map)['target_installed'], isTrue);

          // 2. Fetch all alignments matching installed pairs
          final fetchResult = await standoffAlignmentCommand.run(library, {
            'action': 'fetch',
            'all': true,
            'revision': rev,
          });
          expect(fetchResult['count'], 1);
          final fetched = (fetchResult['fetched'] as List).first as Map;
          expect(fetched['hydrated'], isTrue);
          expect(fetched['sha256'], digest);

          // 3. Verify all 4 reader views are live immediately
          expect(standTogether(src, tgt), isTrue);
          expect(linked(src, tgt), isTrue);
          expect(linked(tgt, src), isTrue);
          final lines = alignedLines(src, 0, tgt);
          expect(lines, isNotNull);
          expect(lines, isNotEmpty);
          final links = linksOf(src, 0, tgt);
          expect(links.length, 2);
          expect(links[0].word, tgt.start(0) + 0);
          expect(links[1].word, tgt.start(0) + 1);

          // 4. Re-check catalog now marks pair as installed_locally
          final catalogAfter = await standoffAlignmentCommand.run(library, {
            'action': 'catalog',
            'revision': rev,
          });
          expect(((catalogAfter['alignments'] as List).first as Map)['installed_locally'], isTrue);
        } finally {
          standoffRemoteClientOverride = null;
          StandoffAlignment.unregister(src, tgt);
        }
      },
    );

    test('rejects SHA-256 mismatch, byte-length mismatch, and provenance pair mismatch', () async {
      final doc = _sampleDoc();
      final gzBytes = encodeStandoffAlignmentGzip(doc);
      final digest = sha256.convert(gzBytes).toString();
      final entry = RemoteStandoffAlignmentEntry(
        id: 'ghazali-munqidh-ar-en',
        author: 'Al-Ghazali',
        work: 'al-Munqidh',
        sourceEditionId: 'ghazali-ar',
        targetEditionId: 'ghazali-en',
        sourceLanguage: 'ar',
        targetLanguage: 'en',
        path: 'alignments/ghazali-munqidh-ar-en.align.json.gz',
        bytes: gzBytes.length,
        sha256: digest,
        encoder: 'intfloat/multilingual-e5-small',
        paragraphUnitsAligned: 1,
        sentenceUnitsAligned: 1,
        wordLinksTotal: 2,
        wordLinksSure: 2,
      );

      // Tampered byte with identical length -> SHA-256 mismatch before decode
      final tampered = Uint8List.fromList(gzBytes);
      tampered[tampered.length - 1] ^= 0xff;
      final badShaClient = MockClient((_) async => http.Response.bytes(tampered, 200));
      await expectLater(
        () => fetchRemoteStandoffAlignment(entry, client: badShaClient, revision: rev),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('SHA-256'))),
      );

      // Truncated payload -> byte-length mismatch
      final shortClient = MockClient(
        (_) async => http.Response.bytes(gzBytes.sublist(0, gzBytes.length - 3), 200),
      );
      await expectLater(
        () => fetchRemoteStandoffAlignment(entry, client: shortClient, revision: rev),
        throwsA(
          isA<FormatException>().having((e) => e.message, 'message', contains('Byte-length')),
        ),
      );

      // Valid hash of a different edition pair -> provenance pair mismatch
      final wrongPairEntry = RemoteStandoffAlignmentEntry(
        id: 'wrong-pair',
        author: 'Other',
        work: 'Other',
        sourceEditionId: 'other-src',
        targetEditionId: 'other-tgt',
        sourceLanguage: 'la',
        targetLanguage: 'en',
        path: 'alignments/wrong-pair.align.json.gz',
        bytes: gzBytes.length,
        sha256: digest,
        encoder: 'intfloat/multilingual-e5-small',
        paragraphUnitsAligned: 1,
        sentenceUnitsAligned: 1,
        wordLinksTotal: 2,
        wordLinksSure: 2,
      );
      final validClient = MockClient((_) async => http.Response.bytes(gzBytes, 200));
      await expectLater(
        () => fetchRemoteStandoffAlignment(wrongPairEntry, client: validClient, revision: rev),
        throwsA(
          isA<FormatException>().having((e) => e.message, 'message', contains('provenance pair')),
        ),
      );
    });
  });
}
