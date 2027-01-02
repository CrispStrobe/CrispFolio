import 'corpus_graph.dart';
import 'fold.dart';

/// A single structural match returned by [GraphQuery.run].
class GraphMatch {
  const GraphMatch(this.nodes, this.aliases);

  /// Matched node IDs in template atom order.
  final List<int> nodes;

  /// Named alias -> matched node ID.
  final Map<String, int> aliases;

  /// Convenience access by alias or zero-based atom index.
  int operator [](int index) => nodes[index];

  Map<String, Object?> toJson(
    CorpusGraph g, {
    bool includeText = true,
    String? fmt,
    List<String> features = const [],
  }) {
    final primary = nodes.first;
    return {
      'ref': g.passageRefOf(primary),
      'nodes': [
        for (final n in nodes)
          {
            'id': n,
            'type': g.nodeType(n),
            'firstSlot': g.firstSlot(n),
            'lastSlot': g.lastSlot(n),
            if (g.isDiscontinuous(n)) 'discontinuous': true,
            if (includeText) 'text': g.formatText(n, fmt: fmt),
            if (features.isNotEmpty)
              'features': {for (final f in features) f: ?g.featureValue(f, n)},
          },
      ],
      if (aliases.isNotEmpty) 'aliases': aliases,
    };
  }
}

/// Exact in-engine aggregation result over [GraphQuery] matches.
class GraphAggregation {
  const GraphAggregation({
    required this.totalMatches,
    required this.groupBy,
    required this.counts,
    this.crossBy,
    this.matrix,
  });

  final int totalMatches;
  final String groupBy;
  final Map<String, int> counts;
  final String? crossBy;
  final Map<String, Map<String, int>>? matrix;

  Map<String, Object?> toJson() {
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
    return {
      'totalMatches': totalMatches,
      'groupBy': groupBy,
      'counts': [
        for (final e in sorted) {'value': e.key, 'count': e.value},
      ],
      if (crossBy != null) 'crossBy': crossBy,
      if (matrix != null) 'matrix': matrix,
    };
  }
}

/// Structured result of dry-run parsing and validating a [GraphQuery] against a [CorpusGraph].
class GraphQueryCheck {
  const GraphQueryCheck({
    required this.valid,
    this.error,
    this.atomCount = 0,
    this.relationCount = 0,
    this.quantifierCount = 0,
    this.nodeTypes = const [],
    this.features = const [],
    this.edges = const [],
    this.aliases = const [],
  });

  final bool valid;
  final String? error;
  final int atomCount;
  final int relationCount;
  final int quantifierCount;
  final List<String> nodeTypes;
  final List<String> features;
  final List<String> edges;
  final List<String> aliases;

  Map<String, Object?> toJson() => {
    'valid': valid,
    if (error != null) 'error': error,
    'atomCount': atomCount,
    'relationCount': relationCount,
    'quantifierCount': quantifierCount,
    'nodeTypes': nodeTypes,
    'features': features,
    'edges': edges,
    if (aliases.isNotEmpty) 'aliases': aliases,
  };
}

enum _PredOp { eq, neq, folded, regex, gt, gte, lt, lte, range, present, absent }

class _FeaturePred {
  const _FeaturePred(
    this.feature,
    this.op, {
    this.values = const [],
    this.intA,
    this.intB,
    this.regex,
  });

  final String feature;
  final _PredOp op;
  final List<String> values;
  final int? intA;
  final int? intB;
  final RegExp? regex;

  bool matches(CorpusGraph g, int node) {
    if (feature == 'discontinuous') {
      final d = g.isDiscontinuous(node);
      final want =
          values.isNotEmpty &&
          (values.first == 'true' || values.first == '1' || values.first == 'yes');
      return op == _PredOp.neq ? d != want : d == want;
    }
    switch (op) {
      case _PredOp.present:
        return g.featureValue(feature, node) != null;
      case _PredOp.absent:
        return g.featureValue(feature, node) == null;
      case _PredOp.eq:
        final v = g.featureValue(feature, node);
        if (v == null) return false;
        return values.any((p) => _matchWildcard(v, p));
      case _PredOp.neq:
        final v = g.featureValue(feature, node);
        if (v == null) return true;
        return !values.any((p) => _matchWildcard(v, p));
      case _PredOp.folded:
        final v = g.featureValue(feature, node);
        if (v == null) return false;
        final fv = fold(v, g.pack.info.language);
        return values.any((p) => _matchWildcard(fv, fold(p, g.pack.info.language)));
      case _PredOp.regex:
        final v = g.featureValue(feature, node);
        return v != null && regex!.hasMatch(v);
      case _PredOp.gt:
        final iv = g.intFeatureValue(feature, node);
        return iv != null && iv > intA!;
      case _PredOp.gte:
        final iv = g.intFeatureValue(feature, node);
        return iv != null && iv >= intA!;
      case _PredOp.lt:
        final iv = g.intFeatureValue(feature, node);
        return iv != null && iv < intA!;
      case _PredOp.lte:
        final iv = g.intFeatureValue(feature, node);
        return iv != null && iv <= intA!;
      case _PredOp.range:
        final iv = g.intFeatureValue(feature, node);
        return iv != null && iv >= intA! && iv <= intB!;
    }
  }
}

bool _matchWildcard(String value, String pattern) {
  if (!pattern.contains('*') && !pattern.contains('?')) return value == pattern;
  final buf = StringBuffer('^');
  for (var i = 0; i < pattern.length; i++) {
    final c = pattern[i];
    if (c == '*') {
      buf.write('.*');
    } else if (c == '?') {
      buf.write('.');
    } else {
      buf.write(RegExp.escape(c));
    }
  }
  buf.write(r'$');
  return RegExp(buf.toString(), dotAll: true).hasMatch(value);
}

enum _RelKind {
  embeds, // [[
  embeddedIn, // ]]
  overlaps, // &&
  crosses, // <>
  sameSlots, // ==
  disjoint, // ||
  adjacentBefore, // <:
  adjacentAfter, // :>
  precedes, // <<
  follows, // >>
  sameStart, // =:
  sameEnd, // :=
  sameBounds, // ::
  distinct, // # or !=
  edgeOut, // -edge>
  edgeIn, // <edge-
  edgeBoth, // <edge>
  featEq, // .f. or .f1=f2.
  featNeq, // .f#. or .f1!=f2.
  featLt, // .f1<f2.
  featLte, // .f1<=f2.
  featGt, // .f1>f2.
  featGte, // .f1>=f2.
}

class _Relation {
  const _Relation({
    required this.fromAtom,
    required this.toAtom,
    required this.kind,
    this.edgeName,
    this.edgeValues = const [],
    this.minHops = 1,
    this.maxHops = 1,
    this.distance = 0,
    this.leftFeature,
    this.rightFeature,
  });

