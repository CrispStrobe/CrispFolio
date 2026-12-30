import 'dart:typed_data';

import 'package:folio_analysis/folio_analysis.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show CatalogueEntry;
import 'package:folio_translate/folio_translate.dart' show GgufFile, HebrewModel, NameTagger;

import 'lemmas.dart';
import 'models.dart';

const _spacy = 'https://huggingface.co';

/// Our own copies, which web pages can load, too. GitHub does not let them load
/// the files of a release, where greCy is. See `tool/grecy.sh`.
const _own = '${CatalogueEntry.ourFiles}/models';

/// Models that analyse words, the best for a language first.
const analysisModels = [
  AnalysisModel(
    id: 'words-grc',
    title: 'odyCy grc_odycy_joint_sm (Ancient Greek)',
    megabytes: 20,
    language: 'grc',
    licence: 'MIT',
    credit: 'odyCy by the Center for Humanities Computing Aarhus, MIT',
    address:
        '$_spacy/chcaa/grc_odycy_joint_sm/resolve/main/grc_odycy_joint_sm-any-py3-none-any.whl',
  ),
  AnalysisModel(
    id: 'words-grc-classical',
    title: 'greCy grc_perseus_trf (Perseus + LOGION, Classical Greek)',
    megabytes: 168,
    language: 'grc',
    licence: 'CC-BY-NC-SA-4.0',
    credit:
        'greCy (grc_perseus_trf) by Jacobo Myerston: code MIT, model CC BY-NC-SA 4.0, trained '
        'on the Perseus treebank (CC BY-NC-SA 2.5) and LOGION',
    address: '$_own/grc_perseus_trf-0.0.0.zip',
    parts: 2,
  ),
  AnalysisModel(
    id: 'words-grc-koine',
    title: 'greCy grc_proiel_trf (PROIEL + LOGION, NT/Herodotus)',
    megabytes: 168,
    language: 'grc',
    licence: 'CC-BY-NC-SA-4.0',
    credit:
        'greCy (grc_proiel_trf) by Jacobo Myerston: code MIT, model CC BY-NC-SA 4.0, trained '
        'on the PROIEL treebank (CC BY-NC-SA 3.0) and LOGION',
    address: '$_own/grc_proiel_trf-3.7.5.zip',
    parts: 2,
  ),
  AnalysisModel(
    id: 'words-grc-nt',
    title: 'greCy grc_proiel_sm (PROIEL, NT/Herodotus)',
    megabytes: 66,
    language: 'grc',
    licence: 'CC-BY-NC-SA-4.0',
    credit:
        'greCy (grc_proiel_sm) by Jacobo Myerston: code MIT, model CC BY-NC-SA 4.0, trained '
        'on the PROIEL treebank (CC BY-NC-SA 3.0)',
    address: '$_own/grc_proiel_sm-0.0.0.whl',
  ),
  AnalysisModel(
    id: 'words-la',
    title: 'LatinCy la_core_web_sm (Latin)',
    megabytes: 19,
    language: 'la',
    licence: 'MIT',
    credit: 'LatinCy by Patrick J. Burns, MIT',
    address: '$_spacy/latincy/la_core_web_sm/resolve/main/la_core_web_sm-3.9.8-py3-none-any.whl',
    knowsNames: true,
  ),
  AnalysisModel(
    id: 'words-la-md',
    title: 'LatinCy la_core_web_md (Latin, vectors)',
    megabytes: 70,
    language: 'la',
    licence: 'MIT',
    credit: 'LatinCy (la_core_web_md) by Patrick J. Burns, MIT',
    address: '$_spacy/latincy/la_core_web_md/resolve/main/la_core_web_md-3.9.8-py3-none-any.whl',
    knowsNames: true,
  ),
  AnalysisModel(
    id: 'words-la-lg',
    title: 'LatinCy la_core_web_lg (Latin, large vectors)',
    megabytes: 283,
    language: 'la',
    licence: 'MIT',
    credit: 'LatinCy (la_core_web_lg) by Patrick J. Burns, MIT',
    address: '$_spacy/latincy/la_core_web_lg/resolve/main/la_core_web_lg-3.9.8-py3-none-any.whl',
    knowsNames: true,
  ),
  AnalysisModel(
    id: 'words-de',
    title: 'spaCy de_core_news_sm (German)',
    megabytes: 15,
    language: 'de',
    licence: 'MIT',
    credit: 'de_core_news_sm by Explosion, MIT, from the TIGER corpus',
    address: '$_spacy/spacy/de_core_news_sm/resolve/main/de_core_news_sm-any-py3-none-any.whl',
    knowsNames: true,
  ),
  AnalysisModel(
    id: 'words-en',
    title: 'spaCy en_core_web_sm (English)',
    megabytes: 13,
    language: 'en',
    licence: 'MIT',
    credit: 'en_core_web_sm by Explosion, MIT',
    address: '$_spacy/spacy/en_core_web_sm/resolve/main/en_core_web_sm-any-py3-none-any.whl',
    knowsNames: true,
  ),
  AnalysisModel(
    id: 'words-fr',
    title: 'spaCy fr_core_news_sm (French)',
    megabytes: 16,
    language: 'fr',
    licence: 'LGPL-LR',
    credit: 'fr_core_news_sm by Explosion, LGPL-LR, from the UD Sequoia treebank',
    address: '$_spacy/spacy/fr_core_news_sm/resolve/main/fr_core_news_sm-any-py3-none-any.whl',
    knowsNames: true,
  ),
  AnalysisModel(
    id: 'words-he',
    title: 'DictaBERT-tiny-joint (Modern Hebrew)',
    megabytes: 185,
    language: 'he',
    licence: 'CC-BY-4.0',
    credit: 'DictaBERT-tiny-joint by Dicta, CC BY 4.0',
    address: '$_spacy/dicta-il/dictabert-tiny-joint/resolve/main',
    convert: true,
  ),
  AnalysisModel(
    id: 'words-he-large',
    title: 'DictaBERT-joint (Modern Hebrew, 12-layer BERT)',
    megabytes: 710,
    language: 'he',
    licence: 'CC-BY-4.0',
    credit: 'DictaBERT-joint by Dicta, CC BY 4.0',
    address: '$_spacy/dicta-il/dictabert-joint/resolve/main',
    convert: true,
  ),
];

