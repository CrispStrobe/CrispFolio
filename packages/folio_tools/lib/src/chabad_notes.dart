part of 'parallel_navigation.dart';

// Related translations are deliberately guarded too. Only the exact registered
// Hebrew pair has evidence, so a positional fallback would be misleading.
final _commentaryGroups = {
  for (final entry in _chabadNotes.entries)
    _judaicaEditions[entry.value.$1]!.$1: _judaicaEditions[entry.key]!.$1,
};

class _NoteIndex {
  _NoteIndex(String rows) {
    for (final line in rows.split('\n')) {
      final split = line.indexOf('|');
      final paragraph = line.substring(0, split), note = line.substring(split + 1);
      (forward[paragraph] ??= []).add(note);
      reverse[note] = paragraph;
    }
  }

  final forward = <String, List<String>>{};
  final reverse = <String, String>{};
}

final _noteIndices = <String, _NoteIndex>{};

ParallelSuggestions _commentaryAt(Pack source, String ref, Pack target) {
  const none = (method: 'none', choices: <ParallelPreview>[]);
  final forward = _chabadNotes.containsKey(source.info.id);
  final base = forward ? source : target;
  final notes = forward ? target : source;
  final data = _chabadNotes[base.info.id];
  if (data == null || data.$1 != notes.info.id) return none;
  final index = _noteIndices[base.info.id] ??= _NoteIndex(data.$2);
  final addresses = forward ? index.forward[ref] : <String>[?index.reverse[ref]];
  if (addresses == null) return none;
  final choices = <ParallelPreview>[];
  for (final address in addresses) {
    final p = _exactPassage(target, address);
    if (p == null) continue;
    final at = target.start(p);
    final text = _preview(target, p, at);
    if (text.isNotEmpty) choices.add((passage: p, token: at, text: text));
  }
  return choices.isEmpty ? none : (method: 'commentary-quote', choices: choices);
}
