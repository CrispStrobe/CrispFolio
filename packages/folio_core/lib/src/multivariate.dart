import 'dart:math' as math;

import 'fold.dart';
import 'pack.dart';
import 'textometry.dart';

// ---------------------------------------------------------------------------
// Multivariate Corpus Modeling, Rolling Stylometry & Change-Point Analysis
// (Pure Dart, zero dart:io dependencies)
// ---------------------------------------------------------------------------

double _round4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

String _csvCell(String s) {
  if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

String _newickSafe(String s) =>
    s.replaceAll(RegExp(r'[\s():,;[\]]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');

/// One document's projected coordinates in Principal Component space.
class PcaDocumentCoord {
  const PcaDocumentCoord({
    required this.id,
    required this.label,
    required this.tokens,
    required this.coordinates,
  });

  final String id;
  final String label;
  final int tokens;
  final List<double> coordinates;

  double get pc1 => coordinates.isNotEmpty ? coordinates[0] : 0.0;
  double get pc2 => coordinates.length > 1 ? coordinates[1] : 0.0;

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'tokens': tokens,
    'coordinates': [for (final c in coordinates) _round4(c)],
  };
}

/// Feature loading on one Principal Component axis.
class PcaFeatureLoading {
  const PcaFeatureLoading({required this.feature, required this.loading});

  final String feature;
  final double loading;

  Map<String, Object?> toJson() => {'feature': feature, 'loading': _round4(loading)};
}

/// Principal Component Analysis result over a [DocumentFeatureMatrix].
class PcaResult {
  const PcaResult({
    required this.documents,
    required this.explainedVarianceRatio,
    required this.topPositiveLoadings,
    required this.topNegativeLoadings,
    required this.standardized,
  });

  final List<PcaDocumentCoord> documents;

  /// Fraction of total variance explained by each returned component (`0..1`).
  final List<double> explainedVarianceRatio;

  /// For each PC, highest positive feature loadings (strongest drivers on +axis).
  final List<List<PcaFeatureLoading>> topPositiveLoadings;

  /// For each PC, strongest negative feature loadings (strongest drivers on -axis).
  final List<List<PcaFeatureLoading>> topNegativeLoadings;
  final bool standardized;

  int get componentCount => explainedVarianceRatio.length;

  String toCsv() {
    final headers = <String>[
      'doc_id',
      'label',
      'tokens',
      for (var k = 0; k < componentCount; k++) 'PC${k + 1}',
    ];
    final out = StringBuffer()..writeln(headers.join(','));
    for (final d in documents) {
      out.writeln(
        [
          _csvCell(d.id),
          _csvCell(d.label),
          '${d.tokens}',
          for (var k = 0; k < componentCount; k++)
            (k < d.coordinates.length ? d.coordinates[k] : 0.0).toStringAsFixed(4),
        ].join(','),
      );
    }
    return out.toString();
  }

  Map<String, Object?> toJson() => {
    'standardized': standardized,
    'components': componentCount,
    'explained_variance_ratio': [for (final v in explainedVarianceRatio) _round4(v)],
    'documents': [for (final d in documents) d.toJson()],
    'loadings': [
      for (var k = 0; k < componentCount; k++)
        {
          'component': 'PC${k + 1}',
          'explained_variance_pct': _round4(explainedVarianceRatio[k] * 100.0),
          'positive': [for (final l in topPositiveLoadings[k]) l.toJson()],
          'negative': [for (final l in topNegativeLoadings[k]) l.toJson()],
        },
    ],
  };
}

/// Computes Principal Component Analysis on a [DocumentFeatureMatrix] using a
/// deterministic Jacobi eigendecomposition of the centered (or z-scored) Gram
/// matrix.
PcaResult computeDfmPca(
  DocumentFeatureMatrix dfm, {
  int components = 2,
  bool standardize = true,
  int topLoadings = 8,
}) {
  final n = dfm.documents.length;
  final p = dfm.features.length;
  if (n < 2 || p == 0) {
    return PcaResult(
      documents: [
        for (final doc in dfm.documents)
          PcaDocumentCoord(id: doc.id, label: doc.title, tokens: doc.tokens, coordinates: const []),
      ],
      explainedVarianceRatio: const [],
      topPositiveLoadings: const [],
      topNegativeLoadings: const [],
      standardized: standardize,
    );
  }

  final x = _centeredOrStandardizedMatrix(dfm, standardize: standardize);
  final kMax = math.min(components.clamp(1, 10), math.min(n - 1, p));

  // Build symmetric Gram matrix G = X * X^T (n x n).
  final gram = List.generate(n, (_) => List<double>.filled(n, 0.0));
  for (var i = 0; i < n; i++) {
    for (var j = i; j < n; j++) {
      var dot = 0.0;
      final xi = x[i];
      final xj = x[j];
      for (var f = 0; f < p; f++) {
        dot += xi[f] * xj[f];
      }
      gram[i][j] = dot;
      gram[j][i] = dot;
    }
  }

  final eig = _jacobiEigenSymmetric(gram);
  final order = List<int>.generate(n, (i) => i)
    ..sort((a, b) => eig.values[b].compareTo(eig.values[a]));

  var totalVar = 0.0;
  for (final v in eig.values) {
    if (v > 1e-12) totalVar += v;
  }

  final kCount = kMax;
  final ratios = <double>[];
  final posLoads = <List<PcaFeatureLoading>>[];
  final negLoads = <List<PcaFeatureLoading>>[];
  final docCoords = List.generate(n, (_) => List<double>.filled(kCount, 0.0));

  for (var c = 0; c < kCount; c++) {
    final idx = order[c];
    final lambda = math.max(0.0, eig.values[idx]);
    ratios.add(totalVar > 1e-12 ? lambda / totalVar : 0.0);

    final u = [for (var i = 0; i < n; i++) eig.vectors[i][idx]];
    final sigma = math.sqrt(lambda);

    // Feature loadings v = X^T u / ||X^T u||
    final v = List<double>.filled(p, 0.0);
    var vNormSq = 0.0;
    for (var f = 0; f < p; f++) {
      var s = 0.0;
      for (var i = 0; i < n; i++) {
        s += x[i][f] * u[i];
      }
      v[f] = s;
      vNormSq += s * s;
    }
    final vNorm = math.sqrt(vNormSq);
    if (vNorm > 1e-12) {
      for (var f = 0; f < p; f++) {
        v[f] /= vNorm;
      }
    }

    // Deterministic sign: make the largest-magnitude loading positive.
    var maxAbsIdx = 0;
    var maxAbsVal = -1.0;
    for (var f = 0; f < p; f++) {
      final a = v[f].abs();
      if (a > maxAbsVal) {
        maxAbsVal = a;
        maxAbsIdx = f;
      }
    }
    final sign = v[maxAbsIdx] < 0 ? -1.0 : 1.0;
    for (var f = 0; f < p; f++) {
      v[f] *= sign;
    }
    for (var i = 0; i < n; i++) {
      docCoords[i][c] = u[i] * sigma * sign;
    }

    final featOrder = List<int>.generate(p, (i) => i);
    featOrder.sort((a, b) => v[b].compareTo(v[a]));
    posLoads.add([
      for (final f in featOrder.take(topLoadings))
        if (v[f] > 1e-6) PcaFeatureLoading(feature: dfm.features[f], loading: v[f]),
    ]);
    negLoads.add([
      for (final f in featOrder.reversed.take(topLoadings))
        if (v[f] < -1e-6) PcaFeatureLoading(feature: dfm.features[f], loading: v[f]),
    ]);
  }

  return PcaResult(
    documents: [
      for (var i = 0; i < n; i++)
        PcaDocumentCoord(
          id: dfm.documents[i].id,
          label: dfm.documents[i].title,
          tokens: dfm.documents[i].tokens,
          coordinates: docCoords[i],
        ),
    ],
    explainedVarianceRatio: ratios,
    topPositiveLoadings: posLoads,
    topNegativeLoadings: negLoads,
    standardized: standardize,
  );
}

List<List<double>> _centeredOrStandardizedMatrix(
  DocumentFeatureMatrix dfm, {
  required bool standardize,
}) {
  final n = dfm.documents.length;
  final p = dfm.features.length;
  final x = List.generate(n, (i) => List<double>.generate(p, (j) => dfm.valueAt(i, j)));
  for (var j = 0; j < p; j++) {
    var mean = 0.0;
    for (var i = 0; i < n; i++) {
      mean += x[i][j];
    }
    mean /= n;
    var variance = 0.0;
    for (var i = 0; i < n; i++) {
      final d = x[i][j] - mean;
      variance += d * d;
    }
    final sd = math.sqrt(variance / math.max(1, n - 1));
    for (var i = 0; i < n; i++) {
      x[i][j] = standardize && sd > 1e-12 ? (x[i][j] - mean) / sd : (x[i][j] - mean);
    }
  }
  return x;
}

class _EigenResult {
  const _EigenResult(this.values, this.vectors);
  final List<double> values;
  final List<List<double>> vectors;
}

/// Deterministic Jacobi cyclic eigendecomposition for real symmetric matrices.
_EigenResult _jacobiEigenSymmetric(List<List<double>> matrix, {int maxSweeps = 60}) {
  final n = matrix.length;
  final a = [for (final row in matrix) List<double>.from(row)];
  final v = List.generate(n, (i) => List<double>.generate(n, (j) => i == j ? 1.0 : 0.0));

  for (var sweep = 0; sweep < maxSweeps; sweep++) {
    var maxOff = 0.0;
    for (var p = 0; p < n - 1; p++) {
      for (var q = p + 1; q < n; q++) {
        final apq = a[p][q].abs();
        if (apq > maxOff) maxOff = apq;
      }
    }
    if (maxOff < 1e-10) break;

    for (var p = 0; p < n - 1; p++) {
      for (var q = p + 1; q < n; q++) {
        final apq = a[p][q];
        if (apq.abs() < 1e-12) continue;
        final tau = (a[q][q] - a[p][p]) / (2.0 * apq);
        final t = tau >= 0
            ? 1.0 / (tau + math.sqrt(1.0 + tau * tau))
            : -1.0 / (-tau + math.sqrt(1.0 + tau * tau));
        final c = 1.0 / math.sqrt(1.0 + t * t);
        final s = t * c;

        final app = a[p][p];
        final aqq = a[q][q];
        a[p][p] = app - t * apq;
        a[q][q] = aqq + t * apq;
        a[p][q] = 0.0;
        a[q][p] = 0.0;

        for (var r = 0; r < n; r++) {
          if (r == p || r == q) continue;
          final arp = a[r][p];
          final arq = a[r][q];
          a[r][p] = c * arp - s * arq;
          a[p][r] = a[r][p];
          a[r][q] = s * arp + c * arq;
          a[q][r] = a[r][q];
        }
        for (var r = 0; r < n; r++) {
          final vrp = v[r][p];
          final vrq = v[r][q];
          v[r][p] = c * vrp - s * vrq;
          v[r][q] = s * vrp + c * vrq;
        }
      }
    }
  }
  return _EigenResult([for (var i = 0; i < n; i++) a[i][i]], v);
}

// ---------------------------------------------------------------------------
// Document Clustering (K-Means++ & Hierarchical Ward/Average/Complete)
// ---------------------------------------------------------------------------

/// Clustering algorithm for [clusterDfm].
enum DfmClusterMethod { kmeans, ward, average, complete }

/// One document's cluster membership and silhouette score.
class DfmClusterMember {
  const DfmClusterMember({
    required this.id,
    required this.label,
    required this.clusterId,
    required this.silhouette,
  });

  final String id;
  final String label;
  final int clusterId;
  final double silhouette;

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'cluster': clusterId,
    'silhouette': _round4(silhouette),
  };
}

