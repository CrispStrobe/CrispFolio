import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../words/words.dart';
import 'entries.dart' show ArticlePlace;
import 'slices.dart';

/// Whole-text outgoing citations and incoming backlinks ("cited by") for one
/// pack against the other texts currently installed on a [Shelf].
class CitationIndex {
  const CitationIndex({required this.outgoing, required this.incoming});

  final List<CitationEdge> outgoing;
  final List<CitationEdge> incoming;
}

class _IncomingIndex {
  _IncomingIndex(this.edges, this._backlinks);

  static final empty = _IncomingIndex(const <CitationEdge>[], const <_Backlink>[]);

  final List<CitationEdge> edges;
  final List<_Backlink> _backlinks;
  Map<int, List<CitationEdge>>? _byPassage;

  List<CitationEdge> forPassage(int passage) =>
      (_byPassage ??= _buildByPassage())[passage] ?? const <CitationEdge>[];

  Map<int, List<CitationEdge>> _buildByPassage() {
    if (_backlinks.isEmpty) return const <int, List<CitationEdge>>{};
    final out = <int, List<CitationEdge>>{};
    for (final b in _backlinks) {
      if (b.passages.length == 1) {
        (out[b.passages.first] ??= <CitationEdge>[]).add(b.edge);
      } else {
        final seen = <int>{};
        for (final p in b.passages) {
          if (seen.add(p)) (out[p] ??= <CitationEdge>[]).add(b.edge);
        }
      }
    }
    return {
      for (final MapEntry(:key, :value) in out.entries) key: List<CitationEdge>.unmodifiable(value),
    };
  }
}

/// What is known about the texts of a shelf: the citations in each, found once,
/// and the ones that lead from and to a text.
class _Known {
  final found = <String, Future<List<FoundCitation>>>{};
  final outgoing = <String, Future<List<CitationEdge>>>{};
  final incoming = <String, Future<_IncomingIndex>>{};
  final inDictionaries = <String, Future<List<_InDictionary>>>{};
  List<PackInfo>? rankedPacks;
  String rankedLanguage = '';
  final rankedPeers = <String, List<PackInfo>>{};
}

typedef FoundCitation = ({int passage, String ref, InlineCitation citation});
typedef _InDictionary = ({PackInfo info, Map<int, List<DictionaryCitation>> places});
typedef _Backlink = ({CitationEdge edge, List<int> passages});

final _known = Expando<_Known>();
final _whitespace = RegExp(r'\s+');

/// Whether [shelf] has at least one other literary text that could be cited by
/// or cite [pack].
bool hasCitationPeers(Shelf shelf, PackInfo pack) => _peers(shelf, pack).isNotEmpty;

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

String _libraryKey(Shelf shelf, PackInfo pack) =>
    [for (final p in _peers(shelf, pack)) p.id].join('\x00');

/// The texts that [pack] could cite or be cited by.
Iterable<PackInfo> _peers(Shelf shelf, PackInfo pack) => shelf.packs.where(
  (p) =>
      p.id != pack.id &&
      p.references != 'lexicon' &&
      p.references != 'forms' &&
      p.references != crossReferences &&
      !Shelf.isMachine(p.id),
);

/// Opens a text without taking the place of an open book. Null if it cannot be
/// read: one broken file does not hide the links of the others.
Future<Pack?> _open(Shelf shelf, String id) async {
  try {
    return await shelf.openTransient(id);
  } catch (_) {
    return null;
  }
}

/// Keeps the result of [make] until [pack] or what [library] names is another.
Future<T> _once<T>(
  Map<String, Future<T>> kept,
  Pack pack,
  String library,
  Future<T> Function() make,
) {
  final text = '${pack.info.id}\x00', key = '$text${pack.tokenCount}\x00$library';
  if (kept[key] case final known?) return known;
  kept.removeWhere((k, _) => k.startsWith(text));
  return kept[key] = make();
}

Future<List<FoundCitation>> _citationsOf(Shelf shelf, Pack pack) =>
    _once((_known[shelf] ??= _Known()).found, pack, '', () async {
      final out = <FoundCitation>[], slices = Slices(every: 64);
      for (var p = 0; p < pack.passageCount; p++) {
        for (final c in findCitations(pack.passageText(p))) {
          out.add((passage: p, ref: pack.refs[p], citation: c));
        }
        if (slices.next() case final pause?) await pause;
      }
      return out;
    });

List<PackInfo> _rankedPeers(Shelf shelf, PackInfo source, CitationMatcher matcher) {
  final known = _known[shelf] ??= _Known();
  final packs = shelf.packs;
  if (!identical(known.rankedPacks, packs) || known.rankedLanguage != appLanguage) {
    known.rankedPacks = packs;
    known.rankedLanguage = appLanguage;
    known.rankedPeers.clear();
  }
  return known.rankedPeers.putIfAbsent(
    source.id,
    () => matcher.ranked(_peers(shelf, source)).toList(growable: false),
  );
}

