import 'dart:math' as math;

import 'multi_collate.dart';
import 'pack.dart';

/// Character-state matrix of witnesses × variation sites for phylogenetic stemmatology
/// (compatible with SplitsTree, PAUP*, RAxML, and Stemmaweb).
class CharacterMatrix {
  const CharacterMatrix({required this.witnesses, required this.sites, required this.states});

  final List<String> witnesses;
  final List<String> sites;

  /// `states[w][s]` is the reading state index (`>= 0`) of witness `w` at site `s`,
  /// or `-1` when witness `w` is lacunose / ambiguous at site `s`.
  final List<List<int>> states;

  /// Builds a [CharacterMatrix] from CrispFolio's [TextStates] apparatus.
  factory CharacterMatrix.fromTextStates(
    TextStates textStates, {
    bool ignoreOrthographic = true,
    bool hands = false,
  }) {
    final witnesses = [
      for (final s in textStates.states.values)
        if (s.kind == StateKind.witness ||
            s.kind == StateKind.stage ||
            (hands && s.kind == StateKind.hand))
          s.id,
    ];
    final sites = <String>[];
    final columns = <List<int>>[];

    for (var i = 0; i < textStates.places.length; i++) {
      final place = textStates.places[i];
      if (place.loose) continue;
      if (ignoreOrthographic &&
          place.readings.every((r) => (r.data['type'] ?? '').toLowerCase() == 'orthographic')) {
        continue;
      }
      final readingIds = <String, int>{};
      final col = List<int>.filled(witnesses.length, -1);
      final silent = {...textStates.silentAt(place)};
      for (var wIdx = 0; wIdx < witnesses.length; wIdx++) {
        final w = witnesses[wIdx];
        if (silent.contains(w)) {
          final shown = place.readings.where((r) => r.shown).firstOrNull;
          if (shown != null) {
            col[wIdx] = readingIds.putIfAbsent(shown.text, () => readingIds.length);
          }
          continue;
        }
        final (reading, basis) = textStates.readingOf(w, place);
        if (reading != null && basis != StateBasis.lacking) {
          col[wIdx] = readingIds.putIfAbsent(reading.text, () => readingIds.length);
        }
      }
      // Keep only sites with at least 2 distinct observed reading states.
      if (readingIds.length >= 2) {
        sites.add('site_${i + 1}');
        columns.add(col);
      }
    }

    final rows = [
      for (var w = 0; w < witnesses.length; w++) [for (final col in columns) col[w]],
    ];
    return CharacterMatrix(witnesses: witnesses, sites: sites, states: rows);
  }

  /// Builds a [CharacterMatrix] from a [MultiCollation], optionally excluding
  /// orthographic-only variation places.
  factory CharacterMatrix.fromCollation(
    MultiCollation collation, {
    bool ignoreOrthographic = true,
  }) {
    final witnesses = collation.witnesses;
    final sites = <String>[];
    final columns = <List<int>>[];

    for (final seg in collation.segments) {
      if (!seg.isVariant) continue;
      if (ignoreOrthographic && seg.category == VariantCategory.orthographic) continue;
      final stateMap = <String, int>{};
      final col = <int>[];
      for (final w in witnesses) {
        final key = ignoreOrthographic ? (seg.normalized[w] ?? '') : (seg.readings[w] ?? '');
        col.add(stateMap.putIfAbsent(key, () => stateMap.length));
      }
      if (stateMap.length >= 2) {
        sites.add('seg_${seg.index}');
        columns.add(col);
      }
    }
    final rows = [
      for (var w = 0; w < witnesses.length; w++) [for (final col in columns) col[w]],
    ];
    return CharacterMatrix(witnesses: witnesses, sites: sites, states: rows);
  }

