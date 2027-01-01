import 'dart:convert';

import 'pack.dart';
import 'structure.dart';
import 'text_reuse.dart';

/// Scans each target (the text under study) against an index of possible
/// sources. Direction expresses the research question, never a finding of
/// dependence. Offsets in both packs are zero-based, end-exclusive tokens.
///
/// [marking] is one of all, marked, unmarked, unknown or unmarked_or_unknown.
/// A target with no recognised citation markup has unknown coverage. An
/// unmarked span lacks overlapping markers in an otherwise marked edition.
/// Neither condition establishes that the author omitted attribution.
List<Map<String, Object?>> researchReuse(
  List<Pack> targets,
  List<Pack> sources, {
  required ReuseRecipe recipe,
  required String marking,
}) {
  final review = _Review(targets, sources, marking, recipe.maxResults);
  if (recipe.mode == ReuseMode.all || recipe.mode == ReuseMode.paraphrase) {
    throw const FormatException('Use a separate semantic step for embedding retrieval');
  }
  // Avoid silently substituting forms for an explicitly requested layer.
  final layer = switch (recipe.feature) {
    ReuseFeature.lemma => 'lemma~',
    ReuseFeature.domain => 'domain~',
    _ => null,
  };
  if (layer != null) {
    for (final pack in [...targets, ...sources]) {
      if (!pack.hasLayer(layer)) throw FormatException('${pack.info.id} lacks layer "$layer"');
    }
  }
  final index = ReuseIndex.build(review.sources.values.toList(), recipe: recipe);
  final matches = <ReuseMatch>[];
  for (final target in review.targets.values) {
    matches.addAll(
      index.scan(
        target,
        accept: (m) => m.alignedTokens >= recipe.minAlignedTokens && review.accept(m),
      ),
    );
  }
  return review.rows(matches);
}

/// Applies the same target evidence, ranking and clustering to an external
/// retrieval channel. Pass untruncated candidates where possible. A paraphrase
/// score is the caller's similarity measure, with no inferred token alignment.
/// Keep different channels separate when their scores are not comparable.
List<Map<String, Object?>> researchReuseRows(
  List<Pack> targets,
  List<Pack> sources,
  Iterable<ReuseMatch> matches, {
  required String marking,
  required int limit,
}) {
  final review = _Review(targets, sources, marking, limit);
  return review.rows(matches.where(review.accept).toList());
}

class _Review {
  _Review(List<Pack> targetPacks, List<Pack> sourcePacks, this.marking, this.limit)
    : targets = {for (final p in targetPacks) p.info.id: p},
      sources = {for (final p in sourcePacks) p.info.id: p} {
    const choices = {'all', 'marked', 'unmarked', 'unknown', 'unmarked_or_unknown'};
    if (!choices.contains(marking)) throw FormatException('Unknown marking filter "$marking"');
    if (limit < 1) throw const FormatException('Reuse limit must be positive');
  }

  final Map<String, Pack> targets, sources;
  final String marking;
  final int limit;
  final _hasMarks = <String, bool>{};
  final _citationRanges = <String, List<({int start, int end})>>{};

  String _coverage(Pack target, List<Annotation> marks) {
    if (marks.isNotEmpty) return 'marked';
    final any = _hasMarks.putIfAbsent(target.info.id, () => target.annotations.any(_isMark));
    return any ? 'unmarked' : 'unknown';
  }

  bool accept(ReuseMatch m) {
    if (m.targetId == m.sourceId) return false;
    final target = targets[m.targetId], source = sources[m.sourceId];
    if (target == null || source == null) {
      throw const FormatException('Reuse match outside the requested target and source sets');
    }
    if (!m.score.isFinite ||
        m.targetStart < 0 ||
        m.targetStart >= m.targetEnd ||
        m.targetEnd > target.tokenCount ||
        m.sourceStart < 0 ||
        m.sourceStart >= m.sourceEnd ||
        m.sourceEnd > source.tokenCount) {
      throw const FormatException('Invalid reuse score or token span');
    }
    if (marking == 'all') return true;
    final coverage = _coverage(target, _marks(target, m));
    return marking == 'unmarked_or_unknown' ? coverage != 'marked' : coverage == marking;
  }

  List<Map<String, Object?>> rows(List<ReuseMatch> matches) {
    matches.sort(ReuseMatch.byScore);
    // Overlapping retrieval windows can propose the same passage pair twice.
    final seen = <(String, int, int, String, int, int)>{};
    final selected = <ReuseMatch>[];
    for (final m in matches) {
      final pair = (m.targetId, m.targetStart, m.targetEnd, m.sourceId, m.sourceStart, m.sourceEnd);
      if (seen.add(pair)) selected.add(m);
      if (selected.length == limit) break;
    }
    final clusters = {
      for (final cluster in clusterReuses(selected))
        for (final m in cluster.edges) m: cluster,
    };
    // A weak link between two dense communities can lie outside both.
    // Keep the passage for review even when the clusterer omits the edge.
    return [for (final m in selected) _row(m, clusters[m])];
  }

