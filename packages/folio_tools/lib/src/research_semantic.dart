import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'library.dart';
import 'meaning.dart';

/// Retrieve candidate parallels from existing offline directions. Each target
/// passage queries the best piece of each source passage. The cosine measures
/// similarity after centring each edition, not the probability of borrowing.
///
/// [offset] and [count] refer to original passages, including the passages of
/// fewer than three tokens that MeaningIndex skips. Keep at most [neighbors]
/// candidates per target passage across all sources, then apply the target
/// marking filter and the overall [limit].
Future<List<Map<String, Object?>>> researchSemantic(
  Library library,
  Pack target,
  List<Pack> sources, {
  required String model,
  required int offset,
  required int count,
  required int neighbors,
  required double minCosine,
  required int limit,
  required String marking,
}) async {
  if (library is! MeaningLibrary) throw UserError('Search by meaning is not available here');
  if (offset < 0 || offset >= target.passageCount || count < 1 || count > 1000) {
    throw UserError('Choose a starting passage in the target (zero-based) and count 1–1000');
  }
  if (neighbors < 1 || neighbors > 50 || limit < 1) {
    throw UserError('Choose 1–50 neighbors and a positive result limit');
  }
  if (!minCosine.isFinite || minCosine < 0 || minCosine > 1) {
    throw UserError('Choose a minimum cosine from 0 to 1');
  }
  final distinct = {
    for (final p in sources)
      if (p.info.id != target.info.id) p.info.id: p,
  };
  if (distinct.isEmpty) throw UserError('Choose at least one source distinct from the target');

  final clock = Stopwatch()..start();
  Future<void> yieldIfBusy() async {
    if (clock.elapsedMilliseconds < 25) return;
    await Future<void>.delayed(Duration.zero);
    clock.reset();
  }

  final own = await _prepared(library, target, model);
  final queries = <int, Float32List>{};
  for (var p = offset; p < offset + count && p < target.passageCount; p++) {
    final direction = own.direction(target.start(p), target.end(p));
    if (direction != null && direction.any((x) => x != 0)) queries[p] = direction;
    await yieldIfBusy();
  }
  if (queries.isEmpty) {
    throw UserError('No usable directions here. Choose passages of at least three tokens.');
  }

  // Open one source index at a time. Never load a model, download or prepare
  // directions here. Keep the top k after each source to bound result memory.
  final best = <int, List<ReuseMatch>>{};
  final snippets = <int, String>{};
  for (final source in distinct.values) {
    final index = await _prepared(library, source, model);
    if (index.mean.length != own.mean.length) {
      throw UserError('Different vector dimensions for ${source.info.id} and ${target.info.id}');
    }
    for (final MapEntry(key: p, value: direction) in queries.entries) {
      final hits = index.nearest(direction, limit: neighbors);
      final kept = best[p] ??= [];
      final start = target.start(p), end = target.end(p);
      for (final hit in hits) {
        if (hit.score < minCosine) break;
        kept.add(
          ReuseMatch(
            sourceId: source.info.id,
            targetId: target.info.id,
            sourceStart: hit.start,
            sourceEnd: hit.end,
            targetStart: start,
            targetEnd: end,
            sourceRef: source.refs[hit.passage],
            targetRef: target.refs[p],
            sourceText: source.text(hit.start, hit.end),
            targetText: snippets[p] ??= target.text(start, end),
            score: hit.score,
            identity: 0,
            alignedTokens: 0,
            tier: 'paraphrase',
          ),
        );
      }
      if (kept.length > neighbors) {
        kept.sort(ReuseMatch.byScore);
        kept.length = neighbors;
      }
      await yieldIfBusy();
    }
  }
  final matches = best.values.expand((group) => group);
  return researchReuseRows([target], sources, matches, marking: marking, limit: limit);
}

Future<MeaningIndex> _prepared(MeaningLibrary library, Pack pack, String model) async {
  final index = await openMeaning(library, pack, model: model);
  if (index == null || !index.complete) {
    throw UserError('First finish folio prepare ${pack.info.id} --model=$model');
  }
  if (index.done < 2) {
    throw UserError('${pack.info.id} needs at least two pieces for centred cosine similarity');
  }
  if (index.stated != null && index.stated != await index.digest()) {
    throw UserError('Stored directions do not match the text of ${pack.info.id}');
  }
  return index;
}
