import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _makePack(
  String id,
  String lang,
  List<(String ref, List<String> words)> passages, {
  String? title,
  String? edition,
  String licence = 'CC-BY-4.0',
  String source = 'test-corpus',
  List<String> notes = const [],
  List<Annotation> annotations = const [],
}) {
  final info = PackInfo(
    id: id,
    title: title ?? id,
    edition: edition,
    language: lang,
    licence: Licence.parse(licence),
    attribution: 'Test Attribution ($id)',
    source: source,
    notes: notes,
  );
  final builder = PackBuilder(info);
  for (final (ref, words) in passages) {
    builder.passage(ref);
    for (var i = 0; i < words.length; i++) {
      builder.token(words[i], after: i + 1 < words.length ? ' ' : '\n');
    }
  }
  builder.annotations.addAll(annotations);
  return Pack.open(builder.build());
}

ReuseMatch _match(
  String src,
  String tgt, {
  int sStart = 0,
  int sEnd = 6,
  int tStart = 0,
  int tEnd = 6,
  String srcText = 'in principio creavit deus caelum',
  String tgtText = 'in principio creavit deus caelum',
  double score = 12.0,
  String? commonSource,
}) => ReuseMatch(
  sourceId: src,
  targetId: tgt,
  sourceStart: sStart,
  sourceEnd: sEnd,
  targetStart: tStart,
  targetEnd: tEnd,
  sourceRef: '1.1',
  targetRef: '1.1',
  sourceText: srcText,
  targetText: tgtText,
  score: score,
  identity: 0.92,
  tier: 'verbatim',
  alignedTokens: 5,
  commonSource: commonSource,
);

