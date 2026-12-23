import 'dart:typed_data';

import 'package:folio_analysis/folio_analysis.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_translate/folio_translate.dart' show GgufFile, HebrewModel;

import 'lemmas.dart';
import 'models.dart';

const _spacy = 'https://huggingface.co';

/// Our own copies, which web pages can load, too. GitHub does not let them load
/// the files of a release, where greCy is. See `tool/grecy.sh`.
const _own = 'https://crispstrobe.github.io/CrispFolio/models';

/// Models that analyse words, the best for a language first.
const analysisModels = [
  AnalysisModel(
    id: 'words-grc',
    title: 'odyCy, Ancient Greek of all periods',
    megabytes: 20,
    language: 'grc',
    licence: 'MIT',
    credit: 'odyCy by the Center for Humanities Computing Aarhus, MIT',
    address:
        '$_spacy/chcaa/grc_odycy_joint_sm/resolve/main/grc_odycy_joint_sm-any-py3-none-any.whl',
  ),
  AnalysisModel(
    id: 'words-grc-classical',
    title: 'greCy, most precise for classical prose and poetry; slow',
    megabytes: 168,
    language: 'grc',
    licence: 'MIT',
    credit:
        'greCy (grc_perseus_trf) by Jacobo Myerston, MIT, from the Perseus treebank and the '
        'model LOGION',
    address: '$_own/grc_perseus_trf-0.0.0.zip',
    parts: 2,
  ),
  AnalysisModel(
    id: 'words-grc-koine',
    title: 'greCy, most precise for the New Testament and Herodotus; slow',
    megabytes: 168,
    language: 'grc',
    licence: 'MIT',
    credit:
        'greCy (grc_proiel_trf) by Jacobo Myerston, MIT, from the PROIEL treebank and the '
        'model LOGION',
    address: '$_own/grc_proiel_trf-3.7.5.zip',
    parts: 2,
  ),
  AnalysisModel(
    id: 'words-grc-nt',
    title: 'greCy, small, for the New Testament and Herodotus',
    megabytes: 66,
    language: 'grc',
    licence: 'MIT',
    credit: 'greCy (grc_proiel_sm) by Jacobo Myerston, MIT, from the PROIEL treebank',
    address: '$_own/grc_proiel_sm-0.0.0.whl',
  ),
  AnalysisModel(
    id: 'words-la',
    title: 'LatinCy, Latin of all periods',
    megabytes: 19,
    language: 'la',
    licence: 'MIT',
    credit: 'LatinCy by Patrick J. Burns, MIT',
    address: '$_spacy/latincy/la_core_web_sm/resolve/main/la_core_web_sm-3.9.8-py3-none-any.whl',
  ),
  AnalysisModel(
    id: 'words-de',
    title: 'spaCy, German',
    megabytes: 15,
    language: 'de',
    licence: 'MIT',
    credit: 'de_core_news_sm by Explosion, MIT, from the TIGER corpus',
    address: '$_spacy/spacy/de_core_news_sm/resolve/main/de_core_news_sm-any-py3-none-any.whl',
  ),
  AnalysisModel(
    id: 'words-en',
    title: 'spaCy, English',
    megabytes: 13,
    language: 'en',
    licence: 'MIT',
    credit: 'en_core_web_sm by Explosion, MIT',
    address: '$_spacy/spacy/en_core_web_sm/resolve/main/en_core_web_sm-any-py3-none-any.whl',
  ),
  AnalysisModel(
    id: 'words-fr',
    title: 'spaCy, French',
    megabytes: 16,
    language: 'fr',
    licence: 'LGPL-LR',
    credit: 'fr_core_news_sm by Explosion, LGPL-LR, from the UD Sequoia treebank',
    address: '$_spacy/spacy/fr_core_news_sm/resolve/main/fr_core_news_sm-any-py3-none-any.whl',
  ),
  AnalysisModel(
    id: 'words-he',
    title: 'DictaBERT, Modern Hebrew; for older texts only a first guess',
    megabytes: 185,
    language: 'he',
    licence: 'CC-BY-4.0',
    credit: 'DictaBERT-tiny-joint by Dicta, CC BY 4.0',
    address: '$_spacy/dicta-il/dictabert-tiny-joint/resolve/main',
    convert: true,
  ),
];

/// The models that analyse words of the language of [text], the best first.
List<AnalysisModel> analysisFor(PackInfo text) {
  final own = text.language.split('-').first, language = own == 'hbo' ? 'he' : own;
  return [
    for (final m in analysisModels)
      if (m.language == language) m,
  ];
}

const _by = 'A program analysed the words: ';

