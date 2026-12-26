import 'package:folio_core/folio_core.dart';

/// A token fixed by the source, such as a TEI `<w>`, at character positions.
typedef FixedToken = ({int start, int end, Map<String, String> layers});

/// Computes the token character spans of [text], respecting any [fixed] tokens.
List<FixedToken> tokenSpans(String text, {List<FixedToken> fixed = const []}) {
  final spans = <FixedToken>[];
  var next = 0;
  for (final m in wordPattern.allMatches(text)) {
    while (next < fixed.length && fixed[next].end <= m.start) {
      spans.add(fixed[next++]);
    }
    if (next < fixed.length && fixed[next].start < m.end) {
      // Inside or across a fixed token: keep only what lies outside it.
      var from = m.start;
      while (next < fixed.length && fixed[next].start < m.end) {
        if (from < fixed[next].start) {
          spans.add((start: from, end: fixed[next].start, layers: const {}));
        }
        from = fixed[next].end;
        if (from > m.end) break;
        spans.add(fixed[next++]);
      }
      if (from < m.end) spans.add((start: from, end: m.end, layers: const {}));
    } else {
      spans.add((start: m.start, end: m.end, layers: const {}));
    }
  }
  spans.addAll(fixed.skip(next));
  return spans;
}

/// Adds [text] to the pack as one passage and returns, for each character
/// position in [marks], the token it falls on.
List<int> addPassage(
  PackBuilder pack,
  String ref,
  String text, {
  List<FixedToken> fixed = const [],
  List<int> marks = const [],
}) {
  final spans = tokenSpans(text, fixed: fixed);

  final first = pack.tokenCount;
  pack.passage(ref, lead: spans.isEmpty ? text : text.substring(0, spans.first.start));
  for (var i = 0; i < spans.length; i++) {
    final end = i + 1 < spans.length ? spans[i + 1].start : text.length;
    pack.token(
      text.substring(spans[i].start, spans[i].end),
      after: text.substring(spans[i].end, end),
      layers: spans[i].layers,
    );
  }
  return [for (final mark in marks) first + spans.where((s) => s.end <= mark).length];
}

/// Stands in a text for the place of a note, see [addNoted].
const noteMark = '\uE000';

/// Adds [text] to the pack as one passage, with its [notes] at the words that
/// they follow. A [noteMark] stands for each of them, in their order.
void addNoted(PackBuilder pack, String ref, String text, List<({String n, String text})> notes) {
  final parts = text.split(noteMark), marks = <int>[];
  for (final part in parts.take(parts.length - 1)) {
    marks.add((marks.lastOrNull ?? 0) + part.length);
  }
  final tokens = addPassage(pack, ref, parts.join(), marks: marks);
  for (final (i, token) in tokens.indexed) {
    pack.annotations.add(
      Annotation('note', token, token, {'n': notes[i].n, 'text': notes[i].text}),
    );
  }
}
