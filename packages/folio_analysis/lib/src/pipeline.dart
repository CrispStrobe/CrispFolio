import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart' show compose;
import 'package:folio_translate/bert.dart' show GgufFile;
import 'package:folio_translate/kernel.dart';

import 'config.dart';
import 'edit_trees.dart';
import 'features.dart';
import 'json_table.dart';
import 'latin.dart';
import 'model.dart';
import 'names.dart';
import 'parser.dart';
import 'rules.dart';
import 'taggers.dart';
import 'transformer.dart';
import 'vectors.dart';
import 'word.dart';

/// What a pipeline found out about a word.
class TokenAnalysis {
  const TokenAnalysis({
    required this.word,
    this.lemma,
    this.upos,
    this.feats = '',
    this.tag,
    this.head,
    this.relation,
    this.startsSentence,
    this.name,
    this.attached,
  });

  final String word;

  /// The dictionary form.
  final String? lemma;

  /// The word class of Universal Dependencies, such as `NOUN`.
  final String? upos;

  /// The form, as `Case=Nom|Number=Sing`. Empty if there is nothing to say.
  final String feats;

  /// The word class or form in the tag set of the pipeline.
  final String? tag;

  /// Number of the word that this one depends on, counted from 0. The root of a
  /// sentence has its own number. Null if the pipeline has no parser.
  final int? head;

  /// How it depends on its head, such as `nsubj`. The name for a root is `ROOT`.
  final String? relation;

  /// Whether a sentence begins here, or null if the pipeline does not say.
  final bool? startsSentence;

  /// What the word names, such as `PERSON` or `LOC`; the labels differ from
  /// pipeline to pipeline. Empty if it is no name, null if the pipeline does not
  /// say.
  final String? name;

  /// The ending -que of a Latin word, which is a word of its own to the
  /// pipeline. Its head is this word.
  final TokenAnalysis? attached;
}

/// A trained spaCy pipeline.
class SpacyPipeline {
  SpacyPipeline._(this._meta);

  /// Opens a pipeline from the bytes of its package, a `.whl` file. [lemmas] is
  /// a list of forms and lemmas in JSON, or a package with one, for Latin
  /// pipelines that expect one.
  factory SpacyPipeline(Uint8List wheel, {Uint8List? lemmas}) {
    final steps = _opening(wheel, lemmas).iterator;
    SpacyPipeline? out;
    while (steps.moveNext()) {
      out = steps.current;
    }
    return out!;
  }

  /// The same in small steps, for pages that must go on in between.
  static Future<SpacyPipeline> open(Uint8List wheel, {Uint8List? lemmas}) async {
    SpacyPipeline? out;
    await _gently(_opening(wheel, lemmas).iterator, (step) => out = step);
    return out!;
  }

  static Iterable<SpacyPipeline?> _opening(Uint8List wheel, Uint8List? lemmas) sync* {
    final files = ZipDecoder().decodeBytes(wheel).files.where((file) => file.isFile).toList();
    final config = files
        .where((file) => file.name.endsWith('/config.cfg'))
        .fold<ArchiveFile?>(
          null,
          (best, file) => best == null || file.name.length < best.name.length ? file : best,
        );
    if (config == null) throw const FormatException('This is not a package of a spaCy pipeline');
    final folder = config.name.substring(0, config.name.length - 'config.cfg'.length);
    final byName = {
      for (final file in files)
        if (file.name.startsWith(folder)) file.name.substring(folder.length): file,
    };
    Uint8List? read(String name) => byName[name]?.readBytes();
    final meta = jsonDecode(utf8.decode(read('meta.json')!)) as Map<String, Object?>;
    final out = SpacyPipeline._(meta);
    yield null;
    yield* out._build(Config(utf8.decode(config.readBytes()!)), read, lemmas);
    yield out;
  }

  static const _transformer = 'components.transformer.model';

