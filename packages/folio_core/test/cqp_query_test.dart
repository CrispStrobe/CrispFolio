import 'dart:math';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _info(String id, String title, String language) => PackInfo(
  id: id,
  title: title,
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test',
  source: 'local',
);

Pack _buildUdPack() {
  final b = PackBuilder(_info('cqp-ud-test', 'CQP UD Test Corpus', 'la'));

  // Passage 0 (two sentences separated by `. `):
  //   0: Bonus   (ADJ,  lemma=bonus,  Case=Nom|Gender=Masc|Number=Sing, head=1, rel=amod)
  //   1: vir     (NOUN, lemma=vir,    Case=Nom|Gender=Masc|Number=Sing, head=2, rel=nsubj)
  //   2: videt   (VERB, lemma=video,  Tense=Pres|Number=Sing,           head='', rel=root)
  //   3: magnum  (ADJ,  lemma=magnus, Case=Acc|Gender=Masc|Number=Sing, head=4, rel=amod)
  //   4: librum. (NOUN, lemma=liber,  Case=Acc|Gender=Masc|Number=Sing, head=2, rel=obj)
  //   5: Ille    (DET,  lemma=ille,   Case=Nom|Gender=Masc|Number=Sing, head=7, rel=det)
  //   6: bonus   (ADJ,  lemma=bonus,  Case=Nom|Gender=Masc|Number=Sing, head=7, rel=amod)
  //   7: rex     (NOUN, lemma=rex,    Case=Nom|Gender=Masc|Number=Sing, head=8, rel=nsubj)
  //   8: legit   (VERB, lemma=lego,   Tense=Pres|Number=Sing,           head='', rel=root)
  //   9: nova    (ADJ,  lemma=novus,  Case=Acc|Gender=Neut|Number=Plur, head=10, rel=amod)
  //  10: carmina.(NOUN, lemma=carmen, Case=Acc|Gender=Neut|Number=Plur, head=8, rel=obj)
  b.passage('1.1');
  b.token(
    'Bonus',
    layers: {
      'lemma': 'bonus',
      'pos': 'ADJ',
      'morph': 'Case=Nom|Gender=Masc|Number=Sing',
      'relation': 'amod',
    },
  );
  b.token(
    'vir',
    layers: {
      'lemma': 'vir',
      'pos': 'NOUN',
      'morph': 'Case=Nom|Gender=Masc|Number=Sing',
      'relation': 'nsubj',
    },
  );
  b.token(
    'videt',
    layers: {
      'lemma': 'video',
      'pos': 'VERB',
      'morph': 'Tense=Pres|Number=Sing',
      'relation': 'root',
    },
  );
  b.token(
    'magnum',
    layers: {
      'lemma': 'magnus',
      'pos': 'ADJ',
      'morph': 'Case=Acc|Gender=Masc|Number=Sing',
      'relation': 'amod',
    },
  );
  b.token(
    'librum',
    after: '. ',
    layers: {
      'lemma': 'liber',
      'pos': 'NOUN',
      'morph': 'Case=Acc|Gender=Masc|Number=Sing',
      'relation': 'obj',
    },
  );
  b.token(
    'Ille',
    layers: {
      'lemma': 'ille',
      'pos': 'DET',
      'morph': 'Case=Nom|Gender=Masc|Number=Sing',
      'relation': 'det',
    },
  );
  b.token(
    'bonus',
    layers: {
      'lemma': 'bonus',
      'pos': 'ADJ',
      'morph': 'Case=Nom|Gender=Masc|Number=Sing',
      'relation': 'amod',
    },
  );
  b.token(
    'rex',
    layers: {
      'lemma': 'rex',
      'pos': 'NOUN',
      'morph': 'Case=Nom|Gender=Masc|Number=Sing',
      'relation': 'nsubj',
    },
  );
  b.token(
    'legit',
    layers: {'lemma': 'lego', 'pos': 'VERB', 'morph': 'Tense=Pres|Number=Sing', 'relation': 'root'},
  );
  b.token(
    'nova',
    layers: {
      'lemma': 'novus',
      'pos': 'ADJ',
      'morph': 'Case=Acc|Gender=Neut|Number=Plur',
      'relation': 'amod',
    },
  );
  b.token(
    'carmina',
    after: '.',
    layers: {
      'lemma': 'carmen',
      'pos': 'NOUN',
      'morph': 'Case=Acc|Gender=Neut|Number=Plur',
      'relation': 'obj',
    },
  );

  // Passage 1: case mismatch (`bonus` Nom + `librum` Acc), passive subject (`nsubj:pass`),
  // reduplication (`vir et vir`).
  //  11: Bonus  (ADJ,  Nom)
  //  12: librum (NOUN, Acc, head=13, rel=obj)
  //  13: scribit(VERB, root)
  //  14: vir    (NOUN, Nom, head=13, rel=nsubj:pass)
  //  15: et     (CCONJ)
  //  16: vir    (NOUN, Nom, head=14, rel=conj)
  b.passage('1.2');
  b.token(
    'Bonus',
    layers: {
      'lemma': 'bonus',
      'pos': 'ADJ',
      'morph': 'Case=Nom|Gender=Masc|Number=Sing',
      'relation': 'amod',
    },
  );
  b.token(
    'librum',
    layers: {
      'lemma': 'liber',
      'pos': 'NOUN',
      'morph': 'Case=Acc|Gender=Masc|Number=Sing',
      'relation': 'obj',
    },
  );
  b.token(
    'scribit',
    layers: {
      'lemma': 'scribo',
      'pos': 'VERB',
      'morph': 'Tense=Pres|Number=Sing',
      'relation': 'root',
    },
  );
  b.token(
    'vir',
    layers: {
      'lemma': 'vir',
      'pos': 'NOUN',
      'morph': 'Case=Nom|Gender=Masc|Number=Sing',
      'relation': 'nsubj:pass',
    },
  );
  b.token('et', layers: {'lemma': 'et', 'pos': 'CCONJ', 'morph': '', 'relation': 'cc'});
  b.token(
    'vir',
    after: '.',
    layers: {
      'lemma': 'vir',
      'pos': 'NOUN',
      'morph': 'Case=Nom|Gender=Masc|Number=Sing',
      'relation': 'conj',
    },
  );

  // Attach absolute UD `head` pointers.
  b.layer('head', [
    '1', // 0 Bonus -> 1 vir
    '2', // 1 vir -> 2 videt
    '', // 2 videt (root)
    '4', // 3 magnum -> 4 librum
    '2', // 4 librum -> 2 videt
    '7', // 5 Ille -> 7 rex
    '7', // 6 bonus -> 7 rex
    '8', // 7 rex -> 8 legit
    '', // 8 legit (root)
    '10', // 9 nova -> 10 carmina
    '8', // 10 carmina -> 8 legit
    '14', // 11 Bonus -> 14 vir (not 12 librum!)
    '13', // 12 librum -> 13 scribit
    '', // 13 scribit (root)
    '13', // 14 vir -> 13 scribit
    '16', // 15 et -> 16 vir
    '14', // 16 vir -> 14 vir
  ]);

  // TEI <cit type="biblical"><quote> covering tokens 5..11 (second sentence of passage 0).
  b.annotations.addAll([
    Annotation(teiStructureType, 5, 11, {'tag': 'quote'}),
    Annotation(teiStructureType, 5, 11, {'tag': 'cit', 'type': 'biblical'}),
  ]);

  return Pack.open(b.build());
}

