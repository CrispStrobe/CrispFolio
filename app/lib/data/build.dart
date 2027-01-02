import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;

import 'storage.dart';

export 'build_io.dart'
    if (dart.library.js_interop) 'build_web.dart'
    show addTo, arabicVerseScanner, downloadPack, linkWords, openModels;

typedef VerseScanner = Future<List<Json>> Function(String text, CancellationToken cancel);

/// Native weights can still be removed after uninstalling their runtime.
abstract interface class StoredModelFiles {
  Set<String> get storedFiles;
}

/// Optional support for ranking the edition's own morphology during inference.
abstract interface class ArabicEditionPredictor {
  Future<Json> predictArabic(
    CrispNlpModel model,
    String text,
    CancellationToken cancel,
    String candidates,
  );
}

/// Models on this device.
abstract interface class ModelStore {
  /// Whether this device can take [model] in.
  bool canHold(LocalModel model);

  Future<Set<String>> installed();
  Future<void> get(
    LocalModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  });
  Future<void> remove(String id);
  Future<Json> predictPassage(CrispNlpModel model, String text, CancellationToken cancel);
  Future<Translator> open(String id);
  Future<Encoder> openEncoder(String id);

  /// Whether [link] has the native library, and not only the engine in Dart.
  bool get linksFast;

  /// The sentences that a model for meaning should read before [job] is done.
  /// Null if both texts are divided alike.
  Future<SentencePieces?> pieces(LinkJob job);

  /// Links the words of a translation with the help of [model], as [linkWords]
  /// does without.
  Future<Uint8List> link(
    LinkJob job,
    WordLinkModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  });

  /// Gives [text] with what [model] finds out about its words.
  Future<Uint8List> analyse(
    Uint8List text,
    AnalysisModel model,
    void Function(double done) onProgress, {
    CancellationToken? cancel,
  });

  /// See [MarkingLibrary.mark].
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts);

  /// Whether native on-device OCR/HTR via CrispEmbed is available on this platform.
  bool get supportsLocalOcr;

  /// Runs on-device CrispEmbed OCR/HTR on [imageBytes]. When [lines] is provided
  /// and non-empty, re-recognizes only those pre-segmented lines without running
  /// layout segmentation.
  Future<HtrPageResult> ocrImage(
    Uint8List imageBytes, {
    required String recognizerPath,
    String segmenterPath = '',
    String layoutPath = '',
    HtrRecognizerKind kind = HtrRecognizerKind.auto,
    List<HtrLine>? lines,
  });
}

typedef OpenModels = ModelStore Function(Storage storage);

/// Builds what the [ticket] of a [CatalogueEntry] stands for.
Future<Download> buildFromCatalogue(
  String ticket,
  void Function(int bytes) onBytes, {
  http.Client? client,
  CancellationToken? cancel,
}) async {
  client ??= http.Client();
  try {
    return await download(entryOf(ticket), client, onBytes: onBytes, cancel: cancel);
  } finally {
    client.close();
  }
}

/// What can be added to the words of a text.
enum Addition {
  arabicReadings,
  lemmas,
  meanings,
  analysis,
  points,
  reading,
  choices,
  links,
  corrections,
  abbreviations,
}

/// A text, and the files to take the addition from. Points can also come from a
/// model that has read the text. For a reading and for choices, the only file
/// is JSON; for links, it is the source and the change.
typedef TextJob = ({Addition add, Uint8List text, List<Uint8List> sources, ModelReadings? read});

Uint8List addNow(TextJob job) => switch (job.add) {
  Addition.arabicReadings => _withArabicReadings(job.text, job.sources.single),
  Addition.lemmas => withLemmas(job.text, job.sources),
  Addition.meanings => withMeanings(job.text, job.sources.single),
  Addition.analysis => withAnalysisOf(job.text, job.sources.single).bytes,
  Addition.points => withMarks(job.text, job.sources, model: job.read),
  Addition.reading => withChosenReading(job.text, job.sources.single),
  Addition.choices => withKeptChoices(job.text, job.sources.single),
  Addition.links => withCorrectedLinks(job.sources.first, job.text, job.sources.last),
  Addition.corrections => withCorrections(job.text, job.sources),
  Addition.abbreviations => writeOutAbbreviations(Pack.open(job.text), job.sources.map(Pack.open)),
};

