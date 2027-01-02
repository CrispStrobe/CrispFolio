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

// ---------------------------------------------------------------------------
// Outgroup / Midpoint Rooting, Robinson-Foulds, PAUP* CI/RI & Vector SVG (DH-50)
// ---------------------------------------------------------------------------

class _UndirectedGraph {
  final labels = <String?>[];
  final adj = <List<({int to, double len})>>[];

  int addNode(String? label) {
    final id = labels.length;
    labels.add(label);
    adj.add([]);
    return id;
  }

  void addEdge(int u, int v, double len) {
    final w = len < 0 ? 0.0 : len;
    adj[u].add((to: v, len: w));
    adj[v].add((to: u, len: w));
  }

  static _UndirectedGraph fromTree(PhyloNode root) {
    final g = _UndirectedGraph();
    int build(PhyloNode n) {
      final id = g.addNode(n.isLeaf ? n.label : null);
      for (final c in n.children) {
        final cid = build(c);
        g.addEdge(id, cid, c.branchLength);
      }
      return id;
    }

    build(root);
    // Suppress any degree-2 root node so unrooted topology is canonical.
    if (g.adj.isNotEmpty && g.adj[0].length == 2 && g.labels[0] == null) {
      final a = g.adj[0][0];
      final b = g.adj[0][1];
      final combined = a.len + b.len;
      g.adj[a.to].removeWhere((e) => e.to == 0);
      g.adj[b.to].removeWhere((e) => e.to == 0);
      g.adj[0].clear();
      g.addEdge(a.to, b.to, combined);
    }
    return g;
  }

  PhyloNode buildRootedAtEdge(int u, int v, double lenFromU, double lenFromV) {
    PhyloNode descend(int cur, int parent, double branchLen) {
      final kids = <PhyloNode>[];
      for (final e in adj[cur]) {
        if (e.to == parent) continue;
        kids.add(descend(e.to, cur, e.len));
      }
      return PhyloNode(label: labels[cur], branchLength: branchLen, children: kids);
    }

    return PhyloNode(children: [descend(u, v, lenFromU), descend(v, u, lenFromV)]);
  }
}

/// Roots an unrooted or differently-rooted [tree] on the branch leading to
/// leaf [outgroup] (PAUP* / Stemmaweb outgroup rooting, `DH-50`).
///
/// Returns [tree] unchanged if [outgroup] is not present or the tree has fewer
/// than 2 leaves.
PhyloNode rootTreeAtOutgroup(PhyloNode tree, String outgroup) {
  final g = _UndirectedGraph.fromTree(tree);
  var leafIdx = -1;
  for (var i = 0; i < g.labels.length; i++) {
    if (g.labels[i] == outgroup && g.adj[i].length == 1) {
      leafIdx = i;
      break;
    }
  }
  if (leafIdx < 0) return tree;
  final edge = g.adj[leafIdx].single;
  final half = edge.len / 2.0;
  return g.buildRootedAtEdge(leafIdx, edge.to, half, half);
}