  final int fromAtom;
  final int toAtom;
  final _RelKind kind;
  final String? edgeName;
  final List<String> edgeValues;
  final int minHops;
  final int maxHops;

  /// Maximum slot gap/offset for k-near spatial relations (`<k:`, `:k>`, `=k:`, `:k=`, `:k:`).
  final int distance;
  final String? leftFeature;
  final String? rightFeature;

  bool get isNarrowing => switch (kind) {
    _RelKind.disjoint ||
    _RelKind.precedes ||
    _RelKind.follows ||
    _RelKind.distinct ||
    _RelKind.featNeq ||
    _RelKind.featLt ||
    _RelKind.featLte ||
    _RelKind.featGt ||
    _RelKind.featGte => false,
    _ => true,
  };

  bool check(CorpusGraph g, int a, int b) {
    switch (kind) {
      case _RelKind.embeds:
        return g.containsNode(a, b);
      case _RelKind.embeddedIn:
        return g.containsNode(b, a);
      case _RelKind.overlaps:
        return g.overlapsNode(a, b);
      case _RelKind.crosses:
        return g.crossesBoundary(a, b);
      case _RelKind.sameSlots:
        return g.sameSlots(a, b);
      case _RelKind.disjoint:
        return !g.overlapsNode(a, b);
      case _RelKind.adjacentBefore:
        final gap = g.firstSlot(b) - g.lastSlot(a) - 1;
        return gap >= 0 && gap <= distance;
      case _RelKind.adjacentAfter:
        final gap = g.firstSlot(a) - g.lastSlot(b) - 1;
        return gap >= 0 && gap <= distance;
      case _RelKind.precedes:
        return g.lastSlot(a) < g.firstSlot(b);
      case _RelKind.follows:
        return g.firstSlot(a) > g.lastSlot(b);
      case _RelKind.sameStart:
        return (g.firstSlot(a) - g.firstSlot(b)).abs() <= distance;
      case _RelKind.sameEnd:
        return (g.lastSlot(a) - g.lastSlot(b)).abs() <= distance;
      case _RelKind.sameBounds:
        return (g.firstSlot(a) - g.firstSlot(b)).abs() <= distance &&
            (g.lastSlot(a) - g.lastSlot(b)).abs() <= distance;
      case _RelKind.distinct:
        return a != b;
      case _RelKind.edgeOut:
        return _reachable(g, a, b, forward: true);
      case _RelKind.edgeIn:
        return _reachable(g, a, b, forward: false);
      case _RelKind.edgeBoth:
        return _reachable(g, a, b, forward: true) || _reachable(g, a, b, forward: false);
      case _RelKind.featEq:
      case _RelKind.featNeq:
      case _RelKind.featLt:
      case _RelKind.featLte:
      case _RelKind.featGt:
      case _RelKind.featGte:
        final va = g.featureValue(leftFeature!, a);
        final vb = g.featureValue(rightFeature!, b);
        if (va == null || vb == null) return false;
        if (kind == _RelKind.featEq) return va == vb;
        if (kind == _RelKind.featNeq) return va != vb;
        final ia = int.tryParse(va), ib = int.tryParse(vb);
        final cmp = (ia != null && ib != null) ? ia.compareTo(ib) : va.compareTo(vb);
        return switch (kind) {
          _RelKind.featLt => cmp < 0,
          _RelKind.featLte => cmp <= 0,
          _RelKind.featGt => cmp > 0,
          _RelKind.featGte => cmp >= 0,
          _ => false,
        };
    }
  }

  bool _edgeValMatches(String? v) {
    if (edgeValues.isEmpty) return true;
    if (v == null) return false;
    return edgeValues.any((p) => _matchWildcard(v, p));
  }

  bool _reachable(CorpusGraph g, int start, int target, {required bool forward}) {
    final name = edgeName!;
    if (minHops == 1 && maxHops == 1) {
      final list = forward ? g.edgesOut(name, start) : g.edgesIn(name, start);
      for (final e in list) {
        final next = forward ? e.to : e.from;
        if (next == target && _edgeValMatches(e.value)) return true;
      }
      return false;
    }
    var frontier = <int>{start};
    final visited = <int>{};
    for (var depth = 1; depth <= maxHops && frontier.isNotEmpty; depth++) {
      final nextFrontier = <int>{};
      for (final cur in frontier) {
        final list = forward ? g.edgesOut(name, cur) : g.edgesIn(name, cur);
        for (final e in list) {
          if (!_edgeValMatches(e.value)) continue;
          final next = forward ? e.to : e.from;
          if (depth >= minHops && next == target) return true;
          if (visited.add(next)) nextFrontier.add(next);
        }
      }
      frontier = nextFrontier;
    }
    return false;
  }

