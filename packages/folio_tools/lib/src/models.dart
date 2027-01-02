import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:http/http.dart' as http;

import 'analysis.dart';
import 'cancel.dart';
import 'library.dart';
import 'persistently.dart';
import 'link_models.dart';
import 'machine.dart';
import 'marks.dart';
import 'nlp_preference.dart' if (dart.library.io) 'nlp_preference_io.dart';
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

  /// Whether a store build may offer this model: public domain, attribution
  /// or permissive licences only, never non-commercial or share-alike terms.
  bool get storeSafe =>
      !RegExp(r'(^|-)NC(-|$)|(^|-)SA(-|$)').hasMatch(licence) && licence != 'LGPL-LR';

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

  /// Outside scripture, allow the Bible model only by explicit selection.
  bool experimentalFor(PackInfo text, String target) =>
      text.references != 'bible' &&
      text.language.split('-').first == 'grc' &&
      from.contains('grc') &&
      bibleOnly.contains('grc') &&
      to.containsKey(target) &&
      target != 'grc';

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
    sha256: this.sha256,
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
    this.matching = WordMatching.softmax,
    super.sha256,
  });

  final WordMatching matching;

  WordLinkModel withMatching(WordMatching method) => WordLinkModel(
    id: id,
    title: title,
    megabytes: megabytes,
    from: from,
    to: to,
    licence: licence,
    credit: credit,
    address: address,
    sha256: this.sha256,
    matching: method,
  );

  bool supportsPair(PackInfo a, PackInfo b) => fits(a, b) || fits(b, a);

  /// The languages of the texts and of their translations.
  final Set<String> from, to;

  bool fits(PackInfo text, PackInfo translation) {
    final a = text.language.split('-').first, b = translation.language.split('-').first;
    return a != b && from.contains(a) && to.contains(b);
  }
}

/// A model that adds the marks that are often left out.
class MarkModel extends LocalModel {
  const MarkModel({
    required super.id,
    required super.title,
    required super.megabytes,
    required this.language,
    required super.licence,
    required super.credit,
    required super.address,
    this.surer = false,
    this.rules = false,
    this.mishnah = false,
    this.outdated = false,
    this.overRules,
    this.measured = const [],
    this.experimental = false,
    super.sha256,
  });

  final String language;

  /// Experimental markers must be requested explicitly, even when installed.
  final bool experimental;

  bool get uncalibrated => experimental && measured.isEmpty;

  /// How many of the words were right, from 0 to 1, by the share that the model
  /// gives their least certain letter, both rising. Measured on texts that it did
  /// not learn from. Empty if the share of the whole word says enough, as it does
  /// for the models that are compared with the texts.
  final List<(double, double)> measured;

  /// [reading] with the share of the words that were right where the model was
  /// as sure as here.
  Reading judged(Reading reading) {
    // Zero is the marks layer's sentinel for an unscored model suggestion.
    // Always flag these for review. Never display zero as measured accuracy.
    if (uncalibrated) return Reading(reading.text, 0, others: reading.others);
    final sure = reading.weakest;
    if (measured.isEmpty || sure == null) return reading;
    var (x, y) = measured.first;
    var share = y;
    for (final (nextX, nextY) in measured.skip(1)) {
      if (sure > x) share = y + (nextY - y) * (min(sure, nextX) - x) / (nextX - x);
      (x, y) = (nextX, nextY);
    }
    return Reading(
      reading.text,
      share,
      weakest: sure,
      letterScores: reading.letterScores,
      others: reading.others,
    );
  }

  /// Whether it decides a doubtful word only where it is surer than the texts.
  /// What is better depends on the model: measure it with tool/marks.dart.
  final bool surer;

  /// Whether the file has rules that do not say how sure they are, see
  /// [RuleMarker]. [Marker.restore] then goes by what the texts say.
  final bool rules;

  /// Use the optional Kaufmann Mishnah lookup in the Hebrew rules.
  final bool mishnah;

  /// Whether another model is better for all that this one was made for. It is still used where
  /// it is installed without that, but no longer offered.
  final bool outdated;

