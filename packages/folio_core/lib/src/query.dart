import 'dart:typed_data';

import 'corpus_graph.dart';
import 'cqp_engine.dart';
import 'fold.dart';
import 'judaeo_arabic.dart';
import 'pack.dart';
import 'similar.dart';
import 'speakers.dart';
import 'strongs.dart';
import 'structure.dart';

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
/// * `in:quote θεος`, `in:cit[type=biblical]`: only inside preserved TEI structural elements
/// * `-in:quote θεος`: only outside preserved TEI `<quote>` elements
/// * `gloss:"to kill"`, or `gloss:to_kill`: a value of several words
/// * `text=λόγος`: exact spelling with `=`
/// * `iustitia~`: also spelled as scribes and early printers do, `iusticia`;
///   `iustitia~1`: and with one wrong letter, as after text recognition
/// * `θεος NEAR/5 λογος`: within five words, in any order
/// * `-lemma:θεος`: not in the passage
/// * `[lemma=/^λογ.*/]`: CQP regular-expression predicate
/// * `([pos="ADJ"]|[pos="DET"])+ [pos="NOUN"]`: CQP grouped alternation and unbounded NFA repetition
/// * `a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case`: labeled agreement constraints
/// * `v:[pos="VERB"] []* n:[pos="NOUN"] :: dep(v, n, "obj") within s`: `CorpusGraph` dependency
///   and structural (`s`, `clause`, `<tag>`) boundary bridge
class Query {
  Query._(this._units);

  final List<_Unit> _units;

  static Query parse(String source) => Query._(_Parser(source).parse());

  /// The layers the query names, such as `lemma`.
  Set<String> get layers => {
    for (final u in _units)
      for (final p in u.phrases) ...[
        if (p.cqp case final cqp?) ...cqp.layers,
        for (final w in p.words)
          for (final t in w.tests)
            if (t.layer != null && t.layer != _structureLayer) t.layer!,
      ],
  };

  /// Whether any part of this query bridges into [CorpusGraph] (`within`
  /// boundaries or `dep(...)` / `edge(...)` constraints).
  bool get usesGraph => _units.any((u) => u.phrases.any((p) => p.cqp?.usesGraph ?? false));

  /// Throws if the query names a layer that [pack] does not have. Without
  /// this, such a query would find nothing and look like a real answer.
  void checkLayers(Pack pack, {CorpusGraph? graph}) {
    final available = pack.queryLayers;
    CorpusGraph? resolvedGraph = graph;
    for (final layer in layers) {
      if (available.contains(layer)) continue;
      if (layer == 'deprel' && available.contains('relation')) continue;
      if (layer == 'relation' && available.contains('deprel')) continue;
      if (resolvedGraph != null || pack.hasGraph) {
        resolvedGraph ??= CorpusGraph.of(pack);
        if (resolvedGraph.nodeFeatureMeta(layer) != null) continue;
      }
      throw FormatException('${pack.info.id} has no "$layer". It has: ${available.join(', ')}');
    }
  }

  /// The first word of each turn, of spans that follow each other.
  static List<Span> _turns(List<Span> spans) => [
    for (final (i, s) in spans.indexed)
      if (i == 0 || spans[i - 1].end < s.start) s,
  ];

