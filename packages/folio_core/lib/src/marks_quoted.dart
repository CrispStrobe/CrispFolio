part of 'marks.dart';

/// Set phrases of common words are no quotations. Words count as one if their
/// order would come about by chance in fewer than one of so many texts.
const _chance = 1000000;

/// Words of a text that stand in an edition with the same letters (or in
/// another spelling of the same words), one after the other.
class Quoted {
  Quoted._(this.pack, this.first, this.count, this.places, this._words);

  final Pack pack;

  /// The first of these words, counted from 0 among those of the text, and
  /// their number.
  final int first, count;

  /// Where they stand, as tokens from and up to.
  final List<(int, int)> places;

  /// For each word its letters as printed (mapped to the text's own letters
  /// when spellings differ), or null if places differ or marks cannot be mapped.
  final List<List<_Letter>?> _words;

  /// The passage of the first place.
  String get ref {
    final (from, to) = places.first;
    final a = pack.refs[pack.passageOf(from)], b = pack.refs[pack.passageOf(to - 1)];
    return a == b ? a : '$a-$b';
  }
}

/// Finds what [text] has in common with editions: stretches of [least] words
/// or more with the same letters (or another spelling), unless they are so
/// common that this may be chance. The longest is taken where several overlap,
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

/// A written word of an edition.
class _Printed {
  _Printed(String text, String language, String family) : letters = _letters(text, family) {
    key = _keyOf(letters);
    variant = spellingKey(fold(key, language), language);
  }

  /// Several texts share them, so they stay as they are.
  final List<_Letter> letters;
  late final String key, variant;
}

/// What was worked out of an edition's words, by the id of their text, or by the
/// text itself where a word has several tokens.
final _printed = Expando<Map<Object, _Printed>>();

class _Stretches {
  _Stretches(this.pack, List<String> written, this.least)
    : _family = familyOf(pack.info.language),
      _layer = pack.layer('word') ?? pack.layer('form')!,
      _words = [for (final w in written) _letters(w, familyOf(pack.info.language))],
      _variants = [
        for (final w in written) spellingKey(fold(w, pack.info.language), pack.info.language),
      ] {
    for (var i = 0; i < written.length; i++) {
      _keys.add(_keyOf(_words[i]));
      final form = fold(written[i], pack.info.language), at = _layer.terms.lowerBound(form);
      _ids.add(form.isNotEmpty && at < _layer.terms.length && _layer.terms[at] == form ? at : -1);
    }
  }

  final Pack pack;
  final int least;
  final String _family;

  /// Whole written words, folded.
  final Layer _layer;
  final List<List<_Letter>> _words;
  final _keys = <String>[];
  final List<String> _variants;
  final _ids = <int>[];
  late final Map<Object, _Printed> _known = _printed[pack] ??= {};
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

  _Printed _printedAt(int token) {
    final end = _next(token), id = _text.id(token);
    if (end == token + 1) {
      return _known[id] ??= _Printed(_text.terms[id], pack.info.language, _family);
    }
    final text = [for (var t = token; t < end; t++) _text.value(t)].join();
    return _known[text] ??= _Printed(text, pack.info.language, _family);
  }

  List<_Letter> _lettersAt(int token) => _printedAt(token).letters;

  bool _exact(int word, int token) =>
      token >= 0 &&
      token < pack.tokenCount &&
      _layer.id(token) == _ids[word] &&
      _printedAt(token).key == _keys[word];

  /// Whether [word] matches [token] either with identical letters or as a
  /// known spelling variant whose existing marks do not conflict.
  bool _same(int word, int token) {
    if (token < 0 || token >= pack.tokenCount) return false;
    if (_exact(word, token)) return true;
    final variant = _variants[word];
    if (variant.length < 2) return false;
    final printed = _printedAt(token), edition = printed.letters;
    if (printed.variant != variant) return false;
    // If the input already carries marks, they must agree with the edition.
    final mapped = _mapVariant(_words[word], edition, _family);
    if (mapped != null) return Marker._agrees(_words[word], Marker._reading(mapped).split(','));
    return !_words[word].any((l) => l.marks.isNotEmpty);
  }