  final Map<String, Object?> _meta;
  final _kernel = Kernel();
  final List<Component> _components = [];
  late final Lexicon _lexicon;

  /// Parts of the pipeline that are not used here.
  final List<String> skipped = [];
  bool _tags = false, _classes = false, _lemmas = false, _parses = false, _isLatinCy = false;
  bool _wantsLemmas = false, _names = false;

  String _text(String key) => _meta[key] as String? ?? '';

  /// The name with the language, such as `de_core_news_sm`.
  String get name => '${_text('lang')}_${_text('name')}';

  /// The code of the language, such as `de` or `grc`.
  String get language => _text('lang');

  String get version => _text('version');

  /// What the package says of its licence. Empty if it says nothing.
  String get licence => _text('license');

  /// Whether the pipeline was made for a separate list of lemmas that was not
  /// given to it. It then relies on its rules.
  bool get lacksLemmas => _wantsLemmas;

  /// Whether it tells which words are names.
  bool get findsNames => _names;

  Iterable<SpacyPipeline?> _build(
    Config config,
    Uint8List? Function(String) read,
    Uint8List? lemmas,
  ) sync* {
    final lookups = Lookups(read('vocab/lookups.bin') ?? Uint8List(0));
    _lexicon = Lexicon(lookups.table('lexeme_norm'));
    Vectors? vectors() {
      final settings = read('vocab/vectors.cfg');
      if (settings == null) return null;
      final values = jsonDecode(utf8.decode(settings)) as Map<String, Object?>;
      if (values['mode'] != 'floret') {
        throw const FormatException('Pipelines with a table of word vectors are not supported');
      }
      return _vectors ??= Vectors(values, read('vocab/vectors')!);
    }

    Uint8List needed(String name) =>
        read(name) ?? (throw FormatException('The package has no file $name'));
    Map<String, Object?> settings(String name) =>
        jsonDecode(utf8.decode(needed('$name/cfg'))) as Map<String, Object?>;

    Tok2Vec encoder(ModelFile file) =>
        Tok2Vec(_kernel, file, file.named('static_vectors').isEmpty ? null : vectors());
    Tok2Vec? ownEncoder(ModelFile file) => file.named('hashembed').isEmpty ? null : encoder(file);

    final names = (config.value('nlp', 'pipeline')! as List<Object?>).cast<String>();
    final off = (config.value('nlp', 'disabled') as List<Object?>? ?? const []).toSet();
    final trees = <EditTrees>[];
    var sharedWidth = 0;
    for (final name in names) {
      if (off.contains(name)) continue;
      final section = 'components.$name';
      final factory = config.value(section, 'factory') as String? ?? name;
      // Pipelines can put a suffix for their size after the names of LatinCy.
      switch (factory.replaceFirst(RegExp(r'_(sm|md|lg)$'), '')) {
        case 'tok2vec':
          final file = ModelFile(needed('$name/model'));
          yield null;
          if (file.named('static_vectors').isNotEmpty) vectors();
          yield null;
          final part = SharedVectors(encoder(file));
          sharedWidth = part.encoder.width;
          _components.add(part);
        case 'transformer':
          const getter = '$_transformer.get_spans';
          if (config.value(getter, '@span_getters') != 'spacy-transformers.strided_spans.v1') {
            throw const FormatException('The transformer reads a text in an unknown way');
          }
          final model = read('$name/model.gguf');
          if (model == null) {
            throw const FormatException(
              'This package has to be converted first: see tool/grecy_transformer.py',
            );
          }
          yield null;
          final part = Transformer(
            GgufFile(model),
            window: config.value(getter, 'window')! as int,
            stride: config.value(getter, 'stride')! as int,
          );
          sharedWidth = part.width;
          _components.add(part);
        case 'tagger':
          final file = ModelFile(needed('$name/model')), values = settings(name);
          final labels = (values['labels']! as List<Object?>).cast<String>();
          final overwrite = values['overwrite'] == true;
          _components.add(
            Tagger(Scorer(_kernel, file, ownEncoder(file)), labels.length, (word, label) {
              if (overwrite || word.tag.isEmpty) word.tag = labels[label];
            }),
          );
          _tags = true;
        case 'morphologizer':
          final file = ModelFile(needed('$name/model')), values = settings(name);
          final morphs = values['labels_morph']! as Map<String, Object?>;
          final classes = values['labels_pos']! as Map<String, Object?>;
          final labels = [
            for (final MapEntry(:key, :value) in morphs.entries)
              (value! as String, _classNames[classes[key]] ?? ''),
          ];
          if (values['extend'] == true) {
            throw const FormatException('A morphologizer that extends forms is not supported');
          }
          final overwrite = values['overwrite'] == true;
          _components.add(
            Tagger(Scorer(_kernel, file, ownEncoder(file)), labels.length, (word, label) {
              final (morph, pos) = labels[label];
              if (overwrite || word.morph.isEmpty) word.morph = morph == '_' ? '' : morph;
              if (overwrite || word.pos.isEmpty) word.pos = pos;
            }),
          );
          _classes = true;
        case 'senter':
          final file = ModelFile(needed('$name/model'));
          // greCy has one that was made for vectors the package does not have.
          // The parser finds the sentences, too.
          final lacks = file.named('static_vectors').isNotEmpty && vectors() == null;
          if (lacks && names.contains('parser')) {
            skipped.add(name);
            break;
          }
          final overwrite = settings(name)['overwrite'] == true;
          _components.add(
            Tagger(Scorer(_kernel, file, ownEncoder(file)), 2, (word, label) {
              if (overwrite || word.starts == null) word.starts = label == 1;
            }),
          );
        case 'parser':
          final file = ModelFile(needed('$name/model'));
          final moves = readMoves(needed('$name/moves'));
          final scorer = MoveScorer(_kernel, file, moves.length, looks: 8);
          _components.add(ParserComponent(scorer, moves, ownEncoder(file), sharedWidth));
          _parses = true;
        case 'ner':
          final file = ModelFile(needed('$name/model'));
          yield null;
          final moves = readMovesOf(needed('$name/moves'), NameMove.values);
          final scorer = MoveScorer(_kernel, file, moves.length, looks: 3);
          _components.add(NameFinder(scorer, moves, ownEncoder(file), sharedWidth));
          _names = true;
        case 'trainable_lemmatizer':
          final model = needed('$name/model');
          yield null;
          final file = ModelFile(model), values = settings(name);
          yield null;
          final scorer = Scorer(_kernel, file, ownEncoder(file));
          yield null;
          final rules = EditTrees(needed('$name/trees'));
          trees.add(rules);
          final backoff = config.value(section, 'backoff');
          _components.add(
            TreeLemmatizer(
              scorer,
              rules,
              (values['labels']! as List<Object?>).cast<int>(),
              tries: config.value(section, 'top_k') as int? ?? 1,
              overwrite: (values['overwrite'] ?? config.value(section, 'overwrite')) == true,
              backoff: switch (backoff) {
                null => null,
                'norm' when names.contains('normer') => (word) => latinNorm(word.text),
                'norm' => (word) => _lexicon.of(word.text, word.space).norm,
                _ => (word) => word.text,
              },
            ),
          );
          _lemmas = true;
        case 'lemmatizer':
          final mode = config.value(section, 'mode') as String? ?? 'lookup';
          if (mode != 'rule' && mode != 'lookup') {
            throw FormatException('Lemmas in the way "$mode" are not supported');
          }
          _components.add(
            RuleLemmatizer(
              Lookups(needed('$name/lookups/lookups.bin')),
              language,
              byRules: mode == 'rule',
              overwrite: config.value(section, 'overwrite') == true,
            ),
          );
          _lemmas = true;
        case 'attribute_ruler':
          _components.add(AttributeRuler(needed('$name/patterns')));
          _classes = true;
        case 'frequency_lemmatizer':
          final table = read('$name/table.json'), lookup = read('$name/lookup.json');
          JsonTable? frequent, simple;
          if (table != null) yield* _steps(JsonTable.open(table, (found) => frequent = found));
          if (lookup != null) yield* _steps(JsonTable.open(lookup, (found) => simple = found));
          _components.add(
            FrequencyLemmatizer(
              frequent,
              simple,
              overwrite: config.value(section, 'overwrite') != false,
              lookupFirst: config.value(section, 'fallback_priority') != 'lemma',
            ),
          );
          _lemmas = true;
        case 'enclitic_splitter':
          _isLatinCy = true;
        case 'token_fix':
          _components.add(SentenceFixes());
        case 'lookup_lemmatizer':
          _wantsLemmas = lemmas == null;
          JsonTable? list;
          if (lemmas != null) {
            yield* _steps(JsonTable.open(_jsonIn(lemmas), (found) => list = found));
          }
          _components.add(LatinLemmas(list));
          _lemmas = true;
        case 'harmonizer':
          _components.add(LatinFixes());
        case 'normer':
          _components.add(LatinNorms());
        default:
          // Parts that change nothing we show.
          skipped.add(name);
      }
      yield null;
    }
    final wanted = {for (final rules in trees) ...rules.wanted};
    if (wanted.isNotEmpty) {
      yield* _steps(findStrings(needed('vocab/strings.json'), wanted));
      for (final rules in trees) {
        rules.fill(wanted);
      }
    }
  }