  /// If rules for the same language are used, too: the share that the least
  /// certain letter of a word must have for this model to read it in their place.
  final double? overRules;

  /// Whether it may overrule texts that are sure, too, see [Marker.restore]. What
  /// beats the rules beats them as well.
  bool get overrules => overRules != null;
}

/// Models for the search by meaning, the best first.
const meaningModels = [
  MeaningSearchModel(
    id: 'meaning-large',
    title: 'multilingual-e5-base (Q8_0, 768-d, ~100 languages)',
    megabytes: 302,
    licence: 'MIT',
    credit: 'multilingual-e5-base by Microsoft, MIT, converted by cstr',
    address:
        'https://huggingface.co/cstr/multilingual-e5-base-GGUF/resolve/'
        'da4250447f282af221d862c22984cfdcab15c637/multilingual-e5-base-q8_0.gguf',
    sha256: '30d86626b15209ccabd0ff286153b32cfa3e7509e787a8e7d85d031275722abf',
  ),
  MeaningSearchModel(
    id: 'meaning-semitic',
    title: 'CrispEmbed Semitic Reception (Q8_0, 768-d, anti-parallelomania E5-base)',
    megabytes: 289,
    licence: 'MIT',
    credit:
        'Fine-tuned from multilingual-e5-base (MIT) on Tier A public-domain and CC-BY-4.0 corpora by CrispFolio',
    address:
        'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
        'f9e7e423e1ca0d334b0a0d8a18fc4cab081417c5/models/semitic-aligner/crispembed-semitic-e5-base-q8_0.gguf',
    sha256: 'bfa197a0020aad4284ce3492df0e9783672e2aa1be9f764d0e2961390a840f94',
  ),
  MeaningSearchModel(
    id: 'meaning',
    title: 'multilingual-e5-small (Q8_0, 384-d, ~100 languages)',
    megabytes: 132,
    licence: 'MIT',
    credit: 'multilingual-e5-small by Microsoft, MIT, converted by cstr',
    address:
        'https://huggingface.co/cstr/multilingual-e5-small-GGUF/resolve/'
        '178420da727e544c2689e89b6648b205ad176eda/multilingual-e5-small-q8_0.gguf',
    sha256: '0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8',
  ),
  MeaningSearchModel(
    id: 'meaning-hebrew',
    title: 'MiqraBERT (AlephBERT Hebrew Bible embeddings)',
    megabytes: 504,
    licence: 'Apache-2.0',
    credit: 'MiqraBERT by David M. Smiley, Apache 2.0, based on AlephBERT',
    address:
        'https://huggingface.co/davidmsmiley/MiqraBERT/resolve/'
        '1ab168a2306a28652bd86afa47f77a04c51781f8',
    convert: true,
    languages: {'hbo', 'he', 'arc'},
    prompt: '',
  ),
];

const _continuedPath = '534282385c96b41eda3925255e86c92f7f6634fc/followup';
const _distilledPath = '934d40a24a42e39d5a577bf756dae58f9e01f211/distilled';
const _biblicalPath = 'a63f88828904e1e6f10325caf844c6f6d5e92772/hebrew-biblical';
const _broaderPath = 'a650cade6273683fc816c88e1c17a358e48e4afc/hebrew-biblical-broader';
const _libraryPath = 'e5bacdab0d2fed429e0c82daaf8306572384284b/hebrew-biblical-library';
const _namesPath = '411f3f9bb15480503872024e84037224106a1ba0/hebrew-biblical-library-names';
const _expandedHebrewPath = '81ff1d3c7c0d7964764e12e9c94fc7b253d7240e/hebrew-biblical-expanded';
const _cliticHebrewPath = '8e6f759c7c38dbd937db371765fded995a007165/hebrew-biblical-clitics';
const _tafsirPath = 'f6149b46a98e797c736fdaca165c133b1f2ba4a2/arabic-tafsir';
const _tafsirEncoderPath = '37aa8c6bb3e5b745f17bc8a626c0e55a4aced3a6/arabic-tafsir-encoder';
const _refinedPath = 'b077e72a6a20e0814ed8a4982213e0e1cd4d6127/refinement';

