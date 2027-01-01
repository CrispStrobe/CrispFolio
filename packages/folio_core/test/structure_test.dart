import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _buildSamplePack() {
  final info = PackInfo(
    id: 'aug.test',
    title: 'Augustine Test',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Test',
    source: 'none',
  );
  final b = PackBuilder(info);

  // Passage 0 (1.1):
  // 0:Deus 1:creavit 2:ut 3:ait 4:Augustinus 5:In 6:principio 7:Deus 8:Ioan 9:1
  b.passage('1.1');
  b.token('Deus', layers: {'lemma': 'deus', 'pos': 'NOUN'});
  b.token('creavit', layers: {'lemma': 'creo', 'pos': 'VERB'});
  b.token('ut', layers: {'lemma': 'ut', 'pos': 'SCONJ'});
  b.token('ait', layers: {'lemma': 'aio', 'pos': 'VERB'});
  b.token('Augustinus', after: ': ', layers: {'lemma': 'Augustinus', 'pos': 'PROPN'});
  b.token('In', layers: {'lemma': 'in', 'pos': 'ADP'});
  b.token('principio', layers: {'lemma': 'principium', 'pos': 'NOUN'});
  b.token('Deus', after: ' (', layers: {'lemma': 'deus', 'pos': 'NOUN'});
  b.token('Ioan', layers: {'lemma': 'Ioannes', 'pos': 'PROPN'});
  b.token('1', after: ').', layers: {'lemma': '1', 'pos': 'NUM'});

  // Inner before outer, matching tei.dart recording order:
  b.annotations.addAll([
    Annotation(teiStructureType, 4, 5, {'tag': 'persName', 'ref': '#aug'}),
    Annotation(teiStructureType, 5, 8, {'tag': 'quote'}),
    Annotation(teiStructureType, 8, 10, {'tag': 'bibl', 'corresp': 'JHN.1.1'}),
    Annotation(teiStructureType, 5, 10, {'tag': 'cit', 'type': 'biblical'}),
    Annotation('note', 0, 1, {'text': 'editorial note'}),
  ]);

  // Passage 1 (2.1):
  // 10:Iterum 11:Plato 12:dixit 13:bonum 14:Timaeus
  b.passage('2.1');
  b.token('Iterum', layers: {'lemma': 'iterum', 'pos': 'ADV'});
  b.token('Plato', layers: {'lemma': 'Plato', 'pos': 'PROPN'});
  b.token('dixit', after: ': ', layers: {'lemma': 'dico', 'pos': 'VERB'});
  b.token('bonum', after: ' (', layers: {'lemma': 'bonus', 'pos': 'ADJ'});
  b.token('Timaeus', after: ').', layers: {'lemma': 'Timaeus', 'pos': 'PROPN'});

  b.annotations.addAll([
    Annotation(teiStructureType, 11, 12, {'tag': 'persName', 'ref': '#plato'}),
    Annotation(teiStructureType, 13, 14, {'tag': 'quote'}),
    Annotation(teiStructureType, 14, 15, {'tag': 'bibl', 'corresp': 'PLATO.TIM.29'}),
    Annotation(teiStructureType, 13, 15, {'tag': 'cit', 'type': 'classical'}),
  ]);

  // Passage 2 (2.2):
  // 15:Et 16:iterum 17:In 18:principio 19:Ioan 20:1
  b.passage('2.2');
  b.token('Et', layers: {'lemma': 'et', 'pos': 'CCONJ'});
  b.token('iterum', layers: {'lemma': 'iterum', 'pos': 'ADV'});
  b.token('In', layers: {'lemma': 'in', 'pos': 'ADP'});
  b.token('principio', after: ' (', layers: {'lemma': 'principium', 'pos': 'NOUN'});
  b.token('Ioan', layers: {'lemma': 'Ioannes', 'pos': 'PROPN'});
  b.token('1', after: ').', layers: {'lemma': '1', 'pos': 'NUM'});

  b.annotations.addAll([
    Annotation(teiStructureType, 17, 19, {'tag': 'quote'}),
    Annotation(teiStructureType, 19, 21, {'tag': 'bibl', 'corresp': 'JHN.1.1'}),
    Annotation(teiStructureType, 17, 21, {'tag': 'cit', 'type': 'biblical'}),
  ]);

  return Pack.open(b.build());
}

