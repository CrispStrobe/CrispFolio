import 'dart:math' as math;

import 'rights.dart';

/// Verification tier of an OCR/HTR transcription (`docs/MEDIEVAL_SOURCES.md` §7–8, `MED-11`).
///
/// Explicitly distinguishes automatic drafts from human proofreading and
/// scholarly verification so draft OCR is never presented as critical text.
enum OcrVerificationTier {
  automaticDraft('automatic_draft'),
  humanProofread('human_proofread'),
  scholarlyVerified('scholarly_verified');

  const OcrVerificationTier(this.wireName);

  final String wireName;

  bool get isScholarlyVerified => this == OcrVerificationTier.scholarlyVerified;
}

/// Source material category benchmarked separately (`MED-11`: blackletter /
/// early-print OCR and medieval handwriting HTR must never be conflated).
enum OcrSourceCategory {
  blackletterEarlyPrint('blackletter_early_print'),
  romanEarlyPrint('roman_early_print'),
  gothicBookhand('gothic_bookhand'),
  bastardaCursive('bastarda_cursive'),
  humanistHand('humanist_hand'),
  other('other');

  const OcrSourceCategory(this.wireName);

  final String wireName;
}

/// Model, weights, and training-data licence provenance for an OCR/HTR run.
class OcrModelProvenance {
  OcrModelProvenance({
    required this.modelId,
    required this.engine,
    required this.codeLicenceUri,
    required this.weightsLicenceUri,
    required this.trainingDataLicenceUri,
    required this.evaluatedAt,
    this.notes = '',
  }) {
    if (modelId.trim().isEmpty || engine.trim().isEmpty || evaluatedAt.trim().isEmpty) {
      throw const FormatException('OcrModelProvenance requires modelId, engine, and evaluatedAt');
    }
  }

  final String modelId;
  final String engine;
  final String codeLicenceUri;
  final String weightsLicenceUri;
  final String trainingDataLicenceUri;
  final String evaluatedAt;
  final String notes;

  bool get codePermissive => classifyLicenceUri(codeLicenceUri).permissive;
  bool get weightsPermissive => classifyLicenceUri(weightsLicenceUri).permissive;
  bool get trainingDataPermissive => classifyLicenceUri(trainingDataLicenceUri).permissive;

  /// True only when code, weights, and training data are all explicitly permissive.
  bool get productionPermissive => codePermissive && weightsPermissive && trainingDataPermissive;

  Map<String, Object?> toJson() => {
    'modelId': modelId,
    'engine': engine,
    'codeLicence': codeLicenceUri,
    'weightsLicence': weightsLicenceUri,
    'trainingDataLicence': trainingDataLicenceUri,
    'productionPermissive': productionPermissive,
    'evaluatedAt': evaluatedAt,
    if (notes.isNotEmpty) 'notes': notes,
  };
}

/// One held-out folio page pairing manually verified ground truth with an
/// automatic OCR/HTR hypothesis (`MED-11`).
class OcrPageSample {
  OcrPageSample({
    required this.sourceId,
    required this.shelfmark,
    required this.folio,
    required this.category,
    required this.diplomaticGroundTruth,
    required this.diplomaticHypothesis,
    required this.groundTruthTier,
    this.hypothesisTier = OcrVerificationTier.automaticDraft,
    this.expandedGroundTruth,
    this.expandedHypothesis,
    this.heldOut = true,
  }) {
    if (sourceId.trim().isEmpty || folio.trim().isEmpty) {
      throw const FormatException('OcrPageSample requires non-empty sourceId and folio');
    }
  }

  final String sourceId;
  final String shelfmark;
  final String folio;
  final OcrSourceCategory category;
  final String diplomaticGroundTruth;
  final String diplomaticHypothesis;
  final OcrVerificationTier groundTruthTier;
  final OcrVerificationTier hypothesisTier;
  final String? expandedGroundTruth;
  final String? expandedHypothesis;
  final bool heldOut;
}