/// Compact passage taggers. Their token boundaries belong to the result only.
class CrispNlpModel extends LocalModel {
  const CrispNlpModel(this.language, String label, int size, String hash, {this.variant})
    : super(
        id: variant == null ? 'nlp-$language-v3' : 'nlp-$language-v3-$variant',
        title: label,
        licence: 'MIT',
        credit: variant == 'tafsir'
            ? 'CrispStrobe, CrispNLP v3 Tafsir mixed precision'
            : variant == 'tafsir-encoder'
            ? 'CrispStrobe, CrispNLP v3 Tafsir contextual encoder mixed precision'
            : variant == 'biblical-library-names' ||
                  variant == 'biblical-expanded' ||
                  variant == 'biblical-clitics'
            ? 'CrispStrobe, MACULA Hebrew and STEPBible.org (CC BY 4.0)'
            : variant == 'biblical' ||
                  variant == 'biblical-broader' ||
                  variant == 'biblical-library'
            ? 'CrispStrobe, CrispNLP v3 with MACULA Hebrew (CC BY 4.0)'
            : 'CrispStrobe, CrispNLP v3 compact Q8_0',
        address: variant == null
            ? 'https://huggingface.co/cstr/CrispNLP-GGUF/resolve/'
                  '87678f0c067aca28ae0e8730777e9a775290ea35/${language}_v3_md-q8_0.gguf'
            : variant == 'tafsir'
            ? 'https://huggingface.co/cstr/CrispNLP-GGUF/resolve/$_tafsirPath/ar_v3_tafsir-mixed.gguf'
            : variant == 'tafsir-encoder'
            ? 'https://huggingface.co/cstr/CrispNLP-GGUF/resolve/'
                  '$_tafsirEncoderPath/ar_v3_tafsir-encoder-mixed.gguf'
            : 'https://huggingface.co/cstr/CrispNLP-GGUF/resolve/'
                  '${variant == "continued"
                      ? _continuedPath
                      : variant == "distilled"
                      ? _distilledPath
                      : variant == "biblical"
                      ? _biblicalPath
                      : variant == "biblical-broader"
                      ? _broaderPath
                      : variant == "biblical-library"
                      ? _libraryPath
                      : variant == "biblical-library-names"
                      ? _namesPath
                      : variant == "biblical-expanded"
                      ? _expandedHebrewPath
                      : variant == "biblical-clitics"
                      ? _cliticHebrewPath
                      : _refinedPath}/${language}_v3_$variant-q8_0.gguf',
        megabytes: size,
        sha256: hash,
      );
  final String language;
  final String? variant;
}

const _originalNlpModels = [
  CrispNlpModel(
    'ar',
    'CrispNLP v3 (Arabic)',
    10,
    '6fcaee43103c73cae18729925a4cc54a1da41c30be8da830f411b4226d7fb737',
  ),
  CrispNlpModel(
    'grc',
    'CrispNLP v3 (Ancient Greek)',
    6,
    'db4ed959f12ca22289a5bfe1a7404a2b47ddb38e39f76b8fbb33df490f07094f',
  ),
  CrispNlpModel(
    'he',
    'CrispNLP v3 (Hebrew)',
    9,
    '2b4762f494addf495e0811684166f119d2d0f4504a9de3ea3be0af8d7637153d',
  ),
  CrispNlpModel(
    'fa',
    'CrispNLP v3 (Persian)',
    9,
    'a5c14372cc9359b6b77c2ca6e39d14116e6142ce6084bdf81eccf024728fa16d',
  ),
  CrispNlpModel(
    'la',
    'CrispNLP v3 (Latin)',
    6,
    '11e420f236ba67bc17ea78ade712dbe297ccd3e616f036293b76cbb592391e85',
  ),
];