  /// All matching passages in text order. Pass [graph] when executing against a
  /// [CorpusGraph] that has stand-off [GraphOverlay] modules attached.
  List<Hit> run(Pack pack, {CorpusGraph? graph}) {
    // Start with the rarest part. The others then only matter in the passages
    // it was found in.
    final units = [for (final u in _units) u.bind(pack, graph: graph)]
      ..sort((a, b) => a.negative != b.negative ? (a.negative ? 1 : -1) : a.cost.compareTo(b.cost));
    Map<int, List<Span>>? found;
    // Whose words these are is no word that was looked for, but says which ones count.
    final speakers = [
      for (final u in units)
        if (u.isSpeaker) u,
    ];
    final structures = [
      for (final u in units)
        if (u.isStructure) u,
    ];
    final others = units.any((u) => !u.negative && !u.isSpeaker && !u.isStructure);
    for (final unit in units) {
      if (unit.isStructure && others) {
        if (unit.negative) continue;
        // Positive structural scope filters passages & spans of the other units.
        final here = unit.structurePassages();
        final earlier = found;
        if (earlier != null) {
          here.removeWhere((passage, _) => !earlier.containsKey(passage));
          here.forEach((passage, spans) => spans.addAll(earlier[passage]!));
        }
        found = here;
        if (found.isEmpty) return const [];
        continue;
      }
      final here = unit.isStructure ? unit.structureSpansByPassage() : unit.byPassage(found);
      if (unit.isSpeaker) {
        if (others) {
          if (unit.negative) continue;
          here.updateAll((_, _) => []);
        } else {
          // A mark for each turn is enough.
          here.updateAll((_, spans) => _turns(spans));
        }
      } else if (!unit.negative) {
        if (speakers.isNotEmpty) {
          here.updateAll(
            (_, spans) => [
              for (final s in spans)
                if (speakers.every((u) => u.speaks(s.start) != u.negative)) s,
            ],
          );
          here.removeWhere((_, spans) => spans.isEmpty);
        }
        if (structures.isNotEmpty && !unit.isStructure) {
          here.updateAll(
            (_, spans) => [
              for (final s in spans)
                if (structures.every((u) => u.matchesStructure(s))) s,
            ],
          );
          here.removeWhere((_, spans) => spans.isEmpty);
        }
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

  /// Convenience bridge for running this query directly against [graph]
  /// (including any attached stand-off [GraphOverlay] modules).
  List<Hit> runOnGraph(CorpusGraph graph) => run(graph.pack, graph: graph);
}

const _structureLayer = 'in';

/// Phrases joined by NEAR, or a single phrase. A word is a phrase of one.
class _Unit {
  _Unit(this.negative, this.phrases, this.distances);

  final bool negative;
  final List<_Phrase> phrases;
  final List<int> distances;

  /// Whether it asks for nothing but whose words the passage has.
  bool get isSpeaker => phrases.every(
    (p) => p.cqp == null && p.words.every((w) => w.tests.every((t) => t.layer == speakerLayer)),
  );

  /// Whether it asks only for TEI structural scope (`in:<selector>`).
  bool get isStructure =>
      phrases.length == 1 &&
      phrases.single.cqp == null &&
      phrases.single.words.length == 1 &&
      phrases.single.words.single.tests.every((t) => t.layer == _structureLayer);

  _BoundUnit bind(Pack pack, {CorpusGraph? graph}) => _BoundUnit(
    pack,
    negative,
    isSpeaker,
    isStructure,
    [for (final p in phrases) p.bind(pack, graph: graph)],
    distances,
  );
}

class _BoundUnit {
  _BoundUnit(
    this._pack,
    this.negative,
    this.isSpeaker,
    this.isStructure,
    this._phrases,
    this._distances,
  );

  final Pack _pack;
  final bool negative, isSpeaker, isStructure;
  final List<_BoundPhrase> _phrases;
  final List<int> _distances;

  /// Positions that have to be looked at.
  late final int cost = isStructure
      ? _structureSpans.fold(0, (sum, s) => sum + (s.end > s.start ? s.end - s.start : 1))
      : _phrases.map((p) => p.cost).reduce((a, b) => a < b ? a : b);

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

  late final List<StructureSpan> _structureSpans = () {
    if (!isStructure) return const <StructureSpan>[];
    final tests = _phrases.single.words.single._tests;
    if (tests.isEmpty) return const <StructureSpan>[];
    final all = <StructureSpan>[];
    final seen = <StructureSpan>{};
    for (final s in tests.first._structureSpans) {
      if (tests
          .skip(1)
          .every(
            (t) => t._structureSpans.any((o) => o.containsSpan(s.start, s.end) || identical(o, s)),
          )) {
        if (seen.add(s)) all.add(s);
      }
    }
    return all;
  }();

  bool matchesStructure(Span span) {
    if (negative) {
      return !_structureSpans.any((s) => s.start < span.end && s.end > span.start);
    }
    return _structureSpans.any((s) => s.containsSpan(span.start, span.end));
  }

  Map<int, List<Span>> structurePassages() {
    final out = <int, List<Span>>{};
    if (_pack.passageCount == 0) return out;
    for (final s in _structureSpans) {
      if (s.isPoint) {
        out.putIfAbsent(s.passageIn(_pack), () => []);
        continue;
      }
      final first = _pack.passageOf(s.start < _pack.tokenCount ? s.start : _pack.tokenCount - 1);
      final last = _pack.passageOf(s.end - 1 < _pack.tokenCount ? s.end - 1 : _pack.tokenCount - 1);
      for (var p = first; p <= last; p++) {
        out.putIfAbsent(p, () => []);
      }
    }
    return out;
  }

  Map<int, List<Span>> structureSpansByPassage() {
    final out = <int, List<Span>>{};
    if (_pack.passageCount == 0) return out;
    for (final s in _structureSpans) {
      if (s.isPoint) {
        final p = s.passageIn(_pack);
        final tok = s.start < _pack.tokenCount ? s.start : _pack.tokenCount;
        (out[p] ??= []).add((start: tok, end: tok));
        continue;
      }
      final first = _pack.passageOf(s.start < _pack.tokenCount ? s.start : _pack.tokenCount - 1);
      final last = _pack.passageOf(s.end - 1 < _pack.tokenCount ? s.end - 1 : _pack.tokenCount - 1);
      for (var p = first; p <= last; p++) {
        final from = s.start > _pack.start(p) ? s.start : _pack.start(p);
        final to = s.end < _pack.end(p) ? s.end : _pack.end(p);
        if (to > from) (out[p] ??= []).add((start: from, end: to));
      }
    }
    return out;
  }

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
  _Phrase(this.words, this.gaps) : cqp = null;
  _Phrase.cqp(this.cqp) : words = const [], gaps = const [];

  final List<_Word> words;

  /// Most words allowed before `words[i + 1]`.
  final List<int> gaps;

  /// Parsed extended CQP expression, when this phrase uses CQL/CQP syntax.
  final CqpExpression? cqp;

  _BoundPhrase bind(Pack pack, {CorpusGraph? graph}) {
    if (cqp case final expr?) {
      return _BoundPhrase.cqp(
        pack,
        BoundCqpExpression(pack, expr, (node) => _bindCqpToken(pack, node), graph: graph),
      );
    }
    return _BoundPhrase(pack, [for (final w in words) w.bind(pack)], gaps);
  }
}

_BoundWord _bindCqpToken(Pack pack, CqpTokenNode node) =>
    _BoundWord(pack, [for (final pred in node.predicates) _bindCqpPredicate(pack, pred)]);

_BoundTest _bindCqpPredicate(Pack pack, CqpPredicate pred) {
  if (!pred.isRegex) {
    return _Test(pred.layer, pred.exact, pred.values, negated: pred.negated).bind(pack);
  }
  final regex = pred.regex!;
  final pattern = pred.regexPattern!;
  final useFolded = !pred.exact && (pred.caseInsensitive || !hasUppercaseHint(pattern));
  final foldedRegex = useFolded
      ? RegExp(pattern, unicode: true, caseSensitive: false, dotAll: pred.dotAll)
      : null;

  if (pred.layer == null) {
    final layers = <_Matches>[];
    final text = pack.layer('text');
    if (text != null && text.indexed) {
      layers.add(_Matches.regex(text, regex));
    }
    if (foldedRegex != null) {
      final form = pack.layer('form');
      if (form != null && form.indexed) {
        layers.add(_Matches.regex(form, foldedRegex));
      }
      if (pack.layer('$editionLayer~') case final e? when e.indexed) {
        layers.add(_Matches.regex(e, foldedRegex));
      }
    }
    final wordLayer = pack.layer('word');
    final wordMatch = (foldedRegex != null && wordLayer != null && wordLayer.indexed)
        ? _Matches.regex(wordLayer, foldedRegex)
        : null;
    return _BoundTest(pack, layers, word: wordMatch, negated: pred.negated);
  }

  final rawName = pred.layer!;
  final raw =
      pack.layer(rawName) ??
      (rawName == 'deprel'
          ? pack.layer('relation')
          : rawName == 'relation'
          ? pack.layer('deprel')
          : null);
  final companion = pack.layer('$rawName~');
  final layers = <_Matches>[];

  if (pred.exact) {
    final target = (raw != null && raw.indexed)
        ? raw
        : (companion != null && companion.indexed ? companion : null);
    if (target != null) {
      layers.add(_Matches.regex(target, regex));
    }
  } else {
    if (raw != null && raw.indexed) {
      layers.add(_Matches.regex(raw, regex));
    }
    if (companion != null &&
        companion.indexed &&
        (foldedRegex != null || raw == null || !raw.indexed)) {
      layers.add(_Matches.regex(companion, foldedRegex ?? regex));
    }
  }
  return _BoundTest(pack, layers, negated: pred.negated);
}

class _BoundPhrase {
  _BoundPhrase(this.pack, this.words, this.gaps) : cqp = null;
  _BoundPhrase.cqp(this.pack, this.cqp) : words = const [], gaps = const [];

  final Pack pack;
  final List<_BoundWord> words;
  final List<int> gaps;
  final BoundCqpExpression? cqp;

  int get cost {
    if (cqp case final c?) return c.cost;
    int? best;
    for (final w in words) {
      if (!w.canBeAnchor) continue;
      if (best == null || w.cost < best) best = w.cost;
    }
    return best ?? pack.tokenCount;
  }

  /// The word, if there is only one simple anchored word.
  _BoundWord? get single => cqp == null && words.length == 1 ? words.single : null;

  List<Span> match() {
    if (cqp case final c?) return c.match();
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

class _BoundWord implements BoundCqpAtom {
  _BoundWord(this._pack, this._tests) {
    for (final t in _tests) {
      if (t.negated) continue;
      if (_cheapestPositive == null || t.cost < _cheapestPositive!.cost) {
        _cheapestPositive = t;
      }
    }
  }

  final Pack _pack;
  final List<_BoundTest> _tests;
  _BoundTest? _cheapestPositive;

  @override
  bool get canBeAnchor => _cheapestPositive != null;

  @override
  int get cost => _cheapestPositive?.cost ?? _pack.tokenCount;

  /// Most tokens one written word may consist of.
  late final int longest = _pack.hasLayer('word') ? 8 : 1;

  @override
  Uint32List candidates() => _cheapestPositive?.positions() ?? Uint32List(0);

  /// The end of the match that starts at [token], or -1.
  @override
  int end(int token) {
    if (token < 0 || token >= _pack.tokenCount) return -1;
    if (_tests.isEmpty) return token + 1;
    var end = token + 1;
    for (final t in _tests) {
      final e = t.end(token);
      if (t.negated) {
        if (e >= 0) return -1;
      } else {
        if (e < 0) return -1;
        if (e > end) end = e;
      }
    }
    return end;
  }
}

class _Test {
  _Test(this.layer, this.exact, this.values, {this.negated = false});

  final String? layer;
  final bool exact;
  final List<String> values;
  final bool negated;

  _BoundTest bind(Pack pack) {
    if (layer == _structureLayer) {
      final index = StructureIndex.of(pack);
      final spans = <StructureSpan>[];
      final seen = <StructureSpan>{};
      for (final v in values) {
        for (final s in index.match(StructureSelector.parse(v))) {
          if (seen.add(s)) spans.add(s);
        }
      }
      return _BoundTest(pack, const [], structures: spans, negated: negated);
    }
    if (layer == null) {
      if (exact) {
        final text = pack.layer('text');
        if (text == null || !text.indexed) return _BoundTest(pack, const [], negated: negated);
        return _BoundTest(pack, [
          _Matches(text, values, pack.info.language, exact: true),
        ], negated: negated);
      }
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
        negated: negated,
      );
    }
    final resolvedLayer = pack.hasLayer(layer!)
        ? layer!
        : (layer == 'deprel' && pack.hasLayer('relation')
              ? 'relation'
              : (layer == 'relation' && pack.hasLayer('deprel') ? 'deprel' : layer!));
    // Glosses are only indexed folded, so `gloss=` means the same as `gloss:`.
    final companion = exact && pack.layer(resolvedLayer)?.indexed != false
        ? null
        : pack.layer('$resolvedLayer~');
    final target = companion ?? pack.layer(resolvedLayer);
    if (target == null || !target.indexed) return _BoundTest(pack, const [], negated: negated);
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
      ], negated: negated);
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
    ], negated: negated);
  }

