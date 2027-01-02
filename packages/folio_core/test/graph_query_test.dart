import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

CorpusGraph _buildTestGraph() {
  final pb = PackBuilder(
    PackInfo(
      id: 'graph-query-fixture',
      title: 'Genesis Sample',
      language: 'hbo',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'local',
    ),
  );
  // 10 slots across 2 verses
  pb.passage('GEN.1.1');
  final w = ['בְּ', 'רֵאשִׁית', 'בָּרָא', 'אֱלֹהִים', 'אֵת', 'הַ', 'שָּׁמַיִם'];
  final lem = ['ב', 'ראשית', 'ברא', 'אלהים', 'את', 'ה', 'שמים'];
  final pos = ['prep', 'subs', 'verb', 'subs', 'prep', 'art', 'subs'];
  for (var i = 0; i < w.length; i++) {
    pb.token(w[i], after: i == 0 || i == 5 ? '' : ' ', layers: {'lemma': lem[i], 'pos': pos[i]});
  }
  pb.passage('GEN.1.2');
  pb.token('וְ', after: '', layers: {'lemma': 'ו', 'pos': 'conj'});
  pb.token('הָ', after: '', layers: {'lemma': 'ה', 'pos': 'art'});
  pb.token('אָרֶץ', after: ' ', layers: {'lemma': 'ארץ', 'pos': 'subs'});

  final gb = CorpusGraphBuilder(slotCount: pb.tokenCount, slotType: 'word');
  final v1 = gb.addContiguousNode('verse', 0, 7);
  final v2 = gb.addContiguousNode('verse', 7, 10);
  gb.setIntNodeFeature('verse_no', v1, 1);
  gb.setIntNodeFeature('verse_no', v2, 2);

  // c1: contiguous WayX clause containing verb + subject, crossing verse 1/2 boundary (slots 2..8).
  final c1 = gb.addContiguousNode('clause', 2, 9);
  gb.setNodeFeature('typ', c1, 'WayX');
  // c2: discontinuous NmCl clause (slots 0,1,4,5,6) with NO verb.
  final c2 = gb.addNode('clause', [0, 1, 4, 5, 6]);
  gb.setNodeFeature('typ', c2, 'NmCl');
  // c3: verbless clause in verse 2 (slots 7..9).
  final c3 = gb.addContiguousNode('clause', 7, 10);
  gb.setNodeFeature('typ', c3, 'NmCl');

  // Edges: c1 -mother> c2 -mother> c3, and valued dep edges on slots.
  gb.addEdge('mother', c1, c2);
  gb.addEdge('mother', c2, c3);
  gb.addEdge('dep', 3, 2, value: 'subj');
  gb.addEdge('dep', 6, 2, value: 'obj');

  gb.writeTo(pb);
  return CorpusGraph.of(Pack.open(pb.build()));
}