const _alternatives = {
  'grc': CrispNlpModel(
    'grc',
    'CrispNLP v3 (Ancient Greek)',
    7,
    'fc904bcb519342154fd0e5465c97566530ede95bf3705ef48f1f42bb16d54cd1',
    variant: 'expanded',
  ),
  'he': CrispNlpModel(
    'he',
    'CrispNLP v3 (Hebrew)',
    9,
    'cfe18de674282c349ec758fe1318f8507895106c4b077c23e524e19ff7cfc8ac',
    variant: 'components',
  ),
};

const _continued = {
  'ar': CrispNlpModel(
    'ar',
    'CrispNLP v3 continued training (Arabic)',
    13,
    '3414ccf4096f33f4ea9bc0c35de0274734c7c9c2e1d7bc9341bb28493582babd',
    variant: 'continued',
  ),
};

const _distilled = {
  'he': CrispNlpModel(
    'he',
    'CrispNLP v3 distilled (Hebrew)',
    9,
    '9755c059e8a95090d3c3492bf0b57569c58286ccd34946d20bd136e0173a8c9a',
    variant: 'distilled',
  ),
  'fa': CrispNlpModel(
    'fa',
    'CrispNLP v3 distilled (Persian)',
    9,
    'b0cdc57464ef69c17ee785f33f1dbd54d79764243121352f9e8f2f2033afaec4',
    variant: 'distilled',
  ),
  'la': CrispNlpModel(
    'la',
    'CrispNLP v3 distilled (Latin)',
    6,
    '6b52435c6663f52f38a70dbf51c921a7bac047ce29ae98a7abc1aa41cdcb63de',
    variant: 'distilled',
  ),
  'ar': CrispNlpModel(
    'ar',
    'CrispNLP v3 distilled (Arabic)',
    13,
    'a6924808a59a4b6ad920eeedb60c0a0201230f3f58484a218685bb3e52d156fe',
    variant: 'distilled',
  ),
};

const _biblicalHebrew = CrispNlpModel(
  'he',
  'CrispNLP v3 (Biblical Hebrew)',
  9,
  '5d4a479118fd9a5abfb781f27f88d4767a14e97d498eb6fa57e8778563c2f6f7',
  variant: 'biblical',
);

const _broaderBiblicalHebrew = CrispNlpModel(
  'he',
  'CrispNLP v3 (Biblical Hebrew, broader books)',
  9,
  '00d958169c004096387721fc891222f0fb75de8507d8d6c2d05d5b2eba6d6257',
  variant: 'biblical-broader',
);

const _libraryBiblicalHebrew = CrispNlpModel(
  'he',
  'CrispNLP v3 (Biblical Hebrew, 31 books)',
  11,
  '6f9487fd1016bd6200d93e7e9914bcbf1180fa481c4cc3f532155cd34e3ac261',
  variant: 'biblical-library',
);

const _namesBiblicalHebrew = CrispNlpModel(
  'he',
  'CrispNLP v3 (Biblical Hebrew, 31 books, names)',
  11,
  '234ccea5b9310ad0e1586ceaf9eb9a051f216ef88385178b80c37ffab8e56baa',
  variant: 'biblical-library-names',
);

const _expandedBiblicalHebrew = CrispNlpModel(
  'he',
  'CrispNLP v3 (Biblical Hebrew, expanded POS)',
  11,
  'cb07da2893a377c8cb7c91dc1f3b4995e2bd1d71c5b706ced9eebc32e2ef4b67',
  variant: 'biblical-expanded',
);
const _cliticBiblicalHebrew = CrispNlpModel(
  'he',
  'CrispNLP v3 (Biblical Hebrew, clitics)',
  11,
  '8b07df28a77f446125eacdaa0c1b7a650b8ed8331c5a956e0365e2066e9ea30b',
  variant: 'biblical-clitics',
);

const _tafsirArabic = CrispNlpModel(
  'ar',
  'CrispNLP v3 (Qurʾanic Arabic)',
  14,
  '99cf2d341f73c90a65ce2ce866e5effa9bd747185c6ea8a0b1cab64e241edd05',
  variant: 'tafsir',
);

