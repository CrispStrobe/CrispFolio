import 'package:folio_core/folio_core.dart';

import 'parallel_navigation.dart';
import 'parallel_refinement.dart';
import 'translation.dart';

/// A target reading position, not a claim of translation equivalence. A
/// passage-only correspondence deliberately has no word offset.
typedef ParallelScrollPlace = ({int passage, int? token, String method});

/// Resolve the word at a visible reading line, preserving editorial address
/// bounds and abstaining from unsupported whole-text proportional guesses.
/// Reuse the last passage's stored links and inexpensive fallback across lines.
class ParallelScrollIndex {
  ParallelScrollIndex(this.source, this.target) : _index = ParallelIndex(source, target);

  final Pack source, target;
  final ParallelIndex _index;
  late final _registered = isRegisteredEditorialPair(source, target);
  late final _stored =
      target.hasLayer(linkLayer(source.info.id)) ||
      source.hasLayer(linkLayer(target.info.id)) ||
      (sameWork(source.info, target.info) && hasLinks(source, target));

  int? _lastPassage;
  Map<int, List<int>>? _links;
  ParallelSuggestions? _fallback;

  Map<int, List<int>> _wordLinks(int passage) {
    final byToken = <int, List<int>>{};
    for (final link in concordanceLinksOf(source, passage, target)) {
      if (link.sure) (byToken[link.source] ??= []).add(link.word);
    }
    return byToken;
  }

  ParallelScrollPlace? at(
    int passage,
    int? token, {
    Set<int> saved = const {},
    ParallelRefinement? refinement,
    bool reverse = false,
    bool allowEstimated = false,
  }) {
    if (passage < 0 || passage >= source.passageCount || target.passageCount == 0) return null;
    final from = source.start(passage), to = source.end(passage);
    if (token != null && (token < from || token >= to)) return null;
    if (saved.any((p) => p < 0 || p >= target.passageCount)) return null;
    if (_lastPassage != passage) {
      _lastPassage = passage;
      _links = null;
      _fallback = null;
    }

    if (teachingReaderPair(source.info, target.info)) {
      if (saved.isNotEmpty) {
        return saved.length == 1 ? (passage: saved.single, token: null, method: 'saved') : null;
      }
      final result = _fallback ??= _index.at(passage);
      if (result.choices.length != 1) return null;
      return (passage: result.choices.single.passage, token: null, method: result.method);
    }

    final address = _index.usesEditorialAddresses ? _index.editorialPassage(passage) : null;
    final chapter = token == null ? null : _index.editorialPosition(token);

    bool permitted(int t) {
      if (t < 0 || t >= target.tokenCount) return false;
      final p = target.passageOf(t);
      // A device-local explicit passage link is deliberately allowed to
      // override an editorial suggestion, not silently vice versa.
      if (saved.isNotEmpty) return saved.contains(p);
      if (_registered && (chapter == null || t < chapter.start || t >= chapter.end)) return false;
      return !_index.usesEditorialAddresses || p == address;
    }

    ParallelScrollPlace word(int t, String method) =>
        (passage: target.passageOf(t), token: t, method: method);

    if (token != null && _stored) {
      final links = _links ??= _wordLinks(passage);
      final linked = {
        for (final word in links[token] ?? const <int>[])
          if (permitted(word)) word,
      }.toList()..sort();
      // A contiguous multi-word rendering may start at its first word.
      // Disjoint targets are ambiguous; never select one as a word match.
      if (linked.isNotEmpty &&
          linked.last - linked.first == linked.length - 1 &&
          target.passageOf(linked.first) == target.passageOf(linked.last)) {
        final text = target.layer('text')!;
        for (final t in linked) {
          if (text.value(t).trim().isNotEmpty) return word(t, 'word');
        }
      }
    }

    if (saved.isNotEmpty) {
      return saved.length == 1 ? (passage: saved.single, token: null, method: 'saved') : null;
    }
    if (StandoffAlignment.of(source, target) case final standoff?) {
      if (token != null) {
        final targetToken = standoff.targetTokenFor(source, token, target);
        if (targetToken != null && permitted(targetToken)) {
          return word(targetToken, standoff.methodLabel);
        }
      }
      final stretches = standoff.partBesideFor(source, passage, target);
      if (stretches != null && stretches.isNotEmpty) {
        final t = stretches.first.from;
        if (permitted(t)) {
          return (passage: target.passageOf(t), token: null, method: standoff.methodLabel);
        }
      }
      return null;
    }
    if (_index.usesEditorialAddresses && address == null) return null;
    if (_registered && chapter == null) return null;
    if (token != null) {
      final span = refinement?.at(token, reverse: reverse);
      if (span != null &&
          span.end > span.start &&
          permitted(span.start) &&
          permitted(span.end - 1)) {
        return word((span.start + span.end - 1) ~/ 2, 'refined');
      }
      if (chapter != null) return word(chapter.token, 'chapter');
      if (allowEstimated) {
        final estimate = _index.estimatedScrollPosition(token);
        if (estimate != null) return word(estimate.token, 'estimated');
      }
    }

    if (!_index.hasReferenceEvidence) return null;
    final suggestion = _fallback ??= _index.at(passage);
    final hit = suggestion.choices.firstOrNull;
    if (hit == null) return null;
    return switch (suggestion.method) {
      'sentence' when permitted(hit.token) => word(hit.token, 'sentence'),
      'reference' ||
      'address' ||
      'source-ref' ||
      'recension-ref' ||
      'lexical-ref' ||
      'review-candidate' => (passage: hit.passage, token: null, method: suggestion.method),
      _ => null,
    };
  }
}
