import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';

import 'ocr_weights.dart';
import 'word_alignment.dart' show hasNeuralEvidence, neuralEvidenceSource;

/// The browser store and the inventory use the same local-model limits.
enum BrowserModelRequirement { nativeHelper, translationConversion, extraWorkers, modelTooLarge }

const browserTranslationLimitMB = 200;

BrowserModelRequirement? browserModelRequirement(LocalModel model, int workers) {
  if (model is CrispNlpModel &&
      const {
        'nlp-grc-v3',
        'nlp-grc-v3-expanded',
        'nlp-la-v3',
        'nlp-la-v3-distilled',
        'nlp-ar-v3',
        'nlp-ar-v3-distilled',
        'nlp-ar-v3-continued',
      }.contains(model.id)) {
    return null;
  }
  if (model is CrispNlpModel || model.native != null) return BrowserModelRequirement.nativeHelper;
  if (model.convert && !model.convertsInPassing) {
    return BrowserModelRequirement.translationConversion;
  }
  if (model.kept < browserTranslationLimitMB) return null;
  if (model is WordLinkModel && model.kept < 300) {
    return workers > 1 ? null : BrowserModelRequirement.extraWorkers;
  }
  return BrowserModelRequirement.modelTooLarge;
}

enum ModelTask {
  translation,
  semanticSearch,
  passageAlignment,
  wordAlignment,
  morphology,
  passagePrediction,
  names,
  vocalization,
  ocr,
  layout,
}

enum ModelDelivery { managed, builtIn, browserAssets, manualFile }

enum AlignmentKind { statistical, neural, supervised }

const _source = 'https://github.com/CrispStrobe/CrispFolio/blob/main/';

/// Information exposed in both Settings and the machine-readable inventory.
class CatalogueModel {
  const CatalogueModel({
    required this.id,
    required this.title,
    required this.tasks,
    required this.source,
    required this.licence,
    this.delivery = ModelDelivery.managed,
    this.languages = const {},
    this.multilingual = false,
    this.pairs = const {},
    this.bibleOnly = const {},
    this.alignment,
    this.ocrKind,
    this.local,
    this.weight,
    this.notes,
    this.evidence,
    this.evidenceSource,
  });

  final String id, title, source, licence;
  final Set<ModelTask> tasks;
  final ModelDelivery delivery;
  final Set<String> languages;

  /// Coverage is broad or cannot be expressed as a closed language list.
  final bool multilingual;

  /// Directed language pairs. An asterisk denotes an open set of languages.
  final Set<(String, String)> pairs;
  final Set<String> bibleOnly;
  final AlignmentKind? alignment;
  final HtrRecognizerKind? ocrKind;
  final LocalModel? local;
  final OcrWeight? weight;
  final String? notes, evidence, evidenceSource;

  String? get sha256 => local?.sha256 ?? weight?.file.sha256;

  String? get revision =>
      weight?.file.revision ??
      RegExp(r'/(?:resolve|tree|blob)/([0-9a-f]{7,40})(?:/|$)').firstMatch(source)?.group(1);

  bool get retired => switch (local) {
    MarkModel(outdated: true) => true,
    _ => false,
  };

