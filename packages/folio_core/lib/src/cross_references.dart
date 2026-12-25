import 'numbering.dart';
import 'pack.dart';
import 'refs.dart';

/// How a pack names its places that has cross-references: a verse as in a Bible,
/// with the places that belong to it as its words, the best first.
const crossReferences = 'crossrefs';

/// Name of the layer with the votes that readers gave a cross-reference.
const votesLayer = 'votes';

/// Another place of the Bible that belongs to a verse, from [ref] to [end], which
/// is the same for a single verse, and how many [votes] it has.
typedef CrossReference = ({String ref, String end, int votes});

/// What [index] names for the verse [ref] of [text], the best first. All places
/// are counted as in [text].
List<CrossReference> crossReferencesFor(Pack index, String ref, PackInfo text) {
  final votes = index.layer(votesLayer), places = index.layer('text')!;
  final best = <(String, String), int>{};
  for (final own in correspondingRefs(ref, text, index.info)) {
    if (verseCode(own) == null) continue;
    for (final p in index.find(own)) {
      for (var t = index.start(p); t < index.end(p); t++) {
        final ends = [
          for (final end in places.value(t).split('-')) correspondingRefs(end, index.info, text),
        ];
        // An edition may count a verse as two, or not have it.
        if (ends.any((e) => e.isEmpty)) continue;
        final place = (ends.first.first, ends.last.last);
        final n = int.tryParse(votes?.value(t) ?? '') ?? 0;
        if (n >= (best[place] ?? n)) best[place] = n;
      }
    }
  }
  return [
    for (final MapEntry(key: (ref, end), value: votes) in best.entries)
      (ref: ref, end: end, votes: votes),
  ]..sort((a, b) => b.votes - a.votes);
}

/// The passages of [text] at [place], or none if it does not have them.
List<int> passagesOfCrossReference(Pack text, CrossReference place) {
  final from = text.find(place.ref);
  if (from.isEmpty) return const [];
  final to = place.end == place.ref ? from : text.find(place.end);
  final last = to.isEmpty || to.last < from.first ? from.last : to.last;
  return [for (var p = from.first; p <= last; p++) p];
}
