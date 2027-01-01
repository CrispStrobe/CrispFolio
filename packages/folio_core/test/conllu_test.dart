import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  final info = PackInfo(
    id: 'ud.test',
    title: 'UD Test',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Test',
    source: 'none',
  );

  const sampleConllu = '''
# sent_id = 1.1
# text = Deus bonus creavit mundum.
1\tDeus\tdeus\tNOUN\tN-SM\tCase=Nom|Number=Sing\t3\tnsubj\t_\tNER=B-PER
2\tbonus\tbonus\tADJ\tA-SM\tCase=Nom|Number=Sing\t1\tamod\t_\t_
3\tcreavit\tcreo\tVERB\tV-3S\tTense=Perf|VerbForm=Fin\t0\troot\t_\t_
4\tmundum\tmundus\tNOUN\tN-AM\tCase=Acc|Number=Sing\t3\tobj\t_\tSpaceAfter=No
5\t.\t.\tPUNCT\t_\t_\t3\tpunct\t_\t_

# sent_id = 1.2
# text = Dixit lux.
1\tDixit\tdico\tVERB\t_\t_\t0\troot\t_\t_
2\tlux\tlux\tNOUN\t_\tCase=Nom\t1\tnsubj\t_\tSpaceAfter=No
3\t.\t.\tPUNCT\t_\t_\t1\tpunct\t_\t_
''';

  test('parseConllu and exportConllu round-trip UD layers losslessly', () {
    final pack = Pack.open(parseConllu(sampleConllu, info).build());
    expect(pack.passageCount, 2);
    expect([for (var i = 0; i < pack.passageCount; i++) pack.refs[i]], ['1.1', '1.2']);
    expect(pack.tokenCount, 8);
    expect(pack.layer('lemma')?.value(0), 'deus');
    expect(pack.layer('pos')?.value(0), 'NOUN');
    expect(pack.layer('xpos')?.value(0), 'N-SM');
    expect(pack.layer('morph')?.value(0), 'Case=Nom|Number=Sing');
    expect(pack.layer('head')?.value(0), '2'); // 0-based absolute token index of creavit
    expect(pack.layer('head')?.value(2), ''); // root has empty head
    expect(pack.layer('relation')?.value(0), 'nsubj');
    expect(pack.layer('ner')?.value(0), 'B-PER');
    // Second sentence head resolves into passage 1 absolute indices (token 5 = Dixit).
    expect(pack.layer('head')?.value(6), '5');

    // Dependency tree works immediately with syntax.dart!
    final tree = sentenceTree(pack, 0);
    expect(tree, isNotNull);
    expect(tree!.text(pack), 'creavit');

    // Round-trip back to CoNLL-U and re-parse.
    final exported = exportConllu(pack);
    expect(exported, contains('# sent_id = 1.1'));
    expect(
      exported,
      contains('1\tDeus\tdeus\tNOUN\tN-SM\tCase=Nom|Number=Sing\t3\tnsubj\t_\tNER=B-PER'),
    );
    expect(exported, contains('SpaceAfter=No'));
    final reparsed = Pack.open(parseConllu(exported, info).build());
    expect(reparsed.tokenCount, pack.tokenCount);
    expect(reparsed.layer('head')?.value(6), '5');
    expect(reparsed.layer('ner')?.value(0), 'B-PER');
  });

  test('applyConlluAnnotations merges external UD annotations preserving TEI spans', () {
    final base = PackBuilder(info)
      ..passage('1.1')
      ..token('Deus')
      ..token('bonus')
      ..token('creavit')
      ..token('mundum', after: '')
      ..token('.', after: '')
      ..passage('1.2')
      ..token('Dixit')
      ..token('lux', after: '')
      ..token('.', after: '');
    base.annotations.add(Annotation(teiStructureType, 0, 4, {'tag': 'quote'}));
    final original = Pack.open(base.build());

    final merged = Pack.open(
      applyConlluAnnotations(original, sampleConllu, provenance: 'stanza-la').build(),
    );
    expect(merged.layer('lemma')?.value(2), 'creo');
    expect(merged.layer('relation')?.value(3), 'obj');
    expect(StructureIndex.of(merged).byTag('quote'), hasLength(1));
    expect(
      merged.annotations.any((a) => a.type == 'nlp-provenance' && a.data['backend'] == 'stanza-la'),
      isTrue,
    );
  });

  test('exportTeiLing writes TEI XML with <w lemma pos msd ana corresp>', () {
    final pack = Pack.open(parseConllu(sampleConllu, info).build());
    final tei = exportTeiLing(pack);
    expect(tei, contains('<TEI xmlns="http://www.tei-c.org/ns/1.0">'));
    expect(
      tei,
      contains('lemma="deus" pos="NOUN" msd="Case=Nom|Number=Sing" ana="#nsubj" corresp="#t2"'),
    );
  });

  test('udTokenAt and correctTokenAnnotation edit one token and preserve others (DH-23)', () {
    final pack = Pack.open(parseConllu(sampleConllu, info).build());
    final before = udTokenAt(pack, 1);
    expect(before.text, 'bonus');
    expect(before.lemma, 'bonus');
    expect(before.pos, 'ADJ');

    final edited = Pack.open(
      correctTokenAnnotation(
        pack,
        1,
        lemma: 'optimus',
        pos: 'ADJ',
        morph: 'Case=Nom|Degree=Sup|Number=Sing',
        head: 0,
        relation: 'amod',
        ner: 'O',
      ).build(),
    );
    final after = udTokenAt(edited, 1);
    expect(after.lemma, 'optimus');
    expect(after.morph, 'Case=Nom|Degree=Sup|Number=Sing');
    expect(after.head, 0);
    expect(after.relation, 'amod');
    // Unedited neighbor stays intact.
    expect(udTokenAt(edited, 0).lemma, 'deus');
    expect(
      edited.annotations.any(
        (a) =>
            a.type == 'nlp-provenance' &&
            a.start == 1 &&
            a.end == 2 &&
            a.data['backend'] == 'manual-correction',
      ),
      isTrue,
    );
    // Setting negative head clears head to sentence root.
    final rooted = Pack.open(correctTokenAnnotation(edited, 1, head: -1, relation: 'root').build());
    expect(udTokenAt(rooted, 1).head, isNull);
    expect(udTokenAt(rooted, 1).relation, 'root');
  });

  test('evaluateUdPacks and evaluateConllu compute UPOS/UFeats/Lemma/UAS/LAS (DH-33)', () {
    final goldPack = Pack.open(parseConllu(sampleConllu, info).build());
    // Exact self-evaluation must yield 100% across all scored layers.
    final perfect = evaluateUdPacks(goldPack, goldPack);
    expect(perfect.uposAccuracy, closeTo(1.0, 1e-9));
    expect(perfect.featsAccuracy, closeTo(1.0, 1e-9));
    expect(perfect.lemmaAccuracy, closeTo(1.0, 1e-9));
    expect(perfect.uas, closeTo(1.0, 1e-9));
    expect(perfect.las, closeTo(1.0, 1e-9));
    expect(perfect.mismatches, isEmpty);
    expect(perfect.toMarkdown(), contains('| LAS | 100.00 |'));

    // Perturb one token's POS and relation and verify confusion + mismatch reporting.
    final predPack = Pack.open(
      correctTokenAnnotation(goldPack, 1, pos: 'NOUN', relation: 'obl').build(),
    );
    final report = evaluateUdPacks(predPack, goldPack);
    expect(report.uposAccuracy, lessThan(1.0));
    expect(report.las, lessThan(report.uas));
    expect(report.uposConfusions, isNotEmpty);
    expect(report.uposConfusions.first.gold, 'ADJ');
    expect(report.uposConfusions.first.predicted, 'NOUN');
    expect(report.mismatches.any((m) => m.field == 'upos'), isTrue);
    expect(report.mismatches.any((m) => m.field == 'deprel'), isTrue);

    final raw = evaluateConllu(exportConllu(predPack), sampleConllu, language: 'la');
    expect(raw.uposAccuracy, closeTo(report.uposAccuracy, 1e-6));
  });
}