  Map<String, Object?> toJson() {
    final model = local;
    final gguf = weight?.file;
    final browser = model == null ? null : browserModelRequirement(model, 1);
    final gates = ocrKind == null
        ? const <String>[]
        : missingOcrGates(ocrKind!, const {}, model: weight?.filename ?? id);
    return {
      'id': id,
      'title': title,
      'tasks': [for (final task in tasks) task.name],
      'delivery': delivery.name,
      'languages': languages.toList()..sort(),
      'multilingual': multilingual,
      'pairs': [
        for (final (source, target) in pairs) [source, target],
      ],
      if (bibleOnly.isNotEmpty) 'bibleOnlySourceLanguages': bibleOnly.toList()..sort(),
      if (alignment != null) 'alignment': alignment!.name,
      if (ocrKind != null) 'ocrEngine': ocrKind!.name,
      'nativeArchitecture': ?model?.native,
      if (model is WordLinkModel) ...{
        'matchingMethods': [for (final method in WordMatching.values) method.name],
        'experimentalOutsidePairs': model.id == 'links-awesome',
      },
      if (model is TranslationModel) 'distinctLanguages': true,
      'platforms': {
        if (delivery != ModelDelivery.browserAssets)
          'desktop': {
            'supported': !retired,
            if (model is CrispNlpModel) 'helper': 'crisp-ar (CRISPNLP_EXECUTABLE)',
            if (model?.native != null) 'helper': 'CrispASR (CRISPASR_LIBRARY)',
            if (tasks.contains(ModelTask.ocr) || tasks.contains(ModelTask.layout))
              'helper': 'CrispEmbed (CRISPEMBED_LIBRARY)',
            if (gates.isNotEmpty) 'startupGates': gates,
          },
        if (delivery != ModelDelivery.browserAssets)
          'mobile': {
            'supported': !retired && model?.native == null,
            if (model is CrispNlpModel) 'helper': 'crisp-ar (CRISPNLP_EXECUTABLE)',
            if (tasks.contains(ModelTask.ocr) || tasks.contains(ModelTask.layout))
              'helper': 'CrispEmbed (CRISPEMBED_LIBRARY)',
            if (gates.isNotEmpty) 'startupGates': gates,
          },
        'web': {
          'supported':
              !retired &&
              (model != null
                  ? browser == null || browser == BrowserModelRequirement.extraWorkers
                  : delivery == ModelDelivery.builtIn || delivery == ModelDelivery.browserAssets),
          if (browser != null) 'requirement': browser.name,
          if (browser == BrowserModelRequirement.extraWorkers) 'minimumWorkers': 2,
        },
      },
      if (retired) 'existingInstallationsOnly': true,
      if (model is MarkModel && model.experimental) 'experimental': true,
      'storeSafe': model?.storeSafe ?? true,
      if (model != null) ...{
        'downloadMegabytes': model.megabytes,
        'storedMegabytes': model.kept,
        'credit': model.credit,
      },
      if (gguf != null) 'downloadBytes': gguf.bytes,
      if (model is AnalysisModel) 'approximateMemoryPerWorkerMegabytes': model.kept * 4,
      'source': source,
      'licence': licence,
      if (revision != null) 'revision': revision,
      if (sha256 != null) 'sha256': sha256,
      if (notes != null) 'notes': notes,
      if (evidence != null) 'evaluation': evidence,
      if (evidenceSource != null) 'evaluationSource': evidenceSource,
    };
  }
}

final modelCatalogue = List<CatalogueModel>.unmodifiable([
  for (final model in allModels) _localEntry(model),
  const CatalogueModel(
    id: 'statistical',
    title: 'Statistical (built-in, offline)',
    tasks: {ModelTask.wordAlignment, ModelTask.passageAlignment},
    delivery: ModelDelivery.builtIn,
    multilingual: true,
    alignment: AlignmentKind.statistical,
    licence: 'MIT',
    source: '${_source}packages/folio_core/lib/src/align_texts.dart',
    notes: 'Uses shared Strong’s numbers or co-occurrence from the two texts. Arabic uses clitic stemming.',
    evidence: 'Small reference samples with German and English translations of Arabic, Ancient Greek, Latin and Hebrew.',
    evidenceSource: '${_source}tool/benchmark_aligners.dart',
  ),
  const CatalogueModel(
    id: 'arabic-word-rules',
    title: 'Arabic word inspection',
    tasks: {ModelTask.morphology},
    languages: {'ar'},
    delivery: ModelDelivery.builtIn,
    licence: 'MIT',
    source: '${_source}packages/folio_core/lib/src/arabic_morph.dart',
    notes:
        'Uses rules for possible roots, clitics and word forms when the edition lacks annotation.',
  ),
  for (final weight in ocrWeights) _ocrEntry(weight),
  for (final model in knownOcrModels)
    if (!model.variants.any((variant) => ocrWeights.any((weight) => weight.file == variant)))
      CatalogueModel(
        id: model.id,
        title: model.name,
        tasks: const {ModelTask.ocr},
        delivery: ModelDelivery.manualFile,
        languages: model.scripts.toSet(),
        licence: model.licence,
        source: model.kind == HtrRecognizerKind.tesseract
            ? 'https://github.com/${model.repository}/tree/${model.revision}'
            : 'https://huggingface.co/${model.repository}/tree/${model.revision}',
        ocrKind: model.kind,
        notes: model.notes,
      ),
  const CatalogueModel(
    id: 'tesseract-browser',
    title: 'Tesseract.js 7.0.0',
    tasks: {ModelTask.ocr},
    delivery: ModelDelivery.browserAssets,
    languages: {
      'en',
      'de',
      'frk',
      'la',
      'fr',
      'es',
      'it',
      'pt',
      'grc',
      'el',
      'ar',
      'he',
      'syr',
      'fa',
    },
    licence: 'Apache-2.0',
    source: 'https://github.com/tesseract-ocr/tessdata_fast/tree/87416418657359cb625c412a48b6e1d6d41c29bd',
    notes: 'Browser OCR loads language data from the app’s origin when first used.',
    evidence: 'Browser OCR results for historical print and Fraktur on the report’s scan samples.',
    evidenceSource: '${_source}docs/OCR_BENCHMARK.md',
  ),
]);

