import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;

import 'analysis.dart';
import 'library.dart';
import 'link_models.dart';
import 'machine.dart';
import 'opus.dart';

/// A model that can be downloaded and works on this device.
sealed class LocalModel {
  const LocalModel({
    required this.id,
    required this.title,
    required this.megabytes,
    required this.licence,
    required this.credit,
    required this.address,
    this.convert = false,
    this.weights = 'model.safetensors',
    this.pieces,
    this.script,
    this.parts = 1,
    this.native,
    this.sha256,
  });

  final String id, title;

  /// Size of the download. A model that is converted ends up at a quarter.
  final int megabytes;
  final String licence, credit;

  /// A finished file, or the folder of a model to [convert].
  final String address;
  final bool convert;

  /// The names of the files with the numbers and, if it is not
  /// `tokenizer.json`, with the pieces of words, in a model to [convert].
  final String weights;
  final String? pieces;

  /// The only script it has to read once it is converted, such as `Greek`. That
  /// makes models for all languages much smaller.
  final String? script;

  /// How many parts a finished file comes in: `address.1`, `address.2` and so on.
  final int parts;

  /// Expected lowercase hex SHA-256 of the finished model file, if pinned.
  final String? sha256;

  /// Whether it is converted as it arrives, without keeping what was loaded.
  bool get convertsInPassing => convert && this is! TranslationModel;

  /// What it takes up once it is here.
  int get kept => !convert
      ? megabytes
      : script == null
      ? megabytes ~/ 4
      : megabytes ~/ 11;

  /// The kind of model for the native library, if only that can run it.
  final String? native;
}

/// A model for machine translation.
class TranslationModel extends LocalModel {
  const TranslationModel({
    required super.id,
    required super.title,
    required super.megabytes,
    required this.from,
    required this.to,
    required super.licence,
    required super.credit,
    required super.address,
    super.convert,
    this.bibleOnly = const {},
    super.native,
    super.sha256,
  });

  /// Languages of the texts it was made for. Empty means nearly all.
  final Set<String> from;

  /// Languages it knows from Bibles alone. Given Plato, it makes up verses.
  final Set<String> bibleOnly;

  /// Languages it translates into, with the code the model wants, if any.
  final Map<String, String?> to;

  /// Whether it is of use for this text. Texts give codes such as `la-x-medieval`.
  bool fits(PackInfo text, String target) {
    final language = text.language.split('-').first;
    return to.containsKey(target) &&
        language != target &&
        (from.isEmpty || from.contains(language)) &&
        (text.references == 'bible' || !bibleOnly.contains(language));
  }
}

/// A model for the search by meaning.
class MeaningSearchModel extends LocalModel {
  const MeaningSearchModel({
    required super.id,
    required super.title,
    required super.megabytes,
    required super.licence,
    required super.credit,
    required super.address,
    super.convert,
    this.languages = const {},
    this.prompt = 'query: ',
    super.sha256,
  });

  /// The languages it was made for. Empty means nearly all. A model for a few
  /// languages is only used when it is asked for.
  final Set<String> languages;

  /// What it expects before each text, as in its training.
  final String prompt;

  bool fits(String language) => languages.isEmpty || languages.contains(language.split('-').first);
}

/// A model that finds the class, form and dictionary form of words, or if
/// [names], only which of them are names.
class AnalysisModel extends LocalModel {
  const AnalysisModel({
    required super.id,
    required super.title,
    required super.megabytes,
    required this.language,
    required super.licence,
    required super.credit,
    required super.address,
    super.convert,
    super.weights,
    super.pieces,
    super.script,
    super.parts,
    this.names = false,
    this.knowsNames = false,
    super.sha256,
  });

  final String language;
  final bool names;

  /// Whether it tells the names as well as everything else.
  final bool knowsNames;

  /// The same model, used for nothing but the names. It is downloaded once.
  AnalysisModel get forNames => AnalysisModel(
    id: id,
    title: title,
    megabytes: megabytes,
    language: language,
    licence: licence,
    credit: credit,
    address: address,
    convert: convert,
    weights: weights,
    pieces: pieces,
    script: script,
    parts: parts,
    names: true,
  );