void main() {
  group('GraphQuery structural & topological engine (GRAPH-04)', () {
    late CorpusGraph g;
    setUpAll(() => g = _buildTestGraph());

    test('nested containment and feature predicates (exact, alternation, wildcard, int range)', () {
      final q = GraphQuery.parse('''
clause typ=WayX|NmCl
  word pos=verb lemma~ברא
''');
      final hits = q.run(g).toList();
      expect(hits, hasLength(1));
      expect(g.featureValue('typ', hits.single[0]), 'WayX');
      expect(hits.single[1], 2);

      final vRange = GraphQuery.parse('verse verse_no=1..2');
      expect(vRange.count(g), 2);
      expect(GraphQuery.parse('verse verse_no>1').count(g), 1);
    });

    test('overlapping hierarchy crossing-boundary (<>) and discontinuous predicates', () {
      final cross = GraphQuery.parse('''
v:verse verse_no=1
c:clause
c <> v
''');
      final hits = cross.run(g).toList();
      expect(hits, hasLength(1));
      expect(g.featureValue('typ', hits.single.aliases['c']!), 'WayX');

      final discont = GraphQuery.parse('clause discontinuous=true');
      final dHits = discont.run(g).toList();
      expect(dHits, hasLength(1));
      expect(g.featureValue('typ', dHits.single[0]), 'NmCl');
    });

    test('directed, valued, and bounded-transitive edge traversals', () {
      // Direct valued edge: subject depending on verb.
      final dep = GraphQuery.parse('''
s:word pos=subs
  -dep[subj]> v:word pos=verb
''');
      final depHits = dep.run(g).toList();
      expect(depHits, hasLength(1));
      expect(depHits.single.aliases['s'], 3);
      expect(depHits.single.aliases['v'], 2);

      // Bounded transitive 2-hop mother edge: c1 -> c2 -> c3.
      final trans = GraphQuery.parse('''
c1:clause typ=WayX
  -mother*1..2> c2:clause typ=NmCl
''');
      expect(trans.count(g), 2);
    });

    test('quantifiers: /without/, /with/, and /or/', () {
      // Clauses that contain a noun WITHOUT a verb.
      final verbless = GraphQuery.parse('''
clause
  /with/
    word pos=subs
  /-/
  /without/
    word pos=verb
  /-/
''');
      final hits = verbless.run(g).toList();
      expect(hits, hasLength(2));
      for (final h in hits) {
        expect(g.featureValue('typ', h[0]), 'NmCl');
      }

      // /or/ disjunction
      final either = GraphQuery.parse('''
clause
  /or/
    word pos=verb
  ||
    word pos=conj
  /-/
''');
      expect(either.count(g), 2); // c1 (has verb) and c3 (has conj)
    });

    test('exact in-engine aggregation & 2D cross-tabulation', () {
      final q = GraphQuery.parse('''
c:clause
  w:word
''');
      final agg = q.aggregate(g, groupBy: 'typ', crossBy: 'pos', nodeIndex: 0, crossNodeIndex: 1);
      expect(agg.counts['WayX'], 7); // slots 2..8
      expect(agg.counts['NmCl'], 8); // 5 slots in c2 + 3 slots in c3
      expect(agg.matrix!['WayX']!['verb'], 1);
      expect(agg.matrix!['NmCl']!['verb'], isNull);
    });

    test('validation emits actionable diagnostics naming valid symbols', () {
      expect(
        () => GraphQuery.parse('nonexistent_type').validate(g),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('clause'))),
      );
      expect(
        () => GraphQuery.parse('clause bogus_feat=1').validate(g),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('typ'))),
      );
      expect(
        () => GraphQuery.parse('clause\n  -bogus_edge> clause').validate(g),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('mother'))),
      );
      expect(
        () => GraphQuery.parse('w1:word\nw2:word\nw1 .bogus_cmp. w2').validate(g),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('lemma'))),
      );
    });

    test('supports distinct (#), bidirectional edges (<edge>), and cross-node comparisons', () {
      // Repeated lemma across two distinct slots (slots 5 and 8 both have lemma='ה')
      final sameLem = GraphQuery.parse('''
w1:word
w2:word
w1 << w2
w1 .lemma. w2
''').run(g).toList();
      expect(sameLem, hasLength(1));
      expect(sameLem.single.nodes, [5, 8]);

      // Distinct node operator (#) prevents self-pairing
      final distinctArts = GraphQuery.parse('''
w1:word pos=art
w2:word pos=art
w1 # w2
''').run(g).toList();
      expect(distinctArts, hasLength(2)); // (5, 8) and (8, 5)
      for (final m in distinctArts) {
        expect(m[0], isNot(m[1]));
      }

      // Cross-node inequality (.typ!=typ.) paired with bidirectional edge (<mother>)
      final diffTypLinked = GraphQuery.parse('''
a:clause
b:clause
a <mother> b
a .typ!=typ. b
''').run(g).toList();
      // c1 (WayX) -mother> c2 (NmCl), so both (c1, c2) and (c2, c1) match <mother> with different typ
      expect(diffTypLinked, hasLength(2));

      // Bidirectional valued edge (<dep[subj]>) matches in either direction
      final bidirSubj = GraphQuery.parse('''
a:word
b:word
a <dep[subj]> b
''').run(g).toList();
      expect(bidirSubj.map((m) => m.nodes).toSet(), {
        [3, 2],
        [2, 3],
      });

      // Numeric cross-node feature comparison (.verse_no<verse_no.)
      final orderedVerses = GraphQuery.parse('''
v1:verse
v2:verse
v1 .verse_no<verse_no. v2
''').run(g).toList();
      expect(orderedVerses, hasLength(1));
      expect(g.intFeatureValue('verse_no', orderedVerses.single[0]), 1);
      expect(g.intFeatureValue('verse_no', orderedVerses.single[1]), 2);

      // Feature projection in GraphMatch.toJson
      final json = sameLem.single.toJson(g, features: const ['lemma', 'pos']);
      final nodes = (json['nodes']! as List).cast<Map<String, Object?>>();
      expect(nodes.first['features'], {'lemma': 'ה', 'pos': 'art'});
    });
  });
}