  Map<String, Object?> _row(ReuseMatch m, ReuseCluster? cluster) {
    final target = targets[m.targetId]!, source = sources[m.sourceId]!;
    final marks = _marks(target, m);
    final coverage = _coverage(target, marks);
    final semantic = m.tier == 'paraphrase';
    // Keep the index's half-span rule separate from the broader overlap
    // filter. External semantic retrieval need not populate isAttributed.
    final attributed = semantic
        ? isSpanAttributed(
            m.targetStart,
            m.targetEnd,
            _citationRanges.putIfAbsent(m.targetId, () => explicitCitationRanges(target)),
          )
        : m.isAttributed;
    // Both channels must retain identical punctuation for the same span.
    final targetText = target.text(m.targetStart, m.targetEnd);
    final sourceText = source.text(m.sourceStart, m.sourceEnd);
    // A perfect score on lemmas or OCR-normalised forms need not be verbatim.
    final tier = m.tier == 'verbatim' && targetText != sourceText ? 'fuzzy' : m.tier;
    final targetKey = _spanKey(target, m.targetStart, m.targetEnd, m.targetRef, targetText);
    final sourceKey = _spanKey(source, m.sourceStart, m.sourceEnd, m.sourceRef, sourceText);
    return {
      'review_key': '$targetKey->$sourceKey',
      'status': 'candidate',
      'cluster': cluster?.id,
      'cluster_size': cluster?.members.length,
      'cluster_density': cluster?.density,
      'tier': tier,
      'score': m.score,
      // Only alignment matches carry inverse-frequency distinctiveness.
      // The other channels store their own ranking scores in significance.
      'idf_distinctiveness': m.alignment.isEmpty ? null : m.significance,
      'identity': semantic ? null : m.identity,
      'aligned_tokens': semantic ? null : m.alignedTokens,
      'marking': coverage,
      'is_attributed': coverage == 'unknown' ? null : attributed,
      'common_source': m.commonSource,
      'cluster_common_source': cluster?.commonSource,
      'evidence': switch (coverage) {
        'unknown' => 'No citation or quotation markup found in the target edition',
        'unmarked' => 'No overlapping citation or quotation markup in the target span',
        _ => marks.map(_describe).toSet().join(' · '),
      },
      'target_id': m.targetId,
      'target_ref': m.targetRef,
      'target_start': m.targetStart,
      'target_end': m.targetEnd,
      'target_text': targetText,
      'source_id': m.sourceId,
      'source_ref': m.sourceRef,
      'source_start': m.sourceStart,
      'source_end': m.sourceEnd,
      'source_text': sourceText,
    };
  }
}

List<Annotation> _marks(Pack target, ReuseMatch m) =>
    target.annotationsInRange(m.targetStart, m.targetEnd).where(_isMark).toList();

bool _isMark(Annotation a) {
  if (a.type == teiStructureType) {
    final tag = a.data['tag'];
    if (tag == 'ref') {
      // Navigation links and cross references alone do not mark a quotation.
      return const {'bibl', 'citation', 'quote'}.contains(a.data['type']);
    }
    return const {'cit', 'quote', 'q', 'bibl'}.contains(tag);
  }
  if (a.type != 'quote' && a.type != 'fontes') return false;
  final status = a.data['status']?.trim().toLowerCase();
  return !const {'candidate', 'automatic', 'rejected'}.contains(status);
}

String _describe(Annotation a) {
  final label = a.type == teiStructureType ? 'TEI <${a.data['tag']}>' : a.type;
  return [
    label,
    for (final key in const ['source', 'source_ref', 'ref', 'corresp', 'target', 'who'])
      if (a.data[key] case final value? when value.isNotEmpty) '$key=$value',
  ].join(' ');
}

/// Include text and edition state so corrected spans do not silently inherit
/// old reviews. The small checksum is stable on the VM and web and does not
/// depend on display order, query parameters, tier, cluster ID or rank.
String _spanKey(Pack pack, int start, int end, String ref, String text) {
  var checksum = 0;
  for (final unit in jsonEncode([pack.info.revision, ref, text]).codeUnits) {
    checksum = (checksum * 65599 + unit) & 0x7fffffff;
  }
  return '${pack.info.id}:$start-$end:${checksum.toRadixString(16)}';
}