  /// How many workers may analyse at the same time, out of [most]. Each holds
  /// the model in memory, unpacked to four times its size.
  int workers(int most, {bool phone = false}) =>
      convert && !names || megabytes < 100 ? most : most.clamp(1, phone ? 1 : 3);
}

/// A model that tells which words of a sentence and its translation belong
/// together.
class WordLinkModel extends LocalModel {
  const WordLinkModel({
    required super.id,
    required super.title,
    required super.megabytes,
    required this.from,
    required this.to,
    required super.licence,
    required super.credit,
    required super.address,
    super.weights,
    super.pieces,
    super.sha256,
  }) : super(convert: true);

  /// The languages of the texts and of their translations.
  final Set<String> from, to;

  /// These models tell most in the middle, as awesome-align found for BERT.
  static const layers = 8;

  bool fits(PackInfo text, PackInfo translation) {
    final a = text.language.split('-').first, b = translation.language.split('-').first;
    return a != b && from.contains(a) && to.contains(b);
  }
}

/// Models for the search by meaning, the best first.
const meaningModels = [
  MeaningSearchModel(
    id: 'meaning-large',
    title: 'Search by meaning, more precise but slower',
    megabytes: 302,
    licence: 'MIT',
    credit: 'multilingual-e5-base by Microsoft, MIT, converted by cstr',
    address:
        'https://huggingface.co/cstr/multilingual-e5-base-GGUF/resolve/main/'
        'multilingual-e5-base-q8_0.gguf',
  ),
  MeaningSearchModel(
    id: 'meaning',
    title: 'Search by meaning in about a hundred languages',
    megabytes: 132,
    licence: 'MIT',
    credit: 'multilingual-e5-small by Microsoft, MIT, converted by cstr',
    address:
        'https://huggingface.co/cstr/multilingual-e5-small-GGUF/resolve/main/'
        'multilingual-e5-small-q8_0.gguf',
  ),
  MeaningSearchModel(
    id: 'meaning-hebrew',
    title: 'Parallel passages within the Hebrew Bible, by MiqraBERT',
    megabytes: 504,
    licence: 'Apache-2.0',
    credit: 'MiqraBERT by David M. Smiley, Apache 2.0, based on AlephBERT',
    address: 'https://huggingface.co/davidmsmiley/MiqraBERT/resolve/main',
    convert: true,
    languages: {'hbo', 'he', 'arc'},
    prompt: '',
  ),
];

const List<LocalModel> allModels = [
  ...models,
  ...meaningModels,
  ...analysisModels,
  ...nameModels,
  ...linkModels,
];