  /// Parses a NEXUS `CHARACTERS` matrix block back into a [CharacterMatrix].
  factory CharacterMatrix.parseNexus(String nexus) {
    final m = RegExp(r'MATRIX\s+([\s\S]*?);', caseSensitive: false).firstMatch(nexus);
    if (m == null) throw const FormatException('No MATRIX block found in NEXUS input');
    final witnesses = <String>[];
    final rows = <List<int>>[];
    const symbols = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

    for (final raw in m[1]!.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('[')) continue;
      final parts = line.split(RegExp(r'\s+'));
      if (parts.length < 2) continue;
      witnesses.add(parts.first.replaceAll("'", ''));
      final seq = parts.sublist(1).join('');
      final row = <int>[];
      for (var i = 0; i < seq.length; i++) {
        final ch = seq[i];
        if (ch == '?' || ch == '-') {
          row.add(-1);
        } else {
          final idx = symbols.indexOf(ch.toUpperCase());
          row.add(idx >= 0 ? idx : 0);
        }
      }
      rows.add(row);
    }
    final nSites = rows.isEmpty ? 0 : rows.first.length;
    return CharacterMatrix(
      witnesses: witnesses,
      sites: [for (var i = 0; i < nSites; i++) 'site_${i + 1}'],
      states: rows,
    );
  }

  /// Computes symmetric normalized Hamming distances (`disagreements / shared sites`).
  List<List<double>> distanceMatrix() {
    final n = witnesses.length;
    final dist = List.generate(n, (_) => List<double>.filled(n, 0.0));
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        var shared = 0, diff = 0;
        final ri = states[i], rj = states[j];
        final len = math.min(ri.length, rj.length);
        for (var s = 0; s < len; s++) {
          if (ri[s] < 0 || rj[s] < 0) continue;
          shared++;
          if (ri[s] != rj[s]) diff++;
        }
        final d = shared == 0 ? 0.5 : diff / shared;
        dist[i][j] = dist[j][i] = d;
      }
    }
    return dist;
  }

  /// Exports as a NEXUS file with `TAXA`, `CHARACTERS`, and `DISTANCES` blocks
  /// (directly readable by SplitsTree, PAUP*, and RAxML).
  String toNexus() {
    const symbols = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    final dist = distanceMatrix();
    final out = StringBuffer()
      ..writeln('#NEXUS')
      ..writeln('BEGIN TAXA;')
      ..writeln('  DIMENSIONS NTAX=${witnesses.length};')
      ..writeln('  TAXLABELS ${witnesses.map(_nexusLabel).join(' ')};')
      ..writeln('END;')
      ..writeln()
      ..writeln('BEGIN CHARACTERS;')
      ..writeln('  DIMENSIONS NCHAR=${sites.length};')
      ..writeln('  FORMAT DATATYPE=STANDARD SYMBOLS="$symbols" MISSING=? GAP=-;')
      ..writeln('  MATRIX');
    for (var i = 0; i < witnesses.length; i++) {
      final seq = StringBuffer();
      for (final st in states[i]) {
        seq.write(st < 0 ? '?' : symbols[st % symbols.length]);
      }
      out.writeln('    ${_nexusLabel(witnesses[i]).padRight(14)} $seq');
    }
    out
      ..writeln('  ;')
      ..writeln('END;')
      ..writeln()
      ..writeln('BEGIN DISTANCES;')
      ..writeln('  DIMENSIONS NTAX=${witnesses.length};')
      ..writeln('  FORMAT TRIANGLE=BOTH DIAGONAL LABELS=LEFT;')
      ..writeln('  MATRIX');
    for (var i = 0; i < witnesses.length; i++) {
      final vals = [
        for (var j = 0; j < witnesses.length; j++) dist[i][j].toStringAsFixed(4),
      ].join(' ');
      out.writeln('    ${_nexusLabel(witnesses[i]).padRight(14)} $vals');
    }
    out
      ..writeln('  ;')
      ..writeln('END;');
    return out.toString();
  }

  static String _nexusLabel(String s) =>
      RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(s) ? s : "'${s.replaceAll("'", "''")}'";
}