/// Roots [tree] at the exact midpoint of the longest leaf-to-leaf patristic
/// path (midpoint rooting, `DH-50`).
PhyloNode midpointRoot(PhyloNode tree) {
  final g = _UndirectedGraph.fromTree(tree);
  final leaves = [
    for (var i = 0; i < g.labels.length; i++)
      if (g.labels[i] != null && g.adj[i].length == 1) i,
  ];
  if (leaves.length < 2) return tree;

  ({int farthest, List<int> parent, List<double> dist}) farthestFrom(int start) {
    final dist = List<double>.filled(g.labels.length, -1.0);
    final parent = List<int>.filled(g.labels.length, -1);
    final stack = <int>[start];
    dist[start] = 0.0;
    var bestNode = start;
    while (stack.isNotEmpty) {
      final u = stack.removeLast();
      if (dist[u] > dist[bestNode] && g.labels[u] != null) bestNode = u;
      for (final e in g.adj[u]) {
        if (dist[e.to] < 0) {
          // Treat zero-length edges as tiny positive epsilon so longest path is well-defined.
          final step = e.len > 0 ? e.len : 1e-6;
          dist[e.to] = dist[u] + step;
          parent[e.to] = u;
          stack.add(e.to);
        }
      }
    }
    return (farthest: bestNode, parent: parent, dist: dist);
  }

  final first = farthestFrom(leaves.first);
  final second = farthestFrom(first.farthest);
  final end = second.farthest;
  final total = second.dist[end];
  if (total <= 0) return tree;
  final half = total / 2.0;

  // Walk back from end toward first.farthest to find the edge spanning `half`.
  var cur = end;
  while (second.parent[cur] >= 0) {
    final p = second.parent[cur];
    if (second.dist[p] <= half && second.dist[cur] >= half) {
      final actualEdgeLen = g.adj[cur].firstWhere((e) => e.to == p).len;
      final span = second.dist[cur] - second.dist[p];
      final fracFromP = span > 0 ? ((half - second.dist[p]) / span).clamp(0.0, 1.0) : 0.5;
      final lenToP = actualEdgeLen * fracFromP;
      final lenToCur = actualEdgeLen * (1.0 - fracFromP);
      return g.buildRootedAtEdge(p, cur, lenToP, lenToCur);
    }
    cur = p;
  }
  return tree;
}

/// Symmetric Robinson–Foulds bipartition distance between two trees over their
/// shared witness set (`DH-50`).
typedef RobinsonFouldsResult = ({
  int distance,
  int maxDistance,
  double normalized,
  int sharedSplits,
  int taxaCount,
});

/// Computes the unrooted Robinson–Foulds symmetric difference distance between
/// [treeA] and [treeB] over their shared leaf taxa (`DH-50`).
RobinsonFouldsResult robinsonFouldsDistance(PhyloNode treeA, PhyloNode treeB) {
  Set<String> leavesOf(PhyloNode n) {
    if (n.isLeaf) return {if (n.label != null) n.label!};
    return {for (final c in n.children) ...leavesOf(c)};
  }

  final sharedTaxa = leavesOf(treeA).intersection(leavesOf(treeB)).toList()..sort();
  if (sharedTaxa.length < 4) {
    return (
      distance: 0,
      maxDistance: 0,
      normalized: 0.0,
      sharedSplits: 0,
      taxaCount: sharedTaxa.length,
    );
  }

  final splitsA = _treeSplits(treeA, sharedTaxa);
  final splitsB = _treeSplits(treeB, sharedTaxa);
  final shared = splitsA.intersection(splitsB).length;
  final symDiff = splitsA.difference(splitsB).length + splitsB.difference(splitsA).length;
  final maxDist = splitsA.length + splitsB.length;
  return (
    distance: symDiff,
    maxDistance: maxDist,
    normalized: maxDist > 0 ? symDiff / maxDist : 0.0,
    sharedSplits: shared,
    taxaCount: sharedTaxa.length,
  );
}

/// Per-variation-site PAUP* parsimony diagnostics (Kluge & Farris Consistency
/// Index `CI` and Retention Index `RI`) for identifying contaminated /
/// homoplastic sites vs. clean stemmatic Leitfehler (`DH-50`).
class SiteDiagnostic {
  const SiteDiagnostic({
    required this.site,
    required this.distinctStates,
    required this.minSteps,
    required this.observedSteps,
    required this.maxSteps,
    required this.ci,
    required this.ri,
    required this.parsimonyInformative,
  });

  final String site;
  final int distinctStates;
  final int minSteps;
  final int observedSteps;
  final int maxSteps;
  final double ci;
  final double ri;
  final bool parsimonyInformative;

  /// True when the site requires extra convergent/contaminated changes beyond
  /// the theoretical minimum (`observedSteps > minSteps`, i.e. `CI < 1.0`).
  bool get isHomoplastic => observedSteps > minSteps;

