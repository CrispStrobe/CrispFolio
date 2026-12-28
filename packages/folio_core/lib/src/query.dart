import 'dart:typed_data';

import 'fold.dart';
import 'judaeo_arabic.dart';
import 'pack.dart';
import 'similar.dart';
import 'speakers.dart';
import 'strongs.dart';

/// Tokens [start] up to [end] that match one part of a query.
typedef Span = ({int start, int end});

/// A passage in which every part of a query occurs.
typedef Hit = ({int passage, List<Span> spans});

/// A parsed query. The language, by example:
///
/// * `λογος αρχη`: both words in the same passage, accents optional
/// * `"εν αρχη"`: a phrase, also across a passage boundary
/// * `"εν ..2 λογος"`: up to two words in between
/// * `lemma:λεγω`, `morph:V-A*`: other layers; `*` and `?`
/// * `strong:G25`, `strong:3056`: Strong’s numbers, however the text writes them
/// * `lemma:λογος|ρημα`: either value; `lemma:λογος&morph:N-D*`: both on one word
/// * `domain:trust`, `domain:speak,_talk`: words by what they mean, where a
///   dictionary said it
/// * `speaker:Origen θεος`: only in extracts from him, where a commentary names whom it quotes
/// * `gloss:"to kill"`, or `gloss:to_kill`: a value of several words
/// * `text=λόγος`: exact spelling with `=`
/// * `iustitia~`: also spelled as scribes and early printers do, `iusticia`;
///   `iustitia~1`: and with one wrong letter, as after text recognition
/// * `θεος NEAR/5 λογος`: within five words, in any order
/// * `-lemma:θεος`: not in the passage
class Query {
  Query._(this._units);

  final List<_Unit> _units;

  static Query parse(String source) => Query._(_Parser(source).parse());

  /// The layers the query names, such as `lemma`.
  Set<String> get layers => {
    for (final u in _units)
      for (final p in u.phrases)
        for (final w in p.words)
          for (final t in w.tests) ?t.layer,
  };

  /// Throws if the query names a layer that [pack] does not have. Without
  /// this, such a query would find nothing and look like a real answer.
  void checkLayers(Pack pack) {
    for (final layer in layers) {
      if (!pack.queryLayers.contains(layer)) {
        throw FormatException(
          '${pack.info.id} has no "$layer". It has: ${pack.queryLayers.join(', ')}',
        );
      }
    }
  }

  /// The first word of each turn, of spans that follow each other.
  static List<Span> _turns(List<Span> spans) => [
    for (final (i, s) in spans.indexed)
      if (i == 0 || spans[i - 1].end < s.start) s,
  ];

  /// All matching passages in text order.
  List<Hit> run(Pack pack) {
    // Start with the rarest part. The others then only matter in the passages
    // it was found in.
    final units = [for (final u in _units) u.bind(pack)]
      ..sort((a, b) => a.negative != b.negative ? (a.negative ? 1 : -1) : a.cost.compareTo(b.cost));
    Map<int, List<Span>>? found;
    // Whose words these are is no word that was looked for, but says which ones count.
    final speakers = [
      for (final u in units)
        if (u.isSpeaker) u,
    ];
    final others = units.any((u) => !u.negative && !u.isSpeaker);
    for (final unit in units) {
      final here = unit.byPassage(found);
      if (unit.isSpeaker) {
        if (others) {
          if (unit.negative) continue;
          here.updateAll((_, _) => []);
        } else {
          // A mark for each turn is enough.
          here.updateAll((_, spans) => _turns(spans));
        }
      } else if (speakers.isNotEmpty && !unit.negative) {
        here.updateAll(
          (_, spans) => [
            for (final s in spans)
              if (speakers.every((u) => u.speaks(s.start) != u.negative)) s,
          ],
        );
        here.removeWhere((_, spans) => spans.isEmpty);
      }
      if (unit.negative) {
        here.keys.forEach(found!.remove);
        continue;
      }
      final earlier = found;
      if (earlier != null) {
        here.removeWhere((passage, _) => !earlier.containsKey(passage));
        here.forEach((passage, spans) => spans.addAll(earlier[passage]!));
      }
      found = here;
      if (found.isEmpty) return const [];
    }
    return [
      for (final p in found!.keys.toList()..sort())
        (passage: p, spans: found[p]!..sort((a, b) => a.start.compareTo(b.start))),
    ];
  }
}

/// Phrases joined by NEAR, or a single phrase. A word is a phrase of one.
class _Unit {
  _Unit(this.negative, this.phrases, this.distances);

  final bool negative;
  final List<_Phrase> phrases;
  final List<int> distances;

