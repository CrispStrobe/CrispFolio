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

  test(
    'outgroup/midpoint rooting, Robinson-Foulds, PAUP* CI/RI diagnostics & vector SVG (DH-50)',
    () {
      const clean = CharacterMatrix(
        witnesses: ['A', 'B', 'C', 'D'],
        sites: ['s1', 's2', 's3', 's4', 's5', 's6'],
        states: [
          [0, 0, 0, 0, 1, 0],
          [0, 0, 0, 0, 0, 1],
          [1, 1, 1, 1, 0, 0],
          [1, 1, 1, 1, 0, 0],
        ],
      );
      final nj = neighborJoining(clean);
      final up = upgma(clean);

      // Outgroup rooting places outgroup directly under the root node.
      final outRooted = rootTreeAtOutgroup(nj, 'D');
      expect(outRooted.children, hasLength(2));
      expect(outRooted.children.any((c) => c.isLeaf && c.label == 'D'), isTrue);
      expect(fitchParsimonyScore(outRooted, clean), 6);

      // Midpoint rooting produces a binary root and preserves unrooted topology (RF == 0).
      final midRooted = midpointRoot(nj);
      expect(midRooted.children, hasLength(2));
      final rfSame = robinsonFouldsDistance(midRooted, up);
      expect(rfSame.distance, 0);
      expect(rfSame.normalized, closeTo(0.0, 1e-6));

      // Distinct topology ((A,C),(B,D)) has RF > 0 against ((A,B),(C,D)).
      final altTree = PhyloNode.parseNewick('((A:0.1,C:0.1):0.2,(B:0.1,D:0.1):0.2);');
      final rfDiff = robinsonFouldsDistance(midRooted, altTree);
      expect(rfDiff.distance, 2);
      expect(rfDiff.normalized, closeTo(1.0, 1e-6));

      // Clean tree has CI == 1.0, RI == 1.0, and 0 homoplastic sites.
      final cleanDiag = evaluateSiteDiagnostics(midRooted, clean);
      expect(cleanDiag.ensembleCi, closeTo(1.0, 1e-6));
      expect(cleanDiag.ensembleRi, closeTo(1.0, 1e-6));
      expect(cleanDiag.homoplasticSites, 0);
      expect(cleanDiag.informativeSites, 4);
      expect(cleanDiag.toCsv(), contains('site,distinct_states,min_steps,observed_steps'));

      // Contaminated matrix exhibits homoplastic sites with CI < 1.0.
      const contaminated = CharacterMatrix(
        witnesses: ['A', 'B', 'C', 'D'],
        sites: ['s1', 's2', 's3', 's4', 's5', 's6'],
        states: [
          [0, 0, 0, 0, 0, 0],
          [0, 0, 0, 1, 1, 1],
          [1, 1, 1, 0, 0, 0],
          [1, 1, 1, 1, 1, 1],
        ],
      );
      final contTree = midpointRoot(neighborJoining(contaminated));
      final contDiag = evaluateSiteDiagnostics(contTree, contaminated);
      expect(contDiag.ensembleCi, lessThan(1.0));
      expect(contDiag.homoplasticSites, greaterThan(0));

      // Vector SVG includes witnesses, diagnostics subtitle, and bootstrap clade badges.
      final boot = bootstrapSupport(clean, replicates: 30, seed: 7);
      final svg = renderTreeSvg(
        midRooted,
        bootstrap: boot,
        diagnostics: cleanDiag,
        title: 'Clean Tradition',
      );
      expect(svg, contains('<svg '));
      expect(svg, contains('Clean Tradition'));
      expect(svg, contains('CI=1.00'));
      expect(svg, contains('RI=1.00'));
      expect(svg, contains('>A</text>'));
      expect(svg, contains('100%</text>'));
      expect(svg, contains('</svg>'));
    },
  );
}