/// A node in an unrooted or rooted phylogenetic tree.
class PhyloNode {
  PhyloNode({this.label, this.branchLength = 0.0, List<PhyloNode>? children})
    : children = children ?? [];

  final String? label;
  double branchLength;
  final List<PhyloNode> children;

  bool get isLeaf => children.isEmpty;

  /// Serializes this tree to standard Newick notation (`(A:0.1,B:0.2):0.3;`).
  String toNewick() => '${_newickBody()};';

  String _newickBody() {
    final buf = StringBuffer();
    if (children.isNotEmpty) {
      buf.write('(');
      buf.write(children.map((c) => c._newickBody()).join(','));
      buf.write(')');
    }
    if (label != null && label!.isNotEmpty) buf.write(label);
    if (branchLength > 0) buf.write(':${branchLength.toStringAsFixed(4)}');
    return buf.toString();
  }

  /// Parses a Newick tree string into a [PhyloNode] hierarchy.
  static PhyloNode parseNewick(String newick) {
    final s = newick.trim();
    var i = 0;

    PhyloNode readNode() {
      final kids = <PhyloNode>[];
      if (i < s.length && s[i] == '(') {
        i++; // '('
        while (i < s.length) {
          kids.add(readNode());
          if (i < s.length && s[i] == ',') {
            i++;
            continue;
          }
          if (i < s.length && s[i] == ')') {
            i++;
            break;
          }
          throw FormatException('Malformed Newick tree near index $i');
        }
      }
      final labelStart = i;
      while (i < s.length && !',():;'.contains(s[i])) {
        i++;
      }
      final rawLabel = s.substring(labelStart, i).trim();
      var len = 0.0;
      if (i < s.length && s[i] == ':') {
        i++;
        final numStart = i;
        while (i < s.length && !',():;'.contains(s[i])) {
          i++;
        }
        len = double.tryParse(s.substring(numStart, i).trim()) ?? 0.0;
      }
      return PhyloNode(
        label: rawLabel.isEmpty ? null : rawLabel,
        branchLength: len,
        children: kids,
      );
    }

    return readNode();
  }
}

/// Saitou–Nei (1987) Neighbor-Joining phylogenetic tree reconstruction.
PhyloNode neighborJoining(CharacterMatrix matrix) {
  final n0 = matrix.witnesses.length;
  if (n0 == 0) return PhyloNode(label: 'empty');
  if (n0 == 1) return PhyloNode(label: matrix.witnesses.first);

  final baseDist = matrix.distanceMatrix();
  if (n0 == 2) {
    final half = baseDist[0][1] / 2.0;
    return PhyloNode(
      children: [
        PhyloNode(label: matrix.witnesses[0], branchLength: half),
        PhyloNode(label: matrix.witnesses[1], branchLength: half),
      ],
    );
  }

  final active = <PhyloNode>[for (final w in matrix.witnesses) PhyloNode(label: w)];
  var d = [
    for (final row in baseDist) [...row],
  ];

  while (active.length > 2) {
    final n = active.length;
    final rowSums = [for (var i = 0; i < n; i++) d[i].fold(0.0, (a, b) => a + b)];

    var bestI = 0, bestJ = 1;
    var bestQ = double.infinity;
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        final q = (n - 2) * d[i][j] - rowSums[i] - rowSums[j];
        if (q < bestQ) {
          bestQ = q;
          bestI = i;
          bestJ = j;
        }
      }
    }

    final dij = d[bestI][bestJ];
    final limbI = math.max(0.0, 0.5 * dij + (rowSums[bestI] - rowSums[bestJ]) / (2.0 * (n - 2)));
    final limbJ = math.max(0.0, dij - limbI);

    final left = active[bestI]..branchLength = limbI;
    final right = active[bestJ]..branchLength = limbJ;
    final merged = PhyloNode(children: [left, right]);

    final remaining = [
      for (var k = 0; k < n; k++)
        if (k != bestI && k != bestJ) k,
    ];

    final nextActive = <PhyloNode>[merged, for (final k in remaining) active[k]];
    final m = nextActive.length;
    final nextD = List.generate(m, (_) => List<double>.filled(m, 0.0));
    for (var a = 0; a < remaining.length; a++) {
      final ka = remaining[a];
      final distNew = math.max(0.0, 0.5 * (d[bestI][ka] + d[bestJ][ka] - dij));
      nextD[0][a + 1] = nextD[a + 1][0] = distNew;
      for (var b = a + 1; b < remaining.length; b++) {
        final kb = remaining[b];
        nextD[a + 1][b + 1] = nextD[b + 1][a + 1] = d[ka][kb];
      }
    }
    active
      ..clear()
      ..addAll(nextActive);
    d = nextD;
  }

  final finalDist = math.max(0.0, d[0][1] / 2.0);
  active[0].branchLength = finalDist;
  active[1].branchLength = finalDist;
  return PhyloNode(children: [active[0], active[1]]);
}