/// Summary of one document cluster with its top distinctive features.
class DfmClusterSummary {
  const DfmClusterSummary({
    required this.clusterId,
    required this.memberIds,
    required this.topFeatures,
  });

  final int clusterId;
  final List<String> memberIds;
  final List<String> topFeatures;

  Map<String, Object?> toJson() => {
    'cluster': clusterId,
    'size': memberIds.length,
    'members': memberIds,
    'top_features': topFeatures,
  };
}

/// Output of [clusterDfm]: flat clusters, silhouette quality, optional Newick
/// dendrogram, and accompanying 2D PCA coordinates for plotting.
class DfmClusterResult {
  const DfmClusterResult({
    required this.method,
    required this.k,
    required this.silhouetteScore,
    required this.members,
    required this.clusters,
    required this.pca,
    this.newick,
  });

  final DfmClusterMethod method;
  final int k;
  final double silhouetteScore;
  final List<DfmClusterMember> members;
  final List<DfmClusterSummary> clusters;
  final PcaResult pca;
  final String? newick;

  String toCsv() {
    final out = StringBuffer()..writeln('doc_id,label,cluster,silhouette,pc1,pc2');
    for (var i = 0; i < members.length; i++) {
      final m = members[i];
      final pc = i < pca.documents.length ? pca.documents[i] : null;
      out.writeln(
        [
          _csvCell(m.id),
          _csvCell(m.label),
          '${m.clusterId}',
          m.silhouette.toStringAsFixed(4),
          (pc?.pc1 ?? 0.0).toStringAsFixed(4),
          (pc?.pc2 ?? 0.0).toStringAsFixed(4),
        ].join(','),
      );
    }
    return out.toString();
  }

