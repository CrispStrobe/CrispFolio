/// Read-only suggestions between two installed texts.
library;

import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';
import 'package:folio_translate/folio_translate.dart';
import '../division_alignment.dart';
import 'meaning.dart';
import 'models.dart';

typedef ParallelPreview = ({int passage, int token, String text});
typedef ParallelSuggestions = ({String method, List<ParallelPreview> choices});

// Leaf headings delimit chapters even when their parent paths differ.
List<(int, int)> _chapters(Pack p) {
  final heads = <int>[];
  var depth = 0;
  for (var i = 0; i < p.passageCount; i++) {
    final ref = p.refs[i];
    if (!ref.endsWith('.head1')) continue;
    final level = '.'.allMatches(ref).length;
    if (level < depth) continue;
    if (level > depth) {
      depth = level;
      heads.clear();
    }
    heads.add(i);
  }
  return [
    for (final (i, start) in heads.indexed)
      (start, i + 1 < heads.length ? heads[i + 1] : p.passageCount),
  ];
}

Plan? _chaptersPlan(Pack a, Pack b) {
  final x = _chapters(a), y = _chapters(b);
  if (x.length < 4 || y.length < 4) return null;
  List<int> sizes(Pack p, List<(int, int)> blocks) => [
    for (final (start, end) in blocks) p.end(end - 1) - p.start(start),
  ];
  final left = sizes(a, x), right = sizes(b, y);
  var plan = divisionPlan(left, right);
  var skipA = 0, skipB = 0;
  // A translation may omit an introductory chapter. Require a close fit.
  if (plan == null && (x.length - y.length).abs() == 1) {
    skipA = x.length > y.length ? 1 : 0;
    skipB = 1 - skipA;
    plan = divisionPlan(left.sublist(skipA), right.sublist(skipB));
    if (plan == null || plan.distance > .03) return null;
  }
  if (plan == null) return null;
  return (
    method: plan.method,
    distance: plan.distance,
    blocks: [
      for (final p in plan.blocks)
        (
          a: x[p.a + skipA].$1,
          b: x[p.b + skipA - 1].$2,
          c: y[p.c + skipB].$1,
          d: y[p.d + skipB - 1].$2,
        ),
    ],
  );
}

String _preview(Pack p, int passage, int token) {
  final start = math.max(p.start(passage), token - 22), end = math.min(p.end(passage), token + 23);
  return p.text(start, end).trim();
}

/// No reference equality is assumed. The preview points into the original pack.
ParallelSuggestions suggestParallel(Pack source, int passage, Pack target) {
  const none = (method: 'none', choices: <ParallelPreview>[]);
  if (passage < 0 ||
      passage >= source.passageCount ||
      source.end(passage) <= source.start(passage) ||
      target.tokenCount == 0) {
    return none;
  }
  final token = (source.start(passage) + source.end(passage)) / 2;
  final plan =
      divisionPlan(passageSizes(source), passageSizes(target)) ?? _chaptersPlan(source, target);
  var x = 0, y = 0, end = source.tokenCount, stop = target.tokenCount;
  var first = 0, last = target.passageCount;
  var method = 'position';
  if (plan != null) {
    final index = plan.blocks.indexWhere((p) => p.a <= passage && passage < p.b);
    if (index < 0) return none;
    final p = plan.blocks[index];
    first = p.c;
    last = p.d;
    x = source.start(p.a);
    y = target.start(p.c);
    end = source.end(p.b - 1);
    stop = target.end(p.d - 1);
    method = 'structure';
    if (source.tokenCount <= 150000 && target.tokenCount <= 150000) {
      for (final (u, v) in landmarks(source, target, plan)[index]) {
        if (u <= x || v <= y) continue;
        method = 'lexical';
        if (u > token) {
          end = u;
          stop = v;
          break;
        }
        x = u;
        y = v;
      }
    }
  }
  final estimate = math.min(stop - 1, y + ((token - x) * (stop - y) / (end - x)).round());
  final center = target.passageOf(estimate);
  final choices = <ParallelPreview>[];
  for (final delta in [0, -1, 1, -2, 2]) {
    final i = center + delta;
    if (i < first || i >= last || target.end(i) <= target.start(i)) continue;
    if (i != center && target.refs[i].contains('.head')) continue;
    final at = i == center ? estimate : (target.start(i) + target.end(i)) ~/ 2;
    choices.add((passage: i, token: at, text: _preview(target, i, at)));
  }
  if (choices.length == 1 && target.end(center) - target.start(center) > 90) {
    for (final delta in [-45, 45, -90, 90]) {
      final at = estimate + delta;
      if (at < target.start(center) || at >= target.end(center)) continue;
      choices.add((passage: center, token: at, text: _preview(target, center, at)));
    }
  }
  return (method: method, choices: choices);
}

/// Rerank only the small preview set, keeping the positional result available.
Future<List<ParallelPreview>> rankParallel(
  Pack source,
  int passage,
  List<ParallelPreview> choices,
  Encoder encoder,
  MeaningSearchModel model,
) async {
  if (choices.length < 2) return choices;
  final query = _preview(source, passage, (source.start(passage) + source.end(passage)) ~/ 2);
  final input = [query, for (final c in choices) c.text];
  final vectors = await encoder.encode([for (final s in input) forModel(model, s)]).toList();
  if (vectors.length != input.length ||
      vectors.first.isEmpty ||
      vectors.any((v) => v.length != vectors.first.length || v.any((x) => !x.isFinite))) {
    throw const FormatException('Invalid embedding batch');
  }
  double score(int i) {
    var dot = 0.0;
    for (var k = 0; k < vectors.first.length; k++) {
      dot += vectors.first[k] * vectors[i + 1][k];
    }
    return dot;
  }

  final scores = [for (var i = 0; i < choices.length; i++) score(i)];
  final order = List.generate(choices.length, (i) => i)
    ..sort((i, j) {
      final cmp = scores[j].compareTo(scores[i]);
      return cmp != 0 ? cmp : i.compareTo(j);
    });
  return [for (final i in order) choices[i]];
}
