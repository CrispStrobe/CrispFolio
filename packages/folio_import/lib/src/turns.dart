import 'package:folio_core/folio_core.dart';

import 'macrobius_turns.dart';
import 'report.dart';

/// Who speaks in a dialogue that an author narrates, without names set before the turns: [by] whom it is told,
/// and a line for each change, `place|words of the narrator|speaker`.
///
/// The words are those that introduce a speech, `Et Avienus:`, or the first and the last of them with `…` between.
/// They are the narrator's, and what follows is the speaker's up to the next line. Without words
/// the speech begins with the passage, and after `^` stand its own first words: `Verum, ait ille. ^Ecce iam`.
typedef Turns = ({String by, String turns});

/// Writes [speakerLayer] for a narrated dialogue whose turns somebody has told, and leaves other texts as they are.
///
/// If a line does not fit the text, it is another state of it, where the turns could be anywhere: it gets none,
/// and a warning.
void nameTurns(ImportResult result, String id, {Map<String, Turns> turns = macrobiusTurns}) {
  final told = turns[id];
  if (told == null) return;
  final pack = result.pack, words = pack.words, places = pack.places;
  final layer = List.filled(words.length, told.by);
  var last = 0;
  for (final line in told.turns.trim().split('\n')) {
    final [ref, said, speaker] = line.split('|');
    final place = places[ref];
    final found = place == null ? null : _find(words, said, place.$1, place.$2);
    if (found == null || found.$1 < last) {
      result.warn('turns of a dialogue that do not fit the text');
      return;
    }
    layer.fillRange(found.$1, found.$2, told.by);
    layer.fillRange(last = found.$2, layer.length, speaker);
  }
  pack.layer(speakerLayer, layer);
}

/// Where the narrator's words [said] begin and end between [start] and [end].
(int, int)? _find(List<String> words, String said, int start, int end) {
  if (said.isEmpty) return (start, start);
  int? at(String phrase, int from) {
    final sought = [for (final m in wordPattern.allMatches(phrase)) m[0]!];
    for (var i = from; i + sought.length <= end; i++) {
      if (sought.indexed.every((w) => words[i + w.$1] == w.$2)) return i;
    }
    return null;
  }

  final parts = said.replaceFirst('^', '').split('…');
  final first = at(parts.first, start);
  if (first == null || said.startsWith('^')) return first == null ? null : (first, first);
  final close = at(parts.last, first);
  return close == null ? null : (first, close + wordPattern.allMatches(parts.last).length);
}