const _tafsirEncoderArabic = CrispNlpModel(
  'ar',
  'CrispNLP v3 (Qurʾanic Arabic, contextual)',
  14,
  'bff618aa977b1143dfcd96ae8aca63ac77de66601c3671ed43193ba1febc7cb9',
  variant: 'tafsir-encoder',
);

final crispNlpModels = List<CrispNlpModel>.unmodifiable([
  for (final m in _originalNlpModels)
    (useContinuedNlp ? _continued[m.language] : null) ??
        (useDistilledNlp ? _distilled[m.language] : null) ??
        (useRefinedNlp ? _alternatives[m.language] : null) ??
        m,
]);

CrispNlpModel? crispNlpFor(String language) {
  final key = language.toLowerCase();
  if (key == 'he-biblical') return _biblicalHebrew;
  if (key == 'he-biblical-broader') return _broaderBiblicalHebrew;
  if (key == 'he-biblical-library') return _libraryBiblicalHebrew;
  if (key == 'he-biblical-library-names') return _namesBiblicalHebrew;
  if (key == 'he-biblical-expanded') return _expandedBiblicalHebrew;
  if (key == 'he-biblical-clitics') return _cliticBiblicalHebrew;
  if (key == 'ar-tafsir') return _tafsirArabic;
  if (key == 'ar-tafsir-encoder') return _tafsirEncoderArabic;
  final base = key.split('-').first;
  final code =
      const {
        'hbo': 'he',
        'heb': 'he',
        'ara': 'ar',
        'arb': 'ar',
        'lat': 'la',
        'fas': 'fa',
        'pes': 'fa',
      }[base] ??
      base;
  return crispNlpModels.where((m) => m.language == code).firstOrNull;
}

/// Only usable taggers for this language, in stable order regardless of
/// the environment default. Never substitute a different language.
List<CrispNlpModel> crispNlpOptions(String language) {
  final primary = crispNlpFor(language);
  if (primary == null) return const [];
  return [
    for (final m in allModels.whereType<CrispNlpModel>())
      if (m.language == primary.language) m,
  ];
}

final allModels = List<LocalModel>.unmodifiable([
  ..._originalNlpModels,
  ..._alternatives.values,
  ..._distilled.values,
  ..._continued.values,
  _biblicalHebrew,
  _broaderBiblicalHebrew,
  _libraryBiblicalHebrew,
  _namesBiblicalHebrew,
  _expandedBiblicalHebrew,
  _cliticBiblicalHebrew,
  _tafsirArabic,
  _tafsirEncoderArabic,
  ...models,
  ...meaningModels,
  ...analysisModels,
  ...nameModels,
  ...linkModels,
  ...markModels,
]);