  /// Proposes candidate IDs for [targetAtom] given a bound [boundNode] at the
  /// opposite end, or returns null if no narrow neighbor lookup applies.
  List<int>? neighbors(
    CorpusGraph g,
    int boundNode, {
    required bool boundIsFrom,
    String? wantType,
  }) {
    final effectiveKind = boundIsFrom ? kind : _invert(kind);
    switch (effectiveKind) {
      case _RelKind.embeds:
        return g.levDown(boundNode, type: wantType);
      case _RelKind.embeddedIn:
        return g.levUp(boundNode, type: wantType);
      case _RelKind.overlaps:
      case _RelKind.sameSlots:
        final res = g.overlapping(boundNode, type: wantType);
        if (wantType == null || g.nodeType(boundNode) == wantType) {
          return [...res, boundNode]..sort();
        }
        return res;
      case _RelKind.crosses:
        return [
          for (final c in g.overlapping(boundNode, type: wantType))
            if (g.crossesBoundary(boundNode, c)) c,
        ];
      case _RelKind.adjacentBefore:
        if (g.slotCount == 0) return const [];
        final lo = g.lastSlot(boundNode) + 1;
        if (lo >= g.slotCount) return const [];
        final hi = (lo + distance).clamp(lo, g.slotCount - 1);
        final out = <int>{};
        for (var s = lo; s <= hi; s++) {
          for (final c in g.nodesAtSlot(s, type: wantType)) {
            if (g.firstSlot(c) == s) out.add(c);
          }
        }
        return out.toList()..sort();
      case _RelKind.adjacentAfter:
        if (g.slotCount == 0) return const [];
        final hi = g.firstSlot(boundNode) - 1;
        if (hi < 0) return const [];
        final lo = (hi - distance).clamp(0, hi);
        final out = <int>{};
        for (var s = lo; s <= hi; s++) {
          for (final c in g.nodesAtSlot(s, type: wantType)) {
            if (g.lastSlot(c) == s) out.add(c);
          }
        }
        return out.toList()..sort();
      case _RelKind.sameStart:
        if (g.slotCount == 0) return const [];
        final base = g.firstSlot(boundNode);
        final lo = (base - distance).clamp(0, g.slotCount - 1);
        final hi = (base + distance).clamp(0, g.slotCount - 1);
        final out = <int>{};
        for (var s = lo; s <= hi; s++) {
          for (final c in g.nodesAtSlot(s, type: wantType)) {
            if (g.firstSlot(c) == s) out.add(c);
          }
        }
        return out.toList()..sort();
      case _RelKind.sameEnd:
        if (g.slotCount == 0) return const [];
        final base = g.lastSlot(boundNode);
        final lo = (base - distance).clamp(0, g.slotCount - 1);
        final hi = (base + distance).clamp(0, g.slotCount - 1);
        final out = <int>{};
        for (var s = lo; s <= hi; s++) {
          for (final c in g.nodesAtSlot(s, type: wantType)) {
            if (g.lastSlot(c) == s) out.add(c);
          }
        }
        return out.toList()..sort();
      case _RelKind.sameBounds:
        if (g.slotCount == 0) return const [];
        final first = g.firstSlot(boundNode);
        final last = g.lastSlot(boundNode);
        final lo = (first - distance).clamp(0, g.slotCount - 1);
        final hi = (first + distance).clamp(0, g.slotCount - 1);
        final out = <int>{};
        for (var s = lo; s <= hi; s++) {
          for (final c in g.nodesAtSlot(s, type: wantType)) {
            if (g.firstSlot(c) == s && (g.lastSlot(c) - last).abs() <= distance) {
              out.add(c);
            }
          }
        }
        return out.toList()..sort();
      case _RelKind.edgeOut:
        return _walkNeighbors(g, boundNode, forward: true, wantType: wantType);
      case _RelKind.edgeIn:
        return _walkNeighbors(g, boundNode, forward: false, wantType: wantType);
      case _RelKind.edgeBoth:
        final merged = <int>{
          ..._walkNeighbors(g, boundNode, forward: true, wantType: wantType),
          ..._walkNeighbors(g, boundNode, forward: false, wantType: wantType),
        };
        return merged.toList()..sort();
      case _RelKind.featEq:
        final boundFeat = boundIsFrom ? leftFeature! : rightFeature!;
        final targetFeat = boundIsFrom ? rightFeature! : leftFeature!;
        final val = g.featureValue(boundFeat, boundNode);
        if (val == null) return const [];
        return g.nodesWithFeature(targetFeat, val, type: wantType);
      case _RelKind.disjoint:
      case _RelKind.precedes:
      case _RelKind.follows:
      case _RelKind.distinct:
      case _RelKind.featNeq:
      case _RelKind.featLt:
      case _RelKind.featLte:
      case _RelKind.featGt:
      case _RelKind.featGte:
        return null;
    }
  }

  List<int> _walkNeighbors(CorpusGraph g, int start, {required bool forward, String? wantType}) {
    final name = edgeName!;
    final out = <int>{};
    var frontier = <int>{start};
    final visited = <int>{};
    for (var depth = 1; depth <= maxHops && frontier.isNotEmpty; depth++) {
      final nextFrontier = <int>{};
      for (final cur in frontier) {
        final list = forward ? g.edgesOut(name, cur) : g.edgesIn(name, cur);
        for (final e in list) {
          if (!_edgeValMatches(e.value)) continue;
          final next = forward ? e.to : e.from;
          if (depth >= minHops && (wantType == null || g.nodeType(next) == wantType)) {
            out.add(next);
          }
          if (visited.add(next)) nextFrontier.add(next);
        }
      }
      frontier = nextFrontier;
    }
    return out.toList()..sort();
  }

  static _RelKind _invert(_RelKind k) => switch (k) {
    _RelKind.embeds => _RelKind.embeddedIn,
    _RelKind.embeddedIn => _RelKind.embeds,
    _RelKind.overlaps => _RelKind.overlaps,
    _RelKind.crosses => _RelKind.crosses,
    _RelKind.sameSlots => _RelKind.sameSlots,
    _RelKind.disjoint => _RelKind.disjoint,
    _RelKind.adjacentBefore => _RelKind.adjacentAfter,
    _RelKind.adjacentAfter => _RelKind.adjacentBefore,
    _RelKind.precedes => _RelKind.follows,
    _RelKind.follows => _RelKind.precedes,
    _RelKind.sameStart => _RelKind.sameStart,
    _RelKind.sameEnd => _RelKind.sameEnd,
    _RelKind.sameBounds => _RelKind.sameBounds,
    _RelKind.distinct => _RelKind.distinct,
    _RelKind.edgeOut => _RelKind.edgeIn,
    _RelKind.edgeIn => _RelKind.edgeOut,
    _RelKind.edgeBoth => _RelKind.edgeBoth,
    _RelKind.featEq => _RelKind.featEq,
    _RelKind.featNeq => _RelKind.featNeq,
    _RelKind.featLt => _RelKind.featGt,
    _RelKind.featLte => _RelKind.featGte,
    _RelKind.featGt => _RelKind.featLt,
    _RelKind.featGte => _RelKind.featLte,
  };
}

enum _QuantKind { without, withExist, orBranch, whereHave }

class _Quantifier {
  const _Quantifier({
    required this.parentAtom,
    required this.kind,
    required this.branches,
    this.antecedent,
  });

  final int parentAtom;
  final _QuantKind kind;

  /// Antecedent sub-query for `/where/ ... /have/ ... /-/` (anchored on `parentAtom`).
  final GraphQuery? antecedent;

  /// Each branch is a nested [GraphQuery] whose atom 0 is anchored to `parentAtom`
  /// (or to `antecedent`'s primary sub-atom for `_QuantKind.whereHave`).
  final List<GraphQuery> branches;
}

class _Atom {
  _Atom({required this.index, required this.type, this.alias, this.predicates = const []});

  final int index;

  /// Node type name, or `'*'` to match any node type.
  final String type;
  final String? alias;
  final List<_FeaturePred> predicates;

  bool matches(CorpusGraph g, int node) {
    if (type != '*' && g.nodeType(node) != type) return false;
    for (final p in predicates) {
      if (!p.matches(g, node)) return false;
    }
    return true;
  }
}

/// Declarative structural and topological graph query engine (`GRAPH-04`).
///
/// Supports Text-Fabric search-template semantics across arbitrary overlapping
/// hierarchies, discontinuous spans, directed/labeled edges, and quantifiers:
/// ```text
/// v:verse
/// c:clause typ=WayX
///   word pos=verb lemma~ברא
///   /without/
///     word pos=subs
///   /-/
/// c <> v
/// ```
class GraphQuery {
  GraphQuery._(this.source, this._atoms, this._relations, this._quantifiers, this._aliases);

  final String source;
  final List<_Atom> _atoms;
  final List<_Relation> _relations;
  final List<_Quantifier> _quantifiers;
  final Map<String, int> _aliases;