/// Whether [text] has dictionary forms that people have checked.
bool hasCheckedLemmas(Pack text) => text.layerNames.contains('lemma') && !isGuessed(text.info);

/// Whether [model] analysed the words of [text].
bool isAnalysedBy(PackInfo text, LocalModel model) =>
    text.notes.any((n) => n.startsWith('$_by${model.credit}'));

/// Whether a program made the dictionary forms of a text.
bool isGuessed(PackInfo text) => text.notes.any((n) => n == lemmaNote || n.startsWith(_by));

/// What a program found out about the words of a part of a text: a list for
/// each layer.
typedef AnalysedPart = Map<String, List<String>>;

/// Adds to each word of a text its class, its form, its place in the sentence
/// and, unless people have done that already, its dictionary form.
class TextAnalysis {
  TextAnalysis(Uint8List text, this.credit) : text = Pack.open(text);

  final Pack text;

  /// Whom to name for the model.
  final String credit;

  static final _signs = RegExp(r'[^\s\p{L}\p{M}\p{N}]', unicode: true);
  static final _end = RegExp(r'[.;:?!·…׃]');

  /// Whether a sentence is sure to begin with [token]: after a heading, or with
  /// a passage after one that ended. Verses and lines do not end sentences.
  late final Set<int> _starts = () {
    final after = text.layer('after')!;
    final heads = {
      for (final a in text.annotations)
        if (a.type == 'head') ...[a.start, a.end],
    };
    return {
      for (var p = 1; p < text.passageCount; p++)
        if (text.start(p) case final t
            when t > 0 && t < text.tokenCount && _end.hasMatch(after.value(t - 1)))
          t,
      ...heads,
    };
  }();

  /// Divides the text between [count] workers, each to begin with a sentence.
  List<(int, int)> parts(int count) {
    final starts = _starts.toList()..sort();
    final cuts = {0, text.tokenCount};
    for (var i = 1; i < count; i++) {
      final wanted = text.tokenCount * i ~/ count;
      cuts.add(starts.firstWhere((s) => s >= wanted, orElse: () => text.tokenCount));
    }
    final sorted = cuts.toList()..sort();
    return [for (var i = 0; i + 1 < sorted.length; i++) (sorted[i], sorted[i + 1])];
  }

  /// Analyses the words [from]..[to] in small steps. Tells the share that is
  /// done, and the result at the end.
  Iterable<(double, AnalysedPart?)> run(Uint8List model, int from, int to) sync* {
    final out = <String, List<String>>{
      for (final l in ['lemma', 'pos', 'morph', 'head', 'relation']) l: List.filled(to - from, ''),
    };
    final read = _readerOf(model);
    yield (0, null);
    final words = text.layer('text')!, after = text.layer('after')!;
    final withV = _writesV();
    var at = from;
    while (at < to) {
      final given = <String>[], spaces = <bool>[], begins = <bool?>[], tokens = <int>[];
      var t = at;
      while (t < to) {
        begins.add(t == at || _starts.contains(t) ? true : null);
        tokens.add(t);
        // The models take the sign for a dropped vowel as part of the word.
        final sign = droppedVowel(text.info.language, words.value(t), after.value(t));
        given.add('${words.value(t)}$sign');
        final gap = after.value(t).substring(sign.length);
        spaces.add(gap.startsWith(RegExp(r'\s')));
        for (final m in _signs.allMatches(gap)) {
          given.add(m[0]!);
          spaces.add(m.end < gap.length && gap[m.end].trim().isEmpty);
          begins.add(null);
          tokens.add(-1);
        }
        t++;
        final length = t - at;
        if (length >= 200 && (_end.hasMatch(gap) || _starts.contains(t)) || length >= 500) break;
      }
      var result = const <TokenAnalysis>[];
      for (final step in read(given, spaces, begins)) {
        if (step != null) result = step;
        yield ((at - from) / (to - from), null);
      }
      for (final (i, word) in result.indexed) {
        if (tokens[i] < 0) continue;
        final own = tokens[i] - from, lemma = word.lemma ?? '';
        out['lemma']![own] = withV ? latinWithV(lemma) : lemma;
        out['pos']![own] = wordClassOf(word.upos ?? '');
        out['morph']![own] = word.feats;
        final head = word.head;
        if (head == null || tokens[head] < 0) continue;
        out['relation']![own] = (word.relation ?? '').toLowerCase();
        if (head != i) out['head']![own] = '${tokens[head]}';
      }
      at = t;
    }
    yield (1, out);
  }

  /// Whether the text is Latin that tells v from u. LatinCy writes only u.
  bool _writesV() =>
      text.info.language.startsWith('la') &&
      Iterable<int>.generate(
        text.tokenCount < 2000 ? text.tokenCount : 2000,
      ).any((t) => text.layer('text')!.value(t).contains('v'));

