import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

final _gap = RegExp(r'(?:\r?\n[ \t]*){2,}'), _wideGap = RegExp(r'(?:\r?\n[ \t]*){5,}');
final _space = RegExp(r'\s+'),
    _letter = RegExp('[\u05b0-\u05bd\u05bf\u05c1\u05c2\u05c7\u05d0-\u05ea]');

/// Imports a Project Ben-Yehuda plain-text work, pointed or not.
///
/// The dump's files start with the title, then whitespace or tabs and
/// sometimes a section number; blank lines separate paragraphs, or the lines of
/// a poem. The title line is dropped, each non-empty block is collapsed to one
/// passage, and blocks without letters are left out.
///
/// Notes stand at the end, each closed by an arrow back to its number in the
/// text. They go to the word that the number is attached to. The last line, which
/// names the volunteers and the address of the work, is not part of the text.
ImportResult importBenYehuda(String source, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  _work(source, result, '');
  return result;
}

/// Several works of Project Ben-Yehuda in one text, `3.1` the first passage of the third, each with
/// its title above.
ImportResult importBenYehudaWorks(List<String> sources, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  for (final (i, source) in sources.indexed) {
    _work(source, result, '${i + 1}.');
  }
  return result;
}

void _work(String source, ImportResult result, String part) {
  final first = result.pack.tokenCount;
  final lines = source.replaceAll('\uFEFF', '').trim().split(RegExp(r'\r?\n'));
  if (lines.length > 1 && lines.last.contains('https://benyehuda.org/read/')) lines.removeLast();

  var (text, notes) = _split(_unescape(lines.join('\n')));
  final numbers = _numbers(text, notes.length);
  for (final number in numbers.reversed) {
    // Of the spaces around a number that stands alone, one stays.
    var start = number.start;
    if (number.end == text.length || text[number.end].trim().isEmpty) {
      while (start > 0 && (text[start - 1] == ' ' || text[start - 1] == '\t')) {
        start--;
      }
    }
    // Where the number is all that parts two words, a space takes its place.
    final parts =
        start > 0 &&
        _letter.hasMatch(text[start - 1]) &&
        _letter.matchAsPrefix(text, number.end) != null;
    text = text.replaceRange(start, number.end, parts ? '$noteMark ' : noteMark);
  }
  final order = [for (final number in numbers) int.parse(number[0]!) - 1];
  final title = text.indexOf('\n');
  // Those of the title go to the first word.
  final titled = title < 0 ? 0 : noteMark.allMatches(text.substring(0, title)).length;
  for (final i in order.take(titled)) {
    _note(result, first, i, notes);
  }
  if (part.isNotEmpty) {
    final words = (title < 0 ? text : text.substring(0, title)).replaceAll(noteMark, '');
    result.pack.annotations.add(
      Annotation('head', first, first, {'text': words.replaceAll(_space, ' ').trim()}),
    );
  }
  var n = 0, next = titled;
  for (final block in title < 0 ? const <String>[] : text.substring(title).split(_gap)) {
    final text = block.replaceAll(_space, ' ').trim(), plain = text.replaceAll(noteMark, '');
    final from = next;
    next += noteMark.allMatches(text).length;
    final here = [for (final i in order.sublist(from, next)) (n: '${i + 1}', text: notes[i])];
    if (wordPattern.hasMatch(plain) && RegExp(r'\p{L}', unicode: true).hasMatch(plain)) {
      addNoted(result.pack, '$part${++n}', text, here);
      continue;
    }
    if (plain.isNotEmpty) result.warn('part without words left out');
    for (final i in order.sublist(from, next)) {
      _note(result, result.pack.tokenCount, i, notes);
    }
  }
  final placed = order.toSet();
  for (var i = 0; i < notes.length; i++) {
    if (placed.contains(i)) continue;
    // The rest go to the end.
    result.warn('note whose place in the text is not found');
    _note(result, result.pack.tokenCount, i, notes);
  }
}

void _note(ImportResult result, int token, int i, List<String> notes) => result.pack.annotations
    .add(Annotation('note', token, token, {'n': '${i + 1}', 'text': notes[i]}));

/// The numbers in [text] that lead to its notes, as many as count up from 1 to
/// [notes]. Most are attached to a word or a mark.
List<RegExpMatch> _numbers(String text, int notes) {
  final found = <RegExpMatch>[], before = <int>[];
  // The longest rising sequence: for each length, the least number that ends one.
  final ends = <int>[];
  int value(int i) => int.parse(found[i][0]!);
  for (final m in RegExp(r'(?<=[^\s\d])\d{1,5}(?!\d)').allMatches(text)) {
    final number = int.parse(m[0]!);
    if (number < 1 || number > notes) continue;
    var low = 0, high = ends.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      value(ends[middle]) < number ? low = middle + 1 : high = middle;
    }
    before.add(low == 0 ? -1 : ends[low - 1]);
    found.add(m);
    low == ends.length ? ends.add(found.length - 1) : ends[low] = found.length - 1;
  }
  final rising = [
    for (var i = ends.lastOrNull ?? -1; i >= 0; i = before[i]) found[i],
  ].reversed.toList();

  // The rest stand by themselves, before the word or below the title. Such a
  // number may count something else, so look only between the neighbours.
  final all = <RegExpMatch>[];
  var next = 1, from = 0;
  void fill(int number, int end) {
    for (; next < number; next++) {
      final m = RegExp('(?<!\\d)$next(?!\\d)').allMatches(text, from).firstOrNull;
      if (m == null || m.end > end) continue;
      all.add(m);
      from = m.end;
    }
  }

  for (final m in rising) {
    fill(int.parse(m[0]!), m.start);
    all.add(m);
    next = int.parse(m[0]!) + 1;
    from = m.end;
  }
  fill(notes + 1, text.length);
  return all;
}

/// The text, and the notes after it.
(String, List<String>) _split(String text) {
  final parts = text.split(RegExp('↩\uFE0E?'));
  if (parts.length < 2) return (text, const []);
  // The gap before the first note is wider than between paragraphs.
  final gap = _wideGap.allMatches(parts.first.trimRight()).lastOrNull;
  if (gap == null) return (text, const []);
  return (
    '${parts.first.substring(0, gap.start)}\n\n${parts.last}',
    [
      for (final note in [parts.first.substring(gap.end), ...parts.sublist(1, parts.length - 1)])
        note.replaceAll(_space, ' ').trim(),
    ],
  );
}

String _unescape(String text) => text
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&quot;', '"')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&');
