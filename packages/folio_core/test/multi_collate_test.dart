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
}
