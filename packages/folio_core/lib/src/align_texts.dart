import 'align.dart';
import 'fold.dart';
import 'numbering.dart';
import 'links.dart';
import 'pack.dart';
import 'words.dart';

/// A text and its translation.
typedef TextPair = ({Pack source, Pack translation});

/// Links the words of a translation to those of its source. Both texts need
/// passages that correspond.
class TextAligner {
  /// A short text teaches too little about its words. [helpers] are other texts
  /// in the same two languages to learn from, such as a Latin and a German Bible
  /// for a treatise in Latin.
  TextAligner(this.source, this.translation, {List<TextPair> helpers = const []}) {
    // Lemmas help only if all sources have them.
    _lemmas = [source, for (final h in helpers) h.source].every(_hasLemmas);
    _add(source, translation, helper: false);
    if (_passages.every((p) => p.$2 == 0)) {
      throw FormatException(
        '"${source.info.id}" and "${translation.info.id}" have no passages in common',
      );
    }
    for (final h in helpers) {
      _add(h.source, h.translation, helper: true);
    }
    for (final s in [source, for (final h in helpers) h.source]) {
      _addGlosses(s);
    }
  }

  final Pack source, translation;

  /// The values of the layer `link:<source>`, one for each word of the
  /// translation. Complete when [run] has come to its end.
  late final List<String> links;

  late final bool _lemmas;
  bool get _numbered => [source, translation].every((p) => p.layerNames.contains('strong'));
  final _sourceWords = <String, int>{}, _targetWords = <String, int>{};
  final _pairs = <Bitext>[];

  /// Passages of the translation and how many words the source has for them.
  final _passages = <(int, int)>[];

  void _add(Pack source, Pack translation, {required bool helper}) {
    final from = _Features(source, _sourceWords, lemmas: _lemmas);
    final to = _Features(translation, _targetWords, lemmas: false);
    for (var p = 0; p < translation.passageCount; p++) {
      final words = [
        for (final s in alongside(translation, p, source))
          for (var t = source.start(s); t < source.end(s); t++) from[t],
      ];
      if (!helper) _passages.add((p, words.length));
      _pairs.add((
        source: words,
        target: [for (var t = translation.start(p); t < translation.end(p); t++) to[t]],
      ));
    }
  }

  /// Glosses are small translations of single words.
  void _addGlosses(Pack source) {
    final gloss = source.layer('gloss');
    if (gloss == null || translation.info.language != 'en') return;
    final features = _Features(source, _sourceWords, lemmas: _lemmas);
    final seen = <(int, int)>{};
    for (var t = 0; t < source.tokenCount; t++) {
      if (!seen.add((features[t], gloss.id(t)))) continue;
      final words = wordPattern.allMatches(gloss.value(t).replaceAll('.', ' '));
      if (words.isEmpty) continue;
      _pairs.add((
        source: [features[t]],
        target: [
          for (final w in words)
            _targetWords.putIfAbsent(_stem(fold(w[0]!, 'en'), 'en'), () => _targetWords.length),
        ],
      ));
    }
  }

  /// Does the work in small steps. Each gives the share that is done.
  Iterable<double> run() sync* {
    final aligner = WordAligner(_pairs);
    for (final done in aligner.train()) {
      yield done * 0.92;
    }
    final common = commonWords(translation);
    final out = List.filled(translation.tokenCount, '');
    for (final (i, (passage, _)) in _passages.indexed) {
      final start = translation.start(passage), length = translation.end(passage) - start;
      final links = List.generate(length, (_) => <(int, bool)>[]);
      // Numbers that people gave are better than anything learnt.
      final given = _numbered ? linksInNumbers(source, translation, passage) : null;
      final taken = {...?given?.expand((l) => l)};
      for (final (j, places) in (given ?? const <List<int>>[]).indexed) {
        links[j].addAll([for (final p in places) (p + 1, true)]);
      }
      for (final l in aligner.links(i)) {
        if (given != null && (given[l.target].isNotEmpty || taken.contains(l.source))) continue;
        links[l.target].add((l.source + 1, l.score >= 0.5));
      }
      attachSmallWords(translation, start, links, common);
      for (var j = 0; j < length; j++) {
        links[j].sort((a, b) => a.$1.compareTo(b.$1));
        out[start + j] = [for (final (n, sure) in links[j]) sure ? '$n' : '$n?'].join(' ');
      }
      if (i % 64 == 0) yield 0.92 + 0.08 * i / _passages.length;
    }
    links = out;
  }
}

bool _hasLemmas(Pack pack) => pack.layer('lemma~') != null;

/// Numbers for the words of a text, the same for forms of one word where that
/// can be known.
class _Features {
  _Features(Pack pack, Map<String, int> numbers, {required bool lemmas})
    : _forms = pack.layer('form')!,
      _lemmas = lemmas ? pack.layer('lemma~') : null {
    final language = pack.info.language;
    _byForm = [
      for (var i = 0; i < _forms.terms.length; i++)
        numbers.putIfAbsent(_stem(_forms.terms[i], language), () => numbers.length),
    ];
    _byLemma = [
      for (var i = 0; i < (_lemmas?.terms.length ?? 0); i++)
        numbers.putIfAbsent('=${_lemmas!.terms[i]}', () => numbers.length),
    ];
  }

  final Layer _forms;
  final Layer? _lemmas;
  late final List<int> _byForm, _byLemma;

  int operator [](int token) => switch (_lemmas) {
    final l? when l.value(token).isNotEmpty => _byLemma[l.id(token)],
    _ => _byForm[_forms.id(token)],
  };
}

/// Without lemmas, the beginning of a word stands for all its forms. The Arabic
/// article is dropped.
String _stem(String form, String language) {
  if (familyOf(language) == 'arabic') {
    final m = RegExp(r'^[وف]?(?:ال|لل)(?=.{2})').firstMatch(form);
    return m == null ? form : form.substring(m.end);
  }
  return form.length > 6 ? form.substring(0, 6) : form;
}
