import 'package:folio_core/folio_core.dart';

import 'translation.dart';

/// Immutable result of a search over a snapshot of installed editions.
typedef LibraryConcordanceResult = ({
  List<BilingualRendering> rows,
  int pairs,
  List<String> unreadable,
});

/// Discover stored links using only layer names during the target inventory.
/// Open candidates sequentially and retain at most the current source/target.
/// When [inspectLayers] is supplied (e.g. header-only `FOLIO1` directory read),
/// target inventory avoids loading full pack payloads; targets are only opened
/// for source editions that actually match [query].
/// No downloads, model inference, or synthetic alignment are performed.
Future<LibraryConcordanceResult?> searchLibraryConcordance({
  required Iterable<PackInfo> installed,
  required Future<Pack> Function(String) open,
  Future<Set<String>> Function(String)? inspectLayers,
  required String sourceLanguage,
  required String targetLanguage,
  required String query,
  String? author,
  bool includeDoubtful = false,
  bool Function()? cancelled,
  void Function(int done, int total)? progress,
}) async {
  final texts = {
    for (final info in installed)
      if (!const {'lexicon', 'forms'}.contains(info.references)) info.id: info,
  };
  final sources = texts.values
      .where((i) => i.language == sourceLanguage && (author == null || i.author == author))
      .toList();
  final targets = texts.values.where((i) => i.language == targetLanguage).toList();
  if (sourceLanguage == targetLanguage ||
      query.trim().isEmpty ||
      sources.isEmpty ||
      targets.isEmpty) {
    return (rows: <BilingualRendering>[], pairs: 0, unreadable: <String>[]);
  }
  final search = BilingualConcordance(query, author: author, includeDoubtful: includeDoubtful);
  final unreadable = <String>{};
  final targetLayers = <String, Set<String>>{};
  final total = sources.length + targets.length;
  var done = 0;
  bool stopped() => cancelled?.call() ?? false;
  Future<Pack?> read(String id) async {
    try {
      return await open(id);
    } catch (_) {
      unreadable.add(id);
      return null;
    }
  }

  Future<Set<String>?> readLayers(String id) async {
    if (inspectLayers != null) {
      try {
        return await inspectLayers(id);
      } catch (_) {
        unreadable.add(id);
        return null;
      }
    }
    final pack = await read(id);
    return pack?.layerNames.toSet();
  }

  for (final info in targets) {
    if (stopped()) return null;
    final layers = await readLayers(info.id);
    if (layers != null) targetLayers[info.id] = layers;
    progress?.call(++done, total);
    await Future<void>.delayed(Duration.zero);
  }
  for (final info in sources) {
    if (stopped()) return null;
    final source = await read(info.id);
    if (source != null) {
      final layers = source.layerNames.toSet();
      final hasHit = search.hasMatchIn(source);
      for (final target in targets) {
        if (stopped()) return null;
        final theirs = targetLayers[target.id];
        if (theirs == null || !storedConcordancePair(info, layers, target, theirs)) continue;
        if (!hasHit) {
          search.recordCheckedPair(source.info, target);
          continue;
        }
        final pack = await read(target.id);
        if (stopped()) return null;
        if (pack != null &&
            storedConcordancePair(source.info, layers, pack.info, pack.layerNames.toSet())) {
          search.add(source, pack);
        }
        await Future<void>.delayed(Duration.zero);
      }
    }
    progress?.call(++done, total);
    await Future<void>.delayed(Duration.zero);
  }
  return stopped()
      ? null
      : (rows: search.results, pairs: search.pairsSearched, unreadable: unreadable.toList());
}