  Map<String, Object?> toJson() => {
    'site': site,
    'distinct_states': distinctStates,
    'min_steps': minSteps,
    'observed_steps': observedSteps,
    'max_steps': maxSteps,
    'ci': double.parse(ci.toStringAsFixed(4)),
    'ri': double.parse(ri.toStringAsFixed(4)),
    'parsimony_informative': parsimonyInformative,
    'homoplastic': isHomoplastic,
  };
}

/// Ensemble PAUP* parsimony diagnostics across all sites of a [CharacterMatrix] (`DH-50`).
class ParsimonyDiagnostics {
  const ParsimonyDiagnostics({
    required this.totalSteps,
    required this.totalMinSteps,
    required this.totalMaxSteps,
    required this.ensembleCi,
    required this.ensembleRi,
    required this.informativeSites,
    required this.homoplasticSites,
    required this.sites,
  });

  final int totalSteps;
  final int totalMinSteps;
  final int totalMaxSteps;
  final double ensembleCi;
  final double ensembleRi;
  final int informativeSites;
  final int homoplasticSites;
  final List<SiteDiagnostic> sites;

  String toCsv() {
    String q(String s) => '"${s.replaceAll('"', '""')}"';
    final out = StringBuffer(
      'site,distinct_states,min_steps,observed_steps,max_steps,ci,ri,informative,homoplastic\n',
    );
    for (final s in sites) {
      out.writeln(
        '${q(s.site)},${s.distinctStates},${s.minSteps},${s.observedSteps},${s.maxSteps},'
        '${s.ci.toStringAsFixed(4)},${s.ri.toStringAsFixed(4)},'
        '${s.parsimonyInformative},${s.isHomoplastic}',
      );
    }
    return out.toString();
  }

  Map<String, Object?> toJson() => {
    'total_steps': totalSteps,
    'total_min_steps': totalMinSteps,
    'total_max_steps': totalMaxSteps,
    'ensemble_ci': double.parse(ensembleCi.toStringAsFixed(4)),
    'ensemble_ri': double.parse(ensembleRi.toStringAsFixed(4)),
    'informative_sites': informativeSites,
    'homoplastic_sites': homoplasticSites,
    'site_count': sites.length,
    'sites': [for (final s in sites) s.toJson()],
  };
}

/// Evaluates PAUP* per-site and ensemble Consistency Index (`CI`) and Retention
/// Index (`RI`) of [matrix] on [tree] (`DH-50`).
ParsimonyDiagnostics evaluateSiteDiagnostics(PhyloNode tree, CharacterMatrix matrix) {
  final taxonIdx = {for (var i = 0; i < matrix.witnesses.length; i++) matrix.witnesses[i]: i};

  int fitchForSite(int site) {
    var steps = 0;
    Set<int>? eval(PhyloNode node) {
      if (node.isLeaf) {
        final wi = node.label == null ? null : taxonIdx[node.label!];
        if (wi == null) return null;
        final st = matrix.states[wi][site];
        return st < 0 ? null : {st};
      }
      final childSets = <Set<int>>[];
      for (final c in node.children) {
        final cs = eval(c);
        if (cs != null) childSets.add(cs);
      }
      if (childSets.isEmpty) return null;
      var cur = childSets.first;
      for (var k = 1; k < childSets.length; k++) {
        final inter = cur.intersection(childSets[k]);
        if (inter.isNotEmpty) {
          cur = inter;
        } else {
          steps++;
          cur = cur.union(childSets[k]);
        }
      }
      return cur;
    }

    eval(tree);
    return steps;
  }

  final diagnostics = <SiteDiagnostic>[];
  var sumS = 0, sumM = 0, sumG = 0, informative = 0, homoplastic = 0;

  for (var s = 0; s < matrix.sites.length; s++) {
    final counts = <int, int>{};
    var totalObs = 0;
    for (var w = 0; w < matrix.witnesses.length; w++) {
      final st = matrix.states[w][s];
      if (st < 0) continue;
      counts[st] = (counts[st] ?? 0) + 1;
      totalObs++;
    }
    if (counts.length < 2) continue;
    final m = counts.length - 1;
    final maxFreq = counts.values.reduce(math.max);
    final g = totalObs - maxFreq;
    final obs = fitchForSite(s);
    final ci = obs > 0 ? (m / obs).clamp(0.0, 1.0) : 1.0;
    final ri = (g > m) ? ((g - obs) / (g - m)).clamp(0.0, 1.0) : 1.0;
    final isInformative = counts.values.where((c) => c >= 2).length >= 2;
    if (isInformative) informative++;
    if (obs > m) homoplastic++;
    sumS += obs;
    sumM += m;
    sumG += g;
    diagnostics.add(
      SiteDiagnostic(
        site: matrix.sites[s],
        distinctStates: counts.length,
        minSteps: m,
        observedSteps: obs,
        maxSteps: g,
        ci: ci,
        ri: ri,
        parsimonyInformative: isInformative,
      ),
    );
  }

  final ensCi = sumS > 0 ? (sumM / sumS).clamp(0.0, 1.0) : 1.0;
  final ensRi = (sumG > sumM) ? ((sumG - sumS) / (sumG - sumM)).clamp(0.0, 1.0) : 1.0;
  return ParsimonyDiagnostics(
    totalSteps: sumS,
    totalMinSteps: sumM,
    totalMaxSteps: sumG,
    ensembleCi: ensCi,
    ensembleRi: ensRi,
    informativeSites: informative,
    homoplasticSites: homoplastic,
    sites: diagnostics,
  );
}