/// Models that find the names of persons, places and peoples.
const nameModels = [
  AnalysisModel(
    id: 'names-grc',
    title: 'UGARIT grc-ner-xlmr (Ancient Greek NER)',
    megabytes: 1110,
    language: 'grc',
    licence: 'MIT',
    credit: 'grc-ner-xlmr by Ugarit (Chiara Palladino and Tariq Yousef), MIT',
    address: '$_spacy/UGARIT/grc-ner-xlmr/resolve/8a538339b620c0f5c10942c7a63d7fbdf32a2cd7',
    convert: true,
    weights: 'pytorch_model.bin',
    pieces: 'sentencepiece.bpe.model',
    script: 'Greek',
    names: true,
  ),
];

// Restrict aliases to the same language. Modern Greek, for instance,
// must not select an Ancient Greek model.
String _analysisLanguage(String tag) {
  final base = tag.toLowerCase().split(RegExp('[-_]')).first;
  return const {
        'hbo': 'he',
        'heb': 'he',
        'lat': 'la',
        'deu': 'de',
        'ger': 'de',
        'eng': 'en',
        'fra': 'fr',
        'fre': 'fr',
      }[base] ??
      base;
}

/// The model that finds names in the language of [text], if there is one. Some
/// that analyse words can do that, too.
AnalysisModel? nameModelFor(PackInfo text) =>
    nameModels.where((m) => m.language == _analysisLanguage(text.language)).firstOrNull ??
    analysisFor(text).where((m) => m.knowsNames).firstOrNull?.forNames;

/// The models that analyse words of the language of [text], the best first.
List<AnalysisModel> analysisFor(PackInfo text) {
  final language = _analysisLanguage(text.language);
  return [
    for (final m in analysisModels)
      if (m.language == language) m,
  ];
}

const _by = 'A program analysed the words: ';

/// Whether [text] has dictionary forms that people have checked.
bool hasCheckedLemmas(Pack text) => text.layerNames.contains('lemma') && !isGuessed(text.info);

const _namesBy = 'A program found the names: ';

/// Whether [model] analysed the words of [text], or if it is only for names,
/// found those.
bool isAnalysedBy(PackInfo text, AnalysisModel model) =>
    text.notes.any((n) => n.startsWith('${model.names ? _namesBy : _by}${model.credit}'));