  Vectors? _vectors;

  static Iterable<SpacyPipeline?> _steps(Iterable<void> steps) => steps.map((_) => null);

  static Uint8List _jsonIn(Uint8List file) {
    if (file.length < 4 || file[0] != 0x50 || file[1] != 0x4B) return file;
    return ZipDecoder()
        .decodeBytes(file)
        .files
        .firstWhere(
          (file) => file.name.endsWith('.json') && !file.name.contains('.dist-info/'),
          orElse: () => throw const FormatException('The package has no list of lemmas'),
        )
        .readBytes()!;
  }

  /// Analyses [words], which can be punctuation, too. [spaces] says whether a
  /// space follows each word. Words can depend on others in the same text, so
  /// give whole sentences, some hundred words at a time. If the sentences are
  /// known, [sentences] says of each word whether it begins one, or null.
  List<TokenAnalysis> analyse(List<String> words, List<bool> spaces, {List<bool?>? sentences}) {
    final job = begin(words, spaces, sentences: sentences);
    while (job.step()) {}
    return job.result;
  }

  /// Like [analyse], but lets other things happen in between.
  Future<List<TokenAnalysis>> analyseGently(
    List<String> words,
    List<bool> spaces, {
    List<bool?>? sentences,
  }) async {
    final job = begin(words, spaces, sentences: sentences);
    await _gently(job._steps, (_) {});
    job._isDone = true;
    return job.result;
  }