  /// Whether it asks for nothing but whose words the passage has.
  bool get isSpeaker =>
      phrases.every((p) => p.words.every((w) => w.tests.every((t) => t.layer == speakerLayer)));

  _BoundUnit bind(Pack pack) =>
      _BoundUnit(pack, negative, isSpeaker, [for (final p in phrases) p.bind(pack)], distances);
}

class _BoundUnit {
  _BoundUnit(this._pack, this.negative, this.isSpeaker, this._phrases, this._distances);

  final Pack _pack;
  final bool negative, isSpeaker;
  final List<_BoundPhrase> _phrases;
  final List<int> _distances;

  /// Positions that have to be looked at.
  late final int cost = _phrases.map((p) => p.cost).reduce((a, b) => a < b ? a : b);

  /// Whether the word at [token] is by whom this asks for: by its own mark, or if it has
  /// none, by those of its passage.
  bool speaks(int token) {
    if (_names?.value(token).isNotEmpty ?? false) return _saidAt(token);
    final p = _pack.passageOf(token);
    for (var t = _pack.start(p); t < _pack.end(p); t++) {
      if (_saidAt(t)) return true;
    }
    return false;
  }

  late final _names = _pack.layer(speakerLayer);
  bool _saidAt(int token) => _phrases.any((p) => p.words.first.end(token) >= 0);

  /// Matches by passage. With [only], other passages may be left out.
  Map<int, List<Span>> byPassage(Map<int, List<Span>>? only) {
    final out = <int, List<Span>>{};
    final word = _phrases.length == 1 ? _phrases.single.single : null;
    if (only != null && word != null) {
      var tokens = 0;
      for (final p in only.keys) {
        tokens += _pack.end(p) - _pack.start(p);
      }
      if (tokens < cost) {
        for (final p in only.keys) {
          for (var t = _pack.start(p); t < _pack.end(p); t++) {
            final end = word.end(t);
            if (end >= 0) (out[p] ??= []).add((start: t, end: end));
          }
        }
        return out;
      }
    }
    var passage = 0;
    for (final span in _match()) {
      if (span.start >= _pack.end(passage)) passage = _pack.passageOf(span.start);
      if (only != null && !only.containsKey(passage)) continue;
      (out[passage] ??= []).add(span);
    }
    return out;
  }

  List<Span> _match() {
    var spans = _phrases.first.match();
    for (var i = 1; i < _phrases.length; i++) {
      spans = _near(spans, _phrases[i].match(), _distances[i - 1]);
    }
    return spans;
  }

  static List<Span> _near(List<Span> a, List<Span> b, int distance) {
    final out = <Span>[];
    var from = 0;
    for (final x in a) {
      while (from < b.length && b[from].end + distance < x.start) {
        from++;
      }
      for (var i = from; i < b.length && b[i].start <= x.end + distance; i++) {
        final y = b[i];
        if (y.start < x.end && x.start < y.end) continue; // the same words
        out.add((start: x.start < y.start ? x.start : y.start, end: x.end > y.end ? x.end : y.end));
      }
    }
    return out..sort((x, y) => x.start.compareTo(y.start));
  }
}

class _Phrase {
  _Phrase(this.words, this.gaps);

  final List<_Word> words;

  /// Most words allowed before `words[i + 1]`.
  final List<int> gaps;

  _BoundPhrase bind(Pack pack) => _BoundPhrase(pack, [for (final w in words) w.bind(pack)], gaps);
}

class _BoundPhrase {
  _BoundPhrase(this.pack, this.words, this.gaps);

  final Pack pack;
  final List<_BoundWord> words;
  final List<int> gaps;

  int get cost => words.map((w) => w.cost).reduce((a, b) => a < b ? a : b);

  /// The word, if there is only one.
  _BoundWord? get single => words.length == 1 ? words.single : null;