/// Whether a program made the dictionary forms of a text.
bool isGuessed(PackInfo text) => text.notes.any((n) => n == lemmaNote || n.startsWith(_by));

const _from = 'The analysis of the words comes from another edition: ';

/// Whether the analysis of [text] was taken over by [withAnalysisOf].
bool isAnalysisTakenOver(PackInfo text) => text.notes.any((n) => n.startsWith(_from));

/// [text] with what another edition of the same work knows about its words:
/// dictionary forms, classes, forms and syntax. Words that differ get nothing.
/// Tells also how many words are the same.
({Uint8List bytes, int same}) withAnalysisOf(Uint8List text, Uint8List other) =>
    addAnalysisOf(Pack.open(text), Pack.open(other));

/// [pack] with what another edition [from] of the same work knows about its
/// words: dictionary forms, classes, forms and syntax.
({Uint8List bytes, int same}) addAnalysisOf(Pack pack, Pack from) {
  final info = pack.info;
  final layers = {
    for (final name in ['lemma', 'pos', 'morph', 'relation', 'sense', 'head'])
      name: ?from.layer(name),
  };
  if (!layers.containsKey('lemma')) {
    throw FormatException('The words of "${from.info.id}" are not analysed');
  }
  List<String> forms(Pack p) {
    final layer = p.layer('form')!;
    return [for (var t = 0; t < p.tokenCount; t++) layer.value(t)];
  }

  final places = sameWords(forms(pack), forms(from));
  final same = places.nonNulls.length;
  if (same * 2 < pack.tokenCount) {
    throw FormatException(
      'Only $same of ${pack.tokenCount} words of "${info.id}" stand in "${from.info.id}"',
    );
  }
  final here = <int, int>{};
  for (final (t, place) in places.indexed) {
    if (place == null) continue;
    for (var i = 0; i < place.$2; i++) {
      here.putIfAbsent(place.$1 + i, () => t);
    }
  }
  final morph = layers['morph'], heads = layers['head'], given = pack.layer('text')!;
  final out = {for (final name in layers.keys) name: List.filled(pack.tokenCount, '')};
  for (final (t, place) in places.indexed) {
    // The second half of a word that is one in the other edition.
    if (place == null || here[place.$1] != t) continue;
    var source = place.$1;
    final joined = place.$2 == 2;
    // Of two words in one, that with a form leads, and else the second: οὔτε.
    if (joined && (morph?.value(source) ?? '').isEmpty) source++;
    for (final MapEntry(key: name, value: layer) in layers.entries) {
      out[name]![t] = layer.value(source);
    }
    if (joined && (morph?.value(source) ?? '').isEmpty) {
      out['lemma']![t] = given.value(t).toLowerCase();
      out['sense']?[t] = '';
    }
    if (heads == null) continue;
    // Where the word above is missing here, the one above that takes its place.
    int? head = int.tryParse(heads.value(source));
    for (var steps = 0; head != null && (here[head] ?? t) == t && steps < 50; steps++) {
      head = int.tryParse(heads.value(head));
    }
    final above = head == null ? null : here[head];
    out['head']![t] = above == null || above == t ? '' : '$above';
  }
  final licence = stricterLicence(info.licence, from.info.licence);
  final credit = from.info.attribution;
  final built = PackBuilder.from(
    pack,
    info: PackInfo.fromJson({
      ...info.toJson(),
      'licence': licence.id,
      'attribution': info.attribution.contains(credit)
          ? info.attribution
          : '${info.attribution}; analysis: $credit',
      'notes': [
        for (final n in info.notes)
          if (n != lemmaNote && !n.startsWith(_by) && !n.startsWith(_from)) n,
        '$_from${from.info.title}, ${from.info.edition ?? from.info.id}',
        for (final n in from.info.notes)
          if (!info.notes.contains(n)) n,
      ],
    }),
  );
  out.forEach(built.layer);
  return (bytes: built.build(), same: same);
}

