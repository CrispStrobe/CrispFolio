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
    final here = _Words(source), there = _Words(translation), common = commonWords(translation);
    final forms = translation.layer('form')!;
    var places = here.like(token);
    final all = places.length <= most;
    if (!all) places = [for (var i = 0; i < most; i++) places[i * places.length ~/ most]];
    final out = Renderings._(places.length, all);
    final by = <String, Map<String, int>>{}, at = <String, List<int>>{};
    Map<int, List<int>> links = const {};
    int? passage;
    for (final (i, t) in places.indexed) {
      if (source.passageOf(t) != passage) {
        out.looked = i;
        if (i > 0) yield out;
        passage = source.passageOf(t);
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

/// The words of a text, with the forms of one word under the same key.
class _Words {
  _Words(this._pack) : _forms = _pack.layer('form')!, _lemmas = _pack.layer('lemma~');

  final Pack _pack;
  final Layer _forms;
  final Layer? _lemmas;
  late final List<String> _stems = [
    for (var i = 0; i < _forms.terms.length; i++) _stem(_forms.terms[i], _pack.info.language),
  ];

  static String _stem(String form, String language) =>
      language == 'la' || language == 'grc' ? pairStem(form, language) : wordStem(form, language);

  String key(int token) => switch (_lemmas?.value(token)) {
    final lemma? when lemma.isNotEmpty => '=$lemma',
    _ => _stems[_forms.id(token)],
  };

  /// All tokens of the word that [token] is a form of.
  List<int> like(int token) {
    final wanted = key(token);
    return [
      for (var t = 0; t < _pack.tokenCount; t++)
        if (key(t) == wanted) t,
    ];
  }
}
