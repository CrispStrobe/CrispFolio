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

    test(
      'supports Text-Fabric /with/.../or/, universal /where/.../have/, and same-indent quantifiers',
      () {
        // Standard Text-Fabric /with/ ... /or/ ... /-/ at same indent as parent atom
        final withOr = GraphQuery.parse('''
clause
/with/
  word pos=verb
/or/
  word pos=conj
/-/
''').run(g).toList();
        // c1 has verb (slot 2) and conj (slot 7); c3 has conj (slot 7); c2 has neither
        expect(withOr, hasLength(2));

        // Same-indent /without/ matches clauses lacking a verb (c2 and c3)
        final sameIndentWithout = GraphQuery.parse('''
clause
/without/
  word pos=verb
/-/
''').run(g).toList();
        expect(sameIndentWithout, hasLength(2));

        // Universal quantifier /where/ ... /have/ ... /-/
        // Verses where EVERY contained clause contains a verb:
        // v1 has c2 (no verb!) -> fails; v2 has c3 (no verb!) -> fails!
        // Wait: c2 has slots {0,1,4,5,6} all inside v1 (0..6), and c3 has slots {7,8,9} all inside v2 (7..9).
        final allClausesHaveVerb = GraphQuery.parse('''
verse
/where/
  clause
/have/
  word pos=verb
/-/
''').run(g).toList();
        expect(allClausesHaveVerb, isEmpty);

        // Verses where EVERY contained clause contains a noun (subs):
        // c2 has subs (slots 1, 6) and c3 has subs (slot 9) -> both v1 and v2 satisfy!
        final allClausesHaveSubs = GraphQuery.parse('''
verse
/where/
  clause
/have/
  word pos=subs
/-/
''').run(g).toList();
        expect(allClausesHaveSubs, hasLength(2));

        // Test /have/ with /or/ branches on clauses where every word is conj OR art OR subs (only c3)
        final pureNominal = GraphQuery.parse('''
clause
/where/
  word
/have/
  == word pos=conj
/or/
  == word pos=art|subs
/-/
''').run(g).toList();
        expect(pureNominal, hasLength(1));
        expect(g.firstSlot(pureNominal.single[0]), 7); // c3

        // Missing /have/ and unknown feature inside /where/ or /have/ fail clearly
        expect(
          () => GraphQuery.parse('verse\n/where/\n  clause\n/-/'),
          throwsA(isA<FormatException>()),
        );
        expect(
          () =>
              GraphQuery.parse('verse\n/where/\n  clause bogus=x\n/have/\n  word\n/-/').validate(g),
          throwsA(isA<FormatException>()),
        );
      },
    );

    test(
      'supports Text-Fabric k-near spatial relations (<k:, :k>, =k:, :k=, :k:) and GraphQuery.inspect',
      () {
        // Slot 2 (verb ברא) is separated from slot 4 (prep את) by 1 intervening slot (slot 3 אלהים).
        expect(GraphQuery.parse('v:word pos=verb\np:word pos=prep\nv <: p').count(g), 0);
        final nearBefore = GraphQuery.parse(
          'v:word pos=verb\np:word pos=prep\nv <1: p',
        ).run(g).toList();
        expect(nearBefore, hasLength(1));
        expect(nearBefore.single.nodes, [2, 4]);

        final nearAfter = GraphQuery.parse(
          'p:word pos=prep\nv:word pos=verb\np :1> v',
        ).run(g).toList();
        expect(nearAfter, hasLength(1));
        expect(nearAfter.single.nodes, [4, 2]);

        // Near-start (=1:) on clause c3 (slots 7..9) finds words at slot 6, 7, 8
        final nearStart = GraphQuery.parse('''
c:clause typ=NmCl
w:word
c =1: w
''').run(g).toList();
        expect(nearStart.any((m) => m[1] == 8 && g.firstSlot(m[0]) == 7), isTrue);

        // Near-end (:1=) on verse v1 (slots 0..6) finds word at slot 5, 6, 7
        final nearEnd = GraphQuery.parse('''
v:verse verse_no=1
w:word pos=conj
v :1= w
''').run(g).toList();
        expect(nearEnd, hasLength(1));
        expect(nearEnd.single[1], 7);

        // Near-bounds (:1:) matches both (v1 0..6, c2 0..6) and (v2 7..9, c3 7..9),
        // while (:2:) also catches (v1 0..6, c1 2..8).
        final nearBounds1 = GraphQuery.parse('''
v:verse
c:clause
v :1: c
''').run(g).toList();
        expect(nearBounds1, hasLength(2));
        final nearBounds2 = GraphQuery.parse('''
v:verse
c:clause
v :2: c
''').run(g).toList();
        expect(nearBounds2, hasLength(3));

        // Dry-run GraphQuery.inspect
        final ok = GraphQuery.inspect('''
v:verse verse_no=1
c:clause typ=WayX
  /without/
    word pos=conj
  /-/
c <> v
''', g);
        expect(ok.valid, isTrue);
        expect(ok.error, isNull);
        expect(ok.atomCount, 2);
        expect(ok.relationCount, 1);
        expect(ok.quantifierCount, 1);
        expect(ok.nodeTypes, containsAll(['clause', 'verse', 'word']));
        expect(ok.features, containsAll(['pos', 'typ', 'verse_no']));
        expect(ok.aliases, ['c', 'v']);

        final badSyntax = GraphQuery.inspect('clause\n/where/\n  word\n/-/', g);
        expect(badSyntax.valid, isFalse);
        expect(badSyntax.error, contains('/have/'));

        final badSchema = GraphQuery.inspect('clause nope=1', g);
        expect(badSchema.valid, isFalse);
        expect(badSchema.error, contains('Unknown feature "nope"'));
      },
    );
  });
}