void main() {
  group('DH-42: Overlap-density clustering, Passim MSA & guarded AI triage', () {
    test('overlap-density clustering prevents transitive chain drift across unrelated spans', () {
      // Chain A-B-C-D-E with no cross edges: single-linkage would lump all 5 together.
      final chain = [
        _match('a', 'b', score: 15),
        _match('b', 'c', score: 14),
        _match('c', 'd', score: 13),
        _match('d', 'e', score: 12),
      ];
      final clusters = clusterReuses(chain, minCommunityDensity: 0.50);
      expect(clusters.length, greaterThanOrEqualTo(2));
      for (final c in clusters) {
        expect(c.members.length, lessThan(5));
        expect(c.density, greaterThanOrEqualTo(0.50));
      }
    });

    test('dense triangle cluster stays intact and orders witnesses chronologically', () {
      final pEarly = _makePack('aug', 'la', [
        ('1.1', ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
      ], edition: 'c. 426 CE');
      final pMid = _makePack('anselm', 'la', [
        ('1.1', ['in', 'principio', 'fecit', 'deus', 'caelum', 'magnum', 'et', 'terram']),
      ], edition: '1078 CE');
      final pLate = _makePack('aquinas', 'la', [
        ('1.1', ['in', 'principio', 'creavit', 'deus', 'caelum', 'et', 'terram']),
      ], edition: 'c. 1270 CE');

      expect(inferPackYear(pEarly.info), 426);
      expect(inferPackYear(pMid.info), 1078);
      expect(inferPackYear(pLate.info), 1270);

      final matches = [
        _match(
          'aquinas',
          'aug',
          sEnd: 7,
          tEnd: 7,
          srcText: 'in principio creavit deus caelum et terram',
          tgtText: 'in principio creavit deus caelum et terram',
        ),
        _match(
          'aug',
          'anselm',
          sEnd: 7,
          tEnd: 8,
          srcText: 'in principio creavit deus caelum et terram',
          tgtText: 'in principio fecit deus caelum magnum et terram',
        ),
        _match(
          'aquinas',
          'anselm',
          sEnd: 7,
          tEnd: 8,
          srcText: 'in principio creavit deus caelum et terram',
          tgtText: 'in principio fecit deus caelum magnum et terram',
        ),
      ];
      final years = {'aug': 426, 'anselm': 1078, 'aquinas': 1270};
      final clusters = clusterReuses(matches, packYears: years);
      expect(clusters, hasLength(1));
      expect(clusters.single.density, closeTo(1.0, 1e-6));
      expect(clusters.single.members.map((m) => m.packId).toList(), ['aug', 'anselm', 'aquinas']);

      final msa = alignReuseCluster(clusters.single, {
        'aug': pEarly,
        'anselm': pMid,
        'aquinas': pLate,
      });
      expect(msa.witnesses.map((w) => w.packId).toList(), ['aug', 'anselm', 'aquinas']);
      expect(msa.witnesses.map((w) => w.year).toList(), [426, 1078, 1270]);
      expect(msa.consensusText, contains('creavit'));
      expect(msa.meanAgreement, greaterThan(0.75));
      expect(msa.toAscii(), contains('CONSENSUS'));
      expect(msa.toMarkdown(), contains('426 CE'));
      expect(msa.toMarkdown(), contains('**fecit**'));
    });

    test(
      'AI triage respects forbidsReuseAiTriage (ND / SuttaCentral / no-AI) and stamps provenance',
      () {
        final clean = _makePack('clean', 'la', [
          ('1.1', ['verbum', 'caro', 'factum', 'est']),
        ], licence: 'CC-BY-4.0');
        final noAi = _makePack(
          'bilara-mn1',
          'pi',
          [
            ('1.1', ['evam', 'me', 'sutam']),
          ],
          licence: 'CC0-1.0',
          source: 'https://suttacentral.net/bilara-data',
        );
        final ndPack = _makePack('quran-nd', 'ar', [
          ('1.1', ['بسم', 'الله']),
        ], licence: 'LicenseRef-Tanzil-Verbatim');

        expect(forbidsReuseAiTriage(clean.info), isFalse);
        expect(forbidsReuseAiTriage(noAi.info), isTrue);
        expect(forbidsReuseAiTriage(ndPack.info), isTrue);

        final mAllowed = _match('clean', 'clean');
        final pAllowed = buildReuseVerificationPrompt(
          mAllowed,
          sourceInfo: clean.info,
          targetInfo: clean.info,
        );
        expect(pAllowed.allowed, isTrue);
        expect(pAllowed.systemPrompt, contains('falsePositive'));

        final pBlocked = buildReuseVerificationPrompt(
          _match('clean', 'bilara-mn1'),
          sourceInfo: clean.info,
          targetInfo: noAi.info,
        );
        expect(pBlocked.allowed, isFalse);
        expect(pBlocked.blockedReason, contains('forbids generative-AI'));
        expect(pBlocked.userPrompt, isEmpty);

        final parsed = parseReuseVerificationResponse(
          '{"verdict":"paraphrase","confidence":0.84,"rationale":"Shared creation motif."}',
          mAllowed,
          model: 'test-llm',
        );
        expect(parsed.verdict, ReuseVerdict.paraphrase);
        expect(parsed.confidence, closeTo(0.84, 1e-6));
        expect(parsed.provenance, 'ai-generated / unreviewed');
        expect(parsed.model, 'test-llm');
      },
    );
  });

  group('DH-43: Pure-Dart SHA-256, Methods Appendix & R/Python bridge clients', () {
    test('sha256Hex matches RFC 6234 NIST test vectors', () {
      expect(
        sha256Hex(Uint8List(0)),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        sha256Hex(utf8.encode('abc')),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        sha256Hex(utf8.encode('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq')),
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      );
    });

    test('buildMethodsAppendix exports Markdown, Zenodo JSON, and R/Python bridge clients', () {
      final p1 = _makePack('vulg', 'la', [
        ('1.1', ['in', 'principio', 'creavit', 'deus']),
      ], licence: 'CC0-1.0');
      final p2 = _makePack(
        'ocr-comm',
        'la',
        [
          ('1.1', ['principium', 'est', 'fons']),
        ],
        licence: 'CC-BY-SA-4.0',
        notes: ['Provisional OCR from 1892 scan'],
      );

      final appendix = buildMethodsAppendix(
        [p1, p2],
        title: 'Creation Exegesis Study',
        script: r'$kw = keyness ocr-comm reference=vulg',
        recipes: {'reuse': const ReuseRecipe().toJson()},
        artifacts: {'dfm.csv': 'doc,deus\nvulg,1\n'},
        generatedAtIso: '2027-01-01T12:00:00Z',
      );

      expect(appendix.packs, hasLength(2));
      expect(appendix.packs[0].sha256, hasLength(64));
      expect(appendix.containsProvisionalOcr, isTrue);
      expect(appendix.recommendedZenodoLicence, 'cc-by-sa-4.0');

      final md = appendix.toMarkdown();
      expect(md, contains('# Creation Exegesis Study'));
      expect(md, contains('OCR Provenance Notice'));
      expect(md, contains('`vulg`'));
      expect(md, contains(r'$kw = keyness ocr-comm reference=vulg'));
      expect(md, contains('`dfm.csv`'));

      final zenodo = appendix.toZenodoJson();
      expect(zenodo['upload_type'], 'dataset');
      expect(zenodo['license'], 'cc-by-sa-4.0');
      expect(zenodo['publication_date'], '2027-01-01');

      final rCode = generateRBridgeClient(baseUrl: 'http://127.0.0.1:7420');
      expect(rCode, contains('folio_quanteda_dfm'));
      expect(rCode, contains('http://127.0.0.1:7420'));

      final pyCode = generatePythonBridgeClient(baseUrl: 'http://127.0.0.1:7420');
      expect(pyCode, contains('class FolioClient'));
      expect(pyCode, contains('dfm_dataframe'));
    });
  });

  group('DH-44: OCR uncertainty assessment & Prosody-Layer CQL/CorpusGraph overlays', () {
    test(
      'assessCorpusOcrShare distinguishes clean, advisory flagged, and high provisional OCR',
      () {
        final clean = _makePack('clean', 'la', [
          ('1.1', ['arma', 'virumque', 'cano', 'troiae']),
        ]);
        expect(assessCorpusOcrShare([clean]).hasWarning, isFalse);

        final flagged = _makePack(
          'flagged',
          'la',
          [
            ('1.1', ['arma', 'virumque', 'cano', 'troiae', 'qui', 'primus', 'ab', 'oris']),
          ],
          annotations: [
            Annotation('ocr-flagged', 0, 1, {'reason': 'blurry scan'}),
          ],
        );
        final adv = assessCorpusOcrShare([clean, flagged]);
        expect(adv.hasWarning, isTrue);
        expect(adv.severity, 'advisory');
        expect(adv.flaggedSpanCount, 1);

        final provisional = _makePack(
          'prov-ocr',
          'la',
          [
            ('1.1', ['arma', 'virumque', 'cano', 'troiae', 'qui', 'primus']),
          ],
          notes: ['Provisional OCR; unverified against facsimile'],
        );
        final high = assessCorpusOcrShare([clean, provisional]);
        expect(high.hasWarning, isTrue);
        expect(high.severity, 'high');
        expect(high.ocrPackIds, ['prov-ocr']);
        expect(high.ocrTokenShare, greaterThan(0.5));
      },
    );

    test('buildHexameterProsodyOverlay and addProsodyLayersToPack support GraphQuery & CQP', () {
      final aen = _makePack('aeneid', 'la', [
        ('1.1', ['Arma', 'virumque', 'cano', 'Troiae', 'qui', 'primus', 'ab', 'oris']),
        ('1.2', ['Italiam', 'fato', 'profugus', 'Laviniaque', 'venit']),
      ]);
      final summary = buildHexameterProsodyOverlay(aen, baseSha256: sha256Hex(aen.bytes));
      expect(summary.metreSystem, 'hexameter');
      expect(summary.passagesResolved, greaterThanOrEqualTo(1));
      expect(summary.annotatedTokens, greaterThan(0));
      expect(summary.footKindCounts['dactyl'], greaterThan(0));

      final overlay = GraphOverlay.open(summary.overlayBytes);
      final graph = CorpusGraph.of(aen, overlays: [overlay]);
      final verseHits = GraphQuery.parse('verse_line metre=hexameter').run(graph);
      expect(verseHits.length, summary.passagesResolved);

      // Materialized CQP prosody layers enable direct CQP queries over metrical feet.
      final enriched = Pack.open(addProsodyLayersToPack(aen).build());
      expect(enriched.layerNames, containsAll(['metre_foot', 'metre_kind']));
      final dactylHits = Query.parse('[metre_kind="dactyl"]').run(enriched);
      expect(dactylHits, isNotEmpty);
    });

    test('buildArudProsodyOverlay and addProsodyLayersToPack index Arabic arud meters', () {
      final qasida = _makePack('imru', 'ar', [
        ('1.1', ['قِفَا', 'نَبْكِ', 'مِنْ', 'ذِكْرَى', 'حَبِيبٍ', 'وَمَنْزِلِ']),
      ]);
      final reports = <Map<String, Object?>>[
        {
          'status': 'exact',
          'first': 'قفا نبك من ذكرى',
          'second': 'حبيب ومنزل',
          'ending': 'لي',
          'matches': [
            {
              'name': 'al-tawil',
              'form': 'maqbuda',
              'first': 'faulun mafailun',
              'second': 'faulun mafailun',
            },
          ],
          'review': <Object?>[],
        },
      ];
      final summary = buildArudProsodyOverlay(qasida, reports);
      expect(summary.metreSystem, 'arud');
      expect(summary.passagesResolved, 1);
      expect(summary.meterCounts['al-tawil'], 1);

      final overlay = GraphOverlay.open(summary.overlayBytes);
      final graph = CorpusGraph.of(qasida, overlays: [overlay]);
      expect(GraphQuery.parse('verse_line arud_meter=al-tawil').run(graph), hasLength(1));

      final enriched = Pack.open(addProsodyLayersToPack(qasida, arudReports: reports).build());
      final firstHalf = Query.parse(
        '[arud_meter="al-tawil" & arud_hemistich="first"]',
      ).run(enriched);
      final secondHalf = Query.parse('[arud_hemistich="second"]').run(enriched);
      expect(firstHalf.single.spans, hasLength(3));
      expect(secondHalf.single.spans, hasLength(3));
    });
  });
}
