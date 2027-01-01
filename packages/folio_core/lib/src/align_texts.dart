import 'dart:typed_data';

import 'align.dart';
import 'alignment_forms.dart';
import 'fold.dart';
import 'numbering.dart';
import 'links.dart';
import 'match_texts.dart';
import 'pack.dart';
import 'vetera_sections.dart';
import 'source_recensions.dart';
import 'word_numbers.dart';
import 'words.dart';

/// A text and its translation.
typedef TextPair = ({Pack source, Pack translation});

/// The words of a sentence, and what stands after each: spaces and marks.
typedef Sentence = ({List<String> words, List<String> gaps});

/// A sentence and its translation.
typedef SentencePair = ({Sentence source, Sentence target});

/// Links the words of a translation to those of its source. Both texts need
/// passages that correspond.
class TextAligner {
  /// A short text teaches too little about its words. [helpers] are other texts
  /// in the same two languages to learn from, such as a Latin and a German Bible
  /// for a treatise in Latin.
  TextAligner(
    this.source,
    this.translation, {
    this.helpers = const [],
    this.useNumbers = true,
    this.morphology = false,
  }) {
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
  late List<String> links;

  /// Weakest retained model link per target token. No score for human links
  /// or function words attached by a rule.
  late List<String> scores;

  /// Helpers without lemmas take over those of [source].
  late final _lemmas = hasLemmas(source);
  late final _known = lemmasByForm(source);
  final bool useNumbers;

  /// Opt in to corpus-supported Latin and German keys on either side.
  final bool morphology;
  bool get _numbered =>
      useNumbers && [source, translation].every((p) => p.layerNames.contains('strong'));
  final _sourceWords = <String, int>{}, _targetWords = <String, int>{};
  final _pairs = <Bitext>[];

  /// The links that people gave for some of the [_pairs].
  final _given = <int, List<List<int>>>{};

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
    final from = WordNumbers(
      source,
      _sourceWords,
      lemmas: _lemmas || morphology,
      known: morphology ? {...alignmentForms(source), ..._known} : _known,
    );
    final to = WordNumbers(
      translation,
      _targetWords,
      lemmas: morphology,
      known: morphology ? alignmentForms(translation) : const {},
    );
    void pair(List<int> tokens, int start, int end) {
      if (!helper) _parts.add((tokens, start));
      _pairs.add((
        source: [for (final t in tokens) from[t]],
        target: [for (var t = start; t < end; t++) to[t]],
      ));
    }

    final vn = isVeteraSectionPair(source.info, translation.info);
    final recension = isSourceRecensionPair(source.info, translation.info);
    if (_sentences[texts] case final sentences?) {
      for (final s in sentences) {
        if (vn && !veteraReadingSpan(source, s.from, s.to, translation, s.start, s.end)) continue;
        if (recension && !sourceRecensionSpan(source, s.from, s.to, translation, s.start, s.end)) {
          continue;
        }
        pair([for (var t = s.from; t < s.to; t++) t], s.start, s.end);
      }
      return;
    }
    final links = helper && linkedByPeople(source, translation) ? _linksByWord(texts) : null;
    for (var p = 0; p < translation.passageCount; p++) {
      final tokens = _tokens(source, translation, p);
      if ((vn || recension) && tokens.isEmpty) continue;
      if (links != null) {
        final place = {for (final (i, t) in tokens.indexed) t: i};
        _given[_pairs.length] = [
          for (var t = translation.start(p); t < translation.end(p); t++)
            [for (final s in links[t] ?? const <int>[]) ?place[s]],
        ];
      }
      pair(tokens, translation.start(p), translation.end(p));
    }
  }

  /// For words of the translation, the words of the source they are linked to.
  static Map<int, List<int>> _linksByWord(TextPair texts) {
    final out = <int, List<int>>{};
    for (var p = 0; p < texts.source.passageCount; p++) {
      for (final l in linksOf(texts.source, p, texts.translation)) {
        (out[l.word] ??= []).add(l.source);
      }
    }
    return out;
  }

  static List<int> _tokens(Pack source, Pack translation, int passage) => [
    for (final s in alongside(translation, passage, source))
      if (!isVeteraSectionPair(source.info, translation.info) ||
          veteraReadingSpan(
            source,
            source.start(s),
            source.end(s),
            translation,
            translation.start(passage),
            translation.end(passage),
          ))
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
    yield* learn();
    link();
  }

  /// What was learnt about the words of each of [_parts].
  late final List<List<WordLink>> _learnt;

