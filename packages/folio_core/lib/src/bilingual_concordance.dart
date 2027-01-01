import 'dart:typed_data';

import 'fold.dart';
import 'interlinear.dart';
import 'links.dart';
import 'pack.dart';
import 'passage_token_anchor.dart';

/// One attestation, with its exact edition-local token addresses. A link
/// marked sure is not necessarily a human-reviewed translation.
typedef BilingualAttestation = ({
  String sourceId,
  String targetId,
  String sourceRef,
  String targetRef,
  int sourceToken,
  List<int> targetTokens,
  String sourceForm,
  String targetForm,
  bool sure,
  PassageTokenAnchor? sourceAnchor,
  PassageTokenAnchor? targetAnchor,
});

class BilingualRendering {
  BilingualRendering(this.lemma, this.rendering);
  final String lemma, rendering;
  int sure = 0, doubtful = 0;
  final examples = <BilingualAttestation>[];
}

/// A query over existing links, not an inferred bilingual dictionary. Exact
/// folded form or lemma matches; no estimates from passage/chapter alignment.
/// The caller may supply several edition pairs and restrict the source author.
/// Counts are exhaustive for those pairs; only the examples are capped.
List<BilingualRendering> bilingualConcordance(
  Iterable<(Pack, Pack)> pairs,
  String query, {
  String? author,
  bool includeDoubtful = false,
  int examplesPerRendering = 10,
}) {
  final search = BilingualConcordance(
    query,
    author: author,
    includeDoubtful: includeDoubtful,
    examplesPerRendering: examplesPerRendering,
  );
  for (final (source, target) in pairs) {
    search.add(source, target);
  }
  return search.results;
}

/// Streaming search of installed edition pairs. Only results and bounded
/// examples are retained, not the opened packs.
class BilingualConcordance {
  BilingualConcordance(
    this.query, {
    this.author,
    this.includeDoubtful = false,
    this.examplesPerRendering = 10,
  });
  final String query;
  final String? author;
  final bool includeDoubtful;
  final int examplesPerRendering;
  final _found = <(String, String, String, String), BilingualRendering>{};
  final _seen = <(String, String)>{};
  final _matches = Expando<Map<int, Set<int>>>();

  int get pairsSearched => _seen.length;

  /// Returns whether [source] contains at least one folded form or lemma match
  /// for [query] (caching the matched passage→token map on [source] for reuse
  /// by [add]). Callers can use this to avoid opening linked target editions
  /// when a source pack has zero hits.
  bool hasMatchIn(Pack source) {
    if (query.trim().isEmpty ||
        examplesPerRendering < 0 ||
        (author != null && source.info.author != author)) {
      return false;
    }
    final wanted = fold(query.trim(), source.info.language);
    if (wanted.isEmpty) return false;
    final matches = _matches[source] ??= _matchingTokens(source, wanted);
    return matches.isNotEmpty;
  }

  /// Records a verified linked edition pair as searched when [hasMatchIn]
  /// already proved [source] contains no hits for [query], keeping
  /// [pairsSearched] exhaustive without opening [target].
  void recordCheckedPair(PackInfo source, PackInfo target) {
    if (query.trim().isEmpty ||
        examplesPerRendering < 0 ||
        (author != null && source.author != author)) {
      return;
    }
    _seen.add((source.id, target.id));
  }