/// Models for translation, the better ones for a pair of languages first.
const models = [
  TranslationModel(
    id: 'madlad',
    title: 'Nearly all languages, best for prose; needs the native library of CrispASR',
    megabytes: 2037,
    from: {},
    to: {
      'de': 'de', 'en': 'en', 'nl': 'nl', 'fr': 'fr', 'es': 'es', 'it': 'it', 'pt': 'pt', //
      'pl': 'pl', 'ru': 'ru', 'tr': 'tr', 'ar': 'ar', 'fa': 'fa', 'id': 'id', 'ur': 'ur',
    },
    licence: 'Apache-2.0',
    credit: 'MADLAD-400-3B-MT by Google, Apache 2.0, converted by cstr',
    address:
        'https://huggingface.co/cstr/madlad400-3b-mt-GGUF/resolve/main/madlad400-3b-mt-q4_k.gguf',
    native: 'madlad',
  ),
  TranslationModel(
    id: 'arabic-german',
    title: 'Arabic to German',
    megabytes: 87,
    from: {'ar'},
    to: {'de': null},
    licence: 'CC-BY-4.0',
    credit: 'Opus-MT ar-de by Helsinki-NLP, CC BY 4.0, converted by cstr',
    address: 'https://huggingface.co/cstr/opus-mt-ar-de-GGUF/resolve/main/opus-mt-ar-de-q8_0.gguf',
  ),
  TranslationModel(
    id: 'arabic-english',
    title: 'Arabic to English',
    megabytes: 87,
    from: {'ar'},
    to: {'en': null},
    licence: 'CC-BY-4.0',
    credit: 'Opus-MT ar-en by Helsinki-NLP, CC BY 4.0, converted by cstr',
    address: 'https://huggingface.co/cstr/opus-mt-ar-en-GGUF/resolve/main/opus-mt-ar-en-q8_0.gguf',
  ),
  TranslationModel(
    id: 'many-languages',
    title: 'Latin, Hebrew, Persian, Arabic and others to German, English and Dutch',
    megabytes: 945,
    from: {
      'la', 'grc', 'hbo', 'he', 'arc', 'syr', 'ar', 'fa', 'ota', 'got', 'cu', 'sa', 'ang', //
      'el', 'es', 'fr', 'frm', 'it', 'ru', 'de', 'en',
    },
    to: {'de': 'deu', 'en': 'eng', 'nl': 'nld'},
    licence: 'Apache-2.0',
    credit: 'OPUS-MT tc-bible-big-mul-deu_eng_nld by Helsinki-NLP, Apache 2.0',
    address:
        'https://huggingface.co/Helsinki-NLP/opus-mt-tc-bible-big-mul-deu_eng_nld/resolve/main',
    convert: true,
    bibleOnly: {'grc', 'hbo', 'he', 'arc', 'syr', 'got', 'cu', 'fa', 'ota'},
  ),
  ...opusModels,
];

/// A library that also holds translation models.
abstract interface class ModelLibrary implements Library {
  /// Ids of the models that are ready.
  Set<String> get installedModels;

  Future<Translator> translator(TranslationModel model);

  /// Gives [text] with the layers that [model] finds for its words.
  Future<Uint8List> analyse(Uint8List text, AnalysisModel model);
}

/// A library whose user has allowed translation services.
abstract interface class ServiceLibrary implements Library {
  /// The service that the user calls [name], or null.
  Machine? serviceNamed(String name);
}

/// Where a converted model is put together: it is too large for memory.
abstract interface class ModelWorkshop {
  /// Stores the weights as they arrive and lets them be read in parts.
  Future<ReadPart> keep(Stream<List<int>> weights);
  Future<void> write(Uint8List part);
}

/// A [ModelWorkshop] that can resume an interrupted single-file download from
/// bytes already written on disk.
abstract interface class ResumableWorkshop implements ModelWorkshop {
  /// Bytes already written to the partial file.
  int get resumeOffset;

  /// Discards any partial data and starts writing from byte 0 again.
  Future<void> reset();

  /// Computes the SHA-256 hex digest of the bytes written so far.
  Future<String> digestSha256();
}