  /// Prepares an analysis that goes on with each call of [AnalysisJob.step].
  AnalysisJob begin(List<String> words, List<bool> spaces, {List<bool?>? sentences}) {
    if (words.length != spaces.length || sentences != null && sentences.length != words.length) {
      throw ArgumentError('Each word needs one entry in every list');
    }
    return AnalysisJob._(this, words, spaces, sentences);
  }

  List<TokenAnalysis> _finish(List<String> given, List<int> places, Document document) {
    final words = document.words;
    int ownerOf(int i) => words[i].isEnclitic ? i - 1 : i;
    final numbers = {for (final (n, place) in places.indexed) place: n};

    TokenAnalysis analysis(int i, String text, int? head, String? relation, TokenAnalysis? with_) {
      final word = words[i];
      return TokenAnalysis(
        word: text,
        lemma: _lemmas ? word.lemma : null,
        upos: _classes && word.pos.isNotEmpty ? word.pos : null,
        feats: word.morph,
        tag: _tags || word.tag.isNotEmpty ? word.tag : null,
        head: head,
        relation: relation,
        startsSentence: word.isEnclitic ? false : word.starts,
        name: _names ? word.name : null,
        attached: with_,
      );
    }

    return [
      for (final (n, i) in places.indexed)
        () {
          final hasEnclitic = i + 1 < words.length && words[i + 1].isEnclitic;
          int? head;
          String? relation;
          if (_parses) {
            head = ownerOf(words[i].head);
            relation = words[i].dep;
            if (head == i && words[i].head != i) {
              // The word hangs on its own ending: it takes the place of both.
              final (from, dep) = document.beforeFixes[i + 1] ?? (i, 'ROOT');
              head = ownerOf(from);
              relation = head == i ? 'ROOT' : dep;
            }
            head = numbers[head];
          }
          return analysis(
            i,
            given[n],
            head,
            relation,
            hasEnclitic
                ? analysis(
                    i + 1,
                    words[i + 1].text,
                    _parses ? n : null,
                    _parses ? words[i + 1].dep : null,
                    null,
                  )
                : null,
          );
        }(),
    ];
  }
}

