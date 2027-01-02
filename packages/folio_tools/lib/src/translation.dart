import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'alignment_semantics.dart';
import 'library.dart';
import 'link_models.dart';
import 'models.dart';

bool supportsMorphology(String a, String b) =>
    {familyOf(a), familyOf(b)}.containsAll({'latin', 'german'});

/// Fingerprint both complete inputs (including segmentation and any helper
/// editions). Never reuse an inference whose model revision is unknown.
String? alignmentFingerprint(
  Uint8List source,
  Uint8List target,
  List<(Uint8List, Uint8List)> helpers,
  WordLinkModel? model,
  MeaningSearchModel? semantic, {
  bool morphology = false,
}) {
  if ((model != null && model.sha256 == null) || (semantic != null && semantic.sha256 == null)) {
    return null;
  }
  String hash(Uint8List bytes) => sha256.convert(bytes).toString();
  return sha256
      .convert(
        utf8.encode(
          jsonEncode([
            'alignment-v1',
            if (morphology) 'latin-german-v1',
            hash(source),
            hash(target),
            model?.id,
            model?.sha256,
            model?.matching.name,
            semantic?.id,
            semantic?.sha256,
            semantic?.prompt,
            for (final (s, t) in helpers) [hash(s), hash(t)],
          ]),
        ),
      )
      .toString();
}

String alignmentOutputHash(Uint8List bytes) => sha256.convert(bytes).toString();

/// Installed texts with translations in the languages of [source] and
/// [translation]. They teach the aligner the vocabulary when the texts
/// themselves are short: other works, those of the same author first, or else
/// Bibles.
Future<List<TextPair>> alignmentHelpers(Library library, Pack source, Pack translation) async {
  // Of a whole Bible, a translation of one book meets only that book.
  if (min(source.tokenCount, translation.tokenCount) > 150000) return const [];
  if (source.info.references != 'bible') {
    final works = <TextPair>[];
    var words = source.tokenCount;
    for (final (s, t) in _worksWithTranslation(library.packs, source.info, translation.info)) {
      if (words >= _enoughWords) break;
      final pair = (source: await library.open(s.id), translation: await library.open(t.id));
      if (!dividedAlike(pair.source, pair.translation)) continue;
      works.add(pair);
      words += pair.source.tokenCount;
    }
    if (works.isNotEmpty) return works;
  }
  Iterable<PackInfo> bibles(String language) => library.packs.where(
    (p) =>
        p.references == 'bible' &&
        p.id != source.info.id &&
        p.id != translation.info.id &&
        !p.id.endsWith('-machine') &&
        _sameLanguage(p.language, language),
  );
  // Another translation of the same text teaches most.
  final original = source.info.references == 'bible'
      ? source
      : switch (bibles(source.info.language).firstOrNull) {
          final info? => await library.open(info.id),
          null => null,
        };
  if (original == null) return const [];
  TextPair? first;
  for (final info in bibles(translation.info.language).take(_bibles)) {
    final pair = (source: original, translation: await library.open(info.id));
    if (linkedByPeople(pair.source, pair.translation)) return [pair];
    first ??= pair;
  }
  return [?first];
}

/// So many Bibles are opened to find one whose words people have linked.
const _bibles = 4;

/// More words teach little that is new, and take their time.
const _enoughWords = 60000;

/// Works beside [source] that are there with a translation, as their ids tell:
/// `tlg0059.tlg002.perseus-grc2` and `…-eng2`, `dfhg.ephorus` and `….la`. Works
/// of the same author come first.
List<(PackInfo, PackInfo)> _worksWithTranslation(
  List<PackInfo> packs,
  PackInfo source,
  PackInfo translation,
) {
  final work = _workOf(source.id), translations = <String, PackInfo>{};
  bool matched(PackInfo p) => p.id.contains('-as-');
  // A copy divided like the original is better than the translation itself.
  for (final p in [...packs.where(matched), ...packs.where((p) => !matched(p))]) {
    if (p.references == source.references &&
        !isVeteraSectionWitness(p) &&
        _sameLanguage(p.language, translation.language) &&
        // What a machine has translated is no example.
        !p.id.endsWith('-machine')) {
      translations.putIfAbsent(_workOf(p.id), () => p);
    }
  }
  final author = work.split('.').first;
  final out = [
    for (final p in packs)
      if (p.references == source.references &&
          !isVeteraSectionWitness(p) &&
          _sameLanguage(p.language, source.language))
        if (_workOf(p.id) case final w when w != work)
          if (translations[w] case final t? when t.id != p.id) (p, t),
  ];
  bool own((PackInfo, PackInfo) pair) => pair.$1.id.split('.').first == author;
  return [...out.where(own), ...out.where((p) => !own(p))];
}

