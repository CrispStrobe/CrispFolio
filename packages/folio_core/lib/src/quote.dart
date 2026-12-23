import 'dart:math';
import 'dart:typed_data';

import 'fold.dart';
import 'pack.dart';
import 'unicode.dart';
import 'words.dart';

/// How closely a quotation follows the text.
enum Fidelity {
  /// Same words in the same spelling. Punctuation is not compared.
  exact,

  /// Same words; spelling, accents, vowel points or capitals differ.
  spelling,

  /// Some words differ, are missing or were added.
  different,
}

/// One word where quotation and text part. Either side is empty when the
/// word is missing there.
typedef Difference = ({String quoted, String text});

/// The place in a text that a quotation comes from.
class QuoteMatch {
  QuoteMatch(this.start, this.end, this.fidelity, this.same, this.total, this.differences);

  /// Tokens [start] up to [end].
  final int start, end;
  final Fidelity fidelity;

  /// Words of the quotation found in the text, out of [total].
  final int same, total;
  final List<Difference> differences;
}

/// A written word of the text with the tokens it covers.
typedef _Written = ({int start, int end, String form});

/// Finds where [quote] stands in [pack] and how it differs from the text.
/// Returns null if less than half of its words are found together.
QuoteMatch? checkQuote(Pack pack, String quote) {
  final words = wordsOf(quote, pack.info.language);
  if (words.isEmpty) return null;
  final forms = [for (final w in words) fold(w, pack.info.language)];

  final layers = [pack.layer('form')!, ?pack.layer('word')];
  List<(Layer, int)> ids(String form) => [
    for (final l in layers)
      if (l.terms.lowerBound(form) case final i when i < l.terms.length && l.terms[i] == form)
        (l, i),
  ];

  // Every occurrence of a quoted word votes for the place where the quotation
  // would begin. Rare words weigh more, and very common ones are only asked
  // when there is nothing else.
  final found = [for (final f in forms) f.isEmpty ? const <(Layer, int)>[] : ids(f)];
  int count(List<(Layer, int)> of) => of.fold(0, (sum, t) => sum + t.$1.count(t.$2));
  final counts = [for (final f in found) count(f)];
  final present = counts.where((c) => c > 0);
  if (present.isEmpty) return null;
  final limit = max(5000, present.reduce(min));
  final tokensPerWord = _tokensPerWord(pack);
  const width = 8;
  final votes = <int, double>{};
  for (var i = 0; i < forms.length; i++) {
    if (counts[i] == 0 || counts[i] > limit) continue;
    final weight = 1 / log(2 + counts[i]);
    for (final (layer, id) in found[i]) {
      final positions = Uint32List(layer.count(id));
      layer.positions(id, positions, 0);
      for (final p in positions) {
        final bucket = (p - (i * tokensPerWord).round()) ~/ width;
        votes.update(bucket, (v) => v + weight, ifAbsent: () => weight);
        votes.update(bucket + 1, (v) => v + weight, ifAbsent: () => weight);
      }
    }
  }
  final best = votes.keys.toList()..sort((a, b) => votes[b]!.compareTo(votes[a]!));

  QuoteMatch? result;
  final reach = (forms.length * tokensPerWord * 1.3).ceil() + 2 * width;
  for (final bucket in best.take(6)) {
    final from = max(0, (bucket - 2) * width);
    final to = min(pack.tokenCount, bucket * width + reach);
    final match = _align(pack, words, forms, _written(pack, from, to));
    if (match != null && (result == null || match.same > result.same)) result = match;
  }
  return result != null && result.same * 2 >= result.total ? result : null;
}

double _tokensPerWord(Pack pack) {
  final word = pack.layer('word');
  if (word == null) return 1;
  // Tokens inside a word have an empty value, which sorts first.
  final inner = word.terms[0].isEmpty ? word.count(0) : 0;
  return pack.tokenCount / max(1, pack.tokenCount - inner);
}

List<_Written> _written(Pack pack, int from, int to) {
  final form = pack.layer('form')!, word = pack.layer('word');
  if (word == null) {
    return [for (var i = from; i < to; i++) (start: i, end: i + 1, form: form.value(i))];
  }
  final out = <_Written>[];
  for (var i = from; i < to; i++) {
    final value = word.value(i);
    if (value.isEmpty) continue;
    var end = i + 1;
    while (end < pack.tokenCount && word.value(end).isEmpty) {
      end++;
    }
    out.add((start: i, end: end, form: value));
  }
  return out;
}

/// Aligns the whole quotation with the best stretch of [text].
QuoteMatch? _align(Pack pack, List<String> words, List<String> forms, List<_Written> text) {
  final n = forms.length, m = text.length;
  final cost = List.generate(n + 1, (i) => Uint32List(m + 1));
  for (var i = 1; i <= n; i++) {
    cost[i][0] = i;
    for (var j = 1; j <= m; j++) {
      cost[i][j] = min(
        cost[i - 1][j - 1] + (forms[i - 1] == text[j - 1].form ? 0 : 1),
        1 + min(cost[i - 1][j], cost[i][j - 1]),
      );
    }
  }
  var end = 0;
  for (var j = 1; j <= m; j++) {
    if (cost[n][j] < cost[n][end]) end = j;
  }
  final layer = pack.layer('text')!;
  String original(_Written w) => [for (var t = w.start; t < w.end; t++) layer.value(t)].join();

  var i = n, j = end, same = 0, spelling = false;
  final differences = <Difference>[];
  while (i > 0) {
    if (j > 0) {
      final equal = forms[i - 1] == text[j - 1].form;
      if (cost[i][j] == cost[i - 1][j - 1] + (equal ? 0 : 1)) {
        i--;
        j--;
        final printed = original(text[j]);
        if (equal) {
          same++;
          if (compose(printed) != compose(words[i])) {
            spelling = true;
            differences.add((quoted: words[i], text: printed));
          }
        } else {
          differences.add((quoted: words[i], text: printed));
        }
        continue;
      }
      if (cost[i][j] == cost[i][j - 1] + 1) {
        j--;
        differences.add((quoted: '', text: original(text[j])));
        continue;
      }
    }
    i--;
    differences.add((quoted: words[i], text: ''));
  }
  if (j == end) return null;
  return QuoteMatch(
    text[j].start,
    text[end - 1].end,
    cost[n][end] > 0
        ? Fidelity.different
        : spelling
        ? Fidelity.spelling
        : Fidelity.exact,
    same,
    n,
    differences.reversed.toList(),
  );
}
