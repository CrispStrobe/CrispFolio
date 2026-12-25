import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../words/words.dart';

/// Whole-text outgoing citations and incoming backlinks ("cited by") for one
/// pack against the other texts currently installed on a [Shelf].
class CitationIndex {
  const CitationIndex({
    required this.outgoing,
    required this.incoming,
    required this.incomingByPassage,
  });

  final List<CitationEdge> outgoing;
  final List<CitationEdge> incoming;
  final Map<int, List<CitationEdge>> incomingByPassage;
}

final _indexCache = Expando<Map<String, Future<CitationIndex>>>();

/// Whether [shelf] has at least one other literary text that could be cited by
/// or cite [pack].
bool hasCitationPeers(Shelf shelf, PackInfo pack) => shelf.packs.any(
  (p) =>
      p.id != pack.id &&
      p.references != 'lexicon' &&
      p.references != 'forms' &&
      !Shelf.isMachine(p.id),
);

/// Colour used to mark a citation link by its scholarly category.
Color citationColor(BuildContext context, CitationKind kind) {
  final colors = Theme.of(context).colorScheme;
  return switch (kind) {
    CitationKind.scripture => colors.primary,
    CitationKind.classical => colors.tertiary,
    CitationKind.scholastic => colors.secondary,
  };
}

/// Human-readable label for a [CitationKind].
String citationKindLabel(CitationKind kind) => switch (kind) {
  CitationKind.scripture => tr('Scripture'),
  CitationKind.classical => tr('Classical'),
  CitationKind.scholastic => tr('Scholastic'),
};

String _libraryKey(Shelf shelf) => [
  for (final p in shelf.packs)
    if (p.references != 'lexicon' && p.references != 'forms' && !Shelf.isMachine(p.id)) p.id,
].join('\x00');

Future<List<Pack>> _openPeers(
  Shelf shelf,
  String excludeId, {
  bool includeBibles = true,
  bool includeNonBibles = true,
}) async {
  final out = <Pack>[];
  for (final info in shelf.packs) {
    if (info.id == excludeId ||
        info.references == 'lexicon' ||
        info.references == 'forms' ||
        Shelf.isMachine(info.id)) {
      continue;
    }
    final isBible = info.references == 'bible';
    if (isBible && !includeBibles) continue;
    if (!isBible && !includeNonBibles) continue;
    try {
      // Open peer packs transiently so scanning the library for citations does
      // not evict the user's open books from Shelf's LRU cache.
      out.add(await shelf.openTransient(info.id));
    } catch (_) {
      // Skip any unreadable pack so one broken file does not hide valid links.
    }
  }
  return out;
}

/// Resolves verified inline citations in a single [passage] of [pack] against
/// the installed library on [shelf]. Returns immediately without opening any
/// other pack when the passage contains no citation syntax.
Future<List<ResolvedCitation>> resolvePassageCitations(Shelf shelf, Pack pack, int passage) async {
  final raw = findCitations(pack.passageText(passage));
  if (raw.isEmpty) return const [];
  final needsBible = raw.any((c) => c.kind == CitationKind.scripture);
  final needsOther = raw.any((c) => c.kind != CitationKind.scripture);
  final peers = await _openPeers(
    shelf,
    pack.info.id,
    includeBibles: needsBible,
    includeNonBibles: needsOther,
  );
  if (peers.isEmpty) return const [];
  return resolveCitations(pack, peers, passages: [passage]).resolved;
}

/// Loads (and caches per [Shelf] and library composition) all verified outgoing
/// citations and incoming backlinks for [pack].
Future<CitationIndex> loadCitationIndex(Shelf shelf, Pack pack) {
  final cache = _indexCache[shelf] ??= {};
  final prefix = '${pack.info.id}\x00';
  final key = '$prefix${pack.tokenCount}\x00${_libraryKey(shelf)}';
  final existing = cache[key];
  if (existing != null) return existing;
  // Drop stale entries for this pack after library or token-count changes.
  cache.removeWhere((k, _) => k.startsWith(prefix));
  return cache[key] = _buildCitationIndex(shelf, pack);
}

Future<CitationIndex> _buildCitationIndex(Shelf shelf, Pack pack) async {
  final peers = await _openPeers(shelf, pack.info.id);
  if (peers.isEmpty) {
    return const CitationIndex(outgoing: [], incoming: [], incomingByPassage: {});
  }
  final outResolved = resolveCitations(pack, peers).resolved;
  final outgoing = [
    for (final r in outResolved)
      CitationEdge(
        fromPack: pack.info.id,
        fromRef: r.sourceRef,
        toPack: r.targetPackId,
        toRef: r.targetRef,
        display: r.citation.display,
        kind: r.citation.kind,
      ),
  ];
  final incoming = <CitationEdge>[];
  final incomingByPassage = <int, List<CitationEdge>>{};
  for (final other in peers) {
    final back = resolveCitations(other, [pack]).resolved;
    for (final r in back) {
      final edge = CitationEdge(
        fromPack: other.info.id,
        fromRef: r.sourceRef,
        toPack: pack.info.id,
        toRef: r.targetRef,
        display: r.citation.display,
        kind: r.citation.kind,
      );
      incoming.add(edge);
      for (final tp in r.targetPassages) {
        (incomingByPassage[tp] ??= []).add(edge);
      }
    }
  }
  return CitationIndex(
    outgoing: outgoing,
    incoming: incoming,
    incomingByPassage: incomingByPassage,
  );
}

/// Incoming backlinks ("cited by") pointing to a single [passage] of [pack].
Future<List<CitationEdge>> incomingCitationsForPassage(Shelf shelf, Pack pack, int passage) async {
  if (!hasCitationPeers(shelf, pack.info)) return const [];
  final index = await loadCitationIndex(shelf, pack);
  return index.incomingByPassage[passage] ?? const [];
}

/// Short excerpt of [ref] inside [packId] for citation previews.
Future<({String text, PackInfo info})?> citationSnippet(
  Shelf shelf,
  String packId,
  String ref, {
  int maxChars = 150,
}) async {
  try {
    final pack = await shelf.open(packId);
    final found = pack.find(ref);
    final passage = found.isNotEmpty ? found.first : pack.resolve(ref).firstOrNull;
    if (passage == null) return null;
    final raw = pack.passageText(passage).replaceAll(RegExp(r'\s+'), ' ').trim();
    final clipped = raw.length <= maxChars ? raw : '${raw.substring(0, maxChars - 1).trimRight()}…';
    return (text: clipped, info: pack.info);
  } catch (_) {
    return null;
  }
}