  /// Transfers [edition]'s marks onto [word]'s letter sequence when they differ
  /// only by Hebrew mater lectionis (`ו`/`י`) or by equal-length orthographic
  /// variants (such as Arabic hamza-less alif). Null when letters cannot be
  /// aligned unambiguously.
  static List<_Letter>? _mapVariant(List<_Letter> word, List<_Letter> edition, String family) {
    final a = [
      for (final l in word)
        if (l.key.isNotEmpty) l,
    ];
    final b = [
      for (final l in edition)
        if (l.key.isNotEmpty) l,
    ];
    if (a.length == b.length) {
      return [
        for (var i = 0; i < a.length; i++)
          _Letter(a[i].written, a[i].key, List.of(b[i].marks), List.of(b[i].others)),
      ];
    }
    if (family != 'hebrew') return null;
    // Align consonants, allowing internal mater lectionis ו or י on either side.
    final out = <_Letter>[];
    var i = 0, j = 0;
    while (i < a.length && j < b.length) {
      if (a[i].key == b[j].key) {
        out.add(_Letter(a[i].written, a[i].key, List.of(b[j].marks), List.of(b[j].others)));
        i++;
        j++;
      } else if (i > 0 && (a[i].key == 'ו' || a[i].key == 'י')) {
        // Plene mater lectionis in the text: move holam onto ו (אֱלֹהִים -> אֱלוֹהִים).
        final marks = <int>[];
        if (a[i].key == 'ו' && out.isNotEmpty && out.last.marks.remove(0x5B9)) {
          marks.add(0x5B9);
        }
        out.add(_Letter(a[i].written, a[i].key, marks, const []));
        i++;
      } else if (j > 0 && (b[j].key == 'ו' || b[j].key == 'י')) {
        // Defective spelling in the text: move holam male back onto the letter before.
        if (b[j].key == 'ו' && b[j].marks.contains(0x5B9) && out.isNotEmpty) {
          if (!out.last.marks.contains(0x5B9)) out.last.marks.add(0x5B9);
        }
        j++;
      } else {
        return null;
      }
    }
    while (i < a.length) {
      if (i > 0 && (a[i].key == 'ו' || a[i].key == 'י')) {
        out.add(_Letter(a[i].written, a[i].key, const [], const []));
        i++;
      } else {
        return null;
      }
    }
    while (j < b.length) {
      if (j > 0 && (b[j].key == 'ו' || b[j].key == 'י')) {
        j++;
      } else {
        return null;
      }
    }
    return out;
  }

  Iterable<Quoted> find() sync* {
    var from = 0;
    while (from + least <= _keys.length) {
      // The rarest exact word in the next window says where to look.
      var rarest = -1;
      for (var i = from; i < from + least; i++) {
        if (_ids[i] < 0) continue;
        if (rarest < 0 || _layer.count(_ids[i]) < _layer.count(_ids[rarest])) rarest = i;
      }
      if (rarest < 0) {
        from += least;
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
      if (_quoted(from, longest, starts) case final quoted?) {
        yield quoted;
        from += longest;
      } else {
        from++;
      }
    }
  }

  bool _byChance(List<int> tokens) {
    var expected = pack.tokenCount * _chance.toDouble();
    for (final t in tokens) {
      expected *= _layer.count(_layer.id(t)) / pack.tokenCount;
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
    final firstTokens = <int>[];
    var marked = 0, exact = 0;
    for (var i = 0; i < count; i++) {
      firstTokens.add(tokens.first);
      final isExact = _exact(first + i, tokens.first);
      // Same folded form (e.g. Arabic differing only in hamza) counts as a
      // verbatim anchor alongside exact-letter words.
      if (isExact || (_ids[first + i] >= 0 && _layer.id(tokens.first) == _ids[first + i])) {
        exact++;
      }
      final editions = [for (final t in tokens) _lettersAt(t)];
      final mapped = isExact
          ? editions
          : [for (final e in editions) _mapVariant(_words[first + i], e, _family)];
      if (mapped.any((m) => m == null)) {
        words.add(null);
      } else {
        final resolved = mapped.cast<List<_Letter>>();
        final word = resolved.first;
        if (word.any((l) => l.marks.isNotEmpty)) marked++;
        final sameMarks = {for (final w in resolved) Marker._reading(w)}.length == 1;
        final sameAccents =
            {for (final w in resolved) w.map((l) => l.others.join(' ')).join(',')}.length == 1;
        words.add(
          !sameMarks
              ? null
              : sameAccents
              ? word
              : [for (final l in word) _Letter(l.written, l.key, l.marks, const [])],
        );
      }
      for (var k = 0; k < tokens.length; k++) {
        tokens[k] = _next(tokens[k]);
      }
    }
    // Require at least half of the stretch (and at least two words) to match verbatim.
    if (exact < 2 || exact * 2 < count) return null;
    if (marked * 2 < count || _byChance(firstTokens)) return null;
    return Quoted._(pack, first, count, [
      for (final (k, s) in starts.indexed) (s, tokens[k]),
    ], words);
  }
}