/// The licence for a work made of two. A text that may not be sold stays so,
/// and one that must be shared alike too.
Licence stricterLicence(Licence a, Licence b) {
  if (a.id == b.id) return a;
  if ([a, b].any((l) => l.distribution == Distribution.live)) {
    return Licence.parse('LicenseRef-Unknown');
  }
  int rank(Licence l) =>
      (l.nonCommercial ? 4 : 0) + (l.shareAlike ? 2 : 0) + (l.id.contains('4.0') ? 1 : 0);
  final strict = rank(a) >= rank(b) ? a : b, other = strict == a ? b : a;
  // Where one forbids sale and the other asks to share alike, both hold.
  return strict.nonCommercial && !strict.shareAlike && other.shareAlike
      ? Licence.parse('CC-BY-NC-SA-4.0')
      : strict;
}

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
  /// With [onlyNames], the result has nothing else.
  Iterable<(double, AnalysedPart?)> run(
    Uint8List model,
    int from,
    int to, {
    bool onlyNames = false,
  }) sync* {
    if (String.fromCharCodes(model.take(4)) == 'GGUF') {
      final file = GgufFile(model);
      if (NameTagger.fits(file)) {
        yield* _findNames(NameTagger(file), from, to);
        return;
      }
    }
    final out = <String, List<String>>{
      for (final l in ['lemma', 'pos', 'morph', 'head', 'relation']) l: List.filled(to - from, ''),
    };
    final (:read, :findsNames) = _readerOf(model);
    if (findsNames) out[nameLayer] = List.filled(to - from, '');
    if (onlyNames && !findsNames) throw const FormatException('The model does not know names');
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
        if (findsNames && _mayBeName(tokens[i])) {
          out[nameLayer]![own] = nameKindOf(word.name ?? '');
        }
        if (onlyNames) continue;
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
    yield (1, onlyNames ? {nameLayer: out[nameLayer]!} : out);
  }

  static final _capital = RegExp(r'^\P{L}*[\p{Lu}\p{Lt}]', unicode: true);

  /// Whether names can be told by their capitals: where some words have them, but
  /// not most, as in inscriptions.
  late final bool _capitals = () {
    final words = text.layer('text')!, count = text.tokenCount;
    final some = [
      for (var t = 0; t < count; t++)
        if (_capital.hasMatch(words.value(t))) t,
    ].length;
    // German writes every noun with one.
    final most = _analysisLanguage(text.info.language) == 'de' ? 2 : 1;
    return some * 300 > count && some * 3 < count * most;
  }();

  /// Words that people have found not to be names.
  late final bool Function(int token) _noName = () {
    final lemmas = hasCheckedLemmas(text) ? text.layer('lemma')! : null;
    if (lemmas == null ||
        !Iterable<int>.generate(text.tokenCount).any((t) => _capital.hasMatch(lemmas.value(t)))) {
      return (_) => false;
    }
    return (int t) => lemmas.value(t).isNotEmpty && !_capital.hasMatch(lemmas.value(t));
  }();

  bool _mayBeName(int t) =>
      !_capitals || _capital.hasMatch(text.layer('text')!.value(t)) && !_noName(t);

  /// Reads sentence by sentence. In editions that write names with a capital, a
  /// sentence without any has no names, and most of the text need not be read.
  Iterable<(double, AnalysedPart?)> _findNames(NameTagger tagger, int from, int to) sync* {
    yield (0, null);
    final words = text.layer('text')!, after = text.layer('after')!;
    final out = List.filled(to - from, '');
    for (var at = from; at < to;) {
      final first = at, given = <String>[], tokens = <int>[];
      var wanted = false;
      while (at < to) {
        final sign = droppedVowel(text.info.language, words.value(at), after.value(at));
        given.add('${words.value(at)}$sign');
        tokens.add(at);
        wanted |= _mayBeName(at);
        final gap = after.value(at).substring(sign.length);
        final signs = gap.replaceAll(RegExp(r'\s+'), '');
        if (signs.isNotEmpty) {
          given.add(signs);
          tokens.add(-1);
        }
        at++;
        if (_end.hasMatch(gap) || _starts.contains(at) || given.length >= 500) break;
      }
      if (!wanted) continue;
      List<String>? found;
      for (final step in tagger.steps(given)) {
        found = step;
        yield ((first - from) / (to - from), null);
      }
      for (final (i, kind) in found!.indexed) {
        if (tokens[i] >= 0 && _mayBeName(tokens[i])) out[tokens[i] - from] = kind;
      }
    }
    yield (1, {nameLayer: out});
  }

  /// Whether the text is Latin that tells v from u. LatinCy writes only u.
  bool _writesV() =>
      _analysisLanguage(text.info.language) == 'la' &&
      Iterable<int>.generate(
        text.tokenCount < 2000 ? text.tokenCount : 2000,
      ).any((t) => text.layer('text')!.value(t).contains('v'));

  /// The text with the new layers from [parts] in their order.
  Uint8List build(List<AnalysedPart> parts) {
    List<String> layer(String name) => [for (final p in parts) ...p[name]!];
    final info = text.info;
    final names = parts.every((p) => p.containsKey(nameLayer));
    final words = parts.any((p) => p.length > 1 || !p.containsKey(nameLayer));
    final pack = PackBuilder.from(
      text,
      info: info.withNotes([
        for (final n in info.notes)
          if (!(words && (n == lemmaNote || n.startsWith(_by)) || names && n.startsWith(_namesBy)))
            n,
        if (words) '$_by$credit. Expect errors, most of all in the syntax.',
        if (names) '$_namesBy$credit. Expect errors.',
      ]),
    );
    if (names) {
      final forms = text.layer('text')!, own = text.layer('lemma');
      final found = words && !hasCheckedLemmas(text) ? layer('lemma') : null;
      pack.layer(
        nameLayer,
        _settleKinds(layer(nameLayer), (t) {
          final lemma = found?[t] ?? own?.value(t) ?? '';
          return lemma.isEmpty ? forms.value(t) : lemma;
        }),
      );
    }
    if (!words) return pack.build();
    if (!hasCheckedLemmas(text)) pack.layer('lemma', layer('lemma'));
    for (final name in ['pos', 'morph', 'head', 'relation']) {
      final values = layer(name);
      if (values.any((v) => v.isNotEmpty)) pack.layer(name, values);
    }
    return pack.build();
  }
}

