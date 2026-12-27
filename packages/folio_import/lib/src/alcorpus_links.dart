import 'package:folio_core/folio_core.dart';

const _gazali = ('alcorpus-gazali-maqasid.ar', 'alcorpus-gazali-maqasid-log.la');
const _aver = ('alcorpus-aver-mcint.ar', 'alcorpus-aver-mcint.la');
const _avic = ('alcorpus-avic-met.ar', 'alcorpus-avic-met.la');
const _fara = ('alcorpus-fara-scien.ar', 'alcorpus-fara-scien-gc.la');

/// Edition IDs are specific to the reviewed translations.
String? counterpartEdition(Pack pack) {
  if (pack.info.source != 'https://doi.org/10.5281/zenodo.21065898') return null;
  final id = pack.info.id;
  for (final (ar, la) in [_avic, _fara, _gazali, _aver]) {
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
  ('alcorpus-avic-met.ar', ('6.1', 1, 17), ('6.1', 1, 11)),
  ('alcorpus-avic-met.ar', ('6.2', 1, 14), ('6.2', 1, 12)),
  ('alcorpus-avic-met.ar', ('6.3', 1, 30), ('6.3', 1, 21)),
  ('alcorpus-avic-met.ar', ('6.4', 1, 11), ('6.4', 1, 9)),
  ('alcorpus-avic-met.ar', ('6.5', 1, 54), ('6.5', 1, 26)),
  ('alcorpus-avic-met.ar', ('7.1', 1, 20), ('7.1', 1, 7)),
  ('alcorpus-avic-met.ar', ('7.2', 1, 22), ('7.2', 1, 13)),
  ('alcorpus-avic-met.ar', ('7.3', 1, 24), ('7.3', 1, 11)),
  ('alcorpus-avic-met.ar', ('8.1', 1, 18), ('8.1', 1, 9)),
  ('alcorpus-avic-met.ar', ('8.2', 1, 29), ('8.2', 1, 18)),
  ('alcorpus-avic-met.ar', ('8.3', 1, 8), ('8.3', 1, 4)),
  ('alcorpus-avic-met.ar', ('8.4', 1, 19), ('8.4', 1, 9)),
  ('alcorpus-avic-met.ar', ('8.5', 1, 14), ('8.5', 1, 6)),
  ('alcorpus-avic-met.ar', ('8.6', 1, 23), ('8.6', 1, 9)),
  ('alcorpus-avic-met.ar', ('8.7', 1, 18), ('8.7', 1, 6)),
  ('alcorpus-avic-met.ar', ('9.1', 1, 26), ('9.1', 1, 14)),
  ('alcorpus-avic-met.ar', ('9.2', 1, 26), ('9.2', 1, 18)),
  ('alcorpus-avic-met.ar', ('9.3', 1, 23), ('9.3', 1, 9)),
  ('alcorpus-avic-met.ar', ('9.4', 1, 20), ('9.4', 1, 12)),
  ('alcorpus-avic-met.ar', ('9.5', 1, 12), ('9.5', 1, 8)),
  ('alcorpus-avic-met.ar', ('9.6', 1, 25), ('9.6', 1, 11)),
  ('alcorpus-avic-met.ar', ('9.7', 1, 26), ('9.7', 1, 16)),
  ('alcorpus-avic-met.ar', ('10.1', 1, 14), ('10.1', 1, 5)),
  ('alcorpus-avic-met.ar', ('10.2', 1, 7), ('10.2', 1, 4)),
  ('alcorpus-avic-met.ar', ('10.3', 1, 6), ('10.3', 1, 5)),
  ('alcorpus-avic-met.ar', ('10.4', 1, 4), ('10.4', 1, 2)),
  ('alcorpus-avic-met.ar', ('10.4', 5, 8), ('10.4', 3, 3)),
  ('alcorpus-avic-met.ar', ('10.4', 9, 10), ('10.4', 4, 5)),
  ('alcorpus-avic-met.ar', ('10.5', 1, 3), ('10.5', 1, 1)),
  ('alcorpus-avic-met.ar', ('10.5', 4, 6), ('10.5', 2, 2)),
  ('alcorpus-avic-met.ar', ('10.5', 7, 9), ('10.5', 3, 4)),
  ('alcorpus-avic-met.ar', ('10.5', 10, 11), ('10.5', 5, 6)),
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

/// Token offsets distinguish repeated words in a paragraph. These families
/// are retrieval hints only. Never infer a translation from a shared family.
typedef CounterpartCue = ({int token, String text, int family});

final _marks = RegExp(r'[\u064b-\u0652\u0670]');
final _being = RegExp(r'^(?:ens|entis|enti|ente|entia|entium|entibus|esse)$');
final _truth = RegExp(
  r'^(?:veritas|veritat(?:is|i|em|e|es|um|ibus)|ver(?:us|a|um|i|ae|am|o|is|os|as))$',
);

List<CounterpartCue> counterpartCues(Pack pack, int passage) {
  if (passage < 0 || passage >= pack.passageCount || counterpartEdition(pack) == null) {
    return const [];
  }
  final arabic = pack.info.language == 'ar';
  final layer = pack.layer('text')!;
  final end = pack.end(passage);
  String word(int i) => layer.value(i).toLowerCase().replaceAll(_marks, '');
  final result = <CounterpartCue>[];
  for (var i = pack.start(passage); i < end; i++) {
    final w = word(i);
    final key = arabic && (w.startsWith('و') || w.startsWith('ف')) ? w.substring(1) : w;
    int? family;
    if (arabic ? key == 'الموجود' : _being.hasMatch(key)) {
      family = 1;
    } else if (arabic ? key == 'الحق' : _truth.hasMatch(key)) {
      family = 2;
    } else if (i + 2 < end &&
        (arabic
            ? key == 'موضوع' && word(i + 1) == 'هذا' && word(i + 2) == 'العلم'
            : const {'subiectum', 'subiecti', 'subiecto'}.contains(key) &&
                  const {'huius', 'istius'}.contains(word(i + 1)) &&
                  word(i + 2) == 'scientiae')) {
      family = 3;
    }
    if (family != null) {
      result.add((
        token: i,
        text: [for (var j = i; j < i + (family == 3 ? 3 : 1); j++) layer.value(j)].join(' '),
        family: family,
      ));
    }
  }
  return result;
}

// Shared TEI paragraph labels, expressed as contiguous runs of reader
// references. Three unnumbered Latin continuations have no independent ID.
const _numbered = <(_Span, _Span)>[
  (('1.1', 1, 3), ('1.1', 1, 3)),
  (('1.2', 1, 5), ('1.1.1', 1, 5)),
  (('1.3', 1, 5), ('1.1.2', 1, 5)),
  (('1.4', 1, 8), ('1.1.3', 1, 8)),
  (('1.5', 1, 18), ('1.2', 1, 18)),
  (('1.6', 1, 3), ('1.3', 1, 3)),
  (('1.6', 4, 24), ('1.3', 6, 26)),
  (('1.7', 1, 7), ('1.4', 1, 7)),
  (('1.7', 8, 21), ('1.4', 9, 22)),
  (('1.8', 1, 12), ('1.5', 1, 12)),
];

// Each Latin maneria includes nested sections. Keep their headings out of
// the results and exclude the Arabic prologue and the two later parts.
const _logic = <(_Span, String, String, int)>[
  (('1.1.1', 7, 12), '1.1.p1', '1.1.5.6', 19),
  (('1.1.2', 1, 3), '1.2.p1', '1.2.3.20', 29),
  (('1.1.3', 1, 3), '1.3.p1', '1.3.2.36', 42),
  (('1.1.4', 1, 47), '1.4.p1', '1.4.2.4.11', 103),
  (('1.1.5', 1, 25), '1.5.p1', '1.5.4.5', 26),
];

typedef _Range = (int, int);

Iterable<(_Range, _Range)> _ranges(Pack source, int passage, Pack target) sync* {
  final forward = source.info.language == 'ar';
  final arabic = forward ? source : target, latin = forward ? target : source;
  if (source.refs[passage].contains('.head')) return;
  if (arabic.info.id == _aver.$1) {
    for (final (ar, la) in _numbered) {
      final a = _bounds(source, forward ? ar : la), b = _bounds(target, forward ? la : ar);
      if (a == null || b == null || passage < a.$1 || passage > a.$2) continue;
      final other = b.$1 + passage - a.$1;
      yield ((passage, passage), (other, other));
    }
    return;
  }
  if (arabic.info.id == _gazali.$1) {
    for (final (span, first, last, count) in _logic) {
      final ar = _bounds(arabic, span);
      final start = latin.find(first), end = latin.find(last);
      if (ar == null || start.length != 1 || end.length != 1) continue;
      final la = (start.single, end.single);
      final a = forward ? ar : la;
      if (passage < a.$1 || passage > a.$2) continue;
      var found = 0;
      for (var i = la.$1; i <= la.$2; i++) {
        if (!latin.refs[i].contains('.head')) found++;
      }
      if (found == count) yield (a, forward ? la : ar);
    }
    return;
  }
  for (final (id, ar, la) in _links) {
    if (id != arabic.info.id) continue;
    final from = forward ? ar : la, to = forward ? la : ar;
    if (!source.refs[passage].startsWith('${from.$1}.')) continue;
    final a = _bounds(source, from), b = _bounds(target, to);
    if (a == null || b == null || passage < a.$1 || passage > a.$2) continue;
    yield (a, b);
  }
}

/// Nearest paragraphs to the midpoint or selected cue, measured in
/// tokens within the reviewed range. No ordinal fallback across gaps.
/// [cueHits] receives the nearby token that contributed to each suggestion.
List<int> counterpartPassages(
  Pack source,
  int passage,
  Pack target, {
  int? cueToken,
  Map<int, int>? cueHits,
}) {
  cueHits?.clear();
  if (passage < 0 ||
      passage >= source.passageCount ||
      counterpartEdition(source) != target.info.id ||
      counterpartEdition(target) != source.info.id) {
    return const [];
  }
  final cue = cueToken == null
      ? null
      : counterpartCues(source, passage).where((c) => c.token == cueToken).firstOrNull;
  final matches = <int>[];
  for (final (a, b) in _ranges(source, passage, target)) {
    final start = source.start(a.$1), size = source.end(a.$2) - start;
    if (size <= 0) continue;
    final focus = cue == null ? (source.start(passage) + source.end(passage)) / 2 : cue.token + .5;
    final fraction = (focus - start) / size;
    final pos = target.start(b.$1) + fraction * (target.end(b.$2) - target.start(b.$1));
    double distance(int i) => pos < target.start(i)
        ? target.start(i) - pos
        : pos >= target.end(i)
        ? pos - target.end(i) + 0.001
        : 0;
    final choices = [
      for (var i = b.$1; i <= b.$2; i++)
        if (target.start(i) < target.end(i) && !target.refs[i].contains('.head')) i,
    ];
    // Bound the cue bonus to 25 tokens and ignore distant matches.
    final scores = <int, double>{};
    for (final i in choices) {
      final gap = distance(i);
      var bonus = 0.0;
      if (cue != null && gap < 50) {
        for (final hit in counterpartCues(target, i)) {
          if (hit.family != cue.family) continue;
          final value = 25 - (hit.token + .5 - pos).abs() / 2;
          if (value > bonus) {
            bonus = value;
            cueHits?[i] = hit.token;
          }
        }
      }
      scores[i] = gap - bonus;
    }
    choices.sort((x, y) {
      final order = scores[x]!.compareTo(scores[y]!);
      return order == 0 ? x.compareTo(y) : order;
    });
    matches.addAll(choices.take(3));
  }
  cueHits?.removeWhere((p, _) => !matches.contains(p));
  return matches;
}