/// The id of an edition or translation without what sets it apart from others
/// of the same work.
String _workOf(String id) =>
    id.split('-as-').last.replaceFirst(RegExp(r'\.(?:[\w-]+-[a-z]{3}\d*|[a-z]{2})$'), '');

/// Whether the same references name the same places in both texts.
bool sameWork(PackInfo a, PackInfo b) {
  // The generic CTS heuristic strips the entire slug of IDs ending in -grc.
  if (isSourceRecensionPair(a, b)) return sharesSourceRecension(a, b);
  if (isVeteraSectionPair(a, b)) return sharesVeteraSections(a, b);
  return a.references == b.references &&
      (a.references == 'bible' ||
          sharesWrootChunks(a, b) ||
          _isQuran(a) && _isQuran(b) ||
          _workOf(a.id) == _workOf(b.id));
}

bool _isQuran(PackInfo i) =>
    i.references == 'plain' && (i.source.contains('quran') || i.source.contains('tanzil'));

bool _sameLanguage(String a, String b) {
  String plain(String l) => const {'he': 'hbo', 'heb': 'hbo'}[l] ?? l.split('-').first;
  return plain(a) == plain(b);
}

/// Links the words of a translation to its source. A translation that is divided
/// differently is first matched sentence by sentence.
class TranslationLinks {
  TranslationLinks(this._source, this._translation, {this._helpers = const []});

  /// Takes files, so that it can be made in an isolate, and what a model says of
  /// the sentences.
  factory TranslationLinks.ofFiles(
    Uint8List source,
    Uint8List translation, {
    List<(Uint8List, Uint8List)> helpers = const [],
    SentenceDirections? directions,
  }) {
    final links = TranslationLinks(
      Pack.open(source),
      Pack.open(translation),
      helpers: [for (final (s, t) in helpers) (source: Pack.open(s), translation: Pack.open(t))],
    );
    if (directions != null) links.matcher?.similarity = similarityOf(directions);
    return links;
  }

  final Pack _source;
  Pack _translation;
  final List<TextPair> _helpers;

  /// Finds the sentences that belong together, if the texts are divided
  /// differently, or else null. Whoever has a model for it can set its
  /// [TextMatcher.similarity] before [learn], and known places as its
  /// [TextMatcher.anchors]. After that it tells how sure the result is.
  TextMatcher? get matcher => _matcher;
  // Keep the upstream boundaries. If there are no shared VN sections,
  // TextAligner will report that instead of manufacturing a redivision.
  late TextMatcher? _matcher =
      isSourceRecensionPair(_source.info, _translation.info) ||
          isVeteraSectionPair(_source.info, _translation.info) ||
          dividedAlike(_source, _translation)
      ? null
      : TextMatcher(_source, _translation, helpers: _helpers);

  /// Whether to try numbers that both texts have in common, see
  /// [suggestAnchors]. In trials they helped only where no model said which
  /// sentences mean the same.
  bool? tryNumbers;

  /// A requested model can align even editions sharing Strong's numbers.
  bool useNumbers = true;
  bool morphology = false;

  /// Does the work in small steps. Each gives the share that is done.
  Iterable<double> run() sync* {
    yield* learn();
    finish();
  }

  late final TextAligner _aligner;

  /// Learns the words from the texts, the first part of the work. It matches
  /// the sentences first if the texts are divided differently.
  Iterable<double> learn() sync* {
    yield* _matched();
    yield* _aligner.learn().map((v) => _matcher == null ? v : (1 + v) / 2);
  }

  /// The sentences for a [WordLinkModel], none if people have linked the texts.
  /// Known after [learn].
  List<SentencePair> get sentences => _aligner.sentences;