/// Finds what [citations] of [source] mean. The texts are read one after the
/// other, the likeliest first, and only as long as something is missing: often
/// one Bible is enough.
Future<List<ResolvedCitation>> _resolve(
  Shelf shelf,
  PackInfo source,
  List<FoundCitation> citations,
) async {
  final matcher = CitationMatcher(source), slices = Slices(every: 64);
  final hits = List<ResolvedCitation?>.filled(citations.length, null);
  var missing = [for (var i = 0; i < citations.length; i++) i];
  for (final info in _rankedPeers(shelf, source, matcher)) {
    if (!missing.any((i) => matcher.means(citations[i].citation, info))) continue;
    final target = await _open(shelf, info.id);
    if (target == null) continue;
    final still = <int>[];
    for (final i in missing) {
      final (:passage, :ref, :citation) = citations[i];
      hits[i] = matcher.match(passage, ref, citation, target);
      if (hits[i] == null) still.add(i);
      if (slices.next() case final pause?) await pause;
    }
    missing = still;
    if (missing.isEmpty) break;
  }
  return hits.nonNulls.toList();
}

/// Resolves already-detected inline [citations] of [source] against the
/// installed library on [shelf] without re-scanning passage text.
Future<List<ResolvedCitation>> resolveFoundCitations(
  Shelf shelf,
  PackInfo source,
  List<FoundCitation> citations,
) async => citations.isEmpty ? const [] : _resolve(shelf, source, citations);

/// Resolves verified inline citations in a single [passage] of [pack] against
/// the installed library on [shelf]. Returns immediately without opening any
/// other pack when the passage contains no citation syntax.
Future<List<ResolvedCitation>> resolvePassageCitations(Shelf shelf, Pack pack, int passage) async {
  final found = [
    for (final c in findCitations(pack.passageText(passage)))
      (passage: passage, ref: pack.refs[passage], citation: c),
  ];
  return found.isEmpty ? const [] : _resolve(shelf, pack.info, found);
}

Future<List<CitationEdge>> _outgoing(Shelf shelf, Pack pack) => _once(
  (_known[shelf] ??= _Known()).outgoing,
  pack,
  _libraryKey(shelf, pack.info),
  () async {
    final found = await _citationsOf(shelf, pack);
    return [for (final r in await _resolve(shelf, pack.info, found)) CitationEdge.of(r, pack.info)];
  },
);

Future<_IncomingIndex> _incoming(Shelf shelf, Pack pack) =>
    _once((_known[shelf] ??= _Known()).incoming, pack, _libraryKey(shelf, pack.info), () async {
      // Most texts are not among those that citations are understood of.
      if (!canBeCited(pack.info)) return _IncomingIndex.empty;
      final out = <_Backlink>[], edges = <CitationEdge>[], slices = Slices(every: 64);
      for (final info in _peers(shelf, pack.info).toList()) {
        if (info.references == 'bible') continue;
        final other = await _open(shelf, info.id);
        if (other == null) continue;
        final matcher = CitationMatcher(info);
        for (final (:passage, :ref, :citation) in await _citationsOf(shelf, other)) {
          if (matcher.match(passage, ref, citation, pack) case final r?) {
            final edge = CitationEdge.of(r, info);
            edges.add(edge);
            out.add((edge: edge, passages: r.targetPassages));
          }
          if (slices.next() case final pause?) await pause;
        }
      }
      return _IncomingIndex(List<CitationEdge>.unmodifiable(edges), out);
    });

/// Loads (and caches per [Shelf] and library composition) all verified outgoing
/// citations and incoming backlinks for [pack].
Future<CitationIndex> loadCitationIndex(Shelf shelf, Pack pack) async {
  final outgoing = await _outgoing(shelf, pack), incoming = await _incoming(shelf, pack);
  return CitationIndex(outgoing: outgoing, incoming: incoming.edges);
}

/// Keep one result per citing passage across an overlapping target range.
List<CitationEdge> distinctCitingPassages(
  Iterable<CitationEdge> edges,
  String sourceId,
  String sourceRef,
) {
  final seen = <(String, String)>{(sourceId, sourceRef)};
  return [
    for (final edge in edges)
      if (seen.add((edge.fromPack, edge.fromRef))) edge,
  ];
}

Future<List<CitationEdge>> sharedCitationSources(
  Shelf shelf,
  Pack target,
  Iterable<int> passages,
  String sourceId,
  String sourceRef,
) async {
  final index = await _incoming(shelf, target);
  return distinctCitingPassages(passages.expand(index.forPassage), sourceId, sourceRef);
}

/// Incoming backlinks ("cited by") pointing to a single [passage] of [pack].
Future<List<CitationEdge>> incomingCitationsForPassage(Shelf shelf, Pack pack, int passage) async =>
    (await _incoming(shelf, pack)).forPassage(passage);