/// Runs [steps] for a hundredth of a second at a time.
Future<void> _gently<T>(Iterator<T> steps, void Function(T) see) async {
  final clock = Stopwatch()..start();
  while (steps.moveNext()) {
    see(steps.current);
    if (clock.elapsedMilliseconds < 10) continue;
    await Future<void>.delayed(Duration.zero);
    clock.reset();
  }
}

/// An analysis that is done in small steps.
class AnalysisJob {
  AnalysisJob._(this._pipeline, this._given, List<bool> spaces, List<bool?>? sentences) {
    final words = <Word>[];
    for (final (i, text) in _given.indexed) {
      _places.add(words.length);
      // The models know letters with their accents as one character.
      final plain = _pipeline._isLatinCy ? plainLatin(text) : compose(text);
      final cut = _pipeline._isLatinCy ? encliticIn(plain) : -1;
      final word = Word(cut < 0 ? plain : plain.substring(0, cut), cut < 0 && spaces[i])
        ..starts = sentences?[i];
      words.add(word);
      if (cut < 0) continue;
      words.add(
        Word(plain.substring(cut), spaces[i])
          ..isEnclitic = true
          ..starts = sentences == null ? null : false,
      );
    }
    _document = Document(words);
    _steps = _run().iterator;
  }

  final SpacyPipeline _pipeline;
  final List<String> _given;

  /// Where each given word is among the words of the pipeline.
  final List<int> _places = [];
  late final Document _document;
  late final Iterator<void> _steps;
  var _isDone = false;

  Iterable<void> _run() sync* {
    if (_document.words.isEmpty) return;
    final lexicon = _pipeline._lexicon;
    _document.features = [for (final word in _document.words) lexicon.of(word.text, word.space)];
    yield null;
    for (final component in _pipeline._components) {
      yield* component.run(_document);
    }
  }

  /// Does a small part of the work. Returns whether something is left.
  bool step() => _isDone ? false : !(_isDone = !_steps.moveNext());

  /// The analyses, one for each word, once [step] has returned false.
  late final List<TokenAnalysis> result = _isDone
      ? _pipeline._finish(_given, _places, _document)
      : throw StateError('The analysis is not finished');
}

const _classNames = {
  84: 'ADJ',
  85: 'ADP',
  86: 'ADV',
  87: 'AUX',
  88: 'CONJ',
  89: 'CCONJ',
  90: 'DET',
  91: 'INTJ',
  92: 'NOUN',
  93: 'NUM',
  94: 'PART',
  95: 'PRON',
  96: 'PROPN',
  97: 'PUNCT',
  98: 'SCONJ',
  99: 'SYM',
  100: 'VERB',
  101: 'X',
  102: 'EOL',
  103: 'SPACE',
};