/// Character and word error metrics for a single page or aggregate bucket.
class OcrErrorMetrics {
  const OcrErrorMetrics({
    required this.characterEdits,
    required this.referenceCharacters,
    required this.wordEdits,
    required this.referenceWords,
  });

  final int characterEdits;
  final int referenceCharacters;
  final int wordEdits;
  final int referenceWords;

  /// Character Error Rate (`edits / referenceCharacters`, 0.0 when both empty).
  double get cer => referenceCharacters == 0
      ? (characterEdits == 0 ? 0.0 : 1.0)
      : characterEdits / referenceCharacters;

  /// Word Error Rate (`edits / referenceWords`, 0.0 when both empty).
  double get wer => referenceWords == 0 ? (wordEdits == 0 ? 0.0 : 1.0) : wordEdits / referenceWords;

  Map<String, Object?> toJson() => {
    'characterEdits': characterEdits,
    'referenceCharacters': referenceCharacters,
    'cer': double.parse(cer.toStringAsFixed(6)),
    'wordEdits': wordEdits,
    'referenceWords': referenceWords,
    'wer': double.parse(wer.toStringAsFixed(6)),
  };
}

/// Evaluation result for a single held-out page, keeping diplomatic and
/// abbreviation-expanded metrics strictly separate.
class OcrPageEvaluation {
  const OcrPageEvaluation({required this.sample, required this.diplomatic, this.expanded});

  final OcrPageSample sample;
  final OcrErrorMetrics diplomatic;
  final OcrErrorMetrics? expanded;

  Map<String, Object?> toJson() => {
    'sourceId': sample.sourceId,
    'shelfmark': sample.shelfmark,
    'folio': sample.folio,
    'category': sample.category.wireName,
    'groundTruthTier': sample.groundTruthTier.wireName,
    'hypothesisTier': sample.hypothesisTier.wireName,
    'heldOut': sample.heldOut,
    'diplomatic': diplomatic.toJson(),
    if (expanded != null) 'expanded': expanded!.toJson(),
  };
}

/// Source-specific and category-specific OCR/HTR benchmark report (`MED-11`).
class OcrQualityReport {
  const OcrQualityReport._({
    required this.model,
    required this.pages,
    required this.bySource,
    required this.byCategory,
    required this.overallDiplomatic,
    this.overallExpanded,
  });

  final OcrModelProvenance model;
  final List<OcrPageEvaluation> pages;
  final Map<String, OcrErrorMetrics> bySource;
  final Map<OcrSourceCategory, OcrErrorMetrics> byCategory;
  final OcrErrorMetrics overallDiplomatic;
  final OcrErrorMetrics? overallExpanded;