  List<Span> match() {
    if (words.any((w) => w.cost == 0)) return const [];
    // Walk the rarest word and test its neighbours in the columns: no other
    // position list has to be read.
    var pivot = 0;
    for (var i = 1; i < words.length; i++) {
      if (words[i].cost < words[pivot].cost) pivot = i;
    }
    int right(int i, int at) {
      if (i == words.length) return at;
      for (var gap = 0; gap <= gaps[i - 1] && at + gap < pack.tokenCount; gap++) {
        final end = words[i].end(at + gap);
        if (end < 0) continue;
        final last = right(i + 1, end);
        if (last >= 0) return last;
      }
      return -1;
    }

    // One pivot can belong to several beginnings, so collect them all and
    // read each one forwards.
    final starts = <int>{};
    void left(int i, int at) {
      if (i < 0) {
        starts.add(at);
        return;
      }
      for (var gap = 0; gap <= gaps[i] && at - gap > 0; gap++) {
        for (var length = 1; length <= words[i].longest && length <= at - gap; length++) {
          final start = at - gap - length;
          if (words[i].end(start) == at - gap) left(i - 1, start);
        }
      }
    }

    for (final at in words[pivot].candidates()) {
      if (words[pivot].end(at) >= 0) left(pivot - 1, at);
    }
    final out = <Span>[];
    for (final start in starts.toList()..sort()) {
      final end = right(1, words.first.end(start));
      if (end >= 0) out.add((start: start, end: end));
    }
    return out;
  }
}

/// Conditions on one word.
class _Word {
  _Word(this.tests);

  final List<_Test> tests;

  _BoundWord bind(Pack pack) => _BoundWord(pack, [for (final t in tests) t.bind(pack)]);
}

class _BoundWord {
  _BoundWord(this._pack, this._tests) {
    for (final t in _tests) {
      if (t.cost < _cheapest.cost) _cheapest = t;
    }
  }

  final Pack _pack;
  final List<_BoundTest> _tests;
  late _BoundTest _cheapest = _tests.first;

  int get cost => _cheapest.cost;

  /// Most tokens one written word may consist of.
  late final int longest = _pack.hasLayer('word') ? 8 : 1;

  Uint32List candidates() => _cheapest.positions();

  /// The end of the match that starts at [token], or -1.
  int end(int token) {
    var end = token + 1;
    for (final t in _tests) {
      final e = t.end(token);
      if (e < 0) return -1;
      if (e > end) end = e;
    }
    return end;
  }
}

class _Test {
  _Test(this.layer, this.exact, this.values);

  final String? layer;
  final bool exact;
  final List<String> values;

  _BoundTest bind(Pack pack) {
    if (layer == null) {
      final folded = {
        for (final v in values) ...judaeoArabicSearchForms(v, targetLanguage: pack.info.language),
      }.toList();
      return _BoundTest(
        pack,
        [
          _Matches(pack.layer('form')!, folded, pack.info.language),
          if (pack.layer('$editionLayer~') case final e?) _Matches(e, folded, pack.info.language),
        ],
        word: switch (pack.layer('word')) {
          final w? => _Matches(w, folded, pack.info.language),
          null => null,
        },
      );
    }
    // Glosses are only indexed folded, so `gloss=` means the same as `gloss:`.
    final companion = exact && pack.layer(layer!)?.indexed != false ? null : pack.layer('$layer~');
    final target = companion ?? pack.layer(layer!);
    if (target == null || !target.indexed) return _BoundTest(pack, const []);
    // A blank ends a word of the query, so `_` stands for one.
    final spaced = {
      for (final v in values) ...[v, v.replaceAll('_', ' ')],
    }.toList();
    if (layer == editionLayer && companion != null) {
      // It holds only the words that the edition writes in another way than the text.
      final folded = [for (final v in spaced) _fold(v, pack.info.language)];
      final edition = pack.layer(editionLayer)!;
      return _BoundTest(pack, [
        _Matches(companion, folded, pack.info.language),
        _Matches(
          pack.layer('form')!,
          folded,
          pack.info.language,
          where: (t) => companion.value(t).isEmpty && edition.value(t).isNotEmpty,
        ),
      ]);
    }
    final english = const {'gloss', 'sense', 'domain'}.contains(layer);
    final language = english ? 'en' : pack.info.language;
    return _BoundTest(pack, [
      _Matches(
        target,
        companion == null ? spaced : [for (final v in spaced) _fold(v, language)],
        language,
        exact: companion == null,
        names: layer == speakerLayer && !exact,
        numbers: layer == 'strong' && !exact,
        parts:
            const {'sense', 'domain'}.contains(layer) ||
            layer == 'morph' && values.any((v) => v.contains('=')),
      ),
    ]);
  }

  /// Folds around the wildcards, which folding must not touch.
  static String _fold(String value, String language) =>
      value.splitMapJoin(_wildcard, onNonMatch: (s) => fold(s, language));
}

class _BoundTest {
  _BoundTest(this._pack, List<_Matches> layers, {_Matches? word})
    : _layers = [...layers, ?word],
      _word = word;

  final Pack _pack;
  final List<_Matches> _layers;

  /// Matches of whole written words, at their first part.
  final _Matches? _word;

  late final Layer _after = _pack.layer('after')!;

  late final int cost = _layers.fold(0, (sum, m) => sum + m.cost);