/// Gives a name the same kind everywhere if it has that in more than two thirds
/// of its places. A program that takes Aeneas for a person two hundred times is
/// wrong where it takes him for a town. King Latinus and the Latins are more
/// evenly spread, and stay as they are.
List<String> _settleKinds(List<String> kinds, String Function(int token) nameOf) {
  final counts = <String, Map<String, int>>{};
  for (final (t, kind) in kinds.indexed) {
    if (kind.isEmpty) continue;
    final own = counts[nameOf(t)] ??= {};
    own[kind] = (own[kind] ?? 0) + 1;
  }
  final settled = {
    for (final MapEntry(key: name, value: own) in counts.entries)
      if (own.length > 1)
        for (final MapEntry(key: kind, value: n) in own.entries)
          if (n * 3 > own.values.reduce((a, b) => a + b) * 2) name: kind,
  };
  return [for (final (t, kind) in kinds.indexed) kind.isEmpty ? '' : settled[nameOf(t)] ?? kind];
}

/// The sign for a dropped vowel that follows [word] in Greek (`δ’`) or French
/// (`l’homme`), or nothing. After other letters the sign closes a quotation.
String droppedVowel(String language, String word, String after) {
  final letters = switch (_analysisLanguage(language)) {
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
({_Reader read, bool findsNames}) _readerOf(Uint8List model) {
  if (String.fromCharCodes(model.take(4)) == 'GGUF') {
    final hebrew = HebrewModel(GgufFile(model));
    return (
      read: (words, _, sentences) => _readHebrew(hebrew, words, sentences),
      findsNames: false,
    );
  }
  final pipeline = SpacyPipeline(model);
  final greCy = RegExp('^grc_(proiel|perseus)_').hasMatch(pipeline.name),
      dropped = RegExp(r"^(.+)['’᾽]$");
  Iterable<List<TokenAnalysis>?> read(
    List<String> words,
    List<bool> spaces,
    List<bool?> sentences,
  ) sync* {
    // greCy knows only this sign for a dropped vowel.
    final given = greCy
        ? [for (final w in words) w.replaceFirstMapped(dropped, (m) => '${m[1]}ʼ')]
        : words;
    final job = pipeline.begin(given, spaces, sentences: sentences);
    while (job.step()) {
      yield null;
    }
    yield job.result;
  }

  return (read: read, findsNames: pipeline.findsNames);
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