/// UPGMA hierarchical clustering tree (rooted, ultrametric).
PhyloNode upgma(CharacterMatrix matrix) {
  final n0 = matrix.witnesses.length;
  if (n0 == 0) return PhyloNode(label: 'empty');
  if (n0 == 1) return PhyloNode(label: matrix.witnesses.first);

  final active = [for (final w in matrix.witnesses) PhyloNode(label: w)];
  final heights = List<double>.filled(n0, 0.0, growable: true);
  final sizes = List<int>.filled(n0, 1, growable: true);
  var d = [
    for (final row in matrix.distanceMatrix()) [...row],
  ];

  while (active.length > 1) {
    final n = active.length;
    var bestI = 0, bestJ = 1;
    var bestDist = double.infinity;
    for (var i = 0; i < n; i++) {
      for (var j = i + 1; j < n; j++) {
        if (d[i][j] < bestDist) {
          bestDist = d[i][j];
          bestI = i;
          bestJ = j;
        }
      }
    }
    final newHeight = bestDist / 2.0;
    active[bestI].branchLength = math.max(0.0, newHeight - heights[bestI]);
    active[bestJ].branchLength = math.max(0.0, newHeight - heights[bestJ]);
    final merged = PhyloNode(children: [active[bestI], active[bestJ]]);
    final mergedSize = sizes[bestI] + sizes[bestJ];

    final rem = [
      for (var k = 0; k < n; k++)
        if (k != bestI && k != bestJ) k,
    ];
    final nextActive = [merged, for (final k in rem) active[k]];
    final nextHeights = [newHeight, for (final k in rem) heights[k]];
    final nextSizes = [mergedSize, for (final k in rem) sizes[k]];
    final m = nextActive.length;
    final nextD = List.generate(m, (_) => List<double>.filled(m, 0.0));
    for (var a = 0; a < rem.length; a++) {
      final ka = rem[a];
      final distNew = (sizes[bestI] * d[bestI][ka] + sizes[bestJ] * d[bestJ][ka]) / mergedSize;
      nextD[0][a + 1] = nextD[a + 1][0] = distNew;
      for (var b = a + 1; b < rem.length; b++) {
        nextD[a + 1][b + 1] = nextD[b + 1][a + 1] = d[rem[a]][rem[b]];
      }
    }
    active
      ..clear()
      ..addAll(nextActive);
    heights
      ..clear()
      ..addAll(nextHeights);
    sizes
      ..clear()
      ..addAll(nextSizes);
    d = nextD;
  }
  return active.single;
}

