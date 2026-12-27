import 'package:folio_core/folio_core.dart';

const _avic = ('alcorpus-avic-met.ar', 'alcorpus-avic-met.la');
const _fara = ('alcorpus-fara-scien.ar', 'alcorpus-fara-scien-gc.la');

/// Edition IDs are specific to the reviewed translations.
String? counterpartEdition(Pack pack) {
  if (pack.info.source != 'https://doi.org/10.5281/zenodo.21065898') return null;
  final id = pack.info.id;
  for (final (ar, la) in [_avic, _fara]) {
    if (id == ar && pack.info.language == 'ar') return la;
    if (id == la && pack.info.language == 'la') return ar;
  }
  return null;
}

// Factual coordinates only, checked against docs/alcorpus-chapters.json.
// Chapter prefix and inclusive paragraph numbers in each edition.
typedef _Span = (String, int, int);
const _links = <(String, _Span, _Span)>[
  ('alcorpus-fara-scien.ar', ('1.1', 1, 22), ('1.1', 1, 11)),
  ('alcorpus-fara-scien.ar', ('1.2', 1, 58), ('1.2', 1, 24)),
  ('alcorpus-fara-scien.ar', ('1.3', 1, 73), ('1.3', 1, 14)),
  ('alcorpus-fara-scien.ar', ('1.4', 1, 39), ('1.4', 1, 3)),
  ('alcorpus-fara-scien.ar', ('1.5', 1, 39), ('1.5', 1, 10)),
  ('alcorpus-avic-met.ar', ('1.1', 1, 18), ('1.1', 1, 11)),
  ('alcorpus-avic-met.ar', ('1.2', 1, 21), ('1.2', 1, 9)),
  ('alcorpus-avic-met.ar', ('1.3', 1, 20), ('1.3', 1, 9)),
  ('alcorpus-avic-met.ar', ('1.4', 1, 9), ('1.4', 1, 7)),
  ('alcorpus-avic-met.ar', ('1.5', 1, 27), ('1.5', 1, 10)),
  ('alcorpus-avic-met.ar', ('1.6', 1, 13), ('1.6', 1, 6)),
  ('alcorpus-avic-met.ar', ('1.7', 1, 14), ('1.7', 1, 8)),
  ('alcorpus-avic-met.ar', ('1.8', 1, 16), ('1.8', 1, 6)),
  ('alcorpus-avic-met.ar', ('2.1', 1, 10), ('2.1', 1, 7)),
  ('alcorpus-avic-met.ar', ('2.2', 1, 30), ('2.2', 1, 15)),
  ('alcorpus-avic-met.ar', ('2.3', 1, 16), ('2.3', 1, 9)),
  ('alcorpus-avic-met.ar', ('2.4', 1, 23), ('2.4', 1, 10)),
  ('alcorpus-avic-met.ar', ('3.1', 1, 10), ('3.1', 1, 6)),
  ('alcorpus-avic-met.ar', ('3.2', 1, 20), ('3.2', 1, 10)),
  ('alcorpus-avic-met.ar', ('3.3', 1, 17), ('3.3', 1, 5)),
  ('alcorpus-avic-met.ar', ('3.4', 1, 21), ('3.4', 1, 8)),
  ('alcorpus-avic-met.ar', ('3.5', 1, 15), ('3.5', 1, 8)),
  ('alcorpus-avic-met.ar', ('3.6', 1, 21), ('3.6', 1, 8)),
  ('alcorpus-avic-met.ar', ('3.7', 1, 13), ('3.7', 1, 7)),
  ('alcorpus-avic-met.ar', ('3.8', 1, 9), ('3.8', 1, 4)),
  ('alcorpus-avic-met.ar', ('3.9', 1, 21), ('3.9', 1, 9)),
  ('alcorpus-avic-met.ar', ('3.10', 1, 23), ('3.10', 1, 10)),
  ('alcorpus-avic-met.ar', ('4.1', 1, 20), ('4.1', 1, 14)),
  ('alcorpus-avic-met.ar', ('4.2', 1, 34), ('4.2', 1, 17)),
  ('alcorpus-avic-met.ar', ('4.3', 1, 16), ('4.3', 1, 6)),
  ('alcorpus-avic-met.ar', ('5.1', 1, 30), ('5.1', 1, 13)),
  ('alcorpus-avic-met.ar', ('5.2', 1, 10), ('5.2', 1, 6)),
  ('alcorpus-avic-met.ar', ('5.3', 1, 14), ('5.3', 1, 9)),
  ('alcorpus-avic-met.ar', ('5.4', 1, 14), ('5.4', 1, 10)),
  ('alcorpus-avic-met.ar', ('5.5', 1, 2), ('5.4', 11, 12)),
  ('alcorpus-avic-met.ar', ('5.6', 1, 14), ('5.6', 1, 8)),
  ('alcorpus-avic-met.ar', ('5.7', 1, 12), ('5.5', 1, 10)),
  ('alcorpus-avic-met.ar', ('5.8', 1, 10), ('5.5', 11, 17)),
  ('alcorpus-avic-met.ar', ('5.9', 1, 11), ('5.7', 1, 6)),
];

(int, int)? _bounds(Pack pack, _Span span) {
  final (chapter, first, last) = span;
  final start = pack.find('$chapter.$first');
  if (start.length != 1) return null;
  final end = start.single + last - first;
  if (end >= pack.passageCount) return null;
  for (var i = start.single; i <= end; i++) {
    if (pack.refs[i] != '$chapter.${first + i - start.single}') return null;
  }
  return (start.single, end);
}

/// Nearest paragraphs to the midpoint of the current passage, measured in
/// tokens within the reviewed range. No ordinal fallback across gaps.
List<int> counterpartPassages(Pack source, int passage, Pack target) {
  if (passage < 0 ||
      passage >= source.passageCount ||
      counterpartEdition(source) != target.info.id ||
      counterpartEdition(target) != source.info.id) {
    return const [];
  }
  final forward = source.info.language == 'ar';
  final matches = <int>[];
  for (final (id, ar, la) in _links) {
    if (id != (forward ? source : target).info.id) continue;
    final from = forward ? ar : la, to = forward ? la : ar;
    if (!source.refs[passage].startsWith('${from.$1}.')) continue;
    final a = _bounds(source, from), b = _bounds(target, to);
    if (a == null || b == null || passage < a.$1 || passage > a.$2) continue;
    final start = source.start(a.$1), size = source.end(a.$2) - start;
    if (size <= 0) continue;
    final fraction = ((source.start(passage) + source.end(passage)) / 2 - start) / size;
    final pos = target.start(b.$1) + fraction * (target.end(b.$2) - target.start(b.$1));
    double distance(int i) => pos < target.start(i)
        ? target.start(i) - pos
        : pos >= target.end(i)
        ? pos - target.end(i) + 0.001
        : 0;
    final choices = [
      for (var i = b.$1; i <= b.$2; i++)
        if (target.start(i) < target.end(i)) i,
    ];
    choices.sort((x, y) {
      final order = distance(x).compareTo(distance(y));
      return order == 0 ? x.compareTo(y) : order;
    });
    matches.addAll(choices.take(3));
  }
  return matches;
}
