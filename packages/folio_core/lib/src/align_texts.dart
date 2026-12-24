import 'align.dart';
import 'fold.dart';
import 'numbering.dart';
import 'links.dart';
import 'match_texts.dart';
import 'pack.dart';
import 'word_numbers.dart';
import 'words.dart';

/// A text and its translation.
typedef TextPair = ({Pack source, Pack translation});

/// Links the words of a translation to those of its source. Both texts need
/// passages that correspond.
class TextAligner {
  /// A short text teaches too little about its words. [helpers] are other texts
  /// in the same two languages to learn from, such as a Latin and a German Bible
  /// for a treatise in Latin.
  TextAligner(this.source, this.translation, {this.helpers = const []}) {
    var words = 0;
    for (var p = 0; p < translation.passageCount && words == 0; p++) {
      words += _tokens(source, translation, p).length;
    }
    if (words == 0) {
      throw FormatException(
        '"${source.info.id}" and "${translation.info.id}" have no passages in common',
      );
    }
  }

  void _prepare() {
    for (final (i, t) in _texts.indexed) {
      _add(t, helper: i > 0);
    }
    for (final s in [source, for (final h in helpers) h.source]) {
      _addGlosses(s);
    }
  }

  final List<TextPair> helpers;

  late final _texts = [(source: source, translation: translation), ...helpers];

  /// The sentences that belong together, where the passages are long.
  final _sentences = <TextPair, Iterable<({int from, int to, int start, int end})>>{};

  final Pack source, translation;

  /// The values of the layer `link:<source>`, one for each word of the
  /// translation. Complete when [run] has come to its end.
  late final List<String> links;

  /// Helpers without lemmas take over those of [source].
  late final _lemmas = hasLemmas(source);
  late final _known = lemmasByForm(source);
  bool get _numbered => [source, translation].every((p) => p.layerNames.contains('strong'));
  final _sourceWords = <String, int>{}, _targetWords = <String, int>{};
  final _pairs = <Bitext>[];

  /// What the first [_pairs] are made of: tokens of the source, and where the
  /// words of the translation begin.
  final _parts = <(List<int>, int)>[];

  /// Where the passages are pages or chapters, their words meet too many others
  /// to learn from. Then the sentences within them are matched first.
  static bool _long(TextPair pair) {
    if ([pair.source, pair.translation].every((p) => p.layerNames.contains('strong'))) {
      return false;
    }
    final translation = pair.translation;
    var words = 0, sum = 0;
    for (var p = 0; p < translation.passageCount; p++) {
      final length = translation.end(p) - translation.start(p);
      words += length;
      sum += length * length;
    }
    return sum > words * _longPassage;
  }

  static const _longPassage = 50;

  void _add(TextPair texts, {required bool helper}) {
    final (:source, :translation) = texts;
    final from = WordNumbers(source, _sourceWords, lemmas: _lemmas, known: _known);
    final to = WordNumbers(translation, _targetWords, lemmas: false);
    void pair(List<int> tokens, int start, int end) {
      if (!helper) _parts.add((tokens, start));
      _pairs.add((
        source: [for (final t in tokens) from[t]],
        target: [for (var t = start; t < end; t++) to[t]],
      ));
    }

    if (_sentences[texts] case final sentences?) {
      for (final s in sentences) {
        pair([for (var t = s.from; t < s.to; t++) t], s.start, s.end);
      }
      return;
    }
    for (var p = 0; p < translation.passageCount; p++) {
      pair(_tokens(source, translation, p), translation.start(p), translation.end(p));
    }
  }

  static List<int> _tokens(Pack source, Pack translation, int passage) => [
    for (final s in alongside(translation, passage, source))
      for (var t = source.start(s); t < source.end(s); t++) t,
  ];

  /// Glosses are small translations of single words.
  void _addGlosses(Pack source) {
    final gloss = source.layer('gloss');
    if (gloss == null || translation.info.language != 'en') return;
    final features = WordNumbers(source, _sourceWords, lemmas: _lemmas, known: _known);
    final seen = <(int, int)>{};
    for (var t = 0; t < source.tokenCount; t++) {
      if (!seen.add((features[t], gloss.id(t)))) continue;
      final words = wordPattern.allMatches(gloss.value(t).replaceAll('.', ' '));
      if (words.isEmpty) continue;
      _pairs.add((
        source: [features[t]],
        target: [
          for (final w in words)
            _targetWords.putIfAbsent(wordStem(fold(w[0]!, 'en'), 'en'), () => _targetWords.length),
        ],
      ));
    }
  }

  /// Does the work in small steps. Each gives the share that is done.
  Iterable<double> run() sync* {
    final long = [..._texts.where(_long)], before = long.isEmpty ? 0.0 : 0.4;
    // Helpers whose passages are short can help to find the sentences too.
    final short = [...helpers.where((h) => !long.contains(h))];
    for (final (i, t) in long.indexed) {
      final matcher = TextMatcher(t.source, t.translation, helpers: short, alike: true);
      yield* matcher.run().map((v) => before * (i + v) / long.length);
      _sentences[t] = matcher.sentences;
    }
    _prepare();
    final aligner = WordAligner(_pairs);
    for (final done in aligner.train()) {
      yield before + done * (0.92 - before);
    }
    // For each word of the translation, tokens of the source.
    final found = List.generate(translation.tokenCount, (_) => <(int, bool)>[]);
    for (final (i, (tokens, start)) in _parts.indexed) {
      for (final l in aligner.links(i)) {
        found[start + l.target].add((tokens[l.source], l.score >= 0.5));
      }
      if (i % 64 == 0) yield 0.92 + 0.08 * i / _parts.length;
    }

    final common = commonWords(translation);
    final out = List.filled(translation.tokenCount, '');
    for (var passage = 0; passage < translation.passageCount; passage++) {
      final start = translation.start(passage), length = translation.end(passage) - start;
      // Links name words by their place in the passage of the source.
      final place = {for (final (i, t) in _tokens(source, translation, passage).indexed) t: i};
      final links = List.generate(length, (_) => <(int, bool)>[]);
      // Numbers that people gave are better than anything learnt.
      final given = _numbered ? linksInNumbers(source, translation, passage) : null;
      final taken = {...?given?.expand((l) => l)};
      for (final (j, places) in (given ?? const <List<int>>[]).indexed) {
        links[j].addAll([for (final p in places) (p + 1, true)]);
      }
      for (var j = 0; j < length; j++) {
        if (given != null && given[j].isNotEmpty) continue;
        for (final (token, sure) in found[start + j]) {
          final at = place[token];
          if (at != null && !taken.contains(at)) links[j].add((at + 1, sure));
        }
      }
      attachSmallWords(translation, start, links, common);
      for (var j = 0; j < length; j++) {
        links[j].sort((a, b) => a.$1.compareTo(b.$1));
        out[start + j] = [for (final (n, sure) in links[j]) sure ? '$n' : '$n?'].join(' ');
      }
    }
    links = out;
  }
}
