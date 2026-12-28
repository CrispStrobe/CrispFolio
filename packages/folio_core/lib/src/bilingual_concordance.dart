import 'fold.dart';
import 'interlinear.dart';
import 'links.dart';
import 'pack.dart';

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
  if (query.trim().isEmpty || examplesPerRendering < 0) return [];
  final found = <(String, String, String, String), BilingualRendering>{};
  final seen = <(String, String)>{};
  for (final (source, target) in pairs) {
    if (author != null && source.info.author != author ||
        !hasLinks(source, target) ||
        !seen.add((source.info.id, target.info.id))) {
      continue;
    }
    final language = source.info.language, otherLanguage = target.info.language;
    final wanted = fold(query.trim(), language);
    if (wanted.isEmpty) continue;
    final sourceForms = source.layer('text')!, sourceLemmas = source.layer('lemma~');
    final targetForms = target.layer('text')!, targetLemmas = target.layer('lemma~');
    for (var p = 0; p < source.passageCount; p++) {
      final tokens = <int>{};
      for (var t = source.start(p); t < source.end(p); t++) {
        if (fold(sourceForms.value(t), language) == wanted ||
            fold(sourceLemmas?.value(t) ?? '', language) == wanted) {
          tokens.add(t);
        }
      }
      if (tokens.isEmpty) continue;
      final links = <int, Map<int, bool>>{};
      for (final l in linksOf(source, p, target)) {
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
        final lemma = _lemma(sourceLemmas, sourceForms, t);
        for (final entry in passages.entries) {
          final ws = entry.value;
          final rendering = ws.map((w) => _lemma(targetLemmas, targetForms, w)).join(' ');
          final key = (
            language,
            otherLanguage,
            fold(lemma, language),
            fold(rendering, otherLanguage),
          );
          final group = found.putIfAbsent(key, () => BilingualRendering(lemma, rendering));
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
              targetTokens: List.unmodifiable(ws),
              sourceForm: sourceForm,
              targetForm: wordsAsText(target, ws),
              sure: sure,
            ));
          }
        }
      }
    }
  }
  return found.values.toList()..sort((a, b) {
    final count = (b.sure + b.doubtful).compareTo(a.sure + a.doubtful);
    return count == 0 ? a.rendering.compareTo(b.rendering) : count;
  });
}

String _lemma(Layer? lemmas, Layer forms, int token) {
  final lemma = lemmas?.value(token);
  return lemma == null || lemma.isEmpty ? forms.value(token) : lemma;
}