/// What a model has read, as text: only such simple things reach a worker of the
/// browser.
String? readingsToJson(ModelReadings? read) => read == null
    ? null
    : jsonEncode({
        'read_by': read.readBy,
        'surer': read.surer,
        'rules': read.rules,
        'overrules': read.overrules,
        'passages': [
          for (final p in read.passages)
            [
              for (final r in p)
                [
                  r.text,
                  r.share,
                  r.others,
                  r.weakest,
                  r.agreed,
                  if (r.letterScores.isNotEmpty) r.letterScores,
                ],
            ],
        ],
      });

ModelReadings? readingsFromJson(String? json) {
  if (json == null) return null;
  final read = jsonDecode(json) as Map<String, Object?>;
  return (
    readBy: read['read_by']! as String,
    surer: read['surer']! as bool,
    rules: read['rules']! as bool,
    overrules: read['overrules']! as bool,
    passages: [
      for (final p in read['passages']! as List)
        [
          for (final [text, share, others, weakest, agreed, ...scores]
              in (p as List).cast<List<dynamic>>())
            Reading(
              text as String,
              (share as num).toDouble(),
              others: (others as List).cast(),
              weakest: (weakest as num?)?.toDouble(),
              agreed: agreed as bool,
              letterScores: scores.isEmpty
                  ? const []
                  : [for (final value in (scores.single as List).cast<num>()) value.toDouble()],
            ),
        ],
    ],
  );
}

/// The files of a translation and its source, and of texts to learn from. A
/// model can have read the sentences, if the texts are divided differently.
typedef LinkJob = ({
  Uint8List source,
  Uint8List translation,
  List<(Uint8List, Uint8List)> helpers,
  bool morphology,
  SentenceDirections? directions,
});

/// What part of the work is done before a model is asked.
const learningShare = 0.1;

/// What part of the work is done once a model has read the sentences.
const readingShare = 0.4;

TranslationLinks startLinking(LinkJob job) => TranslationLinks.ofFiles(
  job.source,
  job.translation,
  helpers: job.helpers,
  directions: job.directions,
)..morphology = job.morphology;

SentencePieces? piecesNow(LinkJob job) => piecesOf(startLinking(job).matcher);

/// Upgrade an installed edition without replacing annotations, spelling or
/// choices. Token position is only meaningful for an identical source.
Uint8List _withArabicReadings(Uint8List original, Uint8List download) {
  final pack = Pack.open(original), analyzed = Pack.open(download);
  final layer = analyzed.layer('camelCandidates');
  if (layer == null) throw UserError('The Arabic readings could not be downloaded');
  final existing = pack.layer('camelCandidates');
  final rankings = analyzed.layer(classicalLayer);
  final previous = pack.layer(classicalLayer);
  if (existing != null && rankings == null) return original;
  if (pack.info.id != analyzed.info.id ||
      pack.tokenCount != analyzed.tokenCount ||
      pack.passageCount != analyzed.passageCount ||
      Iterable<int>.generate(
        pack.passageCount,
      ).any((p) => pack.refs[p] != analyzed.refs[p] || pack.start(p) != analyzed.start(p)) ||
      Iterable<int>.generate(
        pack.tokenCount,
      ).any((t) => pack.layer('text')!.value(t) != analyzed.layer('text')!.value(t))) {
    throw UserError('The readings belong to a different edition');
  }
  final info = pack.info.withNotes({...pack.info.notes, ...analyzed.info.notes}.toList());
  final builder = PackBuilder.from(pack, info: info);
  if (existing == null) builder.copyArabicReadings(analyzed);
  if (rankings != null) {
    final values = List.generate(pack.tokenCount, rankings.value);
    if (previous != null) {
      // Only upgrade existing rankings with the new context-bound layer.
      var changed = false;
      for (var i = 0; i < values.length; i++) {
        final old = previous.value(i);
        if (!values[i].contains('"ichkil:')) values[i] = old;
        if (values[i] != old) changed = true;
      }
      if (!changed) return original;
    }
    // Suggestions contain indices into the original candidate order. Leave
    // locally enriched candidates alone and never attach unrelated indices.
    if (existing != null) {
      for (var i = 0; i < values.length; i++) {
        if (values[i].isNotEmpty && existing.value(i) != layer.value(i)) {
          throw UserError('The readings belong to a different edition');
        }
      }
    }
    builder.layer(classicalLayer, values);
  }
  if (!pack.annotations.any((a) => a.type == 'machineTranslation')) {
    builder.annotations.addAll(analyzed.annotations.where((a) => a.type == 'machineTranslation'));
  }
  return builder.build();
}