/// Loads [model] and hands the finished file to [workshop], part by part.
/// [onProgress] hears the share that is done.
Future<void> downloadModel(
  LocalModel model,
  http.Client client,
  ModelWorkshop workshop, {
  void Function(double done)? onProgress,
  Duration timeout = const Duration(minutes: 2),
  Duration pause = const Duration(seconds: 1),
}) async {
  Future<http.StreamedResponse> openResponse(String address, {int offset = 0}) async {
    for (var turn = 1; ; turn++) {
      final request = http.Request('GET', Uri.parse(address));
      if (offset > 0) request.headers['Range'] = 'bytes=$offset-';
      final http.StreamedResponse response;
      try {
        response = await client.send(request).timeout(timeout);
      } on http.ClientException {
        if (turn == 4) rethrow;
        await Future<void>.delayed(pause * (1 << (turn - 1)));
        continue;
      } on TimeoutException {
        if (turn == 4) rethrow;
        await Future<void>.delayed(pause * (1 << (turn - 1)));
        continue;
      }
      final status = response.statusCode;
      if (status == 200 || status == 206 && offset > 0 || status == 416 && offset > 0) {
        return response;
      }
      await response.stream.drain<void>();
      if (!const {429, 500, 502, 503, 504}.contains(status) || turn == 4) {
        throw UserError('$address answered $status');
      }
      final wait = int.tryParse(response.headers['retry-after'] ?? '') ?? 0;
      final backoff = pause.inMilliseconds == 0
          ? Duration.zero
          : Duration(seconds: wait.clamp(1 << (turn - 1), 60));
      await Future<void>.delayed(backoff);
    }
  }

  Future<Stream<List<int>>> open(String address) async =>
      (await openResponse(address)).stream.timeout(timeout);

  var arrived = 0;
  const share = 0.85;
  Stream<List<int>> counted(Stream<List<int>> data, double share) => data.map((part) {
    arrived += part.length;
    onProgress?.call((arrived / (model.megabytes * 1e6)).clamp(0, 1) * share);
    return part;
  });

  try {
    if (!model.convert) {
      if (model.parts == 1 && workshop is ResumableWorkshop) {
        for (var turn = 1; ; turn++) {
          final offset = workshop.resumeOffset;
          arrived = offset;
          try {
            var response = await openResponse(model.address, offset: offset);
            if (response.statusCode == 416) {
              await response.stream.drain<void>();
              await workshop.reset();
              arrived = 0;
              response = await openResponse(model.address);
            } else if (offset > 0 && response.statusCode == 200) {
              // Server ignored Range and sent the full file.
              await workshop.reset();
              arrived = 0;
            }
            await for (final part in counted(response.stream.timeout(timeout), 1)) {
              await workshop.write(Uint8List.fromList(part));
            }
            break;
          } on http.ClientException {
            if (turn == 4) rethrow;
            await Future<void>.delayed(pause * (1 << (turn - 1)));
          } on TimeoutException {
            if (turn == 4) rethrow;
            await Future<void>.delayed(pause * (1 << (turn - 1)));
          }
        }
        if (model.sha256 case final expected?) {
          final actual = await workshop.digestSha256();
          if (actual != expected.toLowerCase()) {
            await workshop.reset();
            throw UserError('Checksum mismatch for ${model.id}');
          }
        }
        return;
      }
      final digest = _DigestSink();
      final hasher = model.sha256 == null ? null : sha256.startChunkedConversion(digest);
      for (var i = 1; i <= model.parts; i++) {
        final address = model.parts == 1 ? model.address : '${model.address}.$i';
        await for (final part in counted(await open(address), 1)) {
          final chunk = Uint8List.fromList(part);
          hasher?.add(chunk);
          await workshop.write(chunk);
        }
      }
      if (hasher != null) {
        hasher.close();
        if (digest.value.toString() != model.sha256!.toLowerCase()) {
          throw UserError('Checksum mismatch for ${model.id}');
        }
      }
      return;
    }
    Future<Uint8List> file(String name) async {
      final out = BytesBuilder(copy: false);
      await (await open('${model.address}/$name')).forEach(out.add);
      return out.takeBytes();
    }

    if (model.convertsInPassing) {
      final pieces = model.pieces;
      return await convertBert(
        name: model.id,
        config: utf8.decode(await file('config.json')),
        tokenizer: pieces == null ? utf8.decode(await file('tokenizer.json')) : null,
        pieces: pieces == null ? null : await file(pieces),
        weights: counted(await open('${model.address}/${model.weights}'), 1),
        layers: model is WordLinkModel ? WordLinkModel.layers : null,
        script: model.script,
        write: workshop.write,
      );
    }
    await convertMarian(
      name: model.id,
      config: utf8.decode(await file('config.json')),
      generation: utf8.decode(await file('generation_config.json')),
      vocabulary: utf8.decode(await file('vocab.json')),
      sourcePieces: await file('source.spm'),
      targetPieces: await file('target.spm'),
      weights: await workshop.keep(counted(await open('${model.address}/${model.weights}'), share)),
      write: workshop.write,
      onProgress: (done) => onProgress?.call(share + done * (1 - share)),
    );
  } on http.ClientException catch (e) {
    throw UserError('Download failed: ${e.message}');
  } on TimeoutException {
    throw UserError('Download timed out');
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
