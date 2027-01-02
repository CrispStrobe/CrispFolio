import 'dart:typed_data';

import 'interlinear.dart';
import 'links.dart';
import 'pack.dart';
import 'word_numbers.dart';
import 'word_stem.dart';

/// One way in which a word is rendered: [text] as it mostly stands there, and [places], the tokens of the source that
/// are rendered so, in their order.
typedef WordRendering = ({String text, List<int> places});

/// How a translation renders a word throughout a text: `λόγος` by `verbum`, `sermo`, `ratio`. It is counted from the
/// links between the two texts, so a program may have been wrong about some. Forms of one word go together, by the
/// lemmas of the text if it has them, else by their beginning.
class Renderings {
  Renderings._(this.occurrences, this.all);

  /// How often the word stands in the text, or in the part of it that was looked at if [all] is false.
  final int occurrences;
  final bool all;

  /// At how many of these places it has been looked so far.
  int looked = 0;

  /// How often it is linked to a word of the translation.
  int found = 0;

  /// The most frequent first.
  List<WordRendering> list = const [];

  /// Counts how [translation] renders the word with [token] of [source]. A frequent word has thousands of places: only
  /// [most] of them are looked at, spread over the text. Each step looks at some, so that others can have a turn;
  /// what is there after the last one is the result.
  static Iterable<Renderings> count(
    Pack source,
    int token,
    Pack translation, {
    int most = 400,
  }) sync* {
    final here = _wordsCache[source] ??= _Words(source);
    final there = _wordsCache[translation] ??= _Words(translation);
    final common = commonWords(translation);
    final forms = translation.layer('form')!;
    var places = here.like(token);
    final all = places.length <= most;
    if (!all) places = [for (var i = 0; i < most; i++) places[i * places.length ~/ most]];
    final out = Renderings._(places.length, all);
    final by = <String, Map<String, int>>{}, at = <String, List<int>>{};
    Map<int, List<int>> links = const {};
    int? passage;
    for (final (i, t) in places.indexed) {
      final p = source.passageOf(t);
      if (p != passage) {
        out.looked = i;
        if (i > 0) yield out;
        passage = p;
        links = {};
        for (final l in linksOf(source, passage, translation)) {
          if (l.sure) (links[l.source] ??= []).add(l.word);
        }
      }
      var words = links[t] ?? const <int>[];
      if (words.isEmpty) continue;
      out.found++;
      // `the word` is no other rendering than `word`, but `the` can be one of the article.
      final telling = [
        for (final w in words)
          if (!common.contains(forms.id(w))) w,
      ];
      if (telling.isNotEmpty) words = telling;
      final key = [for (final w in words) there.key(w)].join(' ');
      (by[key] ??= {}).update(
        wordsAsText(translation, words).toLowerCase(),
        (n) => n + 1,
        ifAbsent: () => 1,
      );
      (at[key] ??= []).add(t);
    }
    out.looked = places.length;
    out.list =
        [
          for (final MapEntry(:key, value: places) in at.entries)
            (
              text: by[key]!.entries.reduce((a, b) => b.value > a.value ? b : a).key,
              places: places,
            ),
        ]..sort(
          (a, b) => a.places.length == b.places.length
              ? a.places.first - b.places.first
              : b.places.length - a.places.length,
        );
    yield out;
  }
}

final _wordsCache = Expando<_Words>();

/// The words of a text, with the forms of one word under the same key.
class _Words {
  _Words(this._pack) : _forms = _pack.layer('form')!, _lemmas = _pack.layer('lemma~');

  final Pack _pack;
  final Layer _forms;
  final Layer? _lemmas;
  late final List<String> _stems = [
    for (var i = 0; i < _forms.terms.length; i++) _stem(_forms.terms[i], _pack.info.language),
  ];
  late final Map<String, List<int>> _formIdsByStem = () {
    final out = <String, List<int>>{};
    for (var i = 0; i < _stems.length; i++) {
      (out[_stems[i]] ??= []).add(i);
    }
    return out;
  }();

  static String _stem(String form, String language) =>
      language == 'la' || language == 'grc' ? pairStem(form, language) : wordStem(form, language);

  String key(int token) => switch (_lemmas?.value(token)) {
    final lemma? when lemma.isNotEmpty => '=$lemma',
    _ => _stems[_forms.id(token)],
  };

  /// All tokens of the word that [token] is a form of.
  List<int> like(int token) {
    final lemmas = _lemmas;
    if (lemmas != null && lemmas.value(token).isNotEmpty) {
      final termId = lemmas.id(token);
      if (lemmas.indexed) {
        final out = Uint32List(lemmas.count(termId));
        lemmas.positions(termId, out, 0);
        return out;
      }
      return [
        for (var t = 0; t < _pack.tokenCount; t++)
          if (lemmas.id(t) == termId) t,
      ];
    }
    final wantedStem = _stems[_forms.id(token)];
    final formIds = _formIdsByStem[wantedStem] ?? const <int>[];
    if (formIds.isEmpty) return const [];
    final emptyLemma = lemmas?.id(token);
    if (_forms.indexed && formIds.every((id) => _forms.terms[id].isNotEmpty)) {
      var total = 0;
      for (final id in formIds) {
        total += _forms.count(id);
      }
      final buf = Uint32List(total);
      var at = 0;
      for (final id in formIds) {
        at = _forms.positions(id, buf, at);
      }
      if (formIds.length > 1) buf.sort();
      if (emptyLemma == null) return buf;
      return [
        for (var i = 0; i < at; i++)
          if (lemmas!.id(buf[i]) == emptyLemma) buf[i],
      ];
    }
    if (formIds.length == 1) {
      final only = formIds.first;
      return [
        for (var t = 0; t < _pack.tokenCount; t++)
          if (_forms.id(t) == only && (emptyLemma == null || lemmas!.id(t) == emptyLemma)) t,
      ];
    }
    final formIdSet = formIds.toSet();
    return [
      for (var t = 0; t < _pack.tokenCount; t++)
        if (formIdSet.contains(_forms.id(t)) && (emptyLemma == null || lemmas!.id(t) == emptyLemma))
          t,
    ];
  }
}
