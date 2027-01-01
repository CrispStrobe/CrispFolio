import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _info(String id) => PackInfo(
  id: id,
  title: id,
  language: 'la',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test',
  source: 'none',
);

Pack _sample() {
  const source = '''
# sent_id = A.1
1\tAmatur\tamo\tVERB\t_\tTense=Pres|Voice=Pass\t0\troot\t_\t_
2\ta\ta\tADP\t_\t_\t3\tcase\t_\t_
3\tmatre\tmater\tNOUN\t_\tCase=Abl,Dat|Number=Sing\t1\tobl\t_\t_

# sent_id = A.2
1\tamatur\tamo\tVERB\t_\tVoice=Pass\t0\troot\t_\t_

# sent_id = B.1
1\tamat\tamo\tVERB\t_\tTense=Pres|Voice=Act\t0\troot\t_\t_
2\tquid\t_\t_\t_\t_\t_\t_\t_\t_
''';
  final builder = parseConllu(source, _info('sample'));
  builder.annotations.add(Annotation(teiStructureType, 0, 3, {'tag': 'quote'}));
  return Pack.open(builder.build());
}

Pack _tags(String id, List<String> tags) {
  final builder = PackBuilder(_info(id))..passage('1');
  for (final tag in tags) {
    builder.token('x', layers: {'pos': tag});
  }
  return Pack.open(builder.build());
}