  Map<String, Object?> toJson() => {
    'method': method.name,
    'k': k,
    'silhouette_score': _round4(silhouetteScore),
    'members': [for (final m in members) m.toJson()],
    'clusters': [for (final c in clusters) c.toJson()],
    'pca': pca.toJson(),
    if (newick != null) 'newick': newick,
  };
}

/// Clusters documents in a [DocumentFeatureMatrix] using K-Means++ or
/// hierarchical agglomerative clustering (`ward`, `average`, `complete`),
/// computing per-document and global Silhouette scores, distinctive cluster
/// features, optional Newick dendrogram, and 2D PCA projection.
DfmClusterResult clusterDfm(
  DocumentFeatureMatrix dfm, {
  DfmClusterMethod method = DfmClusterMethod.ward,
  int k = 3,
  int seed = 42,
  int topFeatures = 6,
}) {
  final n = dfm.documents.length;
  final pca = computeDfmPca(dfm, components: 2, standardize: true);
  if (n == 0) {
    return DfmClusterResult(
      method: method,
      k: 0,
      silhouetteScore: 0.0,
      members: const [],
      clusters: const [],
      pca: pca,
    );
  }
  final effectiveK = k.clamp(1, n);
  final p = dfm.features.length;
  if (n == 1 || p == 0) {
    final members = [
      for (var i = 0; i < n; i++)
        DfmClusterMember(
          id: dfm.documents[i].id,
          label: dfm.documents[i].title,
          clusterId: 0,
          silhouette: 0.0,
        ),
    ];
    return DfmClusterResult(
      method: method,
      k: 1,
      silhouetteScore: 0.0,
      members: members,
      clusters: [
        DfmClusterSummary(
          clusterId: 0,
          memberIds: [for (final d in dfm.documents) d.id],
          topFeatures: const [],
        ),
      ],
      pca: pca,
      newick: n == 1 ? '${_newickSafe(dfm.documents.first.id)}:0.0;' : null,
    );
  }

  final z = _centeredOrStandardizedMatrix(dfm, standardize: true);

  // Pairwise Euclidean distances on z-scored rows.
  final dist = List.generate(n, (_) => List<double>.filled(n, 0.0));
  for (var i = 0; i < n; i++) {
    for (var j = i + 1; j < n; j++) {
      var sq = 0.0;
      for (var f = 0; f < p; f++) {
        final d = z[i][f] - z[j][f];
        sq += d * d;
      }
      final d = math.sqrt(sq);
      dist[i][j] = d;
      dist[j][i] = d;
    }
  }

  List<int> assign;
  String? newick;
  if (method == DfmClusterMethod.kmeans) {
    assign = _kmeansPlusPlus(z, effectiveK, seed: seed);
  } else {
    final hier = _hierarchicalCluster(dfm, z, dist, method: method, k: effectiveK);
    assign = hier.assignments;
    newick = hier.newick;
  }

  // Canonicalize cluster IDs in order of first appearance (0..k-1).
  final remap = <int, int>{};
  for (var i = 0; i < n; i++) {
    assign[i] = remap.putIfAbsent(assign[i], () => remap.length);
  }
  final numClusters = remap.length;

  // Silhouette scores per document.
  final sil = List<double>.filled(n, 0.0);
  if (numClusters > 1) {
    final groups = List.generate(numClusters, (_) => <int>[]);
    for (var i = 0; i < n; i++) {
      groups[assign[i]].add(i);
    }
    for (var i = 0; i < n; i++) {
      final myGroup = groups[assign[i]];
      if (myGroup.length <= 1) {
        sil[i] = 0.0;
        continue;
      }
      var a = 0.0;
      for (final j in myGroup) {
        if (j != i) a += dist[i][j];
      }
      a /= (myGroup.length - 1);
      var b = double.infinity;
      for (var c = 0; c < numClusters; c++) {
        if (c == assign[i] || groups[c].isEmpty) continue;
        var sum = 0.0;
        for (final j in groups[c]) {
          sum += dist[i][j];
        }
        final meanD = sum / groups[c].length;
        if (meanD < b) b = meanD;
      }
      final denom = math.max(a, b);
      sil[i] = denom > 1e-12 ? (b - a) / denom : 0.0;
    }
  }
  final meanSil = sil.fold(0.0, (a, b) => a + b) / n;

  // Distinctive features per cluster (highest mean z-score).
  final summaries = <DfmClusterSummary>[];
  for (var c = 0; c < numClusters; c++) {
    final idxs = [
      for (var i = 0; i < n; i++)
        if (assign[i] == c) i,
    ];
    final featScores = List<double>.filled(p, 0.0);
    for (var f = 0; f < p; f++) {
      var s = 0.0;
      for (final i in idxs) {
        s += z[i][f];
      }
      featScores[f] = s / idxs.length;
    }
    final featOrder = List<int>.generate(p, (f) => f)
      ..sort((a, b) => featScores[b].compareTo(featScores[a]));
    summaries.add(
      DfmClusterSummary(
        clusterId: c,
        memberIds: [for (final i in idxs) dfm.documents[i].id],
        topFeatures: [
          for (final f in featOrder.take(topFeatures))
            if (featScores[f] > 0) dfm.features[f],
        ],
      ),
    );
  }

  return DfmClusterResult(
    method: method,
    k: numClusters,
    silhouetteScore: meanSil,
    members: [
      for (var i = 0; i < n; i++)
        DfmClusterMember(
          id: dfm.documents[i].id,
          label: dfm.documents[i].title,
          clusterId: assign[i],
          silhouette: sil[i],
        ),
    ],
    clusters: summaries,
    pca: pca,
    newick: newick,
  );
}

