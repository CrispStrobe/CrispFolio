part of 'parallel_navigation.dart';

bool _isStudySource(PackInfo info) => hasBibleNotes(info) || _judaicaEditions.containsKey(info.id);

/// Reserve these pairs even when metadata drift prevents a positive match.
bool bibleStudyPair(PackInfo a, PackInfo b) =>
    a.references == 'bible' && _isStudySource(b) || b.references == 'bible' && _isStudySource(a);

/// Rank known verse mappings and the exact editions with verified citations.
/// Other pairs are still guarded against positional guesses.
bool hasBibleStudyEvidence(PackInfo a, PackInfo b) {
  if (!bibleStudyPair(a, b)) return false;
  final source = a.references == 'bible' ? b : a;
  if (hasBibleNotes(source)) return true;
  return source.language == 'he' &&
      source.references == 'plain' &&
      source.numbering == null &&
      _judaicaEditions[source.id]?.$2 == source.edition &&
      (_noteVerses.containsKey(source.id) || _chabadNotePairs.values.contains(source.id));
}

final _studyCache = Expando<Expando<_StudyLinks>>();

_StudyLinks _studyLinks(Pack bible, Pack notes) {
  final byNotes = _studyCache[bible] ??= Expando<_StudyLinks>();
  return byNotes[notes] ??= _StudyLinks(bible, notes);
}

// Join only the pinned note addresses for this exact Hebrew edition.
final _viaNotes = <String, Map<String, Set<String>>>{};

Map<String, Set<String>> _fromNotes(String id) {
  final table = _noteVerses[id];
  final rows = chabad_data.chabadNotePayload(id);
  if (table == null || rows == null) return const {};
  return _viaNotes.putIfAbsent(id, () {
    final index = _noteIndices[id] ??= _NoteIndex(rows);
    final out = <String, Set<String>>{};
    for (final line in table.split('\n')) {
      final [note, verse] = line.split('|');
      final base = index.reverse[note];
      if (base != null) (out[base] ??= <String>{}).add(verse);
    }
    return out;
  });
}

class _StudyLinks {
  final byVerse = <int, List<int>>{}, byNote = <int, List<int>>{};
  String method = 'verse-commentary';

  _StudyLinks(Pack bible, Pack notes) {
    final info = notes.info;
    final native = info.references == 'commentary';
    final structural = native || _verseShape(info) != null;
    if (_otzarBibleLinks.containsKey(info.id) && !structural) return;
    if (!native) {
      final entry = _judaicaEditions[info.id];
      if (entry == null ||
          entry.$2 != info.edition ||
          entry.$3 != info.language ||
          info.references != 'plain' ||
          info.numbering != null) {
        return;
      }
      if (!structural && info.language != 'he') return;
    }
    final indirect = _fromNotes(info.id);
    if (!structural) method = indirect.isEmpty ? 'verse-citation' : 'verse-via-note';
    final verses = <int, List<int>>{};
    for (var i = 0; i < bible.passageCount; i++) {
      final ref = bible.refs[i];
      if (verseCode(ref) == null || _exactPassage(bible, ref) != i) continue;
      for (final local in correspondingRefs(ref, bible.info, info)) {
        final code = verseCode(local);
        if (code != null) (verses[code] ??= []).add(i);
      }
    }
    final codes = verses.keys.toList()..sort();
    for (var i = 0; i < notes.passageCount; i++) {
      final ref = notes.refs[i];
      if (native ? notes.end(i) <= notes.start(i) : _exactPassage(notes, ref) != i) continue;
      final targets = <int>{};
      if (structural) {
        final address = native ? ref.split('~').first : judaicaVerse(info, ref);
        if (address == null) continue;
        final ends = address.split('-');
        if (ends.length > 2) continue;
        final start = verseCode(ends.first), end = verseCode(ends.last);
        if (start == null || end == null || end < start) continue;
        if (start == end) {
          targets.addAll(verses[start] ?? const []);
        } else {
          var low = 0, high = codes.length;
          while (low < high) {
            final mid = (low + high) ~/ 2;
            if (codes[mid] < start) {
              low = mid + 1;
            } else {
              high = mid;
            }
          }
          for (var j = low; j < codes.length && codes[j] <= end; j++) {
            targets.addAll(verses[codes[j]]!);
          }
        }
      } else {
        final addresses = indirect.isEmpty
            ? hebrewBibleCitations(notes.passageText(i))
            : indirect[ref] ?? const <String>{};
        for (final citation in addresses) {
          targets.addAll(verses[verseCode(citation)] ?? const []);
        }
      }
      if (targets.isEmpty) continue;
      byNote[i] = targets.toList();
      for (final verse in targets) {
        (byVerse[verse] ??= []).add(i);
      }
    }
  }

  ParallelSuggestions at(int passage, Pack target) {
    final map = target.info.references == 'bible' ? byNote : byVerse;
    final choices = <ParallelPreview>[];
    for (final p in map[passage] ?? const <int>[]) {
      final token = target.start(p);
      final text = _preview(target, p, token);
      if (text.isNotEmpty) choices.add((passage: p, token: token, text: text));
    }
    return (method: choices.isEmpty ? 'none' : method, choices: choices);
  }
}