  void add(Pack source, Pack target) {
    if (query.trim().isEmpty ||
        examplesPerRendering < 0 ||
        (author != null && source.info.author != author) ||
        !hasLinks(source, target) ||
        !_seen.add((source.info.id, target.info.id))) {
      return;
    }
    final language = source.info.language, otherLanguage = target.info.language;
    final wanted = fold(query.trim(), language);
    if (wanted.isEmpty) return;
    final matches = _matches[source] ??= _matchingTokens(source, wanted);
    if (matches.isEmpty) return;
    final sourceForms = source.layer('text')!, sourceLemmas = source.layer('lemma~');
    final targetForms = target.layer('text')!, targetLemmas = target.layer('lemma~');
    final sourceLemmasFolded = source.hasLayer('lemma');
    final targetLemmasFolded = target.hasLayer('lemma');
    final foldedSource = <String, String>{};
    final foldedTarget = <String, String>{};
    for (final match in matches.entries) {
      final p = match.key, tokens = match.value;
      final links = <int, Map<int, bool>>{};
      for (final l in concordanceLinksOf(source, p, target)) {
        if (!tokens.contains(l.source) || (!includeDoubtful && !l.sure)) continue;
        final row = links.putIfAbsent(l.source, () => {});
        row[l.word] = (row[l.word] ?? false) || l.sure;
      }
      for (final e in links.entries) {
        final t = e.key, words = e.value.keys.toList()..sort();
        // Keep separate attestations if a link crosses passage boundaries.
        final passages = <int, List<int>>{};
        for (final w in words) {
          (passages[target.passageOf(w)] ??= []).add(w);
        }
        final sourceForm = sourceForms.value(t);
        final sourceLemmaVal = sourceLemmas?.value(t);
        final hasSourceLemma = sourceLemmaVal != null && sourceLemmaVal.isNotEmpty;
        final lemma = hasSourceLemma ? sourceLemmaVal : sourceForm;
        final foldedLemma = hasSourceLemma && sourceLemmasFolded
            ? lemma
            : (foldedSource[lemma] ??= fold(lemma, language));
        for (final entry in passages.entries) {
          final ws = entry.value;
          final String rendering;
          final String foldedRendering;
          if (ws.length == 1) {
            final w = ws.first;
            final targetLemmaVal = targetLemmas?.value(w);
            final hasTargetLemma = targetLemmaVal != null && targetLemmaVal.isNotEmpty;
            rendering = hasTargetLemma ? targetLemmaVal : targetForms.value(w);
            foldedRendering = hasTargetLemma && targetLemmasFolded
                ? rendering
                : (foldedTarget[rendering] ??= fold(rendering, otherLanguage));
          } else {
            var allFolded = targetLemmasFolded && targetLemmas != null;
            final buf = StringBuffer();
            for (var i = 0; i < ws.length; i++) {
              if (i > 0) buf.write(' ');
              final w = ws[i];
              final targetLemmaVal = targetLemmas?.value(w);
              if (targetLemmaVal != null && targetLemmaVal.isNotEmpty) {
                buf.write(targetLemmaVal);
              } else {
                allFolded = false;
                buf.write(targetForms.value(w));
              }
            }
            rendering = buf.toString();
            foldedRendering = allFolded
                ? rendering
                : (foldedTarget[rendering] ??= fold(rendering, otherLanguage));
          }
          final key = (language, otherLanguage, foldedLemma, foldedRendering);
          final group = _found.putIfAbsent(key, () => BilingualRendering(lemma, rendering));
          final sure = ws.every((w) => e.value[w]!);
          if (sure) {
            group.sure++;
          } else {
            group.doubtful++;
          }
          if (group.examples.length < examplesPerRendering) {
            group.examples.add((
              sourceId: source.info.id,
              targetId: target.info.id,
              sourceRef: source.refs[p],
              targetRef: target.refs[entry.key],
              sourceToken: t,
              targetTokens: List<int>.unmodifiable(ws),
              sourceForm: sourceForm,
              targetForm: wordsAsText(target, ws),
              sure: sure,
              sourceAnchor: PassageTokenAnchor.capture(source, t),
              targetAnchor: PassageTokenAnchor.capture(target, ws.first),
            ));
          }
        }
      }
    }
  }

  List<BilingualRendering> get results => _found.values.toList()
    ..sort((a, b) {
      final count = (b.sure + b.doubtful).compareTo(a.sure + a.doubtful);
      return count == 0 ? a.rendering.compareTo(b.rendering) : count;
    });
}

/// Use indexed folded surface postings and lemma postings, not a fold of
/// every word in the edition for every linked target. Old/unindexed layers
/// still work, and folding distinct lemma terms allows legacy lemma values.
Map<int, Set<int>> _matchingTokens(Pack pack, String wanted) {
  final hits = <int>{};
  void collect(Layer layer, bool alreadyFolded) {
    final terms = <int>{};
    if (alreadyFolded) {
      final i = layer.terms.lowerBound(wanted);
      if (i < layer.terms.length && layer.terms[i] == wanted) terms.add(i);
    } else {
      for (var i = 0; i < layer.terms.length; i++) {
        if (fold(layer.terms[i], pack.info.language) == wanted) terms.add(i);
      }
    }
    if (terms.isEmpty) return;
    if (layer.indexed) {
      for (final term in terms) {
        final positions = Uint32List(layer.count(term));
        layer.positions(term, positions, 0);
        hits.addAll(positions);
      }
    } else {
      for (var t = 0; t < pack.tokenCount; t++) {
        if (terms.contains(layer.id(t))) hits.add(t);
      }
    }
  }

  final form = pack.layer('form');
  if (form != null && pack.info.references != 'lexicon') {
    // The form layer is already normalized by PackBuilder.
    collect(form, true);
  } else {
    collect(pack.layer('text')!, false);
  }
  if (pack.layer('lemma~') case final lemmas?) collect(lemmas, pack.hasLayer('lemma'));
  final byPassage = <int, Set<int>>{};
  for (final token in hits.toList()..sort()) {
    (byPassage[pack.passageOf(token)] ??= {}).add(token);
  }
  return byPassage;
}