List<int> _kmeansPlusPlus(List<List<double>> x, int k, {int seed = 42}) {
  final n = x.length;
  final p = x.first.length;
  final rng = math.Random(seed);
  final centroids = <List<double>>[];

  // Seed first centroid deterministically.
  centroids.add(List<double>.from(x[rng.nextInt(n)]));
  while (centroids.length < k) {
    final minSq = List<double>.filled(n, 0.0);
    var sumSq = 0.0;
    for (var i = 0; i < n; i++) {
      var best = double.infinity;
      for (final c in centroids) {
        var sq = 0.0;
        for (var f = 0; f < p; f++) {
          final d = x[i][f] - c[f];
          sq += d * d;
        }
        if (sq < best) best = sq;
      }
      minSq[i] = best;
      sumSq += best;
    }
    if (sumSq <= 1e-12) {
      centroids.add(List<double>.from(x[centroids.length % n]));
      continue;
    }
    var target = rng.nextDouble() * sumSq;
    var chosen = n - 1;
    for (var i = 0; i < n; i++) {
      target -= minSq[i];
      if (target <= 0) {
        chosen = i;
        break;
      }
    }
    centroids.add(List<double>.from(x[chosen]));
  }

  final assign = List<int>.filled(n, 0);
  for (var iter = 0; iter < 50; iter++) {
    var changed = false;
    for (var i = 0; i < n; i++) {
      var bestC = 0;
      var bestD = double.infinity;
      for (var c = 0; c < k; c++) {
        var sq = 0.0;
        for (var f = 0; f < p; f++) {
          final d = x[i][f] - centroids[c][f];
          sq += d * d;
        }
        if (sq < bestD) {
          bestD = sq;
          bestC = c;
        }
      }
      if (assign[i] != bestC) {
        assign[i] = bestC;
        changed = true;
      }
    }
    if (!changed) break;

    final counts = List<int>.filled(k, 0);
    final sums = List.generate(k, (_) => List<double>.filled(p, 0.0));
    for (var i = 0; i < n; i++) {
      final c = assign[i];
      counts[c]++;
      for (var f = 0; f < p; f++) {
        sums[c][f] += x[i][f];
      }
    }
    for (var c = 0; c < k; c++) {
      if (counts[c] == 0) continue;
      for (var f = 0; f < p; f++) {
        centroids[c][f] = sums[c][f] / counts[c];
      }
    }
  }
  return assign;
}