  /// Evaluates [samples] and aggregates diplomatic (and optional expanded)
  /// CER/WER per source and per [OcrSourceCategory].
  ///
  /// When [requireHeldOutVerified] is true (default), fails closed if any
  /// sample is not marked `heldOut` or lacks human/scholarly ground truth.
  /// When [requirePermissiveModel] is true, refuses models whose code,
  /// weights, or training data are non-permissive or unverified.
  static OcrQualityReport evaluate({
    required OcrModelProvenance model,
    required Iterable<OcrPageSample> samples,
    bool requireHeldOutVerified = true,
    bool requirePermissiveModel = false,
  }) {
    if (requirePermissiveModel && !model.productionPermissive) {
      throw FormatException(
        'Model "${model.modelId}" failed permissive rights check '
        '(code=${model.codePermissive}, weights=${model.weightsPermissive}, '
        'trainingData=${model.trainingDataPermissive})',
      );
    }

    final evaluations = <OcrPageEvaluation>[];
    final sourceBuckets = <String, List<OcrErrorMetrics>>{};
    final categoryBuckets = <OcrSourceCategory, List<OcrErrorMetrics>>{};
    final allDip = <OcrErrorMetrics>[];
    final allExp = <OcrErrorMetrics>[];

    for (final s in samples) {
      if (requireHeldOutVerified) {
        if (!s.heldOut) {
          throw FormatException(
            'Sample ${s.sourceId} ${s.folio} is not held-out; cannot include in benchmark',
          );
        }
        if (s.groundTruthTier == OcrVerificationTier.automaticDraft) {
          throw FormatException(
            'Sample ${s.sourceId} ${s.folio} uses an automaticDraft as ground truth; '
            'held-out evaluation requires humanProofread or scholarlyVerified ground truth',
          );
        }
      }
      final dip = computeOcrErrorMetrics(s.diplomaticGroundTruth, s.diplomaticHypothesis);
      final exp = (s.expandedGroundTruth != null && s.expandedHypothesis != null)
          ? computeOcrErrorMetrics(s.expandedGroundTruth!, s.expandedHypothesis!)
          : null;
      evaluations.add(OcrPageEvaluation(sample: s, diplomatic: dip, expanded: exp));
      (sourceBuckets[s.sourceId] ??= []).add(dip);
      (categoryBuckets[s.category] ??= []).add(dip);
      allDip.add(dip);
      if (exp != null) allExp.add(exp);
    }

    return OcrQualityReport._(
      model: model,
      pages: List.unmodifiable(evaluations),
      bySource: Map.unmodifiable({
        for (final id in sourceBuckets.keys.toList()..sort()) id: _sumMetrics(sourceBuckets[id]!),
      }),
      byCategory: Map.unmodifiable({
        for (final entry in categoryBuckets.entries) entry.key: _sumMetrics(entry.value),
      }),
      overallDiplomatic: _sumMetrics(allDip),
      overallExpanded: allExp.isEmpty ? null : _sumMetrics(allExp),
    );
  }

  Map<String, Object?> toJson() => {
    'model': model.toJson(),
    'pageCount': pages.length,
    'overallDiplomatic': overallDiplomatic.toJson(),
    if (overallExpanded != null) 'overallExpanded': overallExpanded!.toJson(),
    'bySource': {for (final e in bySource.entries) e.key: e.value.toJson()},
    'byCategory': {for (final e in byCategory.entries) e.key.wireName: e.value.toJson()},
    'pages': [for (final p in pages) p.toJson()],
  };
}

/// Computes exact rune-level CER and whitespace-token WER between [reference]
/// and [hypothesis].
OcrErrorMetrics computeOcrErrorMetrics(String reference, String hypothesis) {
  final normRef = _normaliseWhitespace(reference);
  final normHyp = _normaliseWhitespace(hypothesis);
  final refChars = normRef.runes.toList();
  final hypChars = normHyp.runes.toList();
  final refWords = normRef.isEmpty ? const <String>[] : normRef.split(' ');
  final hypWords = normHyp.isEmpty ? const <String>[] : normHyp.split(' ');
  return OcrErrorMetrics(
    characterEdits: _levenshtein(refChars, hypChars),
    referenceCharacters: refChars.length,
    wordEdits: _levenshtein(refWords, hypWords),
    referenceWords: refWords.length,
  );
}

String _normaliseWhitespace(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');

OcrErrorMetrics _sumMetrics(List<OcrErrorMetrics> list) {
  var cEdits = 0, cRef = 0, wEdits = 0, wRef = 0;
  for (final m in list) {
    cEdits += m.characterEdits;
    cRef += m.referenceCharacters;
    wEdits += m.wordEdits;
    wRef += m.referenceWords;
  }
  return OcrErrorMetrics(
    characterEdits: cEdits,
    referenceCharacters: cRef,
    wordEdits: wEdits,
    referenceWords: wRef,
  );
}

int _levenshtein<T>(List<T> a, List<T> b) {
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  var curr = List<int>.filled(b.length + 1, 0);
  for (var i = 0; i < a.length; i++) {
    curr[0] = i + 1;
    final ai = a[i];
    for (var j = 0; j < b.length; j++) {
      final cost = ai == b[j] ? 0 : 1;
      curr[j + 1] = math.min(math.min(prev[j + 1] + 1, curr[j] + 1), prev[j] + cost);
    }
    final tmp = prev;
    prev = curr;
    curr = tmp;
  }
  return prev[b.length];
}