void main() {
  final pack = _buildSamplePack();

  test('Pack.annotationsOf excludes tei structural annotations', () {
    final p0Notes = pack.annotationsOf(0);
    expect(p0Notes, hasLength(1));
    expect(p0Notes.single.type, 'note');
    expect(pack.annotationsOf(1), isEmpty);
  });

  test('StructureSelector parses tags, attributes, wildcards and child paths', () {
    final idx = StructureIndex.of(pack);
    expect(idx.tags, ['bibl', 'cit', 'persName', 'quote']);
    expect(idx.match(StructureSelector.parse('persname')), hasLength(2));
    expect(idx.match(StructureSelector.parse('cit[type=biblical]')), hasLength(2));
    expect(idx.match(StructureSelector.parse('cit[type=classical]')), hasLength(1));
    expect(idx.match(StructureSelector.parse('bibl[corresp=*jhn*]')), hasLength(2));
    expect(idx.match(StructureSelector.parse('persName[ref]')), hasLength(2));
    expect(idx.match(StructureSelector.parse('cit[type=biblical]/bibl')), hasLength(2));
    expect(idx.match(StructureSelector.parse('cit[type=classical]/bibl')), hasLength(1));
    expect(() => StructureSelector.parse('cit['), throwsFormatException);
    expect(() => StructureSelector.parse(''), throwsFormatException);
  });

  test('Query in:<selector> scopes positive and negative matches accurately', () {
    // Only the second "Deus" (token 7) in passage 0 is inside <quote>.
    final inside = Query.parse('in:quote deus');
    expect(inside.layers, isEmpty);
    inside.checkLayers(pack);
    final inHits = inside.run(pack);
    expect(inHits, hasLength(1));
    expect(inHits.single.passage, 0);
    expect(inHits.single.spans, [(start: 7, end: 8)]);

    // Only the first "Deus" (token 0) in passage 0 is outside <quote>.
    final outside = Query.parse('-in:quote deus');
    final outHits = outside.run(pack);
    expect(outHits, hasLength(1));
    expect(outHits.single.passage, 0);
    expect(outHits.single.spans, [(start: 0, end: 1)]);

    // Phrase scoped to attribute-filtered <cit>.
    final cited = Query.parse('in:cit[type=biblical] "in principio"');
    final citedHits = cited.run(pack);
    expect(citedHits.map((h) => h.passage), [0, 2]);
    expect(citedHits.first.spans, [(start: 5, end: 7)]);

    // Standalone structural query returns all matching spans.
    final names = Query.parse('in:persName').run(pack);
    expect(names.map((h) => h.passage), [0, 1]);
    expect(names[0].spans, [(start: 4, end: 5)]);
    expect(names[1].spans, [(start: 11, end: 12)]);

    // Token-level conjunction works with lemma + in:.
    final conj = Query.parse('lemma:deus&in:quote').run(pack);
    expect(conj, hasLength(1));
    expect(conj.single.spans, [(start: 7, end: 8)]);

    // Invalid selector throws FormatException at parse time.
    expect(() => Query.parse('in:cit[broken'), throwsFormatException);
  });

  test('aggregateStructure counts tags, nested citations and attributes', () {
    final inventory = aggregateStructure(pack);
    expect(inventory.totalMatches, 11);
    expect(
      {for (final b in inventory.buckets) b.key: b.count},
      {'bibl': 3, 'cit': 3, 'quote': 3, 'persName': 2},
    );

    final byCitation = aggregateStructure(pack, tag: 'cit', groupBy: 'bibl/@corresp');
    expect(byCitation.totalMatches, 3);
    expect(byCitation.distinctGroups, 2);
    expect(byCitation.unmatchedGroup, 0);
    expect(byCitation.buckets[0].key, 'JHN.1.1');
    expect(byCitation.buckets[0].count, 2);
    expect(byCitation.buckets[1].key, 'PLATO.TIM.29');
    expect(byCitation.buckets[1].count, 1);

    final byPerson = aggregateStructure(pack, tag: 'persName', groupBy: 'text');
    expect(byPerson.buckets.map((b) => b.key), ['Augustinus', 'Plato']);

    final byPart = aggregateStructure(pack, tag: 'cit', groupBy: 'part');
    expect({for (final b in byPart.buckets) b.key: b.count}, {'2': 2, '1': 1});
  });

  test('Query supports CQL token sequences, quantifiers, wildcards and negation', () {
    // Passage 0 tokens: 0:Deus(NOUN) 1:creavit(VERB) 2:ut(SCONJ) 3:ait(VERB) 4:Augustinus(PROPN)
    //                   5:In(ADP) 6:principio(NOUN) 7:Deus(NOUN) 8:Ioan(PROPN) 9:1(NUM)
    final adpNoun = Query.parse('[pos="ADP"] [pos="NOUN"]{1,2}').run(pack);
    expect(adpNoun.map((h) => h.passage), [0, 2]);
    // Greedy {1,2}: in passage 0 matches "In principio Deus" (5..8); in passage 2 matches "In principio" (17..19).
    expect(adpNoun[0].spans, [(start: 5, end: 8)]);
    expect(adpNoun[1].spans, [(start: 17, end: 19)]);

    // Wildcard gap `[]{0,2}` between lemma and verb.
    final wild = Query.parse('[lemma="deus"] []{0,2} [pos="VERB"]').run(pack);
    expect(wild, hasLength(1));
    expect(wild.single.passage, 0);
    // Token 0 (Deus) -> 1 (creavit) -> 2 (ut) -> 3 (ait); greedy wildcard picks longest 0..4!
    expect(wild.single.spans, [(start: 0, end: 4)]);

    // Negated predicate inside CQL brackets: NOUN that is NOT lemma "deus".
    final nonDeusNoun = Query.parse('[pos="NOUN" & lemma!="deus"]').run(pack);
    expect(nonDeusNoun.map((h) => h.passage), [0, 2]);
    expect(nonDeusNoun[0].spans, [(start: 6, end: 7)]);
    expect(nonDeusNoun[1].spans, [(start: 18, end: 19)]);

    // Combine CQL sequence with structural in:<tag> scope.
    final scoped = Query.parse('in:quote [pos="ADP"] [pos="NOUN"]+').run(pack);
    expect(scoped.map((h) => h.passage), [0, 2]);

    // Optional quantifier `?`.
    final opt = Query.parse('[pos="CCONJ"]? [lemma="iterum"]').run(pack);
    expect(opt.map((h) => h.passage), [1, 2]);
    expect(opt[0].spans, [(start: 10, end: 11)]);
    expect(opt[1].spans, [(start: 15, end: 17)]);

    // Invalid CQL throws FormatException.
    expect(() => Query.parse('[pos="NOUN"'), throwsFormatException);
    expect(() => Query.parse('[pos="NOUN"]{3,1}'), throwsFormatException);
  });

  test(
    'crossTabulateStructure computes 2D contingency, chi-square, residuals & exports (DH-34)',
    () {
      final ct = crossTabulateStructure([pack], tag: 'cit', rowBy: 'bibl/@corresp', colBy: 'part');
      expect(ct.grandTotal, 3);
      expect(ct.rows, containsAll(['JHN.1.1', 'PLATO.TIM.29']));
      expect(ct.cols, containsAll(['1', '2']));
      expect(ct.degreesOfFreedom, 1);
      expect(ct.chiSquare, greaterThanOrEqualTo(0));
      expect(ct.cramersV, inInclusiveRange(0.0, 1.0));
      expect(ct.toCsv(), contains('"JHN.1.1"'));
      expect(ct.toMarkdown(), contains('| bibl/@corresp \\ part |'));
      expect(ct.toContingencyMap()['JHN.1.1'], isNotEmpty);
    },
  );

  test(
    'extractTeiElements extracts nested children, enclosing <said @who>, regex filter & exports (DH-49)',
    () {
      final info = PackInfo(
        id: 'aug.said',
        title: 'Augustine Dialogue',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'none',
      );
      final b = PackBuilder(info);
      b.passage('1.1');
      // 0:In 1:principio 2:Ioan 3:1 4:ait 5:Augustinus 6:cum 7:Plato
      for (final w in ['In', 'principio', 'Ioan', '1', 'ait', 'Augustinus', 'cum', 'Plato']) {
        b.token(w, after: ' ');
      }
      b.annotations.addAll([
        Annotation(teiStructureType, 0, 2, {'tag': 'quote'}),
        Annotation(teiStructureType, 2, 4, {'tag': 'bibl', 'corresp': 'JHN.1.1'}),
        Annotation(teiStructureType, 0, 4, {'tag': 'cit', 'type': 'biblical'}),
        Annotation(teiStructureType, 0, 6, {'tag': 'said', 'who': '#aug'}),
        Annotation(teiStructureType, 5, 6, {'tag': 'persName', 'ref': '#aug'}),
        Annotation(teiStructureType, 7, 8, {'tag': 'persName', 'ref': '#plato'}),
      ]);
      final dialogue = Pack.open(b.build());

      final extracted = extractTeiElements(
        [dialogue, pack],
        'cit',
        childTags: const ['quote', 'bibl'],
        whereAttr: 'bibl/@corresp',
        wherePattern: 'JHN',
      );
      expect(extracted.totalMatched, 3);
      expect(extracted.rows.first.speaker, '#aug');
      expect(extracted.rows.first.children['quote'], 'In principio');
      expect(extracted.rows.first.childAttributes['bibl']?['corresp'], 'JHN.1.1');
      expect(extracted.toCsv(), contains('pack,ref,tag,speaker,text'));
      expect(extracted.toTsv(), contains('\t'));
      expect(extracted.toMarkdown(), contains('JHN.1.1'));

      final graph = buildTeiCooccurrenceGraph([dialogue, pack], tag: 'persName');
      expect(graph.nodes.map((n) => n.id), containsAll(['aug', 'plato']));
      expect(graph.edges, hasLength(1));
      expect(graph.edges.single.weight, 1);
      expect(graph.toGraphMl(), contains('<graphml'));
      expect(graph.toDot(), contains('graph TeiCooccurrence'));
      expect(graph.toCsv(), contains('source,target,weight,sample_refs'));
    },
  );
}