CatalogueModel _localEntry(LocalModel model) {
  final tasks = switch (model) {
    TranslationModel() => {ModelTask.translation},
    MeaningSearchModel() => {ModelTask.semanticSearch, ModelTask.passageAlignment},
    CrispNlpModel() => {ModelTask.passagePrediction},
    AnalysisModel(:final names, :final knowsNames) => {
      if (!names) ModelTask.morphology,
      if (names || knowsNames) ModelTask.names,
    },
    WordLinkModel() => {ModelTask.wordAlignment},
    MarkModel() => {ModelTask.vocalization},
  };
  final languages = switch (model) {
    TranslationModel(:final from, :final to) => {...from, ...to.keys},
    MeaningSearchModel(:final languages) => languages,
    CrispNlpModel(:final language) => {language, if (language == 'he') 'hbo'},
    AnalysisModel(:final language) => {language, if (language == 'he') 'hbo'},
    WordLinkModel(:final from, :final to) => {...from, ...to},
    MarkModel() => {
      for (final language in {'arc', ...markModels.map((entry) => entry.language)})
        if (markModelsFor(language).contains(model)) language,
    },
  };
  final pairs = switch (model) {
    TranslationModel(:final from, :final to) => {
      for (final source in from.isEmpty ? const {'*'} : from)
        for (final target in to.keys)
          if (source != target) (source, target),
    },
    WordLinkModel(:final from, :final to) => {
      for (final source in from)
        for (final target in to)
          if (source != target) ...{(source, target), (target, source)},
    },
    MeaningSearchModel(:final languages) => {
      for (final source in languages.isEmpty ? const {'*'} : languages)
        for (final target in languages.isEmpty ? const {'*'} : languages) (source, target),
    },
    _ => const <(String, String)>{},
  };
  final (evidence, evidenceSource) = switch (model) {
    CrispNlpModel() => (
      'Held-out POS and span scores on the treebanks and model revisions listed in the report.',
      '${_source}docs/crispnlp.md',
    ),
    WordLinkModel() when hasNeuralEvidence(model) => (
      'Raw model scores on 72 held-out XL-WA sentence pairs (English to Spanish, Italian and Portuguese); experimental, not full reader alignment accuracy.',
      neuralEvidenceSource,
    ),
    MarkModel(id: 'marks-arabic') => ('Word confidence calibrated on WikiNews.', null),
    MarkModel(id: 'marks-hebrew') => (
      'Word confidence calibrated on the Nakdimon test texts.',
      null,
    ),
    MarkModel(uncalibrated: true) => ('Experimental model with uncalibrated confidence.', null),
    _ => (null, null),
  };
  return CatalogueModel(
    id: model.id,
    title: model.title,
    tasks: tasks,
    languages: languages,
    pairs: pairs,
    bibleOnly: model is TranslationModel ? model.bibleOnly : const {},
    multilingual: switch (model) {
      TranslationModel(:final from) => from.isEmpty,
      MeaningSearchModel(:final languages) => languages.isEmpty,
      _ => false,
    },
    alignment: switch (model) {
      MeaningSearchModel() => AlignmentKind.neural,
      WordLinkModel(id: 'links-awesome') => AlignmentKind.neural,
      WordLinkModel() => AlignmentKind.supervised,
      _ => null,
    },
    licence: model.licence,
    source: model.address,
    local: model,
    evidence: evidence,
    evidenceSource: evidenceSource,
    notes: switch (model) {
      MeaningSearchModel() => 'Passage matching is offered for editions with different divisions.',
      WordLinkModel(id: 'links-awesome') =>
        'The reader allows experimental use outside the listed pairs.',
      _ => null,
    },
  );
}

CatalogueModel _ocrEntry(OcrWeight weight) {
  final alias = weight.file.alias;
  final spec = knownOcrModels
      .where(
        (model) =>
            model.variants.contains(weight.file) ||
            alias == model.id ||
            alias.startsWith('${model.id}-'),
      )
      .firstOrNull;
  return CatalogueModel(
    id: alias,
    title: alias,
    tasks: {weight.kind == null ? ModelTask.layout : ModelTask.ocr},
    languages: spec?.scripts.toSet() ?? const {},
    licence: 'Apache-2.0',
    source: weight.uri.toString(),
    weight: weight,
    ocrKind: weight.kind,
    notes: spec?.id == 'lector-4b-v2' ? null : spec?.notes,
    evidence: spec?.id == 'lector-4b-v2'
        ? 'Source checkpoint report: 1.4% character error on 249 held-out Latin print pages; long-s F1 0.996.'
        : null,
    evidenceSource: spec?.id == 'lector-4b-v2' ? '${_source}docs/LECTOR.md' : null,
  );
}