/// Exact Fitch (1971) maximum parsimony score of [tree] on [matrix]: the minimum
/// number of textual changes across all variation sites needed to explain the witnesses.
int fitchParsimonyScore(PhyloNode tree, CharacterMatrix matrix) {
  final witnessIdx = {for (var i = 0; i < matrix.witnesses.length; i++) matrix.witnesses[i]: i};
  var totalChanges = 0;

  for (var site = 0; site < matrix.sites.length; site++) {
    Set<int>? eval(PhyloNode node) {
      if (node.isLeaf) {
        final idx = witnessIdx[node.label];
        if (idx == null) return null;
        final st = matrix.states[idx][site];
        return st < 0 ? null : {st};
      }
      final childSets = <Set<int>>[];
      for (final c in node.children) {
        final s = eval(c);
        if (s != null) childSets.add(s);
      }
      if (childSets.isEmpty) return null;
      if (childSets.length == 1) return childSets.single;
      // Accumulate pairwise Fitch intersections (handles multifurcations cleanly).
      var cur = childSets.first;
      for (var k = 1; k < childSets.length; k++) {
        final inter = cur.intersection(childSets[k]);
        if (inter.isNotEmpty) {
          cur = inter;
        } else {
          totalChanges++;
          cur = cur.union(childSets[k]);
        }
      }
      return cur;
    }

    eval(tree);
  }
  return totalChanges;
}

/// One weighted bipartition (split) $A \mid B$ in a [SplitNetwork].
class Split {
  const Split({required this.sideA, required this.sideB, required this.weight});

  final List<String> sideA;
  final List<String> sideB;
  final double weight;

  bool get isTrivial => sideA.length == 1 || sideB.length == 1;

  /// Whether two splits are tree-compatible (at least one of the 4 intersections is empty).
  bool isCompatibleWith(Split other) {
    final a1 = sideA.toSet(), b1 = sideB.toSet();
    final a2 = other.sideA.toSet(), b2 = other.sideB.toSet();
    return a1.intersection(a2).isEmpty ||
        a1.intersection(b2).isEmpty ||
        b1.intersection(a2).isEmpty ||
        b1.intersection(b2).isEmpty;
  }
}

/// Bandelt–Dress Split Decomposition network (SplitsTree parity) highlighting
/// reticulation / manuscript contamination.
class SplitNetwork {
  const SplitNetwork({
    required this.witnesses,
    required this.splits,
    required this.incompatiblePairs,
    required this.reticulationRatio,
  });

  final List<String> witnesses;
  final List<Split> splits;

  /// Number of mutually incompatible split pairs (0 on a pure tree; >0 indicates contamination).
  final int incompatiblePairs;

  /// Fraction of non-trivial split weight involved in conflicting splits (`[0, 1]`).
  final double reticulationRatio;

  /// Exports as a SplitsTree-compatible NEXUS `SPLITS` block.
  String toNexusSplits() {
    final idxOf = {for (var i = 0; i < witnesses.length; i++) witnesses[i]: i + 1};
    final out = StringBuffer()
      ..writeln('#NEXUS')
      ..writeln('BEGIN TAXA;')
      ..writeln('  DIMENSIONS NTAX=${witnesses.length};')
      ..writeln('  TAXLABELS ${witnesses.join(' ')};')
      ..writeln('END;')
      ..writeln()
      ..writeln('BEGIN SPLITS;')
      ..writeln('  DIMENSIONS NTAX=${witnesses.length} NSPLITS=${splits.length};')
      ..writeln('  FORMAT WEIGHTS=YES;')
      ..writeln('  MATRIX');
    for (var i = 0; i < splits.length; i++) {
      final s = splits[i];
      final aIds = [for (final w in s.sideA) idxOf[w]!].join(' ');
      out.writeln('    [${i + 1}]  ${s.weight.toStringAsFixed(4)}  $aIds,');
    }
    out
      ..writeln('  ;')
      ..writeln('END;');
    return out.toString();
  }
}

