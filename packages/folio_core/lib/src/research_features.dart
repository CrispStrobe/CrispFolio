import 'dart:math' as math;
import 'dart:typed_data';

import 'lexical_exclusions.dart';
import 'pack.dart';
import 'query.dart';
import 'textometry.dart';

const _layers = ['surface', 'lemma', 'pos', 'xpos', 'relation', 'morph'];
final _attribute = RegExp(r'^morph:[A-Za-z][A-Za-z0-9]*(?:\[[a-z0-9]+\])?$');

/// Treat multiple slices of the same pack as a union, even if they overlap.
/// The common case of an entire pack needs no materialized token list.
Iterable<(Pack, Iterable<int>)> _selections(Subcorpus corpus) sync* {
  final groups = <String, List<SubcorpusSlice>>{};
  for (final slice in corpus.slices) {
    groups.putIfAbsent(slice.pack.info.id, () => []).add(slice);
  }
  for (final slices in groups.values) {
    final pack = slices.first.pack;
    if (slices.any((s) => !identical(s.pack, pack))) {
      throw FormatException('Different packs share id ${pack.info.id}');
    }
    bool whole(SubcorpusSlice s) =>
        s.part == null && s.structureSelector == null && s.graphSelector == null;
    if (slices.any(whole)) {
      yield (pack, Iterable<int>.generate(pack.tokenCount));
    } else if (slices.length == 1) {
      yield (pack, slices.single.tokens());
    } else {
      final mask = Uint8List(pack.tokenCount);
      for (final slice in slices) {
        for (final t in slice.tokens()) {
          mask[t] = 1;
        }
      }
      yield (pack, Iterable<int>.generate(mask.length).where((t) => mask[t] == 1));
    }
  }
}

Map<String, Object?> _totals(int tokens, int observed, [String prefix = '']) => {
  '${prefix}tokens': tokens,
  '${prefix}observed': observed,
  '${prefix}missing': tokens - observed,
  '${prefix}coverage': tokens == 0 ? null : observed / tokens,
};

/// Completeness of each stored layer on the selected tokens of each pack.
/// In the UD representation a root has an empty head and an explicit root relation.
/// A populated field measures presence. It gives no evidence of accuracy.
List<Map<String, Object?>> researchCoverage(Subcorpus target) {
  final rows = <Map<String, Object?>>[];
  for (final (pack, tokens) in _selections(target)) {
    final total = tokens.length;
    final relation = pack.layer('relation');
    for (final name in const [..._layers, 'head']) {
      final column = pack.layer(name == 'surface' ? 'text' : name);
      var observed = 0;
      if (column != null || (name == 'head' && relation != null)) {
        for (final t in tokens) {
          final value = column?.value(t) ?? '';
          if (value.isNotEmpty || (name == 'head' && relation?.value(t) == 'root')) {
            observed++;
          }
        }
      }
      rows.add({
        'pack': pack.info.id,
        'layer': name,
        'available': column != null || observed > 0,
        ..._totals(total, observed),
      });
    }
  }
  return rows;
}

// Keep a multi-valued UD feature (e.g. Case=Acc,Nom) as one category so that
// the sum of the frequencies is always the number of observed tokens.
String Function(int) _reader(Pack pack, String layer) {
  if (!layer.startsWith('morph:')) {
    final column = pack.layer(layer == 'surface' ? 'text' : layer);
    return (t) => column?.value(t) ?? '';
  }
  final morph = pack.layer('morph');
  if (morph == null) return (_) => '';
  final prefix = '${layer.substring(6)}=';
  final cache = <int, String>{};
  return (t) => cache.putIfAbsent(morph.id(t), () {
    for (final item in morph.value(t).split('|')) {
      if (item.startsWith(prefix)) return item.substring(prefix.length);
    }
    return '';
  });
}

void _checkLayer(String layer) {
  if (!_layers.contains(layer) && !_attribute.hasMatch(layer)) {
    throw FormatException('Choose ${_layers.join(', ')}, or morph:Feature (e.g. morph:Voice)');
  }
}

/// Show exactly the category counted by [researchFeatures]. A normal query
/// may expand a morphology value or reject a pack with a missing layer.
List<Map<String, Object?>> researchFeatureExamples(
  Subcorpus target, {
  required String layer,
  required String value,
  int window = 5,
  int limit = 100,
}) {
  _checkLayer(layer);
  if (value.isEmpty) throw const FormatException('Choose an observed feature value');
  final lines = <KwicLine>[];
  var total = 0;
  for (final (pack, tokens) in _selections(target)) {
    final read = _reader(pack, layer);
    final hits = <Hit>[];
    for (final t in tokens) {
      if (read(t) != value) continue;
      total++;
      if (limit > 0 && total > limit) continue;
      final passage = pack.passageOf(t);
      if (hits.isEmpty || hits.last.passage != passage) {
        hits.add((passage: passage, spans: <Span>[]));
      }
      hits.last.spans.add((start: t, end: t + 1));
    }
    if (hits.isEmpty) continue;
    final result = kwicFromHits(pack, hits, window: window, sortBy: KwicSortKey.document, limit: 0);
    lines.addAll(result.lines);
  }
  return [
    for (final line in lines) {...line.toJson(), 'total_hits': total},
  ];
}

class _Counts {
  final values = <String, int>{};
  int tokens = 0;
  int observed = 0;

  void add(String value) {
    tokens++;
    if (value.isEmpty) return;
    observed++;
    values[value] = (values[value] ?? 0) + 1;
  }

  double? rate(int count) => observed == 0 ? null : count * 10000.0 / observed;
}