  Uint32List positions() {
    if (_layers.length == 1) return _layers.first.positions();
    final all = Uint32List(cost);
    var at = 0;
    for (final m in _layers) {
      final p = m.positions();
      all.setAll(at, p);
      at += p.length;
    }
    return _sortedUnique(Uint32List.sublistView(all, 0, at));
  }

  int end(int token) {
    // The whole written word wins over its first part.
    if (_word?.contains(token) ?? false) {
      final limit = _pack.end(_pack.passageOf(token));
      var end = token;
      while (end + 1 < limit && _after.value(end).isEmpty) {
        end++;
      }
      return end + 1;
    }
    for (var i = 0; i < _layers.length; i++) {
      if (_layers[i].contains(token)) return token + 1;
    }
    return -1;
  }
}

Uint32List _sortedUnique(Uint32List values) {
  values.sort();
  var n = 0;
  for (var i = 0; i < values.length; i++) {
    if (i == 0 || values[i] != values[i - 1]) values[n++] = values[i];
  }
  return Uint32List.sublistView(values, 0, n);
}

/// Asks for similar spellings, with at most this many wrong letters.
final _tilde = RegExp(r'~([12])?$');
final _wildcard = RegExp('[*?]');

/// The terms of one layer that match any of the given patterns.
class _Matches {
  _Matches(
    this._layer,
    List<String> patterns,
    String language, {
    bool exact = false,
    bool parts = false,
    bool numbers = false,
    bool names = false,
    this._where,
  }) {
    final terms = _layer.terms;
    if (parts) {
      _ids.addAll(_matchParts(terms, patterns));
      return;
    }
    for (final pattern in patterns) {
      if (numbers ? strongMatcher(pattern) : null case final matches?) {
        for (var i = 0; i < terms.length; i++) {
          if (matches(terms[i])) _ids.add(i);
        }
        continue;
      }
      if (_tilde.firstMatch(pattern) case final m? when !exact) {
        final wanted = spellingKey(pattern.substring(0, m.start), language);
        final errors = int.parse(m[1] ?? '0');
        final keys = _keys[_layer] ??= [
          for (var i = 0; i < terms.length; i++) spellingKey(terms[i], language),
        ];
        for (final (i, key) in keys.indexed) {
          if (key.isNotEmpty && within(wanted, key, errors)) _ids.add(i);
        }
        continue;
      }
      final wild = pattern.indexOf(_wildcard);
      if (wild < 0) {
        if (pattern.isEmpty) continue;
        if (exact) {
          // A text may write the same word in two encodings.
          _ids.addAll(_layer.equivalents(pattern));
          continue;
        }
        final at = terms.lowerBound(pattern);
        if (at < terms.length && terms[at] == pattern) _ids.add(at);
        continue;
      }
      final prefix = pattern.substring(0, wild);
      final simple = pattern.length == wild + 1 && pattern.endsWith('*');
      final regex = simple ? null : RegExp('^${_wildcards(pattern)}\$', unicode: true);
      for (var i = terms.lowerBound(prefix); i < terms.length; i++) {
        final term = terms[i];
        if (!term.startsWith(prefix)) break;
        if (term.isNotEmpty && (regex == null || regex.hasMatch(term))) _ids.add(i);
      }
    }
    if (names && _ids.isEmpty) {
      for (final pattern in patterns) {
        _ids.addAll(_partOfNames(terms, pattern, language));
      }
    }
  }

  /// Nobody has to know that Phrynichus is `Phrynichus Comicus` here, or how Σωκράτης is accented. Only asked
  /// if no name is the same, so that Σωκράτης is not the younger Socrates as well.
  static Iterable<int> _partOfNames(Strings terms, String pattern, String language) sync* {
    final wanted = fold(pattern, language).trim();
    if (wanted.isEmpty || pattern.contains(_wildcard)) return;
    for (var i = 0; i < terms.length; i++) {
      if (' ${fold(terms[i], language)} '.contains(' $wanted ')) yield i;
    }
  }

  /// Terms that list several values, such as glosses or `Case=Nom|Number=Sing`,
  /// or the way to a small semantic domain through larger ones. A pattern has to match one of them.
  static Iterable<int> _matchParts(Strings terms, List<String> patterns) sync* {
    // Nobody has to remember that it is written `Case=Abl`.
    final regex = RegExp(
      '^(?:${patterns.map(_wildcards).join('|')})\$',
      unicode: true,
      caseSensitive: false,
    );
    for (var i = 0; i < terms.length; i++) {
      final parts = terms[i].split(_separator);
      if (parts.any(
        (p) => regex.hasMatch(p.trim()) || p.split(',').any((q) => regex.hasMatch(q.trim())),
      )) {
        yield i;
      }
    }
  }

