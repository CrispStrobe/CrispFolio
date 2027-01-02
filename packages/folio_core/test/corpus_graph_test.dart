import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _info(String id) => PackInfo(
  id: id,
  title: 'Test Corpus',
  language: 'hbo',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test',
  source: 'https://example.org',
);

void main() {
  group('CorpusGraph (GRAPH-01)', () {
    test('encodes overlapping hierarchies, discontinuous clauses, features and edges', () {
      final pb = PackBuilder(_info('bhsa-sample'));
      pb.passage('GEN.1.1');
      final words = ['בְּ', 'רֵאשִׁית', 'בָּרָא', 'אֱלֹהִים', 'אֵת', 'הַ', 'שָּׁמַיִם'];
      final lemmas = ['ב', 'ראשית', 'ברא', 'אלהים', 'את', 'ה', 'שמים'];
      final pos = ['prep', 'subs', 'verb', 'subs', 'prep', 'art', 'subs'];
      for (var i = 0; i < words.length; i++) {
        pb.token(
          words[i],
          after: i == 0 || i == 5 ? '' : ' ',
          layers: {'lemma': lemmas[i], 'pos': pos[i]},
        );
      }
      pb.passage('GEN.1.2');
      pb.token('וְ', after: '', layers: {'lemma': 'ו', 'pos': 'conj'});
      pb.token('הָ', after: '', layers: {'lemma': 'ה', 'pos': 'art'});
      pb.token('אָרֶץ', after: ' ', layers: {'lemma': 'ארץ', 'pos': 'subs'});

      final gb = CorpusGraphBuilder(
        slotCount: pb.tokenCount,
        slotType: 'word',
        config: {'sectionTypes': 'book,chapter,verse', 'sectionFeatures': 'book,chapter,verse'},
      );
      final book = gb.addContiguousNode('book', 0, 10);
      gb.setNodeFeature('book', book, 'Genesis');
      final v1 = gb.addContiguousNode('verse', 0, 7);
      final v2 = gb.addContiguousNode('verse', 7, 10);
      gb.setIntNodeFeature('verse', v1, 1);
      gb.setIntNodeFeature('verse', v2, 2);

      // Clause crossing verse boundary (slots 2..8) AND a discontinuous clause (slots 0,1,4,5,6).
      final crossClause = gb.addContiguousNode('clause', 2, 9);
      gb.setNodeFeature('typ', crossClause, 'WayX', description: 'Clause type');
      final discontClause = gb.addNode('clause', [0, 1, 4, 5, 6]);
      gb.setNodeFeature('typ', discontClause, 'NmCl');

      // Physical layout hierarchy overlapping linguistic clauses.
      final line1 = gb.addContiguousNode('line', 0, 5);
      final line2 = gb.addContiguousNode('line', 5, 10);
      gb.setIntNodeFeature('line_no', line1, 1);
      gb.setIntNodeFeature('line_no', line2, 2);

      // Directed edges: unlabeled `mother` and valued `dep`.
      gb.addEdge('mother', crossClause, discontClause, description: 'Clause mother');
      gb.addEdge('dep', 3, 2, value: 'subj', description: 'Dependency');
      gb.addEdge('dep', 6, 2, value: 'obj');

      gb.writeTo(pb);
      final pack = Pack.open(pb.build());
      expect(pack.hasGraph, isTrue);

      final g = CorpusGraph.of(pack);
      expect(g.isNative, isTrue);
      expect(g.slotCount, 10);
      expect(g.slotType, 'word');
      expect(g.nodeTypes, containsAll(['word', 'book', 'verse', 'clause', 'line']));

      // Locate clauses via indexed feature lookup.
      final wayx = g.nodesWithFeature('typ', 'WayX', type: 'clause');
      final nmcl = g.nodesWithFeature('typ', 'NmCl', type: 'clause');
      expect(wayx, hasLength(1));
      expect(nmcl, hasLength(1));
      final wayxId = wayx.single;
      final nmclId = nmcl.single;

      expect(g.isContiguous(wayxId), isTrue);
      expect(g.isDiscontinuous(nmclId), isTrue);
      expect(g.slotsOf(nmclId), [0, 1, 4, 5, 6]);
      expect(g.containsSlot(nmclId, 1), isTrue);
      expect(g.containsSlot(nmclId, 2), isFalse);
      expect(g.containsSlot(nmclId, 5), isTrue);
      expect(g.textOf(nmclId), contains(' … '));

      // Overlapping hierarchy checks: wayx crosses verse 1 and verse 2.
      final v1Nodes = g.nodesWithFeature('verse', '1', type: 'verse');
      expect(v1Nodes, hasLength(1));
      expect(g.crossesBoundary(wayxId, v1Nodes.single), isTrue);
      expect(g.containsNode(v1Nodes.single, nmclId), isTrue);

      // Locality: levUp / levDown.
      final upFromSlot3 = g.levUp(3);
      expect(upFromSlot3.map(g.nodeType), containsAll(['book', 'verse', 'clause', 'line']));
      expect(g.levDown(wayxId, type: 'word'), [2, 3, 4, 5, 6, 7, 8]);

      // Edges (forward + reverse).
      final mothers = g.edgesOut('mother', wayxId);
      expect(mothers, hasLength(1));
      expect(mothers.single.to, nmclId);
      expect(g.edgesIn('mother', nmclId).single.from, wayxId);

      final depsIntoVerb = g.edgesIn('dep', 2);
      expect(
        depsIntoVerb.map((e) => (e.from, e.value)),
        unorderedEquals([(3, 'subj'), (6, 'obj')]),
      );

      // PackBuilder.from preserves native graph.* sections verbatim.
      final rebuilt = Pack.open(PackBuilder.from(pack).build());
      expect(rebuilt.hasGraph, isTrue);
      expect(CorpusGraph.of(rebuilt).nodesWithFeature('typ', 'NmCl'), hasLength(1));
    });

    test('synthesizes virtual CorpusGraph for legacy packs without graph.* sections', () {
      final pb = PackBuilder(_info('legacy-grc'));
      pb.passage('JHN.1.1');
      pb.token(
        'Ἐν',
        after: ' ',
        layers: {'lemma': 'ἐν', 'pos': 'ADP', 'head': '1', 'relation': 'case'},
      );
      pb.token(
        'ἀρχῇ',
        after: ' ',
        layers: {'lemma': 'ἀρχή', 'pos': 'NOUN', 'head': '2', 'relation': 'obl'},
      );
      pb.token('ἦν', after: ' ', layers: {'lemma': 'εἰμί', 'pos': 'VERB'});
      pb.annotations.add(Annotation('note', 0, 2, {'text': 'Opening phrase'}));

      final pack = Pack.open(pb.build());
      expect(pack.hasGraph, isFalse);

      // Binary annotation index works without eagerly decoding all JSON.
      expect(pack.annotationsInRange(0, 1), hasLength(1));
      expect(pack.annotationsInRange(2, 3), isEmpty);

      final g = CorpusGraph.of(pack);
      expect(g.isNative, isFalse);
      expect(g.nodeTypes, containsAll(['word', 'passage', 'section', 'note']));
      expect(g.edgesOut('head', 0).single.to, 1);
      expect(g.edgesOut('head', 0).single.value, 'case');
      expect(g.nodesWithFeature('lemma', 'ἀρχή'), [1]);
    });

    test('attaches stand-off GraphOverlay (.folio-layer) without mutating base pack', () {
      final pb = PackBuilder(_info('base-pd'));
      pb.passage('1.1');
      pb.token('In', after: ' ', layers: {'lemma': 'in'});
      pb.token('principio', after: ' ', layers: {'lemma': 'principium'});
      pb.token('erat', after: ' ', layers: {'lemma': 'sum'});
      final base = Pack.open(pb.build());

      final ob = GraphOverlayBuilder(
        info: PackInfo(
          id: 'discourse-ccbysa',
          title: 'Discourse Overlay',
          language: 'la',
          licence: Licence.parse('CC-BY-SA-4.0'),
          attribution: 'Overlay Authors',
          source: 'https://example.org/overlay',
        ),
        baseId: 'base-pd',
        tokenCount: base.tokenCount,
      );
      final clause = ob.graph.addContiguousNode('discourse_unit', 0, 3);
      ob.graph.setNodeFeature('rhetoric', clause, 'exordium');
      ob.graph.addEdge('focus', clause, 1, value: 'fronted');

      final overlay = GraphOverlay.open(ob.build());
      expect(overlay.info.licence, Licence.parse('CC-BY-SA-4.0'));

      final merged = CorpusGraph.of(base, overlays: [overlay]);
      expect(merged.overlays.single.id, 'discourse-ccbysa');
      expect(merged.nodeTypes, contains('discourse_unit'));
      final units = merged.nodesWithFeature('rhetoric', 'exordium', type: 'discourse_unit');
      expect(units, hasLength(1));
      expect(merged.edgesOut('focus', units.single).single.to, 1);
      // Base pack remains completely unmodified.
      expect(CorpusGraph.of(base).nodeTypes, isNot(contains('discourse_unit')));
    });

    test('supports L.n/L.p sibling navigation (nextNodes/prevNodes) and nodesAtRef', () {
      final pb = PackBuilder(_info('sib-test'));
      pb.passage('GEN.1.1');
      pb.token('In', after: ' ');
      pb.token('the', after: ' ');
      pb.token('beginning', after: ' ');
      pb.passage('GEN.1.2');
      pb.token('God', after: ' ');
      pb.token('created', after: ' ');
      pb.passage('GEN.1.3');
      pb.token('light', after: '.');

      final gb = CorpusGraphBuilder(slotCount: pb.tokenCount, slotType: 'word');
      final v1 = gb.addContiguousNode('verse', 0, 3);
      final v2 = gb.addContiguousNode('verse', 3, 5);
      final v3 = gb.addContiguousNode('verse', 5, 6);
      final c1 = gb.addContiguousNode('clause', 0, 2);
      final c2 = gb.addContiguousNode('clause', 2, 5);
      final c3 = gb.addContiguousNode('clause', 5, 6);
      gb.writeTo(pb);

      final g = CorpusGraph.of(Pack.open(pb.build()));
      // Slot sibling navigation
      expect(g.nextNodes(0, limit: 2), [1, 2]);
      expect(g.prevNodes(3, limit: 2), [2, 1]);
      expect(g.prevNodes(0), isEmpty);
      expect(g.nextNodes(5), isEmpty);

      // Non-slot same-type & cross-type sibling navigation
      expect(g.nextNodes(v1, limit: 2), [v2, v3]);
      expect(g.prevNodes(v3, limit: 2), [v2, v1]);
      expect(g.nextNodes(c1, limit: 2), [c2, c3]);
      expect(g.prevNodes(c3, type: 'verse', limit: 2), [v2, v1]);

      // Passage-ref and slot-range lookup
      expect(g.nodesAtRef('GEN.1.2', type: 'word'), [3, 4]);
      expect(g.nodesAtRef('GEN.1.2', type: 'verse'), [v2]);
      expect(g.nodesAtRef('GEN.1.2', type: 'clause'), [c2]);
      expect(g.nodesAtSlotRange(1, 4, type: 'clause'), [c1, c2]);
      expect(g.nodesAtRef('NONEXISTENT.99.99'), isEmpty);
    });

    test('renders Text-Fabric otext formats (formatText) and counts edge labels', () {
      final pb = PackBuilder(_info('fmt-test'));
      pb.passage('1.1');
      pb.token('בְּ', after: '', layers: {'lemma': 'ב', 'trans': 'in'});
      pb.token('רֵאשִׁית', after: ' ', layers: {'lemma': 'ראשית', 'trans': 'beginning'});
      pb.token('בָּרָא', after: ' ', layers: {'lemma': 'ברא'});
      pb.token('אֱלֹהִים', after: '.', layers: {'lemma': 'אלהים', 'trans': 'God'});

      final gb = CorpusGraphBuilder(
        slotCount: pb.tokenCount,
        slotType: 'word',
        config: const {
          'fmt:text-orig-full': '{text}{after}',
          'fmt:lex-orig-plain': '{lemma} ',
          'fmt:gloss-fallback': '{trans/lemma} ',
          'fmt:gloss-default': '{trans:?} ',
        },
      );
      final discont = gb.addNode('clause', [0, 1, 3]);
      gb.addEdge('dep', 3, 2, value: 'subj');
      gb.addEdge('dep', 1, 2, value: 'adv');
      gb.addEdge('dep', 0, 1, value: 'adv');
      gb.addEdge('mother', discont, 2);
      gb.writeTo(pb);

      final pack = Pack.open(pb.build());
      final g = CorpusGraph.of(pack);
      expect(
        g.textFormats.keys,
        containsAll(['text-orig-full', 'lex-orig-plain', 'gloss-fallback', 'gloss-default']),
      );
      expect(g.formatText(2, fmt: 'lex-orig-plain'), 'ברא');
      expect(g.formatText(2, fmt: 'gloss-fallback'), 'ברא');
      expect(g.formatText(2, fmt: 'gloss-default'), '?');
      expect(g.formatText(discont, fmt: 'lex-orig-plain'), 'ב ראשית … אלהים');
      expect(g.formatText(discont, fmt: 'gloss-fallback', gap: ' / '), 'in beginning / God');
      expect(() => g.formatText(0, fmt: 'no-such-fmt'), throwsFormatException);

      // Edge label frequency counts (labelled and unlabelled)
      expect(g.edgeValueCounts('dep'), {'adv': 2, 'subj': 1});
      expect(g.edgeValueCounts('mother'), {'(unlabelled)': 1});

      // Overlay otext config merges cleanly into textFormats
      final ob = GraphOverlayBuilder(
        info: PackInfo(
          id: 'fmt-overlay',
          title: 'Translit Overlay',
          language: 'hbo',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'local',
        ),
        baseId: 'fmt-test',
        tokenCount: pack.tokenCount,
        config: const {'fmt:translit-plain': '{tr} '},
      );
      ob.graph.setNodeFeature('tr', 0, 'be');
      ob.graph.setNodeFeature('tr', 1, 'reshit');
      ob.graph.setNodeFeature('tr', 3, 'elohim');
      final merged = CorpusGraph.of(pack, overlays: [GraphOverlay.open(ob.build())]);
      expect(merged.textFormats['translit-plain'], '{tr} ');
      expect(merged.formatText(discont, fmt: 'translit-plain'), 'be reshit … elohim');
    });
  });
}