/// Renders [tree] as a clean, publication-grade standalone vector **SVG**
/// rectangular phylogram/cladogram (`DH-50`), optionally annotated with
/// [bootstrap] clade support badges and [diagnostics] CI/RI summary.
String renderTreeSvg(
  PhyloNode tree, {
  BootstrapResult? bootstrap,
  ParsimonyDiagnostics? diagnostics,
  String? title,
  double width = 640,
}) {
  String esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  // Collect leaves in traversal order to assign vertical rows.
  final leaves = <PhyloNode>[];
  void collectLeaves(PhyloNode n) {
    if (n.isLeaf) {
      leaves.add(n);
    } else {
      for (final c in n.children) {
        collectLeaves(c);
      }
    }
  }

  collectLeaves(tree);
  if (leaves.isEmpty) {
    return '<svg xmlns="http://www.w3.org/2000/svg" width="320" height="60">'
        '<text x="12" y="34" font-family="system-ui,sans-serif" font-size="13">Empty stemma</text>'
        '</svg>';
  }

  final allLeafNames = [
    for (final l in leaves)
      if (l.label != null) l.label!,
  ];
  final splitSupport = <String, double>{};
  if (bootstrap != null) {
    for (final c in bootstrap.clades) {
      final k1 = ([...c.sideA]..sort()).join('\u0000');
      final k2 = ([...c.sideB]..sort()).join('\u0000');
      splitSupport[k1] = c.support;
      splitSupport[k2] = c.support;
    }
  }

  // Compute patristic X coordinates (use uniform unit step when all branch lengths are 0).
  var maxDepth = 0.0;
  final rawX = <PhyloNode, double>{};
  void measure(PhyloNode n, double acc) {
    rawX[n] = acc;
    if (acc > maxDepth) maxDepth = acc;
    for (final c in n.children) {
      final step = c.branchLength > 0 ? c.branchLength : 0.05;
      measure(c, acc + step);
    }
  }

  measure(tree, 0.0);
  if (maxDepth <= 0) maxDepth = 1.0;

  const rowH = 28.0;
  final headerH = (title != null || diagnostics != null) ? 46.0 : 18.0;
  const padLeft = 24.0;
  const labelReserve = 160.0;
  const padBottom = 22.0;
  final plotW = math.max(180.0, width - padLeft - labelReserve);
  final height = headerH + leaves.length * rowH + padBottom;

  final yOf = <PhyloNode, double>{};
  var leafRow = 0;
  double layoutY(PhyloNode n) {
    if (n.isLeaf) {
      final y = headerH + leafRow * rowH + rowH / 2.0;
      leafRow++;
      yOf[n] = y;
      return y;
    }
    final ys = [for (final c in n.children) layoutY(c)];
    final mid = (ys.first + ys.last) / 2.0;
    yOf[n] = mid;
    return mid;
  }

  layoutY(tree);

  Set<String> subtreeLeaves(PhyloNode n) {
    if (n.isLeaf) return {if (n.label != null) n.label!};
    return {for (final c in n.children) ...subtreeLeaves(c)};
  }

  double xOf(PhyloNode n) => padLeft + (rawX[n]! / maxDepth) * plotW;

  final svg = StringBuffer()
    ..writeln(
      '<svg xmlns="http://www.w3.org/2000/svg" width="${width.round()}" height="${height.round()}" '
      'viewBox="0 0 ${width.round()} ${height.round()}" role="img" aria-label="Stemmatological tree">',
    )
    ..writeln('  <rect width="100%" height="100%" fill="#faf8f4" rx="6"/>');

  if (title != null && title.trim().isNotEmpty) {
    svg.writeln(
      '  <text x="16" y="22" font-family="Georgia,serif" font-size="14" font-weight="bold" fill="#1d1b18">'
      '${esc(title.trim())}</text>',
    );
  }
  if (diagnostics != null) {
    final sub =
        'Fitch parsimony: ${diagnostics.totalSteps} steps · '
        'CI=${diagnostics.ensembleCi.toStringAsFixed(2)} · '
        'RI=${diagnostics.ensembleRi.toStringAsFixed(2)} · '
        'homoplastic sites: ${diagnostics.homoplasticSites}/${diagnostics.sites.length}';
    svg.writeln(
      '  <text x="16" y="38" font-family="system-ui,sans-serif" font-size="11" fill="#686258">'
      '${esc(sub)}</text>',
    );
  }

  void draw(PhyloNode n) {
    final nx = xOf(n);
    final ny = yOf[n]!;
    if (n.children.isNotEmpty) {
      final ys = [for (final c in n.children) yOf[c]!];
      svg.writeln(
        '  <line x1="${nx.toStringAsFixed(1)}" y1="${ys.first.toStringAsFixed(1)}" '
        'x2="${nx.toStringAsFixed(1)}" y2="${ys.last.toStringAsFixed(1)}" '
        'stroke="#4a3d2a" stroke-width="1.6"/>',
      );
      for (final c in n.children) {
        final cx = xOf(c);
        final cy = yOf[c]!;
        svg.writeln(
          '  <line x1="${nx.toStringAsFixed(1)}" y1="${cy.toStringAsFixed(1)}" '
          'x2="${cx.toStringAsFixed(1)}" y2="${cy.toStringAsFixed(1)}" '
          'stroke="#4a3d2a" stroke-width="1.6"/>',
        );
        draw(c);
      }
      // Internal clade bootstrap badge if available.
      if (!identical(n, tree) && splitSupport.isNotEmpty) {
        final sub = subtreeLeaves(n);
        if (sub.length >= 2 && sub.length <= allLeafNames.length - 2) {
          final key = (sub.toList()..sort()).join('\u0000');
          final sup = splitSupport[key];
          if (sup != null) {
            final pct = (sup * 100).round();
            svg.writeln(
              '  <text x="${(nx - 4).toStringAsFixed(1)}" y="${(ny - 4).toStringAsFixed(1)}" '
              'text-anchor="end" font-family="system-ui,sans-serif" font-size="10" '
              'fill="#7a2e1d" font-weight="600">$pct%</text>',
            );
          }
        }
      }
    } else {
      svg
        ..writeln(
          '  <circle cx="${nx.toStringAsFixed(1)}" cy="${ny.toStringAsFixed(1)}" r="3.2" fill="#7a2e1d"/>',
        )
        ..writeln(
          '  <text x="${(nx + 8).toStringAsFixed(1)}" y="${(ny + 4).toStringAsFixed(1)}" '
          'font-family="system-ui,sans-serif" font-size="12" fill="#1d1b18">'
          '${esc(n.label ?? '')}</text>',
        );
    }
  }

  draw(tree);
  svg.writeln('</svg>');
  return svg.toString();
}