/// Models for translation, the better ones for a pair of languages first.
const models = [
  TranslationModel(
    id: 'wmt21-en-x',
    title: 'WMT21 dense-24-wide en→x (Q4_K, 7 languages, native)',
    megabytes: 2543,
    from: {'en'},
    to: {'de': 'de', 'cs': 'cs', 'ha': 'ha', 'is': 'is', 'ja': 'ja', 'ru': 'ru', 'zh': 'zh'},
    licence: 'MIT',
    credit: 'WMT21 dense-24-wide-en-x by Meta AI, MIT, converted by cstr',
    address:
        'https://huggingface.co/cstr/wmt21-dense-24-wide-en-x-GGUF/resolve/main/'
        'wmt21-dense-24-wide-en-x-q4_k.gguf',
    native: 'm2m100',
  ),
  TranslationModel(
    id: 'wmt21-x-en',
    title: 'WMT21 dense-24-wide x→en (Q4_K, 7 languages, native)',
    megabytes: 2543,
    from: {'de', 'cs', 'ha', 'is', 'ja', 'ru', 'zh'},
    to: {'en': 'en'},
    licence: 'MIT',
    credit: 'WMT21 dense-24-wide-x-en by Meta AI, MIT, converted by cstr',
    address:
        'https://huggingface.co/cstr/wmt21-dense-24-wide-x-en-GGUF/resolve/main/'
        'wmt21-dense-24-wide-x-en-q4_k.gguf',
    native: 'm2m100',
  ),
  TranslationModel(
    id: 'madlad',
    title: 'MADLAD-400-3B-MT (Q4_K, ~400 languages, native)',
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
    id: 'm2m100',
    title: 'M2M-100 418M (Q8_0, 100 languages, native)',
    megabytes: 502,
    from: {
      'de', 'en', 'nl', 'fr', 'es', 'it', 'pt', 'pl', 'ru', 'tr', 'ar', 'fa', 'he', 'el', //
      'cs', 'ja', 'zh', 'id', 'ur', 'uk', 'sv', 'da', 'no', 'fi', 'hu', 'ro', 'bg', 'hr', //
      'sr', 'sk', 'sl', 'ca', 'is', 'ga', 'cy', 'hy', 'ka', 'hi', 'ko', 'vi', 'th', 'yi',
    },
    to: {
      'de': 'de', 'en': 'en', 'nl': 'nl', 'fr': 'fr', 'es': 'es', 'it': 'it', 'pt': 'pt', //
      'pl': 'pl', 'ru': 'ru', 'tr': 'tr', 'ar': 'ar', 'fa': 'fa', 'id': 'id', 'ur': 'ur',
    },
    licence: 'MIT',
    credit: 'M2M-100 418M by Meta AI, MIT, converted by cstr',
    address: 'https://huggingface.co/cstr/m2m100-418m-GGUF/resolve/main/m2m100-418m-q8_0.gguf',
    native: 'm2m100',
  ),
  TranslationModel(
    id: 'arabic-german',
    title: 'OPUS-MT ar→de (Q8_0)',
    megabytes: 87,
    from: {'ar'},
    to: {'de': null},
    licence: 'CC-BY-4.0',
    credit: 'Opus-MT ar-de by Helsinki-NLP, CC BY 4.0, converted by cstr',
    address: 'https://huggingface.co/cstr/opus-mt-ar-de-GGUF/resolve/main/opus-mt-ar-de-q8_0.gguf',
  ),
  TranslationModel(
    id: 'arabic-english',
    title: 'OPUS-MT ar→en (Q8_0)',
    megabytes: 87,
    from: {'ar'},
    to: {'en': null},
    licence: 'CC-BY-4.0',
    credit: 'Opus-MT ar-en by Helsinki-NLP, CC BY 4.0, converted by cstr',
    address: 'https://huggingface.co/cstr/opus-mt-ar-en-GGUF/resolve/main/opus-mt-ar-en-q8_0.gguf',
  ),
  TranslationModel(
    id: 'many-languages',
    title: 'OPUS-MT tc-bible-big (mul → de/en/nl)',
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

  /// What the server said of the file that the partial data is from, or null if
  /// that is not known.
  FileMark? source;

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
  CancellationToken? cancel,
}) async {
  cancel?.throwIfCancelled();
  Future<Stream<List<int>>> open(String address) => persistently(pause, () async {
    final request = http.Request('GET', Uri.parse(address));
    final stream = (await answerTo(
      client,
      request,
      timeout,
      cancel: cancel,
    )).stream.timeout(timeout);
    return cancel?.bind(stream) ?? stream;
  }, cancel: cancel);

  var arrived = 0;
  const share = 0.85;
  Stream<List<int>> counted(Stream<List<int>> data, double share) => data.map((part) {
    cancel?.throwIfCancelled();
    arrived += part.length;
    onProgress?.call((arrived / (model.megabytes * 1e6)).clamp(0, 1) * share);
    return part;
  });

  try {
    if (!model.convert) {
      if (model.parts == 1 && workshop is ResumableWorkshop) {
        var most = workshop.resumeOffset;
        await persistently(
          pause,
          () => _goOn(model, client, workshop, timeout, (data) => counted(data, 1), (n) {
            arrived = n;
          }, cancel: cancel),
          furtherOn: () {
            final further = workshop.resumeOffset > most;
            if (further) most = workshop.resumeOffset;
            return further;
          },
          cancel: cancel,
        );
        cancel?.throwIfCancelled();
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
        cancel?.throwIfCancelled();
        final address = model.parts == 1 ? model.address : '${model.address}.$i';
        await for (final part in counted(await open(address), 1)) {
          cancel?.throwIfCancelled();
          final chunk = Uint8List.fromList(part);
          hasher?.add(chunk);
          await workshop.write(chunk);
        }
      }
      cancel?.throwIfCancelled();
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
      await for (final chunk in await open('${model.address}/$name')) {
        cancel?.throwIfCancelled();
        out.add(chunk);
      }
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
        script: model.script,
        write: (part) async {
          cancel?.throwIfCancelled();
          await workshop.write(part);
        },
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
      write: (part) async {
        cancel?.throwIfCancelled();
        await workshop.write(part);
      },
      onProgress: (done) {
        cancel?.throwIfCancelled();
        onProgress?.call(share + done * (1 - share));
      },
    );
  } on CancelledException {
    rethrow;
  } on http.ClientException catch (e) {
    if (cancel?.isCancelled ?? false) throw const CancelledException();
    throw UserError('Download failed: ${e.message}');
  } on TimeoutException {
    if (cancel?.isCancelled ?? false) throw const CancelledException();
    throw UserError('Download timed out');
  }
}