  int get atomCount => _atoms.length;
  List<String> get referencedTypes => [
    for (final a in _atoms)
      if (a.type != '*') a.type,
    for (final q in _quantifiers) ...[
      if (q.antecedent case final ant?) ...ant.referencedTypes,
      for (final b in q.branches) ...b.referencedTypes,
    ],
  ];
  Set<String> get referencedFeatures => {
    for (final a in _atoms)
      for (final p in a.predicates)
        if (p.feature != 'discontinuous') p.feature,
    for (final r in _relations) ...[?r.leftFeature, ?r.rightFeature],
    for (final q in _quantifiers) ...[
      if (q.antecedent case final ant?) ...ant.referencedFeatures,
      for (final b in q.branches) ...b.referencedFeatures,
    ],
  };
  Set<String> get referencedEdges => {
    for (final r in _relations)
      if (r.edgeName != null) r.edgeName!,
    for (final q in _quantifiers) ...[
      if (q.antecedent case final ant?) ...ant.referencedEdges,
      for (final b in q.branches) ...b.referencedEdges,
    ],
  };

  /// Parses a structural query template string.
  static GraphQuery parse(String source) => _GraphQueryParser(source).parse();

  /// Parses and validates [source] against [g] without executing a search.
  static GraphQueryCheck inspect(String source, CorpusGraph g) {
    try {
      final q = GraphQuery.parse(source);
      q.validate(g);
      return GraphQueryCheck(
        valid: true,
        atomCount: q._atoms.length,
        relationCount: q._relations.length,
        quantifierCount: q._quantifiers.length,
        nodeTypes: q.referencedTypes.toSet().toList()..sort(),
        features: q.referencedFeatures.toList()..sort(),
        edges: q.referencedEdges.toList()..sort(),
        aliases: q._aliases.keys.toList()..sort(),
      );
    } on FormatException catch (e) {
      return GraphQueryCheck(valid: false, error: e.message);
    }
  }

  /// Validates that all referenced node types, features, and edges exist in [g].
  /// Throws a descriptive [FormatException] naming valid symbols on mismatch.
  void validate(CorpusGraph g) {
    final validTypes = g.nodeTypes.toSet();
    for (final a in _atoms) {
      if (a.type != '*' && !validTypes.contains(a.type)) {
        throw FormatException(
          'Unknown node type "${a.type}". Available node types: ${g.nodeTypes.join(', ')}',
        );
      }
    }
    final validFeatures = g.nodeFeatureNames.toSet();
    for (final f in referencedFeatures) {
      if (!validFeatures.contains(f)) {
        throw FormatException(
          'Unknown feature "$f". Available features: ${g.nodeFeatureNames.join(', ')}',
        );
      }
    }
    final validEdges = g.edgeFeatureNames.toSet();
    for (final e in referencedEdges) {
      if (!validEdges.contains(e)) {
        throw FormatException(
          'Unknown edge "$e". Available edges: ${g.edgeFeatureNames.isEmpty ? 'none' : g.edgeFeatureNames.join(', ')}',
        );
      }
    }
    for (final q in _quantifiers) {
      q.antecedent?.validate(g);
      for (final b in q.branches) {
        b.validate(g);
      }
    }
  }

  /// Streams matching tuples in canonical order, honoring [offset], [limit],
  /// and optional [isCancelled] check.
  Iterable<GraphMatch> run(
    CorpusGraph g, {
    int? limit,
    int offset = 0,
    bool Function()? isCancelled,
  }) sync* {
    validate(g);
    if (_atoms.isEmpty) return;
    final matches = _execute(g, anchoredRoot: null, isCancelled: isCancelled);
    var skipped = 0;
    var emitted = 0;
    for (final binding in matches) {
      if (isCancelled?.call() ?? false) break;
      if (skipped < offset) {
        skipped++;
        continue;
      }
      final aliasMap = {for (final e in _aliases.entries) e.key: binding[e.value]};
      yield GraphMatch(List<int>.unmodifiable(binding), Map.unmodifiable(aliasMap));
      emitted++;
      if (limit != null && emitted >= limit) break;
    }
  }

  /// Returns exact match count without allocating [GraphMatch] objects.
  int count(CorpusGraph g, {bool Function()? isCancelled}) {
    validate(g);
    if (_atoms.isEmpty) return 0;
    var total = 0;
    for (final _ in _execute(g, anchoredRoot: null, isCancelled: isCancelled)) {
      if (isCancelled?.call() ?? false) break;
      total++;
    }
    return total;
  }

  /// Exact in-engine frequency & optional 2D cross-tabulation over matches.
  ///
  /// [groupBy] (and optional [crossBy]) may be a feature name (e.g. `'typ'`,
  /// `'lemma'`, `'pos'`), `'@ref'` (passage reference), `'@section'` (top-level
  /// section), or `'@type'` (node type).
  GraphAggregation aggregate(
    CorpusGraph g, {
    required String groupBy,
    String? crossBy,
    int nodeIndex = 0,
    int? crossNodeIndex,
    bool Function()? isCancelled,
  }) {
    validate(g);
    if (nodeIndex < 0 || nodeIndex >= _atoms.length) {
      throw RangeError.range(nodeIndex, 0, _atoms.length - 1, 'nodeIndex');
    }
    final cIdx = crossNodeIndex ?? nodeIndex;
    if (crossBy != null && (cIdx < 0 || cIdx >= _atoms.length)) {
      throw RangeError.range(cIdx, 0, _atoms.length - 1, 'crossNodeIndex');
    }

    String keyOf(int node, String spec) {
      if (spec == '@type') return g.nodeType(node);
      if (spec == '@ref') return g.passageRefOf(node) ?? '(none)';
      if (spec == '@section') {
        final r = g.passageRefOf(node) ?? '';
        final dot = r.indexOf('.');
        return dot > 0 ? r.substring(0, dot) : (r.isEmpty ? '(none)' : r);
      }
      return g.featureValue(spec, node) ?? '(missing)';
    }

    var total = 0;
    final counts = <String, int>{};
    final matrix = crossBy == null ? null : <String, Map<String, int>>{};
    for (final binding in _execute(g, anchoredRoot: null, isCancelled: isCancelled)) {
      if (isCancelled?.call() ?? false) break;
      total++;
      final k1 = keyOf(binding[nodeIndex], groupBy);
      counts[k1] = (counts[k1] ?? 0) + 1;
      if (crossBy != null) {
        final k2 = keyOf(binding[cIdx], crossBy);
        final row = matrix![k1] ??= <String, int>{};
        row[k2] = (row[k2] ?? 0) + 1;
      }
    }
    return GraphAggregation(
      totalMatches: total,
      groupBy: groupBy,
      counts: counts,
      crossBy: crossBy,
      matrix: matrix,
    );
  }