/// Bandelt–Dress (1992) Split Decomposition on [matrix]'s distance matrix.
///
/// Computes exact d-splits iteratively over witnesses (`O(N^5)` worst-case,
/// instant for typical stemmatological witness sets of 4–40 manuscripts).
/// Unlike tree-only methods, Split Decomposition preserves **conflicting splits**
/// produced by horizontal transmission (contamination).
SplitNetwork splitDecomposition(CharacterMatrix matrix, {double minWeight = 1e-6}) {
  final n = matrix.witnesses.length;
  if (n < 3) {
    return SplitNetwork(
      witnesses: matrix.witnesses,
      splits: const [],
      incompatiblePairs: 0,
      reticulationRatio: 0.0,
    );
  }
  final d = matrix.distanceMatrix();

  // Isolation index alpha(A, B) for subset indices A and B.
  double isolationIndex(List<int> a, List<int> b) {
    var minVal = double.infinity;
    for (var ii = 0; ii < a.length; ii++) {
      final i = a[ii];
      for (var jj = ii; jj < a.length; jj++) {
        final j = a[jj];
        for (var kk = 0; kk < b.length; kk++) {
          final k = b[kk];
          for (var ll = kk; ll < b.length; ll++) {
            final l = b[ll];
            final s1 = d[i][j] + d[k][l];
            final s2 = d[i][k] + d[j][l];
            final s3 = d[i][l] + d[j][k];
            final val = 0.5 * (math.max(s2, s3) - s1);
            if (val < minVal) minVal = val;
            if (minVal <= minWeight) return 0.0;
          }
        }
      }
    }
    return minVal == double.infinity ? 0.0 : minVal;
  }

  // Iterative Bandelt–Dress expansion adding one witness at a time (0..n-1).
  // Maintain canonical splits where witness 0 is always in sideA.
  var current = <(List<int>, List<int>)>[
    ([0], [1]),
  ];

  for (var x = 2; x < n; x++) {
    final next = <(List<int>, List<int>)>[];
    final seen = <String>{};

    void tryAdd(List<int> a, List<int> b) {
      final sa = [...a]..sort();
      final sb = [...b]..sort();
      if (sa.isEmpty || sb.isEmpty) return;
      final key = '${sa.join(",")}|${sb.join(",")}';
      if (!seen.add(key)) return;
      if (isolationIndex(sa, sb) > minWeight) {
        next.add((sa, sb));
      }
    }

    for (final (a, b) in current) {
      tryAdd([...a, x], b);
      tryAdd(a, [...b, x]);
    }
    // Always test the trivial split separating witness `x` from all previous witnesses.
    tryAdd([for (var k = 0; k < x; k++) k], [x]);
    current = next;
  }

  final splits = <Split>[];
  for (final (a, b) in current) {
    final w = isolationIndex(a, b);
    if (w > minWeight) {
      splits.add(
        Split(
          sideA: [for (final i in a) matrix.witnesses[i]],
          sideB: [for (final i in b) matrix.witnesses[i]],
          weight: w,
        ),
      );
    }
  }
  splits.sort((x, y) => y.weight.compareTo(x.weight));

  var incompatiblePairs = 0;
  final conflicting = <int>{};
  for (var i = 0; i < splits.length; i++) {
    for (var j = i + 1; j < splits.length; j++) {
      if (!splits[i].isCompatibleWith(splits[j])) {
        incompatiblePairs++;
        conflicting.add(i);
        conflicting.add(j);
      }
    }
  }

  var nonTrivialWeight = 0.0;
  var conflictingWeight = 0.0;
  for (var i = 0; i < splits.length; i++) {
    if (splits[i].isTrivial) continue;
    nonTrivialWeight += splits[i].weight;
    if (conflicting.contains(i)) conflictingWeight += splits[i].weight;
  }
  final ratio = nonTrivialWeight > 0 ? (conflictingWeight / nonTrivialWeight).clamp(0.0, 1.0) : 0.0;

  return SplitNetwork(
    witnesses: matrix.witnesses,
    splits: splits,
    incompatiblePairs: incompatiblePairs,
    reticulationRatio: ratio,
  );
}