/// One row per observed value per unit, preserving pack order and document order.
/// [layer] is surface (literal text), lemma, pos, xpos, relation, morph (entire
/// bundle) or an exact UD attribute such as morph:Voice. Rates are per 10,000
/// tokens with that value layer populated. A unit with no observations has one
/// row with a null value and rate, distinguishing it from an observed zero.
///
/// With [reference], pool each side, include terms unique to either side, and
/// rank by absolute signed G². Compare only observed tokens on each side.
List<Map<String, Object?>> researchFeatures(
  Subcorpus target, {
  required String layer,
  required String unit,
  Subcorpus? reference,
  List<String> excludeTerms = const [],
}) {
  _checkLayer(layer);
  if (excludeTerms.isNotEmpty && !const {'surface', 'lemma'}.contains(layer)) {
    throw const FormatException('Lexical exclusions require surface or lemma features');
  }
  if (!const {'pack', 'part', 'passage'}.contains(unit)) {
    throw const FormatException('Choose pack, part or passage as the feature unit');
  }
  if (reference != null) {
    if (unit != 'pack') {
      throw const FormatException('A pooled reference comparison requires unit pack');
    }
    return _compare(target, reference, layer, excludeTerms);
  }

  final rows = <Map<String, Object?>>[];
  for (final (pack, tokens) in _selections(target)) {
    final read = _reader(pack, layer);
    final exclusions = LexicalExclusions(excludeTerms, pack.info.language);
    final groups = <String, _Counts>{};
    var counts = _Counts();
    if (unit == 'pack') groups[pack.info.id] = counts;
    var end = 0;
    for (final t in tokens) {
      if (unit != 'pack' && t >= end) {
        final p = pack.passageOf(t);
        end = pack.end(p);
        final ref = unit == 'passage' ? pack.refs[p] : pack.partOf(p);
        counts = groups.putIfAbsent(ref, _Counts.new);
      }
      counts.add(read(t));
    }
    for (final entry in groups.entries) {
      final c = entry.value;
      final sorted = c.values.entries.toList()
        ..sort((a, b) {
          final order = b.value.compareTo(a.value);
          return order != 0 ? order : a.key.compareTo(b.key);
        });
      final totals = _totals(c.tokens, c.observed);
      void emit(String? value, int count) {
        rows.add({
          'pack': pack.info.id,
          'unit': unit,
          'ref': entry.key,
          'layer': layer,
          'value': value,
          'count': count,
          'per_10k': c.rate(count),
          ...totals,
        });
      }

      if (sorted.isEmpty) emit(null, 0);
      for (final item in sorted) {
        if (!exclusions.matches(item.key)) emit(item.key, item.value);
      }
    }
  }
  return rows;
}

// Full 2x2 log-likelihood ratio for [value, other] by [target, reference].
// The sign indicates the direction of the difference in observed proportions.
double _signedG2(int a, int n, int b, int m) {
  if (a / n == b / m) return 0.0;
  double cell(int count, int row, int column) {
    if (count == 0) return 0.0;
    final expected = row.toDouble() * column / (n + m);
    return count * math.log(count / expected);
  }

  final hits = a + b;
  final rest = n + m - hits;
  final g = cell(a, n, hits) + cell(b, m, hits) + cell(n - a, n, rest) + cell(m - b, m, rest);
  return (a / n > b / m ? 2.0 : -2.0) * math.max(0.0, g);
}

double _logRatio(int a, int n, int b, int m) {
  // When either rate is zero, add 0.5 to all four cells for the effect size only.
  final k = a == 0 || b == 0 ? 0.5 : 0.0;
  return math.log(((a + k) / (n + 2 * k)) / ((b + k) / (m + 2 * k))) / math.ln2;
}

List<Map<String, Object?>> _compare(
  Subcorpus target,
  Subcorpus reference,
  String layer,
  List<String> excludeTerms,
) {
  final exclusions = LexicalExclusions.forLanguages(excludeTerms, [
    for (final slice in [...target.slices, ...reference.slices]) slice.pack.info.language,
  ]);
  (String, _Counts) pool(Subcorpus corpus) {
    final ids = <String>[];
    final counts = _Counts();
    for (final (pack, tokens) in _selections(corpus)) {
      ids.add(pack.info.id);
      final read = _reader(pack, layer);
      for (final t in tokens) {
        counts.add(read(t));
      }
    }
    return (ids.join(','), counts);
  }

  final (ids, left) = pool(target);
  final (refIds, right) = pool(reference);
  final n = left.observed, m = right.observed;
  final valid = n > 0 && m > 0;
  final totals = _totals(left.tokens, n);
  final refTotals = _totals(right.tokens, m, 'reference_');
  final values = <String?>{...left.values.keys, ...right.values.keys};
  if (values.isEmpty) values.add(null);
  final rows = <Map<String, Object?>>[];
  for (final value in values) {
    if (value != null && exclusions.matches(value)) continue;
    final a = left.values[value] ?? 0;
    final b = right.values[value] ?? 0;
    rows.add({
      'pack': ids,
      'unit': 'pack',
      'ref': ids,
      'layer': layer,
      'value': value,
      'count': a,
      'per_10k': left.rate(a),
      ...totals,
      'reference_pack': refIds,
      'reference_count': b,
      'reference_per_10k': right.rate(b),
      ...refTotals,
      'signed_g2': valid ? _signedG2(a, n, b, m) : null,
      'log2_ratio': valid ? _logRatio(a, n, b, m) : null,
    });
  }
  rows.sort((a, b) {
    final x = (a['signed_g2'] as double?)?.abs() ?? 0.0;
    final y = (b['signed_g2'] as double?)?.abs() ?? 0.0;
    final order = y.compareTo(x);
    if (order != 0) return order;
    return (a['value'] as String? ?? '').compareTo(b['value'] as String? ?? '');
  });
  return rows;
}