  /// Cost-based backtracking join executor. When [anchoredRoot] is non-null,
  /// atom 0 is pre-bound to [anchoredRoot] (used for quantifier sub-queries).
  Iterable<List<int>> _execute(
    CorpusGraph g, {
    required int? anchoredRoot,
    bool Function()? isCancelled,
  }) sync* {
    final n = _atoms.length;
    // Estimate candidate sets and pick join order.
    final initialCands = List<List<int>?>.filled(n, null);
    final estCost = List<int>.filled(n, g.nodeCount);
    for (var i = 0; i < n; i++) {
      if (i == 0 && anchoredRoot != null) {
        if (!_atoms[0].matches(g, anchoredRoot)) return;
        initialCands[0] = [anchoredRoot];
        estCost[0] = 1;
        continue;
      }
      final narrow = _narrowCandidates(g, _atoms[i]);
      if (narrow != null) {
        if (narrow.isEmpty) return;
        initialCands[i] = narrow;
        estCost[i] = narrow.length;
      } else {
        estCost[i] = _atoms[i].type == '*' ? g.nodeCount : g.nodeCountOfType(_atoms[i].type);
        if (estCost[i] == 0) return;
      }
    }

    // Build greedy join order starting from cheapest atom (or 0 if anchored).
    final order = <int>[];
    final placed = <int>{};
    final first = anchoredRoot != null
        ? 0
        : () {
            var best = 0;
            for (var i = 1; i < n; i++) {
              if (estCost[i] < estCost[best]) best = i;
            }
            return best;
          }();
    order.add(first);
    placed.add(first);

    while (order.length < n) {
      int? best;
      var bestScore = 0;
      for (var i = 0; i < n; i++) {
        if (placed.contains(i)) continue;
        final hasNarrowRel = _relations.any(
          (r) =>
              r.isNarrowing &&
              ((r.fromAtom == i && placed.contains(r.toAtom)) ||
                  (r.toAtom == i && placed.contains(r.fromAtom))),
        );
        final score = hasNarrowRel ? estCost[i] ~/ 4 : estCost[i] + 100000;
        if (best == null || score < bestScore) {
          bestScore = score;
          best = i;
        }
      }
      order.add(best!);
      placed.add(best);
    }

    // Pre-group relations and quantifiers triggered as soon as all their atoms are bound.
    final stepRelations = List<List<_Relation>>.generate(n, (_) => []);
    final stepDriver = List<_Relation?>.filled(n, null);
    final stepQuants = List<List<_Quantifier>>.generate(n, (_) => []);
    final boundSoFar = <int>{};
    for (var step = 0; step < n; step++) {
      final atom = order[step];
      for (final r in _relations) {
        final connects =
            (r.fromAtom == atom && boundSoFar.contains(r.toAtom)) ||
            (r.toAtom == atom && boundSoFar.contains(r.fromAtom));
        if (connects) {
          stepRelations[step].add(r);
          if (r.isNarrowing) stepDriver[step] ??= r;
        }
      }
      boundSoFar.add(atom);
      for (final q in _quantifiers) {
        if (q.parentAtom == atom) stepQuants[step].add(q);
      }
    }

    final binding = List<int>.filled(n, -1);

    Iterable<List<int>> search(int step) sync* {
      if (isCancelled?.call() ?? false) return;
      if (step == n) {
        yield List<int>.of(binding);
        return;
      }
      final atomIdx = order[step];
      final atom = _atoms[atomIdx];
      Iterable<int> candidates;

      final driver = stepDriver[step];
      if (driver != null) {
        final boundIsFrom = driver.fromAtom != atomIdx;
        final boundNode = binding[boundIsFrom ? driver.fromAtom : driver.toAtom];
        final viaRel = driver.neighbors(
          g,
          boundNode,
          boundIsFrom: boundIsFrom,
          wantType: atom.type == '*' ? null : atom.type,
        );
        if (viaRel != null) {
          final pre = initialCands[atomIdx];
          if (pre != null && pre.length < viaRel.length) {
            final set = viaRel.toSet();
            candidates = pre.where(set.contains);
          } else {
            candidates = viaRel;
          }
        } else {
          candidates =
              initialCands[atomIdx] ??
              (atom.type == '*' ? Iterable<int>.generate(g.nodeCount) : g.nodesOfType(atom.type));
        }
      } else {
        candidates =
            initialCands[atomIdx] ??
            (atom.type == '*' ? Iterable<int>.generate(g.nodeCount) : g.nodesOfType(atom.type));
      }

      final rels = stepRelations[step];
      final quants = stepQuants[step];

      for (final cand in candidates) {
        if (isCancelled?.call() ?? false) return;
        if (!atom.matches(g, cand)) continue;
        binding[atomIdx] = cand;
        var ok = true;
        for (final r in rels) {
          if (!r.check(g, binding[r.fromAtom], binding[r.toAtom])) {
            ok = false;
            break;
          }
        }
        if (ok && quants.isNotEmpty) {
          for (final q in quants) {
            if (!_checkQuantifier(g, q, cand, isCancelled: isCancelled)) {
              ok = false;
              break;
            }
          }
        }
        if (ok) {
          yield* search(step + 1);
        }
      }
      binding[atomIdx] = -1;
    }

    yield* search(0);
  }

  static bool _checkQuantifier(
    CorpusGraph g,
    _Quantifier q,
    int parentNode, {
    bool Function()? isCancelled,
  }) {
    bool branchHits(GraphQuery branch, int root) =>
        branch._execute(g, anchoredRoot: root, isCancelled: isCancelled).isNotEmpty;
    switch (q.kind) {
      case _QuantKind.without:
        return !q.branches.any((b) => branchHits(b, parentNode));
      case _QuantKind.withExist:
      case _QuantKind.orBranch:
        return q.branches.any((b) => branchHits(b, parentNode));
      case _QuantKind.whereHave:
        final ant = q.antecedent!;
        for (final binding in ant._execute(g, anchoredRoot: parentNode, isCancelled: isCancelled)) {
          if (isCancelled?.call() ?? false) return false;
          final targetNode = binding[1];
          if (!q.branches.any((b) => branchHits(b, targetNode))) return false;
        }
        return true;
    }
  }

  static List<int>? _narrowCandidates(CorpusGraph g, _Atom atom) {
    List<int>? best;
    final wantType = atom.type == '*' ? null : atom.type;
    for (final p in atom.predicates) {
      if (p.feature == 'discontinuous') continue;
      if (p.op == _PredOp.eq && p.values.every((v) => !v.contains('*') && !v.contains('?'))) {
        final merged = <int>{
          for (final v in p.values) ...g.nodesWithFeature(p.feature, v, type: wantType),
        }.toList()..sort();
        if (best == null || merged.length < best.length) best = merged;
      } else if (p.op == _PredOp.folded &&
          p.values.every((v) => !v.contains('*') && !v.contains('?'))) {
        final merged = <int>{
          for (final v in p.values)
            ...g.nodesWithFeature(p.feature, v, type: wantType, folded: true),
        }.toList()..sort();
        if (best == null || merged.length < best.length) best = merged;
      }
    }
    return best;
  }
}