// ---------------------------------------------------------------------------
// Felsenstein Bootstrap Support & Witness Agreement Matrix (DH-35)
// ---------------------------------------------------------------------------

/// One non-trivial bipartition (clade) with its bootstrap support fraction.
typedef BootstrapClade = ({
  List<String> sideA,
  List<String> sideB,
  int count,
  int replicates,
  double support,
});

/// Felsenstein non-parametric bootstrap support over [CharacterMatrix] sites
/// (`PAUP*` / `RAxML` / `SplitsTree` parity, `DH-35`).
class BootstrapResult {
  const BootstrapResult({
    required this.replicates,
    required this.seed,
    required this.method,
    required this.annotatedNewick,
    required this.meanSupport,
    required this.clades,
  });

  final int replicates;
  final int seed;
  final String method;

  /// Reference tree Newick with integer bootstrap percentages (`0..100`) on
  /// internal nodes.
  final String annotatedNewick;

  /// Mean bootstrap support (`0.0..1.0`) across the reference tree's non-trivial clades.
  final double meanSupport;

  /// All non-trivial splits observed across replicates, sorted by descending support.
  final List<BootstrapClade> clades;

  Map<String, Object?> toJson() => {
    'replicates': replicates,
    'seed': seed,
    'method': method,
    'annotated_newick': annotatedNewick,
    'mean_support_pct': double.parse((meanSupport * 100.0).toStringAsFixed(1)),
    'clades': [
      for (final c in clades)
        {
          'side_a': c.sideA,
          'side_b': c.sideB,
          'count': c.count,
          'support_pct': double.parse((c.support * 100.0).toStringAsFixed(1)),
        },
    ],
  };
}

String _canonicalSplitKey(Set<String> subset, List<String> allTaxa) {
  final other = [
    for (final t in allTaxa)
      if (!subset.contains(t)) t,
  ]..sort();
  final s = subset.toList()..sort();
  if (s.length < other.length) return s.join('\u0000');
  if (other.length < s.length) return other.join('\u0000');
  return s.first.compareTo(other.first) <= 0 ? s.join('\u0000') : other.join('\u0000');
}

Set<String> _treeSplits(PhyloNode tree, List<String> allTaxa) {
  final out = <String>{};
  final total = allTaxa.length;
  Set<String> walk(PhyloNode node) {
    if (node.isLeaf) return {if (node.label != null) node.label!};
    final leaves = <String>{};
    for (final c in node.children) {
      leaves.addAll(walk(c));
    }
    if (leaves.length > 1 && leaves.length < total - 1) {
      out.add(_canonicalSplitKey(leaves, allTaxa));
    }
    return leaves;
  }

  walk(tree);
  return out;
}

String _annotatedNewick(
  PhyloNode tree,
  List<String> allTaxa,
  Map<String, int> splitCounts,
  int reps,
) {
  final total = allTaxa.length;
  Set<String> collectLeaves(PhyloNode n) {
    if (n.isLeaf) return {if (n.label != null) n.label!};
    final s = <String>{};
    for (final c in n.children) {
      s.addAll(collectLeaves(c));
    }
    return s;
  }

  String fmt(PhyloNode n, {required bool isRoot}) {
    final len = isRoot ? '' : ':${n.branchLength.toStringAsFixed(4)}';
    if (n.isLeaf) return '${n.label ?? ''}$len';
    final inner = [for (final c in n.children) fmt(c, isRoot: false)].join(',');
    var supportLabel = '';
    if (!isRoot) {
      final leaves = collectLeaves(n);
      if (leaves.length > 1 && leaves.length < total - 1) {
        final key = _canonicalSplitKey(leaves, allTaxa);
        final pct = reps == 0 ? 0 : ((splitCounts[key] ?? 0) * 100 / reps).round();
        supportLabel = '$pct';
      }
    }
    return '($inner)$supportLabel$len';
  }

  return '${fmt(tree, isRoot: true)};';
}

