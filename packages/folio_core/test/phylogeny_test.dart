import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('Neighbor-Joining, UPGMA, Fitch parsimony and NEXUS/Newick round-trip on a clean stemma', () {
    // Clean tree: ((A, B), (C, D)) across 6 informative sites.
    final matrix = const CharacterMatrix(
      witnesses: ['A', 'B', 'C', 'D'],
      sites: ['s1', 's2', 's3', 's4', 's5', 's6'],
      states: [
        [0, 0, 0, 0, 1, 0], // A (close to B, 1 autapomorphy at s5)
        [0, 0, 0, 0, 0, 1], // B (close to A, 1 autapomorphy at s6)
        [1, 1, 1, 1, 0, 0], // C (shares 4 synapomorphies with D)
        [1, 1, 1, 1, 0, 0], // D
      ],
    );

    final nj = neighborJoining(matrix);
    final newick = nj.toNewick();
    expect(newick, endsWith(';'));
    expect(newick, contains('A'));
    expect(newick, contains('D'));

    // Newick round-trip preserves structure and Fitch parsimony score (= 6 changes: 4 shared + 2 unique).
    final reparsed = PhyloNode.parseNewick(newick);
    final score = fitchParsimonyScore(reparsed, matrix);
    expect(score, 6);

    final upgmaTree = upgma(matrix);
    expect(fitchParsimonyScore(upgmaTree, matrix), 6);

    // Pure tree -> Split Decomposition finds the {A,B}|{C,D} split with 0 incompatible pairs!
    final net = splitDecomposition(matrix);
    expect(net.incompatiblePairs, 0);
    expect(net.reticulationRatio, 0.0);
    expect(
      net.splits.any(
        (s) => s.sideA.toSet().containsAll(['A', 'B']) && s.sideB.toSet().containsAll(['C', 'D']),
      ),
      isTrue,
    );
    expect(net.toNexusSplits(), contains('BEGIN SPLITS;'));

    // NEXUS round-trip preserves witnesses and character states.
    final nexus = matrix.toNexus();
    expect(nexus, contains('#NEXUS'));
    expect(nexus, contains('BEGIN DISTANCES;'));
    final decoded = CharacterMatrix.parseNexus(nexus);
    expect(decoded.witnesses, ['A', 'B', 'C', 'D']);
    expect(decoded.states, matrix.states);
  });

  test('Split Decomposition detects manuscript contamination (conflicting splits)', () {
    // Contaminated tradition:
    // Sites 0..2 group {A, B} vs {C, D}; sites 3..5 group {A, C} vs {B, D} (e.g. C contaminated from A).
    final contaminated = const CharacterMatrix(
      witnesses: ['A', 'B', 'C', 'D'],
      sites: ['s1', 's2', 's3', 's4', 's5', 's6'],
      states: [
        [0, 0, 0, 0, 0, 0], // A
        [0, 0, 0, 1, 1, 1], // B
        [1, 1, 1, 0, 0, 0], // C (half A, half D!)
        [1, 1, 1, 1, 1, 1], // D
      ],
    );

    final net = splitDecomposition(contaminated);
    expect(net.incompatiblePairs, greaterThan(0));
    expect(net.reticulationRatio, closeTo(1.0, 1e-6));
  });

  test(
    'bootstrapSupport scores robust clades and witnessAgreementCsv exports percentages (DH-35)',
    () {
      // Clean tree with 6 concordant sites grouping {A,B} vs {C,D}.
      const clean = CharacterMatrix(
        witnesses: ['A', 'B', 'C', 'D'],
        sites: ['s1', 's2', 's3', 's4', 's5', 's6'],
        states: [
          [0, 0, 0, 0, 0, 0],
          [0, 0, 0, 0, 0, 0],
          [1, 1, 1, 1, 1, 1],
          [1, 1, 1, 1, 1, 1],
        ],
      );
      final boot = bootstrapSupport(clean, replicates: 50, seed: 7);
      expect(boot.replicates, 50);
      expect(boot.meanSupport, closeTo(1.0, 1e-6));
      expect(boot.clades, isNotEmpty);
      expect(boot.clades.first.support, closeTo(1.0, 1e-6));
      expect(boot.annotatedNewick, endsWith(';'));

      final csv = witnessAgreementCsv(clean);
      expect(csv, contains('witness,"A","B","C","D"'));
      expect(csv, contains('"A",100.0,100.0,0.0,0.0'));
    },
  );
}