class _Line {
  const _Line(this.indent, this.text, this.lineNumber);
  final int indent;
  final String text;
  final int lineNumber;
}

class _GraphQueryParser {
  _GraphQueryParser(this.source);

  final String source;

  GraphQuery parse() {
    final rawLines = source.replaceAll('\r\n', '\n').split('\n');
    final lines = <_Line>[];
    for (var i = 0; i < rawLines.length; i++) {
      final raw = rawLines[i];
      final trimmed = raw.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
      var indent = 0;
      while (indent < raw.length && (raw[indent] == ' ' || raw[indent] == '\t')) {
        indent += raw[indent] == '\t' ? 2 : 1;
      }
      lines.add(_Line(indent, trimmed, i + 1));
    }
    if (lines.isEmpty) throw const FormatException('Empty structural graph query');
    return _parseBlock(lines, 0, lines.length, inheritedParentType: null);
  }

  GraphQuery _parseBlock(
    List<_Line> lines,
    int start,
    int end, {
    required String? inheritedParentType,
  }) {
    final atoms = <_Atom>[];
    final relations = <_Relation>[];
    final quantifiers = <_Quantifier>[];
    final aliases = <String, int>{};
    // Stack of (indent, atomIndex).
    final stack = <(int, int)>[];

    if (inheritedParentType != null) {
      atoms.add(_Atom(index: 0, type: inheritedParentType));
      stack.add((-1, 0));
    }

    var i = start;
    while (i < end) {
      final line = lines[i];
      final text = line.text;

      if (text == '/have/' || text == '/-/') {
        throw FormatException('Line ${line.lineNumber}: Unexpected "$text" outside quantifier');
      }

      // Quantifier blocks: /without/, /with/ (... /or/ ...), /or/ (... || ...), /where/ ... /have/ ... /-/
      if (text == '/without/' || text == '/with/' || text == '/or/' || text == '/where/') {
        while (stack.isNotEmpty && stack.last.$1 > line.indent) {
          stack.removeLast();
        }
        if (stack.isEmpty) {
          throw FormatException(
            'Line ${line.lineNumber}: "$text" must follow or be indented under a node',
          );
        }
        final parentAtom = stack.last.$2;
        final kind = switch (text) {
          '/without/' => _QuantKind.without,
          '/with/' => _QuantKind.withExist,
          '/where/' => _QuantKind.whereHave,
          _ => _QuantKind.orBranch,
        };
        // Find matching /-/ (nesting-aware across /without/, /with/, /where/, and standalone /or/).
        final openKinds = <_QuantKind>[kind];
        var closeIdx = -1;
        var haveIdx = -1;
        final splitIndices = <int>[];
        for (var j = i + 1; j < end; j++) {
          final t = lines[j].text;
          if (t == '/without/') {
            openKinds.add(_QuantKind.without);
          } else if (t == '/with/') {
            openKinds.add(_QuantKind.withExist);
          } else if (t == '/where/') {
            openKinds.add(_QuantKind.whereHave);
          } else if (t == '/have/') {
            if (openKinds.length == 1 && kind == _QuantKind.whereHave) {
              if (haveIdx >= 0) {
                throw FormatException(
                  'Line ${lines[j].lineNumber}: Duplicate "/have/" in /where/ quantifier',
                );
              }
              haveIdx = j;
            } else if (openKinds.last != _QuantKind.whereHave) {
              throw FormatException(
                'Line ${lines[j].lineNumber}: "/have/" requires a matching /where/ quantifier',
              );
            }
          } else if (t == '/or/') {
            if (openKinds.length == 1 &&
                (kind == _QuantKind.withExist ||
                    kind == _QuantKind.without ||
                    (kind == _QuantKind.whereHave && haveIdx >= 0))) {
              splitIndices.add(j);
            } else if (openKinds.last == _QuantKind.withExist ||
                openKinds.last == _QuantKind.without ||
                openKinds.last == _QuantKind.whereHave) {
              // Branch separator belonging to an inner /with/, /without/, or /where/.../have/.
            } else {
              openKinds.add(_QuantKind.orBranch);
            }
          } else if (t == '/-/') {
            openKinds.removeLast();
            if (openKinds.isEmpty) {
              closeIdx = j;
              break;
            }
          } else if (openKinds.length == 1 &&
              (kind == _QuantKind.orBranch || kind == _QuantKind.withExist) &&
              t == '||') {
            splitIndices.add(j);
          }
        }
        if (closeIdx < 0) {
          throw FormatException(
            'Line ${line.lineNumber}: Unclosed quantifier "$text" (missing /-/)',
          );
        }
        if (kind == _QuantKind.whereHave) {
          if (haveIdx < 0) {
            throw FormatException(
              'Line ${line.lineNumber}: /where/ quantifier is missing "/have/" before /-/',
            );
          }
          final ant = _parseBlock(
            lines,
            i + 1,
            haveIdx,
            inheritedParentType: atoms[parentAtom].type,
          );
          if (ant.atomCount < 2) {
            throw FormatException(
              'Line ${line.lineNumber}: /where/ antecedent must declare at least one node',
            );
          }
          final targetType = ant._atoms[1].type;
          final branches = <GraphQuery>[];
          var segStart = haveIdx + 1;
          for (final sp in [...splitIndices, closeIdx]) {
            branches.add(_parseBlock(lines, segStart, sp, inheritedParentType: targetType));
            segStart = sp + 1;
          }
          quantifiers.add(
            _Quantifier(parentAtom: parentAtom, kind: kind, antecedent: ant, branches: branches),
          );
        } else {
          final branches = <GraphQuery>[];
          var segStart = i + 1;
          for (final sp in [...splitIndices, closeIdx]) {
            branches.add(
              _parseBlock(lines, segStart, sp, inheritedParentType: atoms[parentAtom].type),
            );
            segStart = sp + 1;
          }
          quantifiers.add(_Quantifier(parentAtom: parentAtom, kind: kind, branches: branches));
        }
        i = closeIdx + 1;
        continue;
      }

      // Check standalone relation line between two aliases: `a <rel> b`.
      final standaloneRel = _tryParseStandaloneRelation(text, aliases);
      if (standaloneRel != null) {
        relations.add(standaloneRel);
        i++;
        continue;
      }

      // Otherwise it is a node line, optionally prefixed with an explicit relation to its parent:
      // e.g. `-mother> clause typ=NmCl` or `<< word pos=verb` or `c:clause typ=WayX`.
      while (stack.isNotEmpty && stack.last.$1 >= line.indent) {
        stack.removeLast();
      }
      final parentAtom = stack.isEmpty ? null : stack.last.$2;

      final tokens = _tokenizeLine(text, line.lineNumber);
      if (tokens.isEmpty) {
        i++;
        continue;
      }
      var cursor = 0;
      _ParsedRel? prefixRel;
      if (_tryParseRelOp(tokens.first) case final op?) {
        if (parentAtom == null) {
          throw FormatException(
            'Line ${line.lineNumber}: Leading relation "${tokens.first}" requires a parent node',
          );
        }
        prefixRel = op;
        cursor++;
      }
      if (cursor >= tokens.length) {
        throw FormatException('Line ${line.lineNumber}: Expected node type after relation');
      }

      // Optional `alias:type` prefix.
      var typeToken = tokens[cursor++];
      String? alias;
      final colon = typeToken.indexOf(':');
      if (colon > 0 && colon < typeToken.length - 1) {
        alias = typeToken.substring(0, colon);
        typeToken = typeToken.substring(colon + 1);
      }

      final preds = <_FeaturePred>[];
      for (var t = cursor; t < tokens.length; t++) {
        preds.add(_parsePredicate(tokens[t], line.lineNumber));
      }

      final atomIdx = atoms.length;
      atoms.add(_Atom(index: atomIdx, type: typeToken, alias: alias, predicates: preds));
      if (alias != null) aliases[alias] = atomIdx;

      if (parentAtom != null) {
        if (prefixRel != null) {
          relations.add(
            _Relation(
              fromAtom: parentAtom,
              toAtom: atomIdx,
              kind: prefixRel.kind,
              edgeName: prefixRel.edgeName,
              edgeValues: prefixRel.edgeValues,
              minHops: prefixRel.minHops,
              maxHops: prefixRel.maxHops,
              distance: prefixRel.distance,
              leftFeature: prefixRel.leftFeature,
              rightFeature: prefixRel.rightFeature,
            ),
          );
        } else {
          // Default indentation relation is Text-Fabric containment `[[`.
          relations.add(_Relation(fromAtom: parentAtom, toAtom: atomIdx, kind: _RelKind.embeds));
        }
      }
      stack.add((line.indent, atomIdx));
      i++;
    }

    return GraphQuery._(source, atoms, relations, quantifiers, aliases);
  }