class _HierNode {
  _HierNode({
    required this.members,
    required this.centroid,
    required this.height,
    required this.newick,
  });

  final List<int> members;
  final List<double> centroid;
  final double height;
  final String newick;
}

({List<int> assignments, String newick}) _hierarchicalCluster(
  DocumentFeatureMatrix dfm,
  List<List<double>> z,
  List<List<double>> dist, {
  required DfmClusterMethod method,
  required int k,
}) {
  final n = dfm.documents.length;
  final p = dfm.features.length;
  final nodes = <_HierNode>[
    for (var i = 0; i < n; i++)
      _HierNode(
        members: [i],
        centroid: List<double>.from(z[i]),
        height: 0.0,
        newick: _newickSafe(dfm.documents[i].id),
      ),
  ];

  List<int>? cutAtK;
  if (nodes.length <= k) {
    cutAtK = List<int>.generate(n, (i) => i);
  }

  double pairDist(_HierNode a, _HierNode b) {
    switch (method) {
      case DfmClusterMethod.ward:
        var sq = 0.0;
        for (var f = 0; f < p; f++) {
          final d = a.centroid[f] - b.centroid[f];
          sq += d * d;
        }
        final na = a.members.length;
        final nb = b.members.length;
        return math.sqrt((2.0 * na * nb / (na + nb)) * sq);
      case DfmClusterMethod.average:
        var sum = 0.0;
        for (final i in a.members) {
          for (final j in b.members) {
            sum += dist[i][j];
          }
        }
        return sum / (a.members.length * b.members.length);
      case DfmClusterMethod.complete:
        var maxD = 0.0;
        for (final i in a.members) {
          for (final j in b.members) {
            if (dist[i][j] > maxD) maxD = dist[i][j];
          }
        }
        return maxD;
      case DfmClusterMethod.kmeans:
        return 0.0;
    }
  }

  while (nodes.length > 1) {
    var bestI = 0;
    var bestJ = 1;
    var bestD = double.infinity;
    for (var i = 0; i < nodes.length - 1; i++) {
      for (var j = i + 1; j < nodes.length; j++) {
        final d = pairDist(nodes[i], nodes[j]);
        if (d < bestD) {
          bestD = d;
          bestI = i;
          bestJ = j;
        }
      }
    }

    final a = nodes[bestI];
    final b = nodes[bestJ];
    final newHeight = math.max(bestD / 2.0, math.max(a.height, b.height));
    final branchA = math.max(0.0, newHeight - a.height).toStringAsFixed(4);
    final branchB = math.max(0.0, newHeight - b.height).toStringAsFixed(4);
    final na = a.members.length;
    final nb = b.members.length;
    final mergedCentroid = List<double>.generate(
      p,
      (f) => (a.centroid[f] * na + b.centroid[f] * nb) / (na + nb),
    );
    final merged = _HierNode(
      members: [...a.members, ...b.members],
      centroid: mergedCentroid,
      height: newHeight,
      newick: '(${a.newick}:$branchA,${b.newick}:$branchB)',
    );
    nodes
      ..removeAt(bestJ)
      ..removeAt(bestI)
      ..add(merged);

    if (cutAtK == null && nodes.length == k) {
      cutAtK = List<int>.filled(n, 0);
      for (var c = 0; c < nodes.length; c++) {
        for (final m in nodes[c].members) {
          cutAtK[m] = c;
        }
      }
    }
  }

  return (assignments: cutAtK ?? List<int>.filled(n, 0), newick: '${nodes.first.newick};');
}

// ---------------------------------------------------------------------------
// Rolling Stylometry (R `stylo::rolling.delta` / `rolling.classify` parity)
// ---------------------------------------------------------------------------

/// Attribution scores for one sliding window inside a target work.
class RollingWindowScore {
  const RollingWindowScore({
    required this.windowIndex,
    required this.startToken,
    required this.endToken,
    required this.startRef,
    required this.endRef,
    required this.winnerId,
    required this.winnerLabel,
    required this.winnerDistance,
    required this.runnerUpId,
    required this.margin,
    required this.distances,
  });

  final int windowIndex;
  final int startToken;
  final int endToken;
  final String startRef;
  final String endRef;
  final String winnerId;
  final String winnerLabel;
  final double winnerDistance;
  final String runnerUpId;
  final double margin;
  final Map<String, double> distances;

  Map<String, Object?> toJson() => {
    'window': windowIndex,
    'start_token': startToken,
    'end_token': endToken,
    'start_ref': startRef,
    'end_ref': endRef,
    'winner_id': winnerId,
    'winner_label': winnerLabel,
    'winner_distance': _round4(winnerDistance),
    'runner_up_id': runnerUpId,
    'margin': _round4(margin),
    'distances': {for (final e in distances.entries) e.key: _round4(e.value)},
  };
}

/// Detected stylistic / authorship attribution transition between consecutive
/// sliding windows.
class StyleShiftPoint {
  const StyleShiftPoint({
    required this.windowIndex,
    required this.tokenOffset,
    required this.ref,
    required this.fromId,
    required this.toId,
  });

  final int windowIndex;
  final int tokenOffset;
  final String ref;
  final String fromId;
  final String toId;

  Map<String, Object?> toJson() => {
    'window': windowIndex,
    'token_offset': tokenOffset,
    'ref': ref,
    'from': fromId,
    'to': toId,
  };
}