Pack _buildGreekRegexPack() {
  final b = PackBuilder(_info('cqp-grc-test', 'CQP Greek Regex Test', 'grc'));
  b.passage('1.1');
  b.token('Ἐν', layers: {'lemma': 'ἐν', 'pos': 'ADP'});
  b.token('ἀρχῇ', layers: {'lemma': 'ἀρχή', 'pos': 'NOUN'});
  b.token('ἦν', layers: {'lemma': 'εἰμί', 'pos': 'VERB'});
  b.token('ὁ', layers: {'lemma': 'ὁ', 'pos': 'DET'});
  b.token('Λόγος', layers: {'lemma': 'λόγος', 'pos': 'NOUN'});
  b.token('καὶ', layers: {'lemma': 'καί', 'pos': 'CCONJ'});
  b.token('λογίζεται', after: '.', layers: {'lemma': 'λογίζομαι', 'pos': 'VERB'});
  return Pack.open(b.build());
}

Pack _buildLongRunPack(int nounRun, int altRun) {
  final b = PackBuilder(_info('cqp-long-run', 'CQP Long Run NFA Test', 'la'));
  b.passage('1.1');
  for (var i = 0; i < nounRun; i++) {
    b.token('n$i', layers: {'lemma': 'n$i', 'pos': 'NOUN'});
  }
  b.passage('1.2');
  for (var i = 0; i < altRun; i++) {
    b.token(i.isEven ? 'a$i' : 'd$i', layers: {'lemma': 'w$i', 'pos': i.isEven ? 'ADJ' : 'DET'});
  }
  b.token('finis', after: '.', layers: {'lemma': 'finis', 'pos': 'NOUN'});
  return Pack.open(b.build());
}