  _Relation? _tryParseStandaloneRelation(String text, Map<String, int> aliases) {
    final parts = text.split(RegExp(r'\s+'));
    if (parts.length != 3) return null;
    final from = aliases[parts[0]];
    final to = aliases[parts[2]];
    if (from == null || to == null) return null;
    final op = _tryParseRelOp(parts[1]);
    if (op == null) return null;
    return _Relation(
      fromAtom: from,
      toAtom: to,
      kind: op.kind,
      edgeName: op.edgeName,
      edgeValues: op.edgeValues,
      minHops: op.minHops,
      maxHops: op.maxHops,
      distance: op.distance,
      leftFeature: op.leftFeature,
      rightFeature: op.rightFeature,
    );
  }

  _ParsedRel? _tryParseRelOp(String token) {
    final simple = switch (token) {
      '[[' => _RelKind.embeds,
      ']]' => _RelKind.embeddedIn,
      '&&' => _RelKind.overlaps,
      '<>' => _RelKind.crosses,
      '==' => _RelKind.sameSlots,
      '||' => _RelKind.disjoint,
      '<:' => _RelKind.adjacentBefore,
      ':>' => _RelKind.adjacentAfter,
      '<<' => _RelKind.precedes,
      '>>' => _RelKind.follows,
      '=:' => _RelKind.sameStart,
      ':=' => _RelKind.sameEnd,
      '::' => _RelKind.sameBounds,
      '#' || '!=' => _RelKind.distinct,
      _ => null,
    };
    if (simple != null) return _ParsedRel(simple);

    // k-near spatial relations: `<k:`, `:k>`, `=k:`, `:k=`, `:k:`
    if (RegExp(r'^<(\d+):$').firstMatch(token) case final m?) {
      return _ParsedRel(_RelKind.adjacentBefore, distance: int.parse(m[1]!));
    }
    if (RegExp(r'^:(\d+)>$').firstMatch(token) case final m?) {
      return _ParsedRel(_RelKind.adjacentAfter, distance: int.parse(m[1]!));
    }
    if (RegExp(r'^=(\d+):$').firstMatch(token) case final m?) {
      return _ParsedRel(_RelKind.sameStart, distance: int.parse(m[1]!));
    }
    if (RegExp(r'^:(\d+)=$').firstMatch(token) case final m?) {
      return _ParsedRel(_RelKind.sameEnd, distance: int.parse(m[1]!));
    }
    if (RegExp(r'^:(\d+):$').firstMatch(token) case final m?) {
      return _ParsedRel(_RelKind.sameBounds, distance: int.parse(m[1]!));
    }

    // Outgoing edge: `-edge>`, `-edge[v1|v2]>`, `-edge*1..3>`, `-edge[v]*1..3>`
    final outMatch = RegExp(
      r'^-([A-Za-z0-9_.:-]+)(?:\[([^\]]+)\])?(?:\*(\d+)(?:\.\.(\d+))?)?>$',
    ).firstMatch(token);
    if (outMatch != null) {
      final minH = outMatch[3] == null ? 1 : int.parse(outMatch[3]!);
      final maxH = outMatch[4] == null ? (outMatch[3] == null ? 1 : minH) : int.parse(outMatch[4]!);
      return _ParsedRel(
        _RelKind.edgeOut,
        edgeName: outMatch[1],
        edgeValues: outMatch[2] == null ? const [] : outMatch[2]!.split('|'),
        minHops: minH,
        maxHops: maxH,
      );
    }

    // Incoming edge: `<edge-`, `<edge[v1|v2]-`, `<edge*1..3-`
    final inMatch = RegExp(
      r'^<([A-Za-z0-9_.:-]+)(?:\[([^\]]+)\])?(?:\*(\d+)(?:\.\.(\d+))?)?-$',
    ).firstMatch(token);
    if (inMatch != null) {
      final minH = inMatch[3] == null ? 1 : int.parse(inMatch[3]!);
      final maxH = inMatch[4] == null ? (inMatch[3] == null ? 1 : minH) : int.parse(inMatch[4]!);
      return _ParsedRel(
        _RelKind.edgeIn,
        edgeName: inMatch[1],
        edgeValues: inMatch[2] == null ? const [] : inMatch[2]!.split('|'),
        minHops: minH,
        maxHops: maxH,
      );
    }

    // Bidirectional / undirected edge: `<edge>`, `<edge[v1|v2]>`, `<edge*1..3>`
    final bothMatch = RegExp(
      r'^<([A-Za-z0-9_.:-]+)(?:\[([^\]]+)\])?(?:\*(\d+)(?:\.\.(\d+))?)?>$',
    ).firstMatch(token);
    if (bothMatch != null) {
      final minH = bothMatch[3] == null ? 1 : int.parse(bothMatch[3]!);
      final maxH = bothMatch[4] == null
          ? (bothMatch[3] == null ? 1 : minH)
          : int.parse(bothMatch[4]!);
      return _ParsedRel(
        _RelKind.edgeBoth,
        edgeName: bothMatch[1],
        edgeValues: bothMatch[2] == null ? const [] : bothMatch[2]!.split('|'),
        minHops: minH,
        maxHops: maxH,
      );
    }

    // Cross-node feature comparisons (Text-Fabric `.f.`, `.f1=f2.`, `.f1!=f2.`, `.f#.`, `.f1<f2.`):
    final sameFeat = RegExp(r'^\.([A-Za-z0-9_:-]+)\.$').firstMatch(token);
    if (sameFeat != null) {
      final f = sameFeat[1]!;
      return _ParsedRel(_RelKind.featEq, leftFeature: f, rightFeature: f);
    }
    final cmpFeat = RegExp(
      r'^\.([A-Za-z0-9_:-]+)(!=|#|<=|>=|=|<|>)([A-Za-z0-9_:-]*)\.$',
    ).firstMatch(token);
    if (cmpFeat != null) {
      final left = cmpFeat[1]!;
      final opStr = cmpFeat[2]!;
      final right = cmpFeat[3]!.isEmpty ? left : cmpFeat[3]!;
      final kind = switch (opStr) {
        '=' => _RelKind.featEq,
        '!=' || '#' => _RelKind.featNeq,
        '<' => _RelKind.featLt,
        '<=' => _RelKind.featLte,
        '>' => _RelKind.featGt,
        '>=' => _RelKind.featGte,
        _ => null,
      };
      if (kind != null) {
        return _ParsedRel(kind, leftFeature: left, rightFeature: right);
      }
    }
    return null;
  }