void main() {
  final pack = _sample();
  final all = Subcorpus.ofPacks('all', [pack]);

  test('coverage counts explicit roots, absent layers and partially annotated tokens', () {
    final rows = {for (final row in researchCoverage(all)) row['layer']: row};
    expect(rows['surface']!['observed'], 6);
    expect(rows['head']!['observed'], 5);
    expect(rows['relation']!['coverage'], closeTo(5 / 6, 1e-12));
    expect(rows['morph']!['missing'], 2);
    expect(rows['xpos']!['available'], isFalse);
    expect(rows['xpos']!['missing'], 6);
  });

  test('indexed passive plus specific preposition points to the same annotated passage', () {
    final query = Query.parse('[pos="VERB" & morph="Voice=Pass"] [pos="ADP" & lemma="a"]');
    query.checkLayers(pack);
    final hit = query.run(pack).single;
    expect(pack.refs[hit.passage], 'A.1');
    final scope = Subcorpus('hit', [SubcorpusSlice(pack, part: pack.refs[hit.passage])]);
    final voice = researchFeatures(scope, layer: 'morph:Voice', unit: 'passage').single;
    expect(voice['ref'], 'A.1');
    expect(voice['value'], 'Pass');
    expect(voice['observed'], 1);
    expect(voice['tokens'], 3);
  });

  test('preserves literal spelling and keeps lemma counts independent of missing values', () {
    final surface = researchFeatures(all, layer: 'surface', unit: 'pack');
    expect(surface.map((r) => r['value']), ['Amatur', 'a', 'amat', 'amatur', 'matre', 'quid']);
    final lemmas = researchFeatures(all, layer: 'lemma', unit: 'pack');
    expect(lemmas.map((r) => r['value']), ['amo', 'a', 'mater']);
    expect(lemmas.first['count'], 3);
    expect(lemmas.first['tokens'], 6);
    expect(lemmas.first['observed'], 5);
    expect(lemmas.first['per_10k'], 6000);
    expect(lemmas.first['ref'], 'sample');
  });

  test('separates exact morphological attributes from bundles and multi-valued features', () {
    final voices = researchFeatures(all, layer: 'morph:Voice', unit: 'part');
    expect(voices.map((r) => r['ref']), ['A', 'B']);
    expect(voices.map((r) => r['value']), ['Pass', 'Act']);
    expect(voices.first['count'], 2);
    expect(voices.first['coverage'], 0.5);
    final cases = researchFeatures(all, layer: 'morph:Case', unit: 'passage');
    expect(cases.map((r) => r['ref']), ['A.1', 'A.2', 'B.1']);
    expect(cases.first['value'], 'Abl,Dat');
    expect(cases.first['count'], 1);
    expect(cases.last['value'], isNull);
    expect(cases.last['count'], 0);
    expect(cases.last['per_10k'], isNull);
    expect(cases.last['missing'], 2);
    final bundles = researchFeatures(all, layer: 'morph', unit: 'pack');
    expect(bundles.map((r) => r['value']), contains('Tense=Pres|Voice=Pass'));
  });

  test('honors TEI scope and takes the union of overlapping slices', () {
    final scope = Subcorpus('first part', [
      SubcorpusSlice(pack, part: 'A'),
      SubcorpusSlice(pack, structureSelector: 'quote'),
    ]);
    final rows = researchFeatures(scope, layer: 'pos', unit: 'pack');
    expect(rows.first['tokens'], 4);
    expect(rows.first['value'], 'VERB');
    expect(rows.first['count'], 2);
    final rest = Subcorpus.ofPacks('outside', [pack], structure: '-quote');
    expect(researchCoverage(rest).first['tokens'], 3);
    final empty = Subcorpus.ofPacks('empty', [pack], structure: 'bibl');
    final row = researchFeatures(empty, layer: 'pos', unit: 'pack').single;
    expect(row['tokens'], 0);
    expect(row['coverage'], isNull);
    expect(row['per_10k'], isNull);
  });

  test('pools counts before comparing observed proportions and includes all four cells', () {
    final left = Subcorpus.ofPacks('left', [
      _tags('one', ['X', 'X', 'Y']),
      _tags('two', ['X', '']),
    ]);
    final right = Subcorpus.ofPacks('right', [
      _tags('three', ['X', 'Y', 'Y', 'Y']),
    ]);
    final rows = researchFeatures(left, layer: 'pos', unit: 'pack', reference: right);
    final x = rows.singleWhere((r) => r['value'] == 'X');
    final y = rows.singleWhere((r) => r['value'] == 'Y');
    expect(x['pack'], 'one,two');
    expect(x['reference_pack'], 'three');
    expect(x['observed'], 4);
    expect(x['missing'], 1);
    expect(x['reference_observed'], 4);
    expect(x['count'], 3);
    expect(x['reference_count'], 1);
    expect(x['per_10k'], 7500);
    expect(x['reference_per_10k'], 2500);
    // scipy.stats.chi2_contingency([[3,1],[1,3]], correction=False, lambda_='log-likelihood')
    expect(x['signed_g2'], closeTo(2.0929925750581915, 1e-12));
    expect(y['signed_g2'], closeTo(-2.0929925750581915, 1e-12));
    expect(x['log2_ratio'], closeTo(1.584962500721156, 1e-12));
  });

  test('distinguishes zero counts from unavailable evidence on either side', () {
    final a = Subcorpus.ofPacks('a', [
      _tags('a', ['X', 'X']),
    ]);
    final b = Subcorpus.ofPacks('b', [
      _tags('b', ['Y', 'Y']),
    ]);
    final rows = researchFeatures(a, layer: 'pos', unit: 'pack', reference: b);
    expect(rows.map((r) => r['value']), ['X', 'Y']);
    expect(rows.first['reference_count'], 0);
    expect(rows.last['count'], 0);
    expect(rows.last['signed_g2'], closeTo(-5.545177444479562, 1e-12));
    expect(rows.last['log2_ratio'], closeTo(-2.321928094887362, 1e-12));
    final empty = researchFeatures(a, layer: 'lemma', unit: 'pack', reference: b).single;
    expect(empty['value'], isNull);
    expect(empty['signed_g2'], isNull);
    final partial = researchFeatures(a, layer: 'lemma', unit: 'pack', reference: all);
    expect(partial.first['per_10k'], isNull);
    expect(partial.first['log2_ratio'], isNull);
    expect(partial.first['reference_per_10k'], 2000);
  });

  test('rejects unknown syntax and reference comparisons with ambiguous units', () {
    for (final layer in ['morph:', 'morph:Case=Nom', 'typo']) {
      expect(() => researchFeatures(all, layer: layer, unit: 'pack'), throwsFormatException);
    }
    expect(() => researchFeatures(all, layer: 'pos', unit: 'line'), throwsFormatException);
    expect(
      () => researchFeatures(all, layer: 'pos', unit: 'part', reference: all),
      throwsFormatException,
    );
  });
}