Pack _buildNativeGraphPack() {
  final b = PackBuilder(_info('cqp-native-graph', 'CQP Native Graph Test', 'la'));
  // 0: rex(NOUN) 1: regit(VERB) 2: urbem(NOUN) | 3: dux(NOUN) 4: vincit(VERB) 5: hostes(NOUN)
  b.passage('1.1');
  b.token('rex', layers: {'lemma': 'rex', 'pos': 'NOUN', 'morph': 'Case=Nom|Number=Sing'});
  b.token('regit', layers: {'lemma': 'rego', 'pos': 'VERB', 'morph': 'Tense=Pres|Number=Sing'});
  b.token('urbem', layers: {'lemma': 'urbs', 'pos': 'NOUN', 'morph': 'Case=Acc|Number=Sing'});
  b.token('dux', layers: {'lemma': 'dux', 'pos': 'NOUN', 'morph': 'Case=Nom|Number=Sing'});
  b.token('vincit', layers: {'lemma': 'vinco', 'pos': 'VERB', 'morph': 'Tense=Pres|Number=Sing'});
  b.token(
    'hostes',
    after: '',
    layers: {'lemma': 'hostis', 'pos': 'NOUN', 'morph': 'Case=Acc|Number=Plur'},
  );

  final g = CorpusGraphBuilder(slotCount: 6);
  final c1 = g.addContiguousNode('clause', 0, 3);
  final c2 = g.addContiguousNode('clause', 3, 6);
  g.setNodeFeature('kind', c1, 'main');
  g.setNodeFeature('kind', c2, 'sub');
  g.addEdge('dep', 0, 1, value: 'nsubj');
  g.addEdge('dep', 2, 1, value: 'obj');
  g.addEdge('dep', 3, 4, value: 'nsubj');
  g.addEdge('dep', 5, 4, value: 'obj');
  g.addEdge('refers', 3, 0, value: 'coref');

  g.writeTo(b);
  return Pack.open(b.build());
}