  /// The sentences whose words belong together, for a model that can judge them.
  /// Known after [learn]. None if people have linked the texts.
  List<SentencePair> get sentences {
    if (_numbered) return const [];
    Sentence sentence(Pack pack, Iterable<int> tokens) {
      final text = pack.layer('text')!, after = pack.layer('after')!;
      return (
        words: [for (final t in tokens) text.value(t)],
        gaps: [for (final t in tokens) after.value(t)],
      );
    }

    return [
      for (final (i, (tokens, start)) in _parts.indexed)
        (
          source: sentence(source, tokens),
          target: sentence(translation, [
            for (var t = 0; t < _pairs[i].target.length; t++) start + t,
          ]),
        ),
    ];
  }

  /// Learns the words from the texts, the first part of the work.
  Iterable<double> learn() sync* {
    final long = [..._texts.where(_long)], before = long.isEmpty ? 0.0 : 0.4;
    // Helpers whose passages are short can help to find the sentences too.
    final short = [...helpers.where((h) => !long.contains(h))];
    for (final (i, t) in long.indexed) {
      final matcher = TextMatcher(t.source, t.translation, helpers: short, alike: true);
      yield* matcher.run().map((v) => before * (i + v) / long.length);
      _sentences[t] = matcher.sentences;
    }
    _prepare();
    final aligner = WordAligner(_pairs, given: _given);
    for (final done in aligner.train()) {
      yield before + done * (0.92 - before);
    }
    final learnt = <List<WordLink>>[];
    for (var i = 0; i < _parts.length; i++) {
      learnt.add(aligner.links(i));
      if (i % 64 == 0) yield 0.92 + 0.08 * i / _parts.length;
    }
    _learnt = learnt;
  }

  /// What the judgement of a pair of words must be at least: to link them, to be
  /// sure of it, and to believe what was learnt from the texts.
  static const _likely = 1e-3, _certain = 0.1, _possible = 1e-8;

  /// The links of part [i], and whether they are sure.
  Iterable<(int source, int target, bool sure, double score)> _linksOf(
    int i,
    Float32List? judged,
  ) sync* {
    final learnt = _learnt[i];
    if (judged == null) {
      for (final l in learnt) {
        yield (l.source, l.target, l.score >= 0.5, l.score);
      }
      return;
    }
    final width = _pairs[i].target.length;
    final both = <int>{};
    for (final l in learnt) {
      final at = l.source * width + l.target, share = judged[at];
      if (share > _likely) {
        both.add(at);
      } else if (share.isNaN) {
        yield (l.source, l.target, l.score >= 0.5, l.score);
      } else if (share > _possible) {
        yield (l.source, l.target, false, share);
      }
    }
    for (var at = 0; at < judged.length; at++) {
      if (judged[at] > _likely) {
        yield (at ~/ width, at % width, judged[at] >= _certain || both.contains(at), judged[at]);
      }
    }
  }

  /// Makes the [links] from what was learnt, and from how surely the words of
  /// each of the [sentences] belong together: for each word of the source, a
  /// number from 0 to 1 for each word of the translation. It is not a number
  /// where nothing is known.
  void link([List<Float32List> judged = const []]) {
    // For each word of the translation, tokens of the source.
    final found = List.generate(translation.tokenCount, (_) => <(int, bool, double)>[]);
    scores = List.filled(translation.tokenCount, '');
    for (final (i, (tokens, start)) in _parts.indexed) {
      for (final (s, t, sure, score) in _linksOf(i, judged.isEmpty ? null : judged[i])) {
        found[start + t].add((tokens[s], sure, score));
      }
    }

    final common = commonWords(translation);
    final out = List.filled(translation.tokenCount, '');
    for (var passage = 0; passage < translation.passageCount; passage++) {
      final start = translation.start(passage), length = translation.end(passage) - start;
      // Links name words by their place in the passage of the source.
      final place = {for (final (i, t) in linkPlaces(source, translation, passage).indexed) t: i};
      final links = List.generate(length, (_) => <(int, bool)>[]);
      // Numbers that people gave are better than anything learnt.
      final given = _numbered ? linksInNumbers(source, translation, passage) : null;
      final taken = {...?given?.expand((l) => l)};
      for (final (j, places) in (given ?? const <List<int>>[]).indexed) {
        links[j].addAll([for (final p in places) (p + 1, true)]);
      }
      for (var j = 0; j < length; j++) {
        if (given != null && given[j].isNotEmpty) continue;
        double? weakest;
        for (final (token, sure, score) in found[start + j]) {
          final at = place[token];
          if (at == null || taken.contains(at)) continue;
          links[j].add((at + 1, sure));
          if (weakest == null || score < weakest) weakest = score;
        }
        if (weakest != null && weakest.isFinite) scores[start + j] = weakest.toStringAsFixed(6);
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
