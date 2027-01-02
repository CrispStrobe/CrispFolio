part of 'parallel_navigation.dart';

// Lightweight base -> notes edition pairs stay eager so navigation guards
// work synchronously without loading the 409 KB note-address tables on web.
const _chabadNotePairs = <String, String>{
  'judaica-etext-b.sefaria-tc-f2cf82c8728e-he': 'judaica-etext-b.sefaria-tc-7c85740e436b-he',
  'judaica-etext-b.sefaria-tc-7ae771c3e65b-he': 'judaica-etext-b.sefaria-tc-f0a0186c470e-he',
};

/// Whether [id] participates in a registered Chabad commentary-note pair.
bool isChabadNotePack(String id) =>
    _chabadNotePairs.containsKey(id) || _chabadNotePairs.values.contains(id);

/// Whether the Chabad commentary note tables are loaded (always `true` on VM).
bool get chabadNotesLoaded => chabad_data.chabadNotesLoaded;

/// Ensures the deferred Chabad commentary note tables are loaded on web builds.
Future<void> ensureChabadNotesLoaded() => chabad_data.ensureChabadNotesLoaded();

// Related translations are deliberately guarded too. Only the exact registered
// Hebrew pair has evidence, so a positional fallback would be misleading.
final _commentaryGroups = {
  for (final entry in _chabadNotePairs.entries)
    _judaicaEditions[entry.value]!.$1: _judaicaEditions[entry.key]!.$1,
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
  final forward = _chabadNotePairs.containsKey(source.info.id);
  final base = forward ? source : target;
  final notes = forward ? target : source;
  if (_chabadNotePairs[base.info.id] != notes.info.id) return none;
  final rows = chabad_data.chabadNotePayload(base.info.id);
  if (rows == null) return none;
  final index = _noteIndices[base.info.id] ??= _NoteIndex(rows);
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
