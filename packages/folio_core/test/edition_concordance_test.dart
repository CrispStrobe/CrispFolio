import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String title, String lang, Map<String, String> passages, {String? edition}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: lang,
      edition: edition,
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
  group('EditionConcordanceDocument (universal multi-edition crosswalks)', () {
    final avicenna = EditionConcordanceDocument(
      id: 'avicenna-shifa-ilahiyyat',
      title: 'Avicenna, Ilāhiyyāt of al-Shifāʾ — Multi-Edition Concordance',
      author: 'Ibn Sīnā (Avicenna)',
      canonicalAuthorId: 'author:avicenna',
      canonicalWorkId: 'work:avicenna-shifa-ilahiyyat',
      licence: 'CC0-1.0',
      schemes: const [
        EditionScheme(
          key: 'cairo',
          label: 'Cairo Edition (Anawati/Zayed 1960)',
          editor: 'G. C. Anawati & S. Zayed',
          year: '1960',
          language: 'ar',
          prefixes: ['Cairo', 'C.'],
          aliases: ['anawati', 'zayed'],
        ),
        EditionScheme(
          key: 'marmura',
          label: 'Marmura (2005)',
          editor: 'M. E. Marmura',
          year: '2005',
          language: 'en',
          prefixes: ['Marmura', 'M.'],
        ),
        EditionScheme(
          key: 'van_riet',
          label: 'Avicenna Latinus (Van Riet 1977)',
          editor: 'S. Van Riet',
          year: '1977',
          language: 'la',
          prefixes: ['VR', 'Lat.'],
          aliases: ['latinus'],
        ),
      ],
      entries: const [
        EditionConcordanceEntry(
          id: 'shifa.ilah.1.5',
          kind: 'chapter',
          canonicalTitle: 'On indicating the existent, the thing, and their first division',
          incipit: 'al-mawjūd wa-l-shayʾ wa-l-ḍarūrī',
          loci: ['Aristotle, Metaph. IV.2'],
          authenticity: 'Authentic',
          refs: {'cairo': 'I.5', 'marmura': '1.5', 'van_riet': 'Tr. I, c. 5'},
          pages: {'cairo': '29-36', 'van_riet': '31-42'},
        ),
        EditionConcordanceEntry(
          id: 'shifa.ilah.8.4',
          kind: 'chapter',
          canonicalTitle: 'On the primary attributes of the Necessary Existent',
          incipit: 'wājib al-wujūd',
          refs: {'cairo': 'VIII.4', 'marmura': '8.4'},
          pages: {'cairo': '343-349'},
        ),
      ],
    );

    test('resolves schemes via data-driven prefixes, aliases, and crosswalks missing targets', () {
      final hit = avicenna.resolve('anawati', 'Cairo I.5');
      expect(hit?.id, equals('shifa.ilah.1.5'));

      final auto = avicenna.resolveAny('VR Tr. I, c. 5');
      expect(auto?.id, equals('shifa.ilah.1.5'));

      final cwOk = avicenna.crosswalk('cairo', 'latinus', 'C. I.5');
      expect(cwOk.found, isTrue);
      expect(cwOk.targetPresent, isTrue);
      expect(cwOk.targetRef, equals('Tr. I, c. 5'));
      expect(cwOk.targetPages, equals('31-42'));

      // Explicitly discloses absent mapping in target scheme rather than fabricating one.
      final cwGap = avicenna.crosswalk('cairo', 'van_riet', 'VIII.4');
      expect(cwGap.found, isTrue);
      expect(cwGap.targetPresent, isFalse);
      expect(cwGap.targetRef, isNull);
      expect(cwGap.note, contains('no attested mapping'));
    });

    test(
      'performs diacritic-folded search, coverage stats, merge, and JSON/TSV/MD round-trips',
      () {
        // Diacritic-folded search finds "wajib al-wujud" without macrons.
        final hits = avicenna.search('wajib al-wujud');
        expect(hits.map((e) => e.id), equals(['shifa.ilah.8.4']));

        final cov = avicenna.coverageSummary();
        expect(cov.totalEntries, equals(2));
        expect(cov.byScheme['cairo'], equals(2));
        expect(cov.byScheme['van_riet'], equals(1));
        expect(cov.pairwiseOverlap['cairo::marmura'], equals(2));
        expect(cov.pairwiseOverlap['cairo::van_riet'], equals(1));

        // Lossless JSON round-trip.
        final reparsed = parseEditionConcordanceJson(avicenna.encodeJson());
        expect(reparsed.id, equals(avicenna.id));
        expect(reparsed.entries.length, equals(2));
        expect(
          reparsed.crosswalk('marmura', 'van_riet', 'M. 1.5').targetRef,
          equals('Tr. I, c. 5'),
        );

        // TSV round-trip.
        final tsv = avicenna.toTsv();
        final fromTsv = parseEditionConcordanceTsv(
          tsv,
          id: 'avicenna-tsv',
          title: avicenna.title,
          author: avicenna.author,
        );
        expect(fromTsv.entries.length, equals(2));
        expect(fromTsv.resolve('cairo', 'I.5')?.id, equals('shifa.ilah.1.5'));

        // Merge enriches existing entry without dropping prior refs.
        final patch = EditionConcordanceDocument(
          id: avicenna.id,
          title: avicenna.title,
          schemes: const [EditionScheme(key: 'van_riet', label: 'Van Riet')],
          entries: const [
            EditionConcordanceEntry(
              id: 'shifa.ilah.8.4',
              refs: {'van_riet': 'Tr. VIII, c. 4'},
              pages: {'van_riet': '397-404'},
            ),
          ],
        );
        final merged = avicenna.merge(patch);
        expect(merged.crosswalk('cairo', 'van_riet', 'VIII.4').targetRef, equals('Tr. VIII, c. 4'));
        expect(merged.crosswalk('cairo', 'marmura', 'VIII.4').targetRef, equals('8.4'));

        final md = merged.toMarkdown();
        expect(md, contains('shifa.ilah.1.5'));
        expect(md, contains('Avicenna Latinus'));
      },
    );

    test('interoperates losslessly with legacy EckhartConcordance and v1 JSON', () {
      final univ = eckhartConcordance.toUniversal();
      expect(univ.entries.length, equals(eckhartConcordance.entries.length));
      expect(univ.crosswalk('dw', 'pfeiffer', 'DW 52').targetRef, equals('87'));
      expect(univ.crosswalk('paradisus', 'dw', 'Par. 1').targetRef, equals('87'));
      expect(univ.resolveAny('Field VI')?.id, equals('eckhart.tr.dw5.vab'));

      // Legacy crispfolio.eckhart-concordance.v1 JSON auto-upgrades cleanly.
      final legacyJson = <String, Object?>{
        'schema': 'crispfolio.eckhart-concordance.v1',
        'licence': 'CC0-1.0',
        'sermons': [
          {
            'id': 'eckhart.pr.dw52',
            'kind': 'sermon',
            'dw': '52',
            'pfeiffer': '87',
            'pfeiffer_pages': '280,1-284,12',
            'latin_lemma': 'Beati pauperes spiritu',
            'bible_ref': 'Mt 5,3',
            'authenticity': 'DW 2',
          },
        ],
        'treatises': [
          {
            'id': 'eckhart.tr.dw5.vab',
            'kind': 'treatise',
            'canonical_title': 'Von abegescheidenheit',
            'dw': 'DW V, 400-434',
            'field_1909': 'VI',
          },
        ],
      };
      final upgraded = EditionConcordanceDocument.fromJson(legacyJson);
      expect(upgraded.entries.length, equals(2));
      expect(upgraded.crosswalk('dw', 'pfeiffer', 'Q 52').targetPages, equals('280,1-284,12'));
      expect(upgraded.resolve('field_1909', 'Field VI')?.id, equals('eckhart.tr.dw5.vab'));
    });
  });

  group('Tradition-agnostic IntertextGraph & IntertextualityNetwork bridge', () {
    test('supports classical/medieval philosophical chains with tradition-neutral guardrails', () {
      final graph = IntertextGraph(
        nodes: const [
          IntertextNode(
            id: 'urn:cts:greekLit:tlg0059.tlg030:509b',
            label: 'Plato, Republic 509b',
            tradition: IntertextTradition.classicalGreek,
            language: 'grc',
            terminusPostQuem: -380,
            terminusAnteQuem: -370,
          ),
          IntertextNode(
            id: 'urn:cts:greekLit:tlg4036.tlg011:1',
            label: 'Proclus, Elements of Theology prop. 1',
            tradition: IntertextTradition.neoplatonic,
            language: 'grc',
            terminusPostQuem: 440,
            terminusAnteQuem: 485,
          ),
          IntertextNode(
            id: 'work:aquinas-super-librum-de-causis:1',
            label: 'Aquinas, Super Librum de Causis prop. 1',
            tradition: IntertextTradition.scholastic,
            language: 'la',
            terminusPostQuem: 1270,
            terminusAnteQuem: 1272,
          ),
        ],
        edges: const [
          IntertextEdge(
            id: 'plato-proclus',
            sourceId: 'urn:cts:greekLit:tlg0059.tlg030:509b',
            targetId: 'urn:cts:greekLit:tlg4036.tlg011:1',
            kind: IntertextEdgeKind.allusion,
            motif: 'Good beyond being / primal unity',
            evidence: 'Neoplatonic henology',
            rarityScore: 0.85,
          ),
          IntertextEdge(
            id: 'proclus-aquinas',
            sourceId: 'urn:cts:greekLit:tlg4036.tlg011:1',
            targetId: 'work:aquinas-super-librum-de-causis:1',
            kind: IntertextEdgeKind.directQuotation,
            motif: 'Omnis multitudo participat uno',
            evidence: 'Via William of Moerbeke Latin translation of Proclus',
            rarityScore: 0.90,
          ),
          // Intentional anachronism: Aquinas cited as source of Plato
          IntertextEdge(
            id: 'bad-reversed',
            sourceId: 'work:aquinas-super-librum-de-causis:1',
            targetId: 'urn:cts:greekLit:tlg0059.tlg030:509b',
            kind: IntertextEdgeKind.allusion,
            motif: 'Generic unity',
            evidence: 'Reversed test edge',
            rarityScore: 0.30,
          ),
        ],
      );

      final sub = graph.subgraphForNode('urn:cts:greekLit:tlg4036.tlg011:1', hops: 1);
      expect(sub.nodes.length, equals(3));

      final chains = graph.traceReceptionChains(
        startId: 'urn:cts:greekLit:tlg0059.tlg030:509b',
        targetId: 'work:aquinas-super-librum-de-causis:1',
      );
      expect(chains, isNotEmpty);
      expect(chains.first.nodeIds.length, equals(3));

      final findings = graph.auditGuardrails();
      final orality = findings.where((f) => f.kind == GuardrailKind.oralityVsWritten).single;
      // Non-Quranic philosophical chain uses domain-neutral mediation language.
      expect(orality.message, isNot(contains('Late-antique Arabia')));
      expect(orality.message, contains('intermediary translation'));

      final anachronism = findings.where((f) => f.kind == GuardrailKind.anachronism).single;
      expect(anachronism.severity, equals(GuardrailSeverity.critical));
      expect(anachronism.message, isNot(contains('pre-Quranic')));
      expect(anachronism.message, contains('reverse influence'));

      // Round-trip projection to IntertextualityNetwork preserves chronology & edge kinds.
      final net = graph.toIntertextualityNetwork();
      expect(net.nodes.length, equals(3));
      expect(net.edges.length, equals(3));
      expect(
        net.edges.firstWhere((e) => e.edgeId == 'bad-reversed').directionStatus,
        equals(IntertextDirectionStatus.reversed),
      );
      expect(
        net.edges.firstWhere((e) => e.edgeId == 'plato-proclus').directionStatus,
        equals(IntertextDirectionStatus.chronological),
      );
    });

    test('projects buildIntertextualityNetwork into IntertextGraph with guardrails & exports', () {
      final earlier = _pack('proclus-450', 'Proclus Elements (450)', 'grc', {
        '1': 'omnis multitudo participat aliqualiter uno principio superiori',
      }, edition: '450 CE');
      final later = _pack('aquinas-1272', 'Aquinas De Causis (1272)', 'la', {
        '1': 'omnis multitudo participat aliqualiter uno principio superiori',
      }, edition: '1272 CE');

      final idx = ReuseIndex.build([
        earlier,
        later,
      ], recipe: const ReuseRecipe(mode: ReuseMode.verbatim));
      final matches = idx.scanAll();
      final net = buildIntertextualityNetwork([earlier, later], reuseMatches: matches);

      final g = net.toIntertextGraph();
      expect(g.nodes.length, equals(net.nodes.length));
      expect(g.edges.length, equals(net.edges.length));

      // Guardrails detect cross-lingual grc -> la direct_quotation mediation risk.
      final findings = net.auditGuardrails();
      expect(findings.any((f) => f.kind == GuardrailKind.oralityVsWritten), isTrue);

      final ttl = net.toTurtleRdf();
      expect(ttl, contains('@prefix cf:'));
      final tei = net.toTeiLinkGrp();
      expect(tei, contains('<linkGrp'));
    });
  });
}