/// An article that cites a passage, what it says there, and where that is.
typedef CitingArticle = ({PackInfo dictionary, String headword, String said, ArticlePlace place});

/// The dictionary articles that cite [passage] of [pack]. All that cite the text are
/// looked for once.
Future<List<CitingArticle>> articlesCiting(Shelf shelf, Pack pack, int passage) async {
  if (!isCitedByDictionaries(pack.info)) return const [];
  final dictionaries = [
    for (final p in shelf.packs)
      if (p.references == 'lexicon') p,
  ];
  final known = await _once(
    (_known[shelf] ??= _Known()).inDictionaries,
    pack,
    [for (final d in dictionaries) d.id].join('\x00'),
    () async {
      final out = <_InDictionary>[], slices = Slices(every: 64);
      for (final info in dictionaries) {
        final dictionary = await _open(shelf, info.id);
        if (dictionary == null) continue;
        final places = await dictionaryCitations(dictionary, pack, pause: slices.next);
        if (places.isNotEmpty) out.add((info: info, places: places));
      }
      return out;
    },
  );
  final out = <CitingArticle>[];
  for (final (:info, :places) in known) {
    final here = places[passage];
    final dictionary = here == null ? null : await _open(shelf, info.id);
    if (dictionary == null) continue;
    final seen = <int>{};
    for (final c in here!) {
      if (!seen.add(c.article)) continue;
      out.add((
        dictionary: info,
        headword: dictionary.layer('lemma')!.value(dictionary.start(c.article)),
        said: beforeCitation(dictionary, c),
        place: (
          dictionary: info.id,
          ref: dictionary.refs[c.article],
          start: placeInArticle(dictionary, c),
        ),
      ));
    }
  }
  return out;
}

/// A cross-reference of a verse: its name for readers, and where it can be read,
/// [ref] in the text [info]. Both are null if no text of the library has it.
typedef CrossReferencePlace = ({String name, PackInfo? info, String ref, String text});

/// The cross-references of [passage] in [pack], the best first, read in [pack]
/// or else in another Bible: a New Testament does not have what it quotes.
Future<List<CrossReferencePlace>> crossReferencesOf(Shelf shelf, Pack pack, int passage) async {
  if (pack.info.references != 'bible') return const [];
  final places = <CrossReference>[];
  for (final info in shelf.packs.where((p) => p.references == crossReferences).toList()) {
    if (await _open(shelf, info.id) case final index?) {
      places.addAll(crossReferencesFor(index, pack.refs[passage], pack.info));
    }
  }
  final found = List<CrossReferencePlace?>.filled(places.length, null);
  final others = [
    for (final p in shelf.packs)
      if (p.references == 'bible' && p.id != pack.info.id && !Shelf.isMachine(p.id)) p,
  ];
  // The language of the text first, then that of the reader.
  int rank(PackInfo p) => p.language == pack.info.language
      ? 0
      : p.language == appLanguage
      ? 1
      : 2;
  for (final info in [
    pack.info,
    for (var r = 0; r < 3; r++) ...others.where((p) => rank(p) == r),
  ]) {
    if (!found.contains(null)) break;
    final text = identical(info, pack.info) ? pack : await _open(shelf, info.id);
    if (text == null) continue;
    for (final (i, c) in places.indexed) {
      if (found[i] != null) continue;
      final from = correspondingRefs(c.ref, pack.info, info);
      final to = correspondingRefs(c.end, pack.info, info);
      if (from.isEmpty || to.isEmpty) continue;
      final passages = passagesOfCrossReference(text, (
        ref: from.first,
        end: to.last,
        votes: c.votes,
      ));
      if (passages.isEmpty) continue;
      found[i] = (
        name: _nameOf(c),
        info: info,
        ref: text.refs[passages.first],
        text: [for (final p in passages.take(4)) text.passageText(p)]
            .join(' ')
            .replaceAll(_whitespace, ' ')
            .trim(),
      );
    }
  }
  return [
    for (final (i, c) in places.indexed)
      found[i] ?? (name: _nameOf(c), info: null, ref: c.ref, text: ''),
  ];
}

String _nameOf(CrossReference c) => shownRef(c.ref == c.end ? c.ref : '${c.ref}-${c.end}', 'bible');

/// Short excerpt of [ref] inside [packId] for citation previews.
Future<({String text, PackInfo info})?> citationSnippet(
  Shelf shelf,
  String packId,
  String ref, {
  int maxChars = 150,
}) async {
  try {
    final pack = await shelf.openTransient(packId);
    final found = pack.find(ref);
    final passage = found.isNotEmpty ? found.first : pack.resolve(ref).firstOrNull;
    if (passage == null) return null;
    final raw = pack.passageText(passage).replaceAll(_whitespace, ' ').trim();
    final clipped = raw.length <= maxChars ? raw : '${raw.substring(0, maxChars - 1).trimRight()}…';
    return (text: clipped, info: pack.info);
  } catch (_) {
    return null;
  }
}