  List<String> _tokenizeLine(String text, int lineNo) {
    final out = <String>[];
    final buf = StringBuffer();
    String? quote;
    var inRegex = false;
    for (var i = 0; i < text.length; i++) {
      final c = text[i];
      if (quote != null) {
        if (c == r'\' && i + 1 < text.length) {
          buf.write(text[++i]);
        } else if (c == quote) {
          quote = null;
        } else {
          buf.write(c);
        }
        continue;
      }
      if (inRegex) {
        buf.write(c);
        if (c == '/' && (i == 0 || text[i - 1] != r'\')) inRegex = false;
        continue;
      }
      if (c == '"' || c == "'") {
        quote = c;
        continue;
      }
      if (c == '/' && buf.toString().endsWith('~')) {
        inRegex = true;
        buf.write(c);
        continue;
      }
      if (c == ' ' || c == '\t') {
        if (buf.isNotEmpty) {
          out.add(buf.toString());
          buf.clear();
        }
      } else {
        buf.write(c);
      }
    }
    if (quote != null) throw FormatException('Line $lineNo: Unterminated quote');
    if (buf.isNotEmpty) out.add(buf.toString());
    return out;
  }

  _FeaturePred _parsePredicate(String token, int lineNo) {
    // Presence / absence shorthands: `!feat`, `feat/`, `feat*`
    if (token.startsWith('!') && token.length > 1) {
      return _FeaturePred(token.substring(1), _PredOp.absent);
    }
    if (token.endsWith('/') && !token.contains('~/') && token.length > 1) {
      return _FeaturePred(token.substring(0, token.length - 1), _PredOp.absent);
    }
    if (token.endsWith('*') && !token.contains('=') && !token.contains('~') && token.length > 1) {
      return _FeaturePred(token.substring(0, token.length - 1), _PredOp.present);
    }

    // Regex: `feat~/pattern/`
    final regexIdx = token.indexOf('~/');
    if (regexIdx > 0 && token.endsWith('/') && token.length > regexIdx + 2) {
      final feat = token.substring(0, regexIdx);
      final pat = token.substring(regexIdx + 2, token.length - 1);
      return _FeaturePred(feat, _PredOp.regex, regex: RegExp(pat));
    }

    // Multi-char operators: `!=`, `>=`, `<=`
    for (final (opStr, op) in const [
      ('!=', _PredOp.neq),
      ('>=', _PredOp.gte),
      ('<=', _PredOp.lte),
    ]) {
      final idx = token.indexOf(opStr);
      if (idx > 0) {
        final feat = token.substring(0, idx);
        final rhs = token.substring(idx + opStr.length);
        if (op == _PredOp.neq) {
          return _FeaturePred(feat, op, values: rhs.split('|'));
        }
        final iv = int.tryParse(rhs);
        if (iv == null) {
          throw FormatException('Line $lineNo: Expected integer after "$opStr" in "$token"');
        }
        return _FeaturePred(feat, op, intA: iv);
      }
    }

    // Single-char operators: `=`, `~`, `>`, `<`
    final eq = token.indexOf('=');
    final tilde = token.indexOf('~');
    final gt = token.indexOf('>');
    final lt = token.indexOf('<');
    final candidates = [
      if (eq > 0) (eq, '='),
      if (tilde > 0) (tilde, '~'),
      if (gt > 0) (gt, '>'),
      if (lt > 0) (lt, '<'),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    if (candidates.isEmpty) {
      throw FormatException('Line $lineNo: Invalid feature predicate "$token"');
    }
    final (idx, opStr) = candidates.first;
    final feat = token.substring(0, idx);
    final rhs = token.substring(idx + 1);
    switch (opStr) {
      case '=':
        final rangeMatch = RegExp(r'^(-?\d+)\.\.(-?\d+)$').firstMatch(rhs);
        if (rangeMatch != null) {
          return _FeaturePred(
            feat,
            _PredOp.range,
            intA: int.parse(rangeMatch[1]!),
            intB: int.parse(rangeMatch[2]!),
          );
        }
        return _FeaturePred(feat, _PredOp.eq, values: rhs.split('|'));
      case '~':
        return _FeaturePred(feat, _PredOp.folded, values: rhs.split('|'));
      case '>':
        final iv = int.tryParse(rhs);
        if (iv == null) throw FormatException('Line $lineNo: Expected integer in "$token"');
        return _FeaturePred(feat, _PredOp.gt, intA: iv);
      case '<':
        final iv = int.tryParse(rhs);
        if (iv == null) throw FormatException('Line $lineNo: Expected integer in "$token"');
        return _FeaturePred(feat, _PredOp.lt, intA: iv);
      default:
        throw FormatException('Line $lineNo: Unsupported predicate "$token"');
    }
  }
}

class _ParsedRel {
  const _ParsedRel(
    this.kind, {
    this.edgeName,
    this.edgeValues = const [],
    this.minHops = 1,
    this.maxHops = 1,
    this.distance = 0,
    this.leftFeature,
    this.rightFeature,
  });

  final _RelKind kind;
  final String? edgeName;
  final List<String> edgeValues;
  final int minHops;
  final int maxHops;
  final int distance;
  final String? leftFeature;
  final String? rightFeature;
}