/// Runs deterministic Felsenstein non-parametric bootstrapping by resampling
/// columns of [matrix] with replacement [replicates] times (`DH-35`).
BootstrapResult bootstrapSupport(
  CharacterMatrix matrix, {
  int replicates = 100,
  int seed = 42,
  bool useUpgma = false,
}) {
  final reps = replicates.clamp(1, 500);
  final method = useUpgma ? 'upgma' : 'nj';
  final refTree = useUpgma ? upgma(matrix) : neighborJoining(matrix);
  final nTaxa = matrix.witnesses.length;
  final nSites = matrix.sites.length;

  if (nTaxa < 4 || nSites == 0) {
    return BootstrapResult(
      replicates: reps,
      seed: seed,
      method: method,
      annotatedNewick: refTree.toNewick(),
      meanSupport: nTaxa < 4 ? 1.0 : 0.0,
      clades: const [],
    );
  }

  final rng = math.Random(seed);
  final splitCounts = <String, int>{};
  final splitSideA = <String, List<String>>{};

  for (var r = 0; r < reps; r++) {
    final cols = [for (var s = 0; s < nSites; s++) rng.nextInt(nSites)];
    final bootStates = [
      for (var w = 0; w < nTaxa; w++) [for (final c in cols) matrix.states[w][c]],
    ];
    final bootMatrix = CharacterMatrix(
      witnesses: matrix.witnesses,
      sites: [for (var s = 0; s < nSites; s++) 'b$s'],
      states: bootStates,
    );
    final tree = useUpgma ? upgma(bootMatrix) : neighborJoining(bootMatrix);
    for (final key in _treeSplits(tree, matrix.witnesses)) {
      splitCounts[key] = (splitCounts[key] ?? 0) + 1;
      splitSideA.putIfAbsent(key, () => key.split('\u0000'));
    }
  }

  final refSplits = _treeSplits(refTree, matrix.witnesses);
  var sumRef = 0.0;
  for (final k in refSplits) {
    sumRef += (splitCounts[k] ?? 0) / reps;
  }
  final meanSupport = refSplits.isEmpty ? 1.0 : sumRef / refSplits.length;

  final clades = <BootstrapClade>[];
  splitCounts.forEach((key, count) {
    final a = splitSideA[key]!;
    final aSet = a.toSet();
    final b = [
      for (final w in matrix.witnesses)
        if (!aSet.contains(w)) w,
    ];
    clades.add((sideA: a, sideB: b, count: count, replicates: reps, support: count / reps));
  });
  clades.sort((x, y) => y.count.compareTo(x.count));

  return BootstrapResult(
    replicates: reps,
    seed: seed,
    method: method,
    annotatedNewick: _annotatedNewick(refTree, matrix.witnesses, splitCounts, reps),
    meanSupport: meanSupport,
    clades: clades,
  );
}

/// Exports the pairwise witness agreement percentage matrix (`0.0..100.0`) from
/// [matrix] as RFC-4180 CSV (`DH-35` / CBGM & Stemmaweb agreement table).
String witnessAgreementCsv(CharacterMatrix matrix) {
  final dist = matrix.distanceMatrix();
  String q(String s) => '"${s.replaceAll('"', '""')}"';
  final out = StringBuffer()..writeln(['witness', ...matrix.witnesses.map(q)].join(','));
  for (var i = 0; i < matrix.witnesses.length; i++) {
    final cells = [
      q(matrix.witnesses[i]),
      for (var j = 0; j < matrix.witnesses.length; j++)
        ((1.0 - dist[i][j]).clamp(0.0, 1.0) * 100.0).toStringAsFixed(1),
    ];
    out.writeln(cells.join(','));
  }
  return out.toString();
}