  /// Folds around the wildcards, which folding must not touch.
  static String _fold(String value, String language) =>
      value.splitMapJoin(_wildcard, onNonMatch: (s) => fold(s, language));
}

class _BoundTest {
  _BoundTest(
    this._pack,
    List<_Matches> layers, {
    _Matches? word,
    List<StructureSpan> structures = const [],
    this.negated = false,
  }) : _layers = [...layers, ?word],
       _word = word,
       _structureSpans = structures;

  final Pack _pack;
  final List<_Matches> _layers;

  /// Matches of whole written words, at their first part.
  final _Matches? _word;

  /// Matched TEI structural spans when this test is `in:<selector>`.
  final List<StructureSpan> _structureSpans;

  /// Whether this predicate must NOT match the token (`pos!="PUNCT"`).
  final bool negated;

  late final Layer _after = _pack.layer('after')!;

  late final int cost = _structureSpans.isNotEmpty
      ? _structureSpans.fold(0, (sum, s) => sum + s.tokenCount)
      : _layers.fold(0, (sum, m) => sum + m.cost);

  Uint32List positions() {
    if (_structureSpans.isNotEmpty) {
      final tokens = <int>[];
      for (final s in _structureSpans) {
        final stop = s.end <= _pack.tokenCount ? s.end : _pack.tokenCount;
        for (var t = s.start; t < stop; t++) {
          tokens.add(t);
        }
      }
      return _sortedUnique(Uint32List.fromList(tokens));
    }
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
    if (_structureSpans.isNotEmpty) {
      for (var i = 0; i < _structureSpans.length; i++) {
        if (_structureSpans[i].containsToken(token)) return token + 1;
      }
      return -1;
    }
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

  /// Matches every non-empty vocabulary term of [_layer] against [regex].
  _Matches.regex(this._layer, RegExp regex) : _where = null {
    final terms = _layer.terms;
    for (var i = 0; i < terms.length; i++) {
      final term = terms[i];
      if (term.isNotEmpty && regex.hasMatch(term)) _ids.add(i);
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

  /// Rewrites legacy `layer:"multi word"` into `layer:multi_word` while leaving
  /// CQL `[...]` brackets, `<...>` boundary tags, and `::` constraints intact.
  static String _replaceLegacyQuotedValues(String input) {
    if (!input.contains('"')) return input;
    if (!input.contains('[') && !input.contains('::') && !input.contains('<')) {
      return input.replaceAllMapped(
        _quotedValue,
        (m) => m[1]!.trim().replaceAll(RegExp(r'\s+'), '_'),
      );
    }
    final out = StringBuffer();
    var segStart = 0;
    var i = 0;
    final len = input.length;

    void flushSegment(int end) {
      if (end <= segStart) return;
      final seg = input.substring(segStart, end);
      out.write(
        seg.replaceAllMapped(_quotedValue, (m) => m[1]!.trim().replaceAll(RegExp(r'\s+'), '_')),
      );
    }

    while (i < len) {
      final cu = input.codeUnitAt(i);
      if (cu == 0x5B) {
        // Skip CQL `[...]` verbatim (respecting quotes & `/.../`).
        flushSegment(i);
        final start = i++;
        var quote = 0;
        var inRegex = false;
        var inClass = false;
        while (i < len) {
          final c = input.codeUnitAt(i);
          if (inRegex) {
            if (c == 0x5C && i + 1 < len) {
              i += 2;
              continue;
            }
            if (c == 0x5B) {
              inClass = true;
            } else if (c == 0x5D && inClass) {
              inClass = false;
            } else if (c == 0x2F && !inClass) {
              inRegex = false;
            }
          } else if (quote != 0) {
            if (c == 0x5C && i + 1 < len) {
              i += 2;
              continue;
            }
            if (c == quote) quote = 0;
          } else if (c == 0x22 || c == 0x27) {
            quote = c;
          } else if (c == 0x2F) {
            inRegex = true;
          } else if (c == 0x5D) {
            i++;
            break;
          }
          i++;
        }
        out.write(input.substring(start, i));
        segStart = i;
        continue;
      }
      if (cu == 0x3A && i + 1 < len && input.codeUnitAt(i + 1) == 0x3A) {
        // Copy from `::` to end verbatim (constraints & trailing `within`).
        flushSegment(i);
        out.write(input.substring(i));
        return out.toString();
      }
      if (cu == 0x3C) {
        // Skip `<tag ...>` verbatim.
        flushSegment(i);
        final start = i++;
        var quote = 0;
        while (i < len) {
          final c = input.codeUnitAt(i);
          if (quote != 0) {
            if (c == quote) quote = 0;
          } else if (c == 0x22 || c == 0x27) {
            quote = c;
          } else if (c == 0x3E) {
            i++;
            break;
          }
          i++;
        }
        out.write(input.substring(start, i));
        segStart = i;
        continue;
      }
      i++;
    }
    flushSegment(len);
    return out.toString();
  }

  List<_Unit> parse() {
    final s = _replaceLegacyQuotedValues(source);
    final units = <_Unit>[];
    int? near;
    var i = 0;
    final len = s.length;

    void skipWs() {
      while (i < len && _isSpace(s.codeUnitAt(i))) {
        i++;
      }
    }

    void addPhrase(bool negative, _Phrase phrase) {
      if (near != null) {
        if (negative) _fail('NEAR cannot be followed by an exclusion');
        units.last
          ..phrases.add(phrase)
          ..distances.add(near!);
        near = null;
      } else {
        units.add(_Unit(negative, [phrase], []));
      }
    }

    while (true) {
      skipWs();
      if (i >= len) break;
      final neg = s.codeUnitAt(i) == 0x2D; // '-'
      if (neg) i++;
      if (i >= len || _isSpace(s.codeUnitAt(i))) _fail('Missing word after -');

      // Extended CQP expression: `[...]`, `(...)`, `label:[...]`, with regex
      // literals, alternation, NFA quantifiers, `::` constraints, and `within`.
      if (startsCqpExpression(s, i)) {
        final (expr, nextIdx) = parseCqpExpression(s, i);
        i = nextIdx;
        addPhrase(neg, _Phrase.cqp(expr));
        continue;
      }

      // Quoted phrase `"..."`.
      if (s.codeUnitAt(i) == 0x22) {
        final start = ++i;
        while (i < len && s.codeUnitAt(i) != 0x22) {
          i++;
        }
        if (i >= len) _fail('Unclosed or misplaced quotation mark');
        final quoted = s.substring(start, i++);
        addPhrase(neg, _phrase(quoted));
        continue;
      }

      // Bare token (`\S+`).
      final start = i;
      while (i < len && !_isSpace(s.codeUnitAt(i))) {
        i++;
      }
      final bare = s.substring(start, i);
      if (bare.contains('"')) _fail('Unclosed or misplaced quotation mark');
      final n = _near.firstMatch(bare);
      if (n != null && !neg) {
        if (units.isEmpty || near != null) _fail('NEAR needs a word on both sides');
        near = int.parse(n[1]!);
        continue;
      }
      addPhrase(neg, _phrase(bare));
    }

    if (near != null) _fail('NEAR needs a word on both sides');
    if (units.every((u) => u.negative)) _fail('Nothing to look for');
    return units;
  }

  static bool _isSpace(int cu) => cu == 0x20 || cu == 0x09 || cu == 0x0A || cu == 0x0D;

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
    if (m != null && m[1] == _structureLayer) {
      for (final v in values) {
        StructureSelector.parse(v);
      }
      return _Test(m[1], m[2] == '=', values);
    }
    if (values.any(_tilde.hasMatch)) {
      if (m != null && (m[2] == '=' || !const {'lemma', 'gloss'}.contains(m[1]))) {
        _fail('~ works for words, lemma: and gloss:');
      }
      if (text.contains(_wildcard)) _fail('~ cannot be used with * or ?');
    }
    return _Test(m?[1], m?[2] == '=', values);
  }
}