void main() {
  late Pack udPack;
  late Pack grcPack;

  setUpAll(() {
    udPack = _buildUdPack();
    grcPack = _buildGreekRegexPack();
  });

  group('DH-38 CQP regex literals', () {
    test('supports folded, exact, case-insensitive, and negated /regex/ predicates', () {
      // Folded regex matches accented Greek lemmas (`λόγος`, `λογίζεται`).
      final grc = Query.parse('[lemma=/^λογ.*/]').run(grcPack);
      expect(grc, hasLength(1));
      expect(grc.single.spans, [(start: 4, end: 5), (start: 6, end: 7)]);

      // Uppercase hint `[A-Z]` targets exact surface `text` layer (not lowercased `form`).
      final caps = Query.parse(r'[word=/^[A-Z][a-z]+$/]').run(udPack);
      expect(caps.map((h) => h.passage), [0, 1]);
      expect(caps[0].spans, [(start: 0, end: 1), (start: 5, end: 6)]); // Bonus, Ille
      expect(caps[1].spans, [(start: 11, end: 12)]); // Bonus

      // Explicit `i` flag matches regardless of case.
      final ci = Query.parse(r'[word=/^bonus$/i]').run(udPack);
      expect(ci[0].spans, [(start: 0, end: 1), (start: 6, end: 7)]);
      expect(ci[1].spans, [(start: 11, end: 12)]);

      // Exact `==` with regex checks exact surface spelling only.
      final exactUpper = Query.parse(r'[word==/^Bonus$/]').run(udPack);
      expect(exactUpper[0].spans, [(start: 0, end: 1)]);
      expect(exactUpper[1].spans, [(start: 11, end: 12)]);

      // Negated regex predicate `[pos!=/NOUN|VERB/]` combined with lemma regex.
      final nonNv = Query.parse('[pos!=/NOUN|VERB|DET/ & lemma=/^b.*/]').run(udPack);
      expect(nonNv[0].spans, [(start: 0, end: 1), (start: 6, end: 7)]);
      expect(nonNv[1].spans, [(start: 11, end: 12)]);
    });

    test('rejects malformed or empty regex literals with FormatException', () {
      expect(() => Query.parse('[lemma=/[unclosed/]'), throwsFormatException);
      expect(() => Query.parse('[lemma=//]'), throwsFormatException);
      expect(() => Query.parse('[lemma=/abc/z]'), throwsFormatException);
      expect(() => Query.parse('[in=/quote/]'), throwsFormatException);
    });
  });

  group('DH-38 parenthesized alternation & NFA unbounded repetition', () {
    test('supports grouped alternation ([pos="ADJ"]|[pos="DET"])+ [pos="NOUN"]', () {
      final hits = Query.parse('([pos="ADJ"]|[pos="DET"])+ [pos="NOUN"]').run(udPack);
      expect(hits.map((h) => h.passage), [0, 1]);
      // Passage 0: 0..2 Bonus vir, 3..5 magnum librum, 5..8 Ille bonus rex, 9..11 nova carmina.
      expect(hits[0].spans, [
        (start: 0, end: 2),
        (start: 3, end: 5),
        (start: 5, end: 8),
        (start: 9, end: 11),
      ]);
      // Passage 1: 11..13 Bonus librum.
      expect(hits[1].spans, [(start: 11, end: 13)]);
    });

    test('supports nested parenthesized groups and group quantifiers {m,n}', () {
      final nested = Query.parse(
        '(([pos="DET"]? [pos="ADJ"]) | [pos="DET"])+ [pos="NOUN"]',
      ).run(udPack);
      expect(nested[0].spans, [
        (start: 0, end: 2),
        (start: 3, end: 5),
        (start: 5, end: 8),
        (start: 9, end: 11),
      ]);

      final pairRepeat = Query.parse('([pos="ADJ"] [pos="NOUN"]){1,2}').run(udPack);
      expect(pairRepeat[0].spans, [
        (start: 0, end: 2),
        (start: 3, end: 5),
        (start: 6, end: 8),
        (start: 9, end: 11),
      ]);
    });

    test('lifts _unboundedRepeat=8 and _maxRepeat=20 caps via Thompson NFA without blowup', () {
      final longPack = _buildLongRunPack(35, 40);

      // Unbounded `+` matches all 35 consecutive NOUNs (previously capped at 8).
      final allNouns = Query.parse('[pos="NOUN"]+').run(longPack);
      expect(allNouns[0].spans, [(start: 0, end: 35)]);

      // Explicit `{1,30}` exceeds old `_maxRepeat = 20` cap cleanly.
      final thirty = Query.parse('[pos="NOUN"]{1,30}').run(longPack);
      expect(thirty[0].spans, [(start: 0, end: 30), (start: 30, end: 35)]);

      // Unbounded `{25,}` matches all 35 tokens.
      final atLeast25 = Query.parse('[pos="NOUN"]{25,}').run(longPack);
      expect(atLeast25[0].spans, [(start: 0, end: 35)]);

      // 40-token alternating ADJ/DET run followed by NOUN.
      final altRun = Query.parse('([pos="ADJ"]|[pos="DET"])+ [pos="NOUN"]').run(longPack);
      expect(altRun, hasLength(1));
      expect(altRun.single.passage, 1);
      expect(altRun.single.spans, [(start: 35, end: 76)]);

      // Pathological ambiguous alternation fails fast in linear NFA time (no exponential hang).
      final sw = Stopwatch()..start();
      final noVerb = Query.parse('([pos="NOUN"]|[pos="NOUN"])+ [pos="VERB"]').run(longPack);
      sw.stop();
      expect(noVerb, isEmpty);
      expect(sw.elapsedMilliseconds, lessThan(200));
    });
  });

  group('DH-38 labeled agreement constraints (::)', () {
    test('enforces a.Case == b.Case and multi-feature morphological agreement', () {
      final q = Query.parse('a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case');
      expect(q.layers, containsAll(['pos', 'morph']));
      q.checkLayers(udPack);

      final hits = q.run(udPack);
      // Passage 1's `Bonus(Nom) librum(Acc)` MUST be rejected!
      expect(hits, hasLength(1));
      expect(hits.single.passage, 0);
      expect(hits.single.spans, [
        (start: 0, end: 2), // Bonus vir (Nom)
        (start: 3, end: 5), // magnum librum (Acc)
        (start: 6, end: 8), // bonus rex (Nom)
        (start: 9, end: 11), // nova carmina (Acc)
      ]);

      // Negated agreement finds ONLY the mismatched pair in passage 1.
      final mismatch = Query.parse('a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case != b.Case').run(udPack);
      expect(mismatch, hasLength(1));
      expect(mismatch.single.passage, 1);
      expect(mismatch.single.spans, [(start: 11, end: 13)]);

      // Multi-feature + literal comparison: masculine singular nominative only.
      final mascNom = Query.parse(
        'a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case & a.Gender == b.Gender & a.Number == "Sing" & a.Case == "Nom"',
      ).run(udPack);
      expect(mascNom.single.spans, [(start: 0, end: 2), (start: 6, end: 8)]);

      // Same-lemma reduplication across a conjunction (`vir et vir`).
      final redup = Query.parse(
        'a:[pos="NOUN"] [pos="CCONJ"] b:[pos="NOUN"] :: a.lemma == b.lemma',
      ).run(udPack);
      expect(redup, hasLength(1));
      expect(redup.single.spans, [(start: 14, end: 17)]);
    });

    test('validates unknown labels and missing layers cleanly', () {
      expect(() => Query.parse('a:[pos="ADJ"] :: b.Case == "Nom"'), throwsFormatException);
      final q = Query.parse('a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case');
      // grcPack has no `morph` layer -> checkLayers must report it.
      expect(() => q.checkLayers(grcPack), throwsFormatException);
    });
  });

  group('DH-38 within s|clause|<tag> boundaries', () {
    test('within s blocks cross-sentence matches via punctuation fallback', () {
      // Without `within s`, `librum.(NOUN) Ille(DET)` crosses sentence boundary in passage 0.
      final unrestricted = Query.parse('[pos="NOUN"] [pos="DET"]').run(udPack);
      expect(unrestricted, hasLength(1));
      expect(unrestricted.single.spans, [(start: 4, end: 6)]);

      // With `within s`, crossing sentence boundary is rejected!
      final withinS = Query.parse('[pos="NOUN"] [pos="DET"] within s');
      expect(withinS.usesGraph, isTrue);
      expect(withinS.run(udPack), isEmpty);

      // Intra-sentence match still succeeds with `within s`.
      final intraS = Query.parse('[pos="DET"] [pos="ADJ"] [pos="NOUN"] within s').run(udPack);
      expect(intraS, hasLength(1));
      expect(intraS.single.spans, [(start: 5, end: 8)]);
    });

    test('within <quote> and within <cit type="biblical"> bridge TEI StructureIndex', () {
      // Only tokens 5..11 are inside <cit type="biblical"><quote>.
      final inQuote = Query.parse(
        'a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case within <quote>',
      ).run(udPack);
      expect(inQuote, hasLength(1));
      expect(inQuote.single.spans, [(start: 6, end: 8), (start: 9, end: 11)]);

      // Reverse order (`within ... :: ...`) also works.
      final inCit = Query.parse(
        'a:[pos="ADJ"] b:[pos="NOUN"] within <cit type="biblical"> :: a.Number == "Plur"',
      ).run(udPack);
      expect(inCit, hasLength(1));
      expect(inCit.single.spans, [(start: 9, end: 11)]);

      // Non-matching attribute value yields empty.
      final wrongAttr = Query.parse(
        '[pos="ADJ"] [pos="NOUN"] within <cit type="patristic">',
      ).run(udPack);
      expect(wrongAttr, isEmpty);
    });

    test('within clause bridges native CorpusGraph clause nodes and attributes', () {
      final graphPack = _buildNativeGraphPack();
      // Without `within clause`, `urbem(NOUN) dux(NOUN)` crosses clause boundary (2..4).
      expect(Query.parse('[pos="NOUN"] [pos="NOUN"]').run(graphPack).single.spans, [
        (start: 2, end: 4),
      ]);
      // With `within clause`, cross-clause match is rejected!
      expect(Query.parse('[pos="NOUN"] [pos="NOUN"] within clause').run(graphPack), isEmpty);

      // Intra-clause match filtered by graph node feature `kind="sub"`.
      final subClause = Query.parse(
        '[pos="NOUN"] [pos="VERB"] within <clause kind="sub">',
      ).run(graphPack);
      expect(subClause, hasLength(1));
      expect(subClause.single.spans, [(start: 3, end: 5)]);
    });
  });

  group('DH-38 dep(a,b,rel) & CorpusGraph bridge', () {
    test('bridges UD head/relation layers via synthesized CorpusGraph', () {
      // Verb -> object dependency (`videt ... librum`, `legit ... carmina`).
      final verbObj = Query.parse('v:[pos="VERB"] []* n:[pos="NOUN"] :: dep(v, n, "obj")');
      expect(verbObj.usesGraph, isTrue);
      final voHits = verbObj.run(udPack);
      expect(voHits, hasLength(1));
      expect(voHits.single.spans, [(start: 2, end: 5), (start: 8, end: 11)]);

      // Unquoted relation name + regex relation (`nsubj` and `nsubj:pass`).
      final subjVerb = Query.parse(
        's:[pos="NOUN"] []* v:[pos="VERB"] :: dep(v, s, nsubj)',
      ).run(udPack);
      expect(subjVerb.single.spans, [(start: 1, end: 3), (start: 7, end: 9)]);

      final passSubj = Query.parse(
        r'v:[pos="VERB"] []* s:[pos="NOUN"] :: dep(v, s, /^nsubj(:|$)/)',
      ).run(udPack);
      expect(passSubj, hasLength(1));
      expect(passSubj.single.passage, 1);
      expect(passSubj.single.spans, [(start: 13, end: 15)]);

      // Directionality is strictly respected: reversing `dep(n, v, "obj")` must NOT match.
      expect(
        Query.parse('v:[pos="VERB"] []* n:[pos="NOUN"] :: dep(n, v, "obj")').run(udPack),
        isEmpty,
      );

      // 2-arg `dep(h, d)` matches any dependency relation.
      final anyDep = Query.parse('a:[pos="ADJ"] b:[pos="NOUN"] :: dep(b, a)').run(udPack);
      // In passage 1, `Bonus(11)` depends on `vir(14)`, NOT `librum(12)`, so passage 1 is excluded!
      expect(anyDep, hasLength(1));
      expect(anyDep.single.passage, 0);
      expect(anyDep.single.spans, [
        (start: 0, end: 2),
        (start: 3, end: 5),
        (start: 6, end: 8),
        (start: 9, end: 11),
      ]);

      // Combined agreement + two dependencies + within s.
      final full = Query.parse(
        'a:[pos="ADJ"] b:[pos="NOUN"] v:[pos="VERB"] :: a.Case == b.Case & dep(b, a, "amod") & dep(v, b, "nsubj") within s',
      ).run(udPack);
      expect(full, hasLength(1));
      expect(full.single.spans, [(start: 0, end: 3), (start: 6, end: 9)]);
    });

    test('bridges native CorpusGraph dep & arbitrary edge() + stand-off GraphOverlay', () {
      final graphPack = _buildNativeGraphPack();
      final nativeDep = Query.parse(
        's:[pos="NOUN"] v:[pos="VERB"] o:[pos="NOUN"] :: dep(v, s, "nsubj") & dep(v, o, "obj") within clause',
      ).run(graphPack);
      expect(nativeDep, hasLength(1));
      expect(nativeDep.single.spans, [(start: 0, end: 3), (start: 3, end: 6)]);

      // Arbitrary directed `edge(from, to, name, val)` (`refers` from `dux(3)` -> `rex(0)`).
      final coref = Query.parse(
        'a:[pos="NOUN"] []* b:[pos="NOUN"] :: edge(b, a, "refers", "coref")',
      ).run(graphPack);
      expect(coref, hasLength(1));
      expect(coref.single.spans, [(start: 0, end: 4)]);

      // Stand-off GraphOverlay adding a new `discourse` node and `echo` edge, queried via `runOnGraph`.
      final overlayBuilder = GraphOverlayBuilder(
        info: _info('cqp-test-overlay', 'CQP Overlay', 'la'),
        baseId: graphPack.info.id,
        baseSha256: 'test-sha',
        tokenCount: graphPack.tokenCount,
      );
      overlayBuilder.graph.addContiguousNode('discourse', 0, 3);
      overlayBuilder.graph.addEdge('echo', 1, 4, value: 'parallel');
      final overlay = GraphOverlay.open(overlayBuilder.build());
      final mergedGraph = CorpusGraph.of(graphPack, overlays: [overlay]);

      final overlayWithin = Query.parse('[pos="VERB"] within discourse').runOnGraph(mergedGraph);
      expect(overlayWithin, hasLength(1));
      expect(overlayWithin.single.spans, [(start: 1, end: 2)]);

      final overlayEdge = Query.parse(
        'v1:[pos="VERB"] []* v2:[pos="VERB"] :: edge(v1, v2, "echo", "parallel")',
      ).runOnGraph(mergedGraph);
      expect(overlayEdge, hasLength(1));
      expect(overlayEdge.single.spans, [(start: 1, end: 5)]);
    });
  });

  group('DH-38 composition & parser resilience', () {
    test('composes CQP with classic Folio exclusions and TEI in: scopes', () {
      final excluded = Query.parse(
        '([pos="ADJ"]|[pos="DET"])+ [pos="NOUN"] -lemma:scribo',
      ).run(udPack);
      expect(excluded.map((h) => h.passage), [0]);

      final combinedIn = Query.parse('in:quote [lemma=/^r.*/]').run(udPack);
      expect(combinedIn, hasLength(1));
      expect(combinedIn.single.spans, [(start: 7, end: 8)]);
    });

    test('random malformed CQP strings only throw FormatException or run safely', () {
      const frags = [
        '(',
        ')',
        '|',
        '[',
        ']',
        'a:[pos="NOUN"]',
        'b:[pos="ADJ"]',
        '[lemma=/^a/]',
        '[lemma=/unclosed',
        '::',
        'a.Case == b.Case',
        'dep(a, b, obj)',
        'within s',
        'within <quote>',
        '+',
        '*',
        '{1,3}',
        '{5,1}',
        '&',
        '!',
      ];
      final rng = Random(2027);
      for (var i = 0; i < 250; i++) {
        final len = rng.nextInt(6) + 1;
        final src = [for (var j = 0; j < len; j++) frags[rng.nextInt(frags.length)]].join(' ');
        try {
          Query.parse(src).run(udPack);
        } on FormatException {
          // Expected for syntactically invalid CQP.
        }
      }
    });
  });
}