  static final _separator = RegExp('[›;|]');

  static String _wildcards(String pattern) => pattern.splitMapJoin(
    _wildcard,
    onMatch: (m) => m[0] == '*' ? '.*' : '.',
    onNonMatch: RegExp.escape,
  );

  /// Spelling keys of all terms of a layer, worked out when first needed.
  static final _keys = Expando<List<String>>();

  final Layer _layer;

  /// Only words of the text for which this is true.
  final bool Function(int token)? _where;
  final _ids = <int>{};

  late final int _onlyId = _ids.isEmpty
      ? -1
      : _ids.length == 1
      ? _ids.first
      : -2;

  /// At most so many places.
  late final int cost = _ids.fold(0, (sum, id) => sum + _layer.count(id));

  bool contains(int token) {
    final id = _layer.id(token);
    final matched = _onlyId >= 0 ? id == _onlyId : (_onlyId == -2 && _ids.contains(id));
    return matched && (_where?.call(token) ?? true);
  }

  Uint32List positions() {
    final out = Uint32List(cost);
    var at = 0;
    for (final id in _ids) {
      at = _layer.positions(id, out, at);
    }
    if (_ids.length > 1) out.sort();
    if (_where case final where?) return Uint32List.fromList([...out.where(where)]);
    return out;
  }
}

class _Parser {
  _Parser(this.source);

  final String source;

  static final _near = RegExp(r'^NEAR/(\d{1,3})$');
  static final _gap = RegExp(r'^\.\.(\d{1,3})$');
  static final _layer = RegExp(r'^([a-z]+)([:=])(.*)$', dotAll: true);

  Never _fail(String why) => throw FormatException('$why in query', source);

  static final _quotedValue = RegExp(r'(?<=(?:^|[\s\-&])[a-z]+[:=])"([^"]*)"');

  List<_Unit> parse() {
    final source = this.source.replaceAllMapped(
      _quotedValue,
      (m) => m[1]!.trim().replaceAll(RegExp(r'\s+'), '_'),
    );
    final units = <_Unit>[];
    int? near;
    for (final m in RegExp(r'(-?)(?:"([^"]*)"|(\S+))').allMatches(source)) {
      final quoted = m[2], bare = m[3];
      if (bare != null) {
        if (bare.contains('"')) _fail('Unclosed or misplaced quotation mark');
        final n = _near.firstMatch(bare);
        if (n != null) {
          if (units.isEmpty || near != null) _fail('NEAR needs a word on both sides');
          near = int.parse(n[1]!);
          continue;
        }
      }
      final phrase = _phrase(quoted ?? bare!);
      if (near != null) {
        if (m[1]!.isNotEmpty) _fail('NEAR cannot be followed by an exclusion');
        units.last
          ..phrases.add(phrase)
          ..distances.add(near);
        near = null;
      } else {
        units.add(_Unit(m[1]!.isNotEmpty, [phrase], []));
      }
    }
    if (near != null) _fail('NEAR needs a word on both sides');
    if (units.every((u) => u.negative)) _fail('Nothing to look for');
    return units;
  }

  _Phrase _phrase(String text) {
    final words = <_Word>[];
    final gaps = <int>[];
    var gap = 0;
    for (final part in text.split(RegExp(r'\s+')).where((p) => p.isNotEmpty)) {
      final g = _gap.firstMatch(part);
      if (g != null) {
        if (words.isEmpty) _fail('A gap needs a word before it');
        gap = int.parse(g[1]!);
        continue;
      }
      if (words.isNotEmpty) gaps.add(gap);
      gap = 0;
      words.add(_Word([for (final t in part.split('&')) _test(t)]));
    }
    if (words.isEmpty) _fail('Empty phrase');
    if (gap != 0) _fail('A gap needs a word after it');
    return _Phrase(words, gaps);
  }

  _Test _test(String text) {
    final m = _layer.firstMatch(text);
    final values = (m == null ? text : m[3]!).split('|');
    if (values.any((v) => v.isEmpty || v.startsWith('~'))) _fail('Missing value');
    if (values.any(_tilde.hasMatch)) {
      if (m != null && (m[2] == '=' || !const {'lemma', 'gloss'}.contains(m[1]))) {
        _fail('~ works for words, lemma: and gloss:');
      }
      if (text.contains(_wildcard)) _fail('~ cannot be used with * or ?');
    }
    return _Test(m?[1], m?[2] == '=', values);
  }
}
