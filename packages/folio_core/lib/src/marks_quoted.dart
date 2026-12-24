part of 'marks.dart';

/// Set phrases of common words are no quotations. Words count as one if their
/// order would come about by chance in fewer than one of so many texts.
const _chance = 1000000;

/// Words of a text that stand in an edition with the same letters, one after
/// the other.
class Quoted {
  Quoted._(this.pack, this.first, this.count, this.places, this._words);

  final Pack pack;

  /// The first of these words, counted from 0 among those of the text, and
  /// their number.
  final int first, count;

  /// Where they stand, as tokens from and up to.
  final List<(int, int)> places;

  /// For each word its letters as printed, or null if the places differ.
  final List<List<_Letter>?> _words;

  /// The passage of the first place.
  String get ref {
    final (from, to) = places.first;
    final a = pack.refs[pack.passageOf(from)], b = pack.refs[pack.passageOf(to - 1)];
    return a == b ? a : '$a-$b';
  }
}

/// Finds what [text] has in common with editions: stretches of [least] words
/// or more with the same letters, unless they are so common that this may be
/// chance. The longest is taken where several overlap,
/// and the first of [packs] where they are equally long.
List<Quoted> quotedIn(Iterable<Pack> packs, String text, {int least = 4}) {
  final found = <Quoted>[];
  final written = [for (final m in wordPattern.allMatches(text)) m[0]!];
  for (final pack in packs) {
    final language = pack.info.language;
    if (hasOptionalMarks(language)) found.addAll(_Stretches(pack, written, least).find());
  }
  final order = {for (final (i, q) in found.indexed) q: i};
  found.sort((a, b) => a.count != b.count ? b.count - a.count : order[a]! - order[b]!);
  final taken = List.filled(written.length, false), out = <Quoted>[];
  for (final q in found) {
    if (taken.getRange(q.first, q.first + q.count).any((t) => t)) continue;
    taken.fillRange(q.first, q.first + q.count, true);
    out.add(q);
  }
  return out..sort((a, b) => a.first - b.first);
}

class _Stretches {
  _Stretches(this.pack, List<String> written, this.least)
    : _layer = pack.layer('word') ?? pack.layer('form')!,
      _keys = [for (final w in written) _keyOf(_letters(w, familyOf(pack.info.language)))] {
    for (final w in written) {
      final form = fold(w, pack.info.language), at = _layer.terms.lowerBound(form);
      _ids.add(form.isNotEmpty && at < _layer.terms.length && _layer.terms[at] == form ? at : -1);
    }
  }

  final Pack pack;
  final int least;

  /// Whole written words, folded.
  final Layer _layer;
  final List<String> _keys;
  final _ids = <int>[];
  final _printed = <int, List<_Letter>>{};
  late final Layer _text = pack.layer('text')!;

  /// Tokens inside a written word have no value of their own.
  bool _starts(int token) => _layer.name != 'word' || _layer.value(token).isNotEmpty;

  int _next(int token) {
    do {
      token++;
    } while (token < pack.tokenCount && !_starts(token));
    return token;
  }

  int _previous(int token) {
    do {
      token--;
    } while (token >= 0 && !_starts(token));
    return token;
  }

  List<_Letter> _lettersAt(int token) => _printed[token] ??= _letters(
    [for (var t = token, end = _next(token); t < end; t++) _text.value(t)].join(),
    familyOf(pack.info.language),
  );

  bool _same(int word, int token) =>
      token >= 0 &&
      token < pack.tokenCount &&
      _layer.id(token) == _ids[word] &&
      _keyOf(_lettersAt(token)) == _keys[word];

  Iterable<Quoted> find() sync* {
    var from = 0;
    while (from + least <= _keys.length) {
      // The rarest of the next words says where to look.
      var rarest = from;
      var gap = -1;
      for (var i = from; i < from + least; i++) {
        if (_ids[i] < 0) gap = i;
        if (gap < 0 && _layer.count(_ids[i]) < _layer.count(_ids[rarest])) rarest = i;
      }
      if (gap >= 0) {
        from = gap + 1;
        continue;
      }
      final positions = Uint32List(_layer.count(_ids[rarest]));
      _layer.positions(_ids[rarest], positions, 0);
      var longest = least - 1;
      var starts = <int>[];
      for (final p in positions) {
        var token = p, i = rarest;
        while (i >= from && _same(i, token)) {
          if (i == from) break;
          i--;
          token = _previous(token);
        }
        if (i != from || !_same(from, token)) continue;
        var end = _next(p), n = rarest + 1;
        while (n < _keys.length && _same(n, end)) {
          n++;
          end = _next(end);
        }
        if (n - from > longest) {
          longest = n - from;
          starts = [token];
        } else if (n - from == longest && longest >= least) {
          starts.add(token);
        }
      }
      if (starts.isEmpty) {
        from++;
        continue;
      }
      if (_quoted(from, longest, starts) case final quoted?) yield quoted;
      from += longest;
    }
  }

  bool _byChance(int first, int count) {
    var expected = pack.tokenCount * _chance.toDouble();
    for (var i = first; i < first + count; i++) {
      expected *= _layer.count(_ids[i]) / pack.tokenCount;
    }
    return expected > 1;
  }

  /// Null if the edition has no marks there itself, or if it may be chance.
  Quoted? _quoted(int first, int count, List<int> starts) {
    // One word of the next passage, or of the one before, is chance.
    final all = [starts.first];
    while (all.length < count) {
      all.add(_next(all.last));
    }
    if (pack.passageOf(all[count - 1]) != pack.passageOf(all[count - 2])) count--;
    if (pack.passageOf(all[0]) != pack.passageOf(all[1])) {
      return count > least
          ? _quoted(first + 1, count - 1, [for (final s in starts) _next(s)])
          : null;
    }
    if (count < least) return null;
    final words = <List<_Letter>?>[], tokens = [...starts];
    var marked = 0;
    for (var i = 0; i < count; i++) {
      final all = [for (final t in tokens) _lettersAt(t)], word = all.first;
      if (word.any((l) => l.marks.isNotEmpty)) marked++;
      final sameMarks = {for (final w in all) Marker._reading(w)}.length == 1;
      final sameAccents =
          {for (final w in all) w.map((l) => l.others.join(' ')).join(',')}.length == 1;
      words.add(
        !sameMarks
            ? null
            : sameAccents
            ? word
            : [for (final l in word) _Letter(l.written, l.key, l.marks, const [])],
      );
      for (var k = 0; k < tokens.length; k++) {
        tokens[k] = _next(tokens[k]);
      }
    }
    if (marked * 2 < count || _byChance(first, count)) return null;
    return Quoted._(pack, first, count, [
      for (final (k, s) in starts.indexed) (s, tokens[k]),
    ], words);
  }
}
