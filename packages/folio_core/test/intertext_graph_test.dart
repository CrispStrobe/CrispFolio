import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String lang, Map<String, String> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: lang,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test://$id',
      references: 'plain',
    ),
  );
  for (final e in passages.entries) {
    b.passage(e.key);
    for (final w in e.value.split(RegExp(r'\s+'))) {
      if (w.isNotEmpty) b.token(w);
    }
  }
  return Pack.open(b.build());
}

void main() {
  test('reciprocal ranks preserve edition identity and ignore repeated hits', () {
    const a = ('a', '1.1'), b = ('b', '1.1'), c = ('a', '2.1');
    final hits = fuseIntertextRanks([a, a, b], [c, b]);
    expect(hits.map((h) => h.key), [b, a, c]);
    expect(hits.first.score, closeTo(2 / 22, 1e-10));
  });

  test('short Bible aliases do not match substrings of other labels', () {
    expect(IntertextTradition.parse('OT'), IntertextTradition.hebrewBible);
    expect(IntertextTradition.parse('New Testament'), IntertextTradition.newTestament);
    expect(IntertextTradition.parse('ancient rabbinic notes'), IntertextTradition.rabbinic);
  });

  group('IntertextGraph canonical schemes, dating strata & 3 guardrails', () {
    test(
      'canonical seed graph resolves schemes, multi-hop chains, and has 0 critical anachronisms',
      () {
        expect(canonicalCrossTraditionGraph.nodes.length, greaterThanOrEqualTo(18));
        expect(canonicalCrossTraditionGraph.edges.length, greaterThanOrEqualTo(12));

        // Canonical schemes
        expect(
          canonicalCrossTraditionGraph.nodes['urn:cts:greekLit:tlg2042.nicene:1']!.resolvedScheme,
          equals('cts'),
        );
        expect(
          canonicalCrossTraditionGraph.nodes['sefaria:Mishnah_Sanhedrin.4.5']!.resolvedScheme,
          equals('sefaria'),
        );
        expect(
          canonicalCrossTraditionGraph.nodes['http://syriaca.org/work/1148']!.resolvedScheme,
          equals('syriaca'),
        );
        expect(
          canonicalCrossTraditionGraph.nodes['openiti:0310Tabari.JamiBayan@18:9']!.resolvedScheme,
          equals('openiti'),
        );

        // Post-Quranic stratum check on Pirqei de-Rabbi Eliezer
        expect(
          canonicalCrossTraditionGraph.nodes['sefaria:Pirkei_DeRabbi_Eliezer.21']!.datingStratum,
          equals(DatingStratum.postQuranic),
        );

        // Zero critical anachronisms in curated seed graph
        final findings = canonicalCrossTraditionGraph.auditGuardrails();
        expect(findings.where((f) => f.severity == GuardrailSeverity.critical), isEmpty);

        // Multi-hop chain: Gen 4:10 → m. Sanhedrin 4:5 → Q 5:32 → al-Ṭabarī
        final sub5 = canonicalCrossTraditionGraph.subgraphForQuran('5:32', hops: 2);
        final chains5 = sub5.traceReceptionChains(maxDepth: 4);
        expect(
          chains5.any(
            (c) =>
                c.nodeIds.first == 'sefaria:Genesis.4.10' &&
                c.nodeIds.contains('sefaria:Mishnah_Sanhedrin.4.5') &&
                c.nodeIds.contains('quran:5:32') &&
                c.nodeIds.last == 'openiti:0310Tabari.JamiBayan@5:32',
          ),
          isTrue,
        );
      },
    );

    test(
      'triggers all 3 guardrails: parallelomania, orality vs written, and critical anachronism',
      () {
        final riskyGraph = IntertextGraph(
          nodes: const [
            IntertextNode(
              id: 'sefaria:Pirkei_DeRabbi_Eliezer.21',
              label: 'Pirqei de-Rabbi Eliezer 21 (8th–9th c.)',
              tradition: IntertextTradition.rabbinic,
              language: 'hbo',
              terminusPostQuem: 750,
              terminusAnteQuem: 850,
            ),
            IntertextNode(
              id: 'quran:5:31',
              label: 'Q 5:31',
              tradition: IntertextTradition.quran,
              language: 'ar',
              terminusPostQuem: 610,
              terminusAnteQuem: 632,
            ),
          ],
          edges: const [
            IntertextEdge(
              id: 'bad-edge',
              sourceId: 'sefaria:Pirkei_DeRabbi_Eliezer.21',
              targetId: 'quran:5:31',
              kind: IntertextEdgeKind.directQuotation,
              motif: 'Generic praise + raven burial',
              evidence: 'Naively directed backward across dating strata',
              rarityScore: 0.20,
            ),
          ],
        );
        final findings = riskyGraph.auditGuardrails();
        final kinds = findings.map((f) => f.kind).toSet();
        expect(
          kinds,
          containsAll([
            GuardrailKind.parallelomania,
            GuardrailKind.oralityVsWritten,
            GuardrailKind.anachronism,
          ]),
        );
        expect(
          findings.any(
            (f) => f.kind == GuardrailKind.anachronism && f.severity == GuardrailSeverity.critical,
          ),
          isTrue,
        );
      },
    );

    test('exports valid RDF/Turtle, TEI <linkGrp>, GraphML, DOT, and Markdown', () {
      final sub = canonicalCrossTraditionGraph.subgraphForQuran('112:1');
      final ttl = sub.toTurtleRdf();
      expect(ttl, contains('@prefix cf:'));
      expect(ttl, contains('cf:polemical_reworking'));

      final tei = sub.toTeiLinkGrp();
      expect(tei, contains('<linkGrp'));
      expect(tei, contains('ana="#polemical_reworking"'));

      final gml = sub.toGraphMl();
      expect(gml, contains('<graphml'));
      expect(gml, contains('polemical_reworking'));

      final dot = sub.toDot();
      expect(dot, contains('digraph IntertextReception'));

      final md = sub.toMarkdown();
      expect(md, contains('Niceno-Constantinopolitan Creed'));
    });
  });

  group('Layer 1 distinctive motif extraction & translation-pivot discovery', () {
    test(
      'discovers non-verbatim parallels by rare motifs while suppressing monotheistic tropes',
      () {
        final bible = _pack('bible-en', 'en', {
          'MAT.19.24':
              'It is easier for a camel to go through the eye of a needle than for a rich man.',
          'PSA.100.1':
              'Praise God the Lord of heaven and earth for His mercy and truth endureth forever.',
        });
        final quran = _pack('quran-en', 'en', {
          '7.40':
              'Nor shall they enter the Garden until the camel passes through the eye of a needle.',
        });

        final motifs = extractNarrativeMotifs(quran.passageText(0));
        expect(motifs.map((m) => m.motif.id), contains('camel-needle'));

        final hits = discoverCrossTraditionCandidates(
          queryText: quran.passageText(0),
          queryLanguage: 'en',
          targetPacks: [bible],
        );
        expect(hits, isNotEmpty);
        expect(hits.first.targetRef, equals('MAT.19.24'));
        expect(hits.first.sharedMotifs, isNotEmpty);
        expect(hits.first.parallelomaniaRisk, equals('low'));

        // Generic monotheistic query must NOT trigger false high-score hits against PSA.100.1
        final tropeHits = discoverCrossTraditionCandidates(
          queryText: 'Praise God the Lord of heaven and earth for mercy and judgment day.',
          queryLanguage: 'en',
          targetPacks: [bible],
        );
        expect(tropeHits, isEmpty);
      },
    );
  });
}