  /// Makes the links, also from what the [model] says of each of the [sentences].
  void finish([WordLinkModel? model, List<Float32List> judged = const []]) {
    _aligner.link(judged);
    final info = _translation.info, note = linkNote(_source.info.id);
    final others = [...info.notes.where((n) => !n.startsWith(note))];
    pack =
        (PackBuilder.from(
                _translation,
                info: info.withNotes([
                  ...others,
                  if (morphology && judged.isEmpty) '${note}morphology',
                  if (judged.isNotEmpty) '$note${model!.credit} · ${model.matching.name}',
                ]),
              )
              ..layer(linkLayer(_source.info.id), _aligner.links)
              ..layer('alignment-score:${_source.info.id}', _aligner.scores))
            .build();
  }

  Iterable<double> _matched() sync* {
    if (_matcher case var matcher?) {
      final numbers = tryNumbers ?? (matcher.similarity == null && matcher.anchors.isEmpty)
          ? suggestAnchors(_source, _translation)
          : const <Anchor>[];
      final share = numbers.isEmpty ? 2 : 4;
      yield* matcher.run().map((v) => v / share);
      if (numbers.isNotEmpty) {
        final other = TextMatcher(
          _source,
          _translation,
          helpers: _helpers,
          similarity: matcher.similarity,
          anchors: numbers,
        );
        yield* other.run().map((v) => 0.25 + v / 4);
        if (other.proof > matcher.proof) _matcher = matcher = other;
      }
      if (matcher.matched == 0) {
        throw FormatException(
          '"${_source.info.id}" and "${_translation.info.id}" have nothing in common',
        );
      }
      _translation = Pack.open(matcher.build(id: matchedId(_source.info.id, _translation.info.id)));
    }
    _aligner = TextAligner(
      _source,
      _translation,
      helpers: _helpers,
      useNumbers: useNumbers && !morphology,
      morphology: morphology,
    );
  }

  /// The translation with the links, once all is done.
  late final Uint8List pack;
}

/// The text [now] with the links to [source] that [linked] has. Linking takes a
/// while, and something else may have been added to the text meanwhile. Null if
/// it has other words by now.
Uint8List? withLinksOf(Uint8List now, Uint8List linked, String source) {
  final text = Pack.open(now), done = Pack.open(linked), layer = done.layer(linkLayer(source))!;
  if (text.tokenCount != done.tokenCount || text.passageCount != done.passageCount) return null;
  for (var i = 0; i < text.passageCount; i++) {
    if (text.refs[i] != done.refs[i] || text.start(i) != done.start(i)) return null;
  }
  for (var t = 0; t < text.tokenCount; t++) {
    if (text.layer('text')!.value(t) != done.layer('text')!.value(t)) return null;
  }
  final note = linkNote(source);
  return (PackBuilder.from(
          text,
          info: text.info.withNotes([
            ...text.info.notes.where((n) => !n.startsWith(note)),
            ...done.info.notes.where((n) => n.startsWith(note)),
          ]),
        )
        ..layer(layer.name, [for (var t = 0; t < done.tokenCount; t++) layer.value(t)])
        ..layer('alignment-score:$source', [
          for (var t = 0; t < done.tokenCount; t++)
            done.layer('alignment-score:$source')?.value(t) ?? '',
        ]))
      .build();
}

/// Id of the copy of [translation] that is divided like [source].
String matchedId(String source, String translation) => '$translation-as-$source';

/// Safe discovery of stored bilingual evidence in installed editions.
/// A direct edition link is explicit. Language-wide links or Strong numbers
/// only apply to the same work/reference system, not arbitrary numbered texts.
bool storedConcordancePair(
  PackInfo source,
  Set<String> sourceLayers,
  PackInfo target,
  Set<String> targetLayers,
) {
  if (source.id == target.id || source.language == target.language) return false;
  if (targetLayers.contains(linkLayer(source.id)) || sourceLayers.contains(linkLayer(target.id))) {
    return true;
  }
  return sameWork(source, target) &&
      (targetLayers.contains(wordLinkLayer(source.language)) ||
          sourceLayers.contains(wordLinkLayer(target.language)) ||
          (sourceLayers.contains('strong') && targetLayers.contains('strong')));
}