/// Full output of [rollingStylometry].
class RollingStylometryResult {
  const RollingStylometryResult({
    required this.targetId,
    required this.targetTitle,
    required this.metric,
    required this.windowTokens,
    required this.stepTokens,
    required this.mfwUsed,
    required this.referenceIds,
    required this.windows,
    required this.shifts,
    required this.attributionShare,
  });

  final String targetId;
  final String targetTitle;
  final DeltaMetric metric;
  final int windowTokens;
  final int stepTokens;
  final int mfwUsed;
  final List<String> referenceIds;
  final List<RollingWindowScore> windows;
  final List<StyleShiftPoint> shifts;
  final Map<String, double> attributionShare;

  String toCsv() {
    final headers = <String>[
      'window',
      'start_token',
      'end_token',
      'start_ref',
      'end_ref',
      'winner_id',
      'winner_distance',
      'runner_up_id',
      'margin',
      for (final ref in referenceIds) 'dist_$ref',
    ];
    final out = StringBuffer()..writeln(headers.join(','));
    for (final w in windows) {
      out.writeln(
        [
          '${w.windowIndex}',
          '${w.startToken}',
          '${w.endToken}',
          _csvCell(w.startRef),
          _csvCell(w.endRef),
          _csvCell(w.winnerId),
          w.winnerDistance.toStringAsFixed(4),
          _csvCell(w.runnerUpId),
          w.margin.toStringAsFixed(4),
          for (final ref in referenceIds) (w.distances[ref] ?? 0.0).toStringAsFixed(4),
        ].join(','),
      );
    }
    return out.toString();
  }

  Map<String, Object?> toJson() => {
    'target_id': targetId,
    'target_title': targetTitle,
    'metric': metric.name,
    'window_tokens': windowTokens,
    'step_tokens': stepTokens,
    'mfw_used': mfwUsed,
    'references': referenceIds,
    'window_count': windows.length,
    'shift_count': shifts.length,
    'attribution_share': {for (final e in attributionShare.entries) e.key: _round4(e.value)},
    'shifts': [for (final s in shifts) s.toJson()],
    'windows': [for (final w in windows) w.toJson()],
  };
}

List<String> _styloTokens(Pack pack) {
  final lang = pack.info.language;
  final lemma = pack.layer('lemma');
  final text = pack.layer('text');
  final out = <String>[];
  for (var t = 0; t < pack.tokenCount; t++) {
    final raw = (lemma?.value(t).isNotEmpty ?? false) ? lemma!.value(t) : (text?.value(t) ?? '');
    final f = fold(raw, lang);
    out.add(f);
  }
  return out;
}