  /// The text with the new layers from [parts] in their order.
  Uint8List build(List<AnalysedPart> parts) {
    List<String> layer(String name) => [for (final p in parts) ...p[name]!];
    final info = text.info, note = '$_by$credit. Expect errors, most of all in the syntax.';
    final pack = PackBuilder.from(
      text,
      info: info.withNotes([
        for (final n in info.notes)
          if (n != lemmaNote && !n.startsWith(_by)) n,
        note,
      ]),
    );
    if (!hasCheckedLemmas(text)) pack.layer('lemma', layer('lemma'));
    for (final name in ['pos', 'morph', 'head', 'relation']) {
      final values = layer(name);
      if (values.any((v) => v.isNotEmpty)) pack.layer(name, values);
    }
    return pack.build();
  }
}

/// The sign for a dropped vowel that follows [word] in Greek (`δ’`) or French
/// (`l’homme`), or nothing. After other letters the sign closes a quotation.
String droppedVowel(String language, String word, String after) {
  final letters = switch (language.split('-').first) {
    'grc' => 'βγδζθκλμπρστφχ',
    'fr' => 'cdjlmnstu',
    _ => '',
  };
  if (word.isEmpty || after.isEmpty || !"'’᾽ʼ".contains(after[0])) return '';
  return letters.contains(word[word.length - 1].toLowerCase()) ? after[0] : '';
}

/// Reads words in small steps. The last one gives the analyses, the others null.
typedef _Reader =
    Iterable<List<TokenAnalysis>?> Function(
      List<String> words,
      List<bool> spaces,
      List<bool?> sentences,
    );

/// The engine for a model: DictaBERT comes in a GGUF file, spaCy in a wheel.
_Reader _readerOf(Uint8List model) {
  if (String.fromCharCodes(model.take(4)) == 'GGUF') {
    final hebrew = HebrewModel(GgufFile(model));
    return (words, _, sentences) => _readHebrew(hebrew, words, sentences);
  }
  final pipeline = SpacyPipeline(model);
  final greCy = RegExp('^grc_(proiel|perseus)_').hasMatch(pipeline.name),
      dropped = RegExp(r"^(.+)['’᾽]$");
  return (words, spaces, sentences) sync* {
    // greCy knows only this sign for a dropped vowel.
    final read = greCy
        ? [for (final w in words) w.replaceFirstMapped(dropped, (m) => '${m[1]}ʼ')]
        : words;
    final job = pipeline.begin(read, spaces, sentences: sentences);
    while (job.step()) {
      yield null;
    }
    yield job.result;
  };
}

/// DictaBERT reads one sentence at a time and has to be told where it ends.
Iterable<List<TokenAnalysis>?> _readHebrew(
  HebrewModel model,
  List<String> words,
  List<bool?> sentences,
) sync* {
  final end = RegExp(r'[.?!׃]$'), out = <TokenAnalysis>[];
  for (var from = 0, to = 1; from < words.length; from = to++) {
    while (to < words.length && sentences[to] != true && !end.hasMatch(words[to - 1])) {
      to++;
    }
    for (final step in model.steps(words.sublist(from, to))) {
      yield null;
      for (final (i, word) in (step ?? const []).indexed) {
        out.add(
          TokenAnalysis(
            word: words[from + i],
            lemma: word.lemma,
            upos: word.pos,
            feats: word.morph,
            head: from + (word.head < 0 ? i : word.head),
            relation: word.head < 0 ? 'root' : word.relation,
          ),
        );
      }
    }
  }
  yield out;
}

/// Writes v for the consonant in a Latin word spelled with u alone, such as
/// `uoluo`, `iuuenis` and `silua`.
String latinWithV(String word) {
  bool vowel(int i) => i >= 0 && i < word.length && 'aeiouyAEIOUY'.contains(word[i]);
  final out = StringBuffer();
  for (var i = 0; i < word.length; i++) {
    final c = word[i];
    // The i of iuuenis is a consonant.
    final afterConsonantI = i == 1 && 'iI'.contains(word[0]);
    final isConsonant =
        'uU'.contains(c) &&
        vowel(i + 1) &&
        !afterConsonantI &&
        (i == 0 ||
            vowel(i - 1) ||
            // seruus and silua, but februarius and diluo
            'rl'.contains(word[i - 1]) &&
                vowel(i - 2) &&
                !RegExp('[aeiu]luo\$').hasMatch(word.substring(0, i + 2)));
    out.write(!isConsonant ? c : (c == 'u' ? 'v' : 'V'));
  }
  return out.toString();
}
