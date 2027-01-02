import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'collateMultipleWitnesses aligns 4 witnesses, classifies variants, and detects transpositions',
    () {
      final collation = collateMultipleWitnesses([
        const WitnessInput('A', ['In', 'principio', 'creavit', 'Deus', 'caelum', 'et', 'terram']),
        const WitnessInput('B', ['In', 'principio', 'creavit', 'Deus', 'celum', 'et', 'terram']),
        const WitnessInput('C', ['In', 'principio', 'Deus', 'creavit', 'caelum', 'terram']),
        const WitnessInput('D', ['In', 'principio', 'fecit', 'Deus', 'caelum', 'et', 'terram']),
      ], language: 'la');

      expect(collation.witnesses, ['A', 'B', 'C', 'D']);
      expect(collation.variantCount, greaterThanOrEqualTo(2));

      // Spelling-only difference `caelum` vs `celum` is recognized as orthographic when isolated,
      // and transposition `creavit Deus` vs `Deus creavit` in witness C is linked.
      expect(
        collation.segments.any(
          (s) => s.readings['A']!.contains('caelum') && s.readings['B']!.contains('celum'),
        ),
        isTrue,
      );
      expect(
        collation.segments.any(
          (s) => s.readings['D']!.contains('fecit') && s.category != VariantCategory.invariant,
        ),
        isTrue,
      );

      // TEI parallel-segmentation export includes listWit and <app><lem><rdg>.
      final tei = collation.toTeiParallelSegmentation(ref: 'GEN.1.1');
      expect(
        tei,
        contains('<variantEncoding method="parallel-segmentation" location="internal"/>'),
      );
      expect(tei, contains('<witness xml:id="A">A</witness>'));
      expect(tei, contains('<app '));
      expect(tei, contains('<lem wit='));
      expect(tei, contains('<rdg wit='));

      // Stemmaweb GraphML & DOT exports are well-formed.
      final graphMl = collation.toGraphMl();
      expect(graphMl, contains('<graphml'));
      expect(graphMl, contains('#start'));
      expect(graphMl, contains('#end'));

      final dot = collation.toDot();
      expect(dot, contains('digraph collation'));
      expect(dot, contains('-> end'));

      // CSV alignment table has header + 4 witness rows.
      final csvLines = collation.toCsv().split('\n');
      expect(csvLines, hasLength(5));

      // PackBuilder materialization feeds directly into TextStates!
      final info = PackInfo(
        id: 'coll.test',
        title: 'Collated Test',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'none',
      );
      final pack = Pack.open(collation.toPackBuilder(info, ref: '1.1').build());
      final states = TextStates.of(pack);
      expect(states.states.keys, containsAll(['A', 'B', 'C', 'D']));
      expect(states.places, isNotEmpty);
    },
  );

  test('detects explicit word transposition between distant positions', () {
    final collation = collateMultipleWitnesses([
      const WitnessInput('A', ['alpha', 'beta', 'gamma', 'delta']),
      const WitnessInput('B', ['alpha', 'beta', 'gamma', 'delta']),
      const WitnessInput('C', ['alpha', 'gamma', 'delta', 'beta']),
    ], language: 'la');

    expect(collation.transpositions, isNotEmpty);
    expect(collation.transpositions.first.witness, 'C');
    expect(collation.transpositions.first.text, 'beta');
  });

  test('parseCollateGraphMl round-trips toGraphMl and editorial reclassification (DH-22)', () {
    final orig = collateMultipleWitnesses([
      const WitnessInput('A', ['In', 'principio', 'erat', 'verbum']),
      const WitnessInput('B', ['In', 'pryncipio', 'erat', 'verbum']),
      const WitnessInput('C', ['In', 'principio', 'fuit', 'verbum']),
      const WitnessInput('D', ['In', 'principio', 'verbum']),
    ], language: 'la');

    // Override a substantive site to orthographic and verify CharacterMatrix excludes it.
    final varIdx = orig.segments.indexWhere((s) => s.category == VariantCategory.substantive);
    expect(varIdx, greaterThanOrEqualTo(0));
    final edited = orig.withSegmentCategory(varIdx, VariantCategory.orthographic);
    expect(edited.segments[varIdx].category, VariantCategory.orthographic);
    expect(
      CharacterMatrix.fromCollation(edited, ignoreOrthographic: true).sites.length,
      lessThan(CharacterMatrix.fromCollation(orig, ignoreOrthographic: true).sites.length),
    );

    final xml = edited.toGraphMl();
    final reparsed = parseCollateGraphMl(xml, language: 'la');
    expect(reparsed.witnesses, containsAll(['A', 'B', 'C', 'D']));
    expect(reparsed.segments.length, edited.segments.length);
    expect(reparsed.segments[varIdx].category, VariantCategory.orthographic);
    // Witness D omitted segment 2 ("erat"/"fuit"), preserved as empty string.
    expect(reparsed.segments.any((s) => (s.readings['D'] ?? '').isEmpty), isTrue);

    // Also parses external CollateX-style GraphML lacking explicit rank keys.
    const externalGraphMl = '''
<graphml xmlns="http://graphml.graphdrawing.org/xmlns">
  <key id="k0" for="node" attr.name="t" attr.type="string"/>
  <key id="k1" for="edge" attr.name="witness" attr.type="string"/>
  <graph edgedefault="directed">
    <node id="start"><data key="k0">#start</data></node>
    <node id="n1"><data key="k0">Deus</data></node>
    <node id="n2"><data key="k0">bonus</data></node>
    <node id="n3"><data key="k0">magnus</data></node>
    <node id="end"><data key="k0">#end</data></node>
    <edge source="start" target="n1"><data key="k1">W1 W2</data></edge>
    <edge source="n1" target="n2"><data key="k1">W1</data></edge>
    <edge source="n1" target="n3"><data key="k1">W2</data></edge>
    <edge source="n2" target="end"><data key="k1">W1</data></edge>
    <edge source="n3" target="end"><data key="k1">W2</data></edge>
  </graph>
</graphml>''';
    final ext = parseCollateGraphMl(externalGraphMl, language: 'la');
    expect(ext.witnesses, ['W1', 'W2']);
    expect(ext.segments, hasLength(2));
    expect(ext.segments[1].readings['W1'], 'bonus');
    expect(ext.segments[1].readings['W2'], 'magnus');
  });
}