/// Runs R `stylo`-style sliding-window authorship attribution across [target]
/// against two or more [references] using Cosine, Classic, or Quadratic Delta.
RollingStylometryResult rollingStylometry(
  Pack target,
  List<Pack> references, {
  int windowTokens = 500,
  int stepTokens = 250,
  int mfw = 100,
  DeltaMetric metric = DeltaMetric.cosine,
}) {
  final refs = [
    for (final p in references)
      if (p.tokenCount > 0) p,
  ];
  final refIds = [for (final r in refs) r.info.id];
  if (target.tokenCount == 0 || refs.isEmpty) {
    return RollingStylometryResult(
      targetId: target.info.id,
      targetTitle: target.info.title,
      metric: metric,
      windowTokens: windowTokens,
      stepTokens: stepTokens,
      mfwUsed: 0,
      referenceIds: refIds,
      windows: const [],
      shifts: const [],
      attributionShare: const {},
    );
  }

  // Count corpus-wide frequencies across references to select top MFW.
  final refTokenLists = [for (final r in refs) _styloTokens(r)];
  final refFreqs = <Map<String, int>>[];
  final refTotals = <int>[];
  final globalCounts = <String, int>{};

  for (final toks in refTokenLists) {
    final counts = <String, int>{};
    var total = 0;
    for (final tok in toks) {
      if (tok.isEmpty) continue;
      counts[tok] = (counts[tok] ?? 0) + 1;
      globalCounts[tok] = (globalCounts[tok] ?? 0) + 1;
      total++;
    }
    refFreqs.add(counts);
    refTotals.add(total);
  }

  final vocabEntries = globalCounts.entries.toList()
    ..sort((a, b) {
      final c = b.value.compareTo(a.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  final vocab = [for (final e in vocabEntries.take(mfw.clamp(5, 1000))) e.key];
  final vLen = vocab.length;
  final vocabIdx = {for (var i = 0; i < vLen; i++) vocab[i]: i};

  // Relative frequency profiles + mean/sd across reference pool.
  final refRel = List.generate(refs.length, (r) {
    final tot = math.max(1, refTotals[r]);
    return List<double>.generate(vLen, (f) => (refFreqs[r][vocab[f]] ?? 0) / tot);
  });

  final means = List<double>.filled(vLen, 0.0);
  final sds = List<double>.filled(vLen, 1.0);
  for (var f = 0; f < vLen; f++) {
    var m = 0.0;
    for (var r = 0; r < refs.length; r++) {
      m += refRel[r][f];
    }
    m /= refs.length;
    means[f] = m;
    var v = 0.0;
    for (var r = 0; r < refs.length; r++) {
      final d = refRel[r][f] - m;
      v += d * d;
    }
    final sd = math.sqrt(v / math.max(1, refs.length - 1));
    sds[f] = sd > 1e-12 ? sd : 1.0;
  }

  final refZ = List.generate(
    refs.length,
    (r) => List<double>.generate(vLen, (f) => (refRel[r][f] - means[f]) / sds[f]),
  );

  double deltaDistance(List<double> a, List<double> b) {
    switch (metric) {
      case DeltaMetric.classic:
        var s = 0.0;
        for (var f = 0; f < vLen; f++) {
          s += (a[f] - b[f]).abs();
        }
        return s / math.max(1, vLen);
      case DeltaMetric.quadratic:
        var s = 0.0;
        for (var f = 0; f < vLen; f++) {
          final d = a[f] - b[f];
          s += d * d;
        }
        return math.sqrt(s / math.max(1, vLen));
      case DeltaMetric.cosine:
        var dot = 0.0;
        var na = 0.0;
        var nb = 0.0;
        for (var f = 0; f < vLen; f++) {
          dot += a[f] * b[f];
          na += a[f] * a[f];
          nb += b[f] * b[f];
        }
        final denom = math.sqrt(na) * math.sqrt(nb);
        if (denom <= 1e-12) return 1.0;
        return (1.0 - (dot / denom)).clamp(0.0, 2.0);
    }
  }

  final targetToks = _styloTokens(target);
  final nTok = targetToks.length;
  // A short excerpt still has one window, even below the usual minimum.
  final effWin = math.min(nTok, math.max(10, windowTokens));
  final effStep = math.min(effWin, math.max(5, stepTokens));

  final windows = <RollingWindowScore>[];
  var winIdx = 0;
  for (var start = 0; start < nTok; start += effStep) {
    final end = math.min(start + effWin, nTok);
    if (winIdx > 0 && end - start < effWin ~/ 2) break;

    final counts = List<int>.filled(vLen, 0);
    var total = 0;
    for (var t = start; t < end; t++) {
      final tok = targetToks[t];
      if (tok.isEmpty) continue;
      total++;
      final fi = vocabIdx[tok];
      if (fi != null) counts[fi]++;
    }
    final denom = math.max(1, total);
    final zVec = List<double>.generate(vLen, (f) => ((counts[f] / denom) - means[f]) / sds[f]);

    final dists = <String, double>{};
    final ranked = <({String id, String title, double d})>[];
    for (var r = 0; r < refs.length; r++) {
      final d = deltaDistance(zVec, refZ[r]);
      dists[refs[r].info.id] = d;
      ranked.add((id: refs[r].info.id, title: refs[r].info.title, d: d));
    }
    ranked.sort((a, b) => a.d.compareTo(b.d));
    final winner = ranked.first;
    final runnerUp = ranked.length > 1 ? ranked[1] : winner;

    final sRef = target.refs[target.passageOf(start)];
    final eRef = target.refs[target.passageOf(end - 1)];
    windows.add(
      RollingWindowScore(
        windowIndex: winIdx,
        startToken: start,
        endToken: end,
        startRef: sRef,
        endRef: eRef,
        winnerId: winner.id,
        winnerLabel: winner.title,
        winnerDistance: winner.d,
        runnerUpId: runnerUp.id,
        margin: (runnerUp.d - winner.d).abs(),
        distances: dists,
      ),
    );
    winIdx++;
    if (end >= nTok) break;
  }

  final shifts = <StyleShiftPoint>[];
  final shareCounts = <String, int>{for (final r in refIds) r: 0};
  for (var i = 0; i < windows.length; i++) {
    final w = windows[i];
    shareCounts[w.winnerId] = (shareCounts[w.winnerId] ?? 0) + 1;
    if (i > 0 && w.winnerId != windows[i - 1].winnerId) {
      shifts.add(
        StyleShiftPoint(
          windowIndex: w.windowIndex,
          tokenOffset: w.startToken,
          ref: w.startRef,
          fromId: windows[i - 1].winnerId,
          toId: w.winnerId,
        ),
      );
    }
  }
  final share = {
    for (final e in shareCounts.entries) e.key: windows.isEmpty ? 0.0 : e.value / windows.length,
  };

  return RollingStylometryResult(
    targetId: target.info.id,
    targetTitle: target.info.title,
    metric: metric,
    windowTokens: effWin,
    stepTokens: effStep,
    mfwUsed: vLen,
    referenceIds: refIds,
    windows: windows,
    shifts: shifts,
    attributionShare: share,
  );
}

// ---------------------------------------------------------------------------
// Diachronic OLS Linear Regression & Pettitt / CUSUM Change-Point Detection
// ---------------------------------------------------------------------------

/// Linear trend regression and non-parametric change-point summary for a
/// sequential rate series (such as [WordTrendSeries.relativePer10k]).
class TrajectoryAnalysis {
  const TrajectoryAnalysis({
    required this.slope,
    required this.intercept,
    required this.rSquared,
    required this.olsPValue,
    required this.changePointIndex,
    required this.changePointLabel,
    required this.pettittStatistic,
    required this.pettittPValue,
    required this.beforeMean,
    required this.afterMean,
    required this.cusumMax,
    required this.direction,
  });

  final double slope;
  final double intercept;
  final double rSquared;
  final double olsPValue;
  final int changePointIndex;
  final String changePointLabel;
  final double pettittStatistic;
  final double pettittPValue;
  final double beforeMean;
  final double afterMean;
  final double cusumMax;
  final String direction;

  Map<String, Object?> toJson() => {
    'ols_slope': _round4(slope),
    'ols_intercept': _round4(intercept),
    'r_squared': _round4(rSquared),
    'ols_p_value': _round4(olsPValue),
    'change_point_index': changePointIndex,
    'change_point_label': changePointLabel,
    'pettitt_k': _round4(pettittStatistic),
    'pettitt_p_value': _round4(pettittPValue),
    'before_mean': _round4(beforeMean),
    'after_mean': _round4(afterMean),
    'cusum_max': _round4(cusumMax),
    'direction': direction,
  };
}

/// Computes OLS linear regression (slope, $R^2$, two-sided $p$-value),
/// non-parametric Pettitt change-point test, and standardized CUSUM excursion
/// on a sequential trajectory [values].
TrajectoryAnalysis analyzeTrajectoryChangePoint(List<double> values, {List<String>? labels}) {
  final n = values.length;
  if (n < 3) {
    return TrajectoryAnalysis(
      slope: 0.0,
      intercept: n == 0 ? 0.0 : values.first,
      rSquared: 0.0,
      olsPValue: 1.0,
      changePointIndex: 0,
      changePointLabel: labels != null && labels.isNotEmpty ? labels.first : '1',
      pettittStatistic: 0.0,
      pettittPValue: 1.0,
      beforeMean: n == 0 ? 0.0 : values.first,
      afterMean: n == 0 ? 0.0 : values.last,
      cusumMax: 0.0,
      direction: 'flat',
    );
  }

  // OLS linear regression y ~ a + b * x (x = 0..n-1).
  final xMean = (n - 1) / 2.0;
  var yMean = 0.0;
  for (final y in values) {
    yMean += y;
  }
  yMean /= n;

  var sxx = 0.0;
  var syy = 0.0;
  var sxy = 0.0;
  for (var i = 0; i < n; i++) {
    final dx = i - xMean;
    final dy = values[i] - yMean;
    sxx += dx * dx;
    syy += dy * dy;
    sxy += dx * dy;
  }
  final slope = sxx > 1e-12 ? sxy / sxx : 0.0;
  final intercept = yMean - slope * xMean;
  final rSquared = (sxx > 1e-12 && syy > 1e-12) ? ((sxy * sxy) / (sxx * syy)).clamp(0.0, 1.0) : 0.0;

  var sse = 0.0;
  for (var i = 0; i < n; i++) {
    final err = values[i] - (intercept + slope * i);
    sse += err * err;
  }
  final seSlope = (n > 2 && sxx > 1e-12) ? math.sqrt((sse / (n - 2)) / sxx) : 0.0;
  final tStat = seSlope > 1e-12 ? (slope / seSlope).abs() : (slope.abs() > 1e-12 ? 99.0 : 0.0);
  // Two-sided normal approximation (conservative for small n).
  final olsP = _twoSidedNormalP(tStat);

  // Pettitt non-parametric change-point test.
  var bestK = 0.0;
  var bestSplit = 1;
  for (var t = 0; t < n - 1; t++) {
    var u = 0.0;
    for (var i = 0; i <= t; i++) {
      for (var j = t + 1; j < n; j++) {
        final diff = values[j] - values[i];
        if (diff > 1e-12) {
          u += 1.0;
        } else if (diff < -1e-12) {
          u -= 1.0;
        }
      }
    }
    if (u.abs() > bestK) {
      bestK = u.abs();
      bestSplit = t + 1;
    }
  }
  final pettittP = bestK <= 0
      ? 1.0
      : (2.0 * math.exp((-6.0 * bestK * bestK) / (n * n * n + n * n))).clamp(0.0, 1.0);

  var beforeSum = 0.0;
  for (var i = 0; i < bestSplit; i++) {
    beforeSum += values[i];
  }
  var afterSum = 0.0;
  for (var i = bestSplit; i < n; i++) {
    afterSum += values[i];
  }
  final beforeMean = beforeSum / bestSplit;
  final afterMean = afterSum / (n - bestSplit);

  // Standardized CUSUM max excursion.
  final sd = math.sqrt(syy / math.max(1, n - 1));
  var cusum = 0.0;
  var cusumMax = 0.0;
  if (sd > 1e-12) {
    for (final y in values) {
      cusum += (y - yMean) / sd;
      if (cusum.abs() > cusumMax) cusumMax = cusum.abs();
    }
  }

  final dir = (afterMean - beforeMean).abs() < 1e-9
      ? 'flat'
      : (afterMean > beforeMean ? 'increase' : 'decrease');
  final cpLabel = (labels != null && bestSplit < labels.length)
      ? labels[bestSplit]
      : '${bestSplit + 1}';

  return TrajectoryAnalysis(
    slope: slope,
    intercept: intercept,
    rSquared: rSquared,
    olsPValue: olsP,
    changePointIndex: bestSplit,
    changePointLabel: cpLabel,
    pettittStatistic: bestK,
    pettittPValue: pettittP,
    beforeMean: beforeMean,
    afterMean: afterMean,
    cusumMax: cusumMax,
    direction: dir,
  );
}

double _twoSidedNormalP(double z) {
  final x = z.abs() / math.sqrt2;
  // Abramowitz & Stegun 7.1.26 approximation for erfc(x).
  final t = 1.0 / (1.0 + 0.3275911 * x);
  final poly =
      t *
      (0.254829592 + t * (-0.284496736 + t * (1.421413741 + t * (-1.453152027 + t * 1.061405429))));
  final erfc = poly * math.exp(-x * x);
  return erfc.clamp(0.0, 1.0);
}