/// Loads the file of [model] from where [workshop] has got to. [from] hears
/// where that is.
Future<void> _goOn(
  LocalModel model,
  http.Client client,
  ResumableWorkshop workshop,
  Duration timeout,
  Stream<List<int>> Function(Stream<List<int>>) counted,
  void Function(int offset) from, {
  CancellationToken? cancel,
}) async {
  cancel?.throwIfCancelled();
  // With a digest it comes out in the end if the beginning is of another file.
  if (workshop.resumeOffset > 0 && workshop.source == null && model.sha256 == null) {
    await workshop.reset();
  }
  final offset = workshop.resumeOffset, address = Uri.parse(model.address);
  from(offset);
  final request = http.Request('GET', address);
  if (offset > 0) request.headers['Range'] = 'bytes=$offset-';
  var response = await answerTo(
    client,
    request,
    timeout,
    good: {
      200,
      if (offset > 0) ...{206, 416},
    },
    cancel: cancel,
  );
  if (offset > 0 && !_continues(response, offset, workshop.source)) {
    await workshop.reset();
    from(0);
    // A server that ignores the range sends the whole file.
    if (response.statusCode != 200) {
      await (cancel?.bind(response.stream.timeout(timeout)) ?? response.stream.timeout(timeout))
          .drain<void>();
      response = await answerTo(client, http.Request('GET', address), timeout, cancel: cancel);
    }
  }
  if (workshop.resumeOffset == 0) workshop.source = _markOf(response);
  final stream = cancel?.bind(response.stream.timeout(timeout)) ?? response.stream.timeout(timeout);
  await for (final part in counted(stream)) {
    cancel?.throwIfCancelled();
    await workshop.write(Uint8List.fromList(part));
  }
}

/// Whether [response] is the rest of the file [source] from [offset] on.
bool _continues(http.StreamedResponse response, int offset, FileMark? source) {
  if (response.statusCode != 206) return false;
  final range = response.headers['content-range'];
  if (range != null && !range.startsWith('bytes $offset-')) return false;
  final now = _markOf(response);
  bool same(Object? a, Object? b) => a == null || b == null || a == b;
  return source == null || same(source.etag, now.etag) && same(source.size, now.size);
}

/// What tells a file on a server from a later one at the same address.
typedef FileMark = ({String? etag, int? size});

FileMark _markOf(http.StreamedResponse response) => (
  etag: response.headers['etag'],
  size: int.tryParse(
    response.statusCode == 206
        ? response.headers['content-range']?.split('/').last ?? ''
        : response.headers['content-length'] ?? '',
  ),
);

class _DigestSink implements Sink<Digest> {
  late Digest value;

  @override
  void add(Digest data) => value = data;

  @override
  void close() {}
}
