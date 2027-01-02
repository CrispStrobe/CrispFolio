import 'ocr_scores.g.dart' deferred as ocr_scores_lib;

/// Cheap text-only quality measurements for one volume.
///
/// These are triage signals, not a proofread verdict: [bpc] is character 4-gram
/// cross-entropy against a clean same-language reference model (lower is
/// better), while the other fields measure surface OCR noise.
class OcrQualityScore {
  const OcrQualityScore({
    this.bpc,
    this.junkPercent,
    this.vowellessPercent,
    this.weirdPermille,
    this.chars,
    this.referenceFiles,
    this.referenceChars,
  });

  static const method = 'text-only-char4gram-v1';

  /// Bits per character under the same-language clean reference model.
  final double? bpc;

  /// Percentage of tokens containing letters mixed with non-word junk.
  final double? junkPercent;

  /// Percentage of alphabetic tokens of length >= 4 with no vowel.
  final double? vowellessPercent;

  /// Suspicious characters per 1,000 non-space characters.
  final double? weirdPermille;

  /// Number of sampled characters measured.
  final int? chars;

  /// Size of the reference model used for this language.
  final int? referenceFiles;
  final int? referenceChars;

  bool get hasMetrics => bpc != null || junkPercent != null || weirdPermille != null;

  /// `2.78 bpc · 0.4% junk · 0.0‰ odd`
  String get shortLabel {
    final parts = <String>[
      if (bpc != null) '${bpc!.toStringAsFixed(2)} bpc',
      if (junkPercent != null) '${junkPercent!.toStringAsFixed(1)}% junk',
      if (weirdPermille != null && weirdPermille! >= 0.2)
        '${weirdPermille!.toStringAsFixed(1)}‰ odd',
    ];
    return parts.join(' · ');
  }

  Map<String, Object?> toJson() => {
    'method': method,
    'bpc': ?bpc,
    'junkPercent': ?junkPercent,
    'vowellessPercent': ?vowellessPercent,
    'weirdPermille': ?weirdPermille,
    'chars': ?chars,
    'referenceFiles': ?referenceFiles,
    'referenceChars': ?referenceChars,
  };

  static OcrQualityScore? fromCompact(String raw) {
    final p = raw.split('|');
    if (p.length < 5) return null;
    double? d(int i) => i < p.length && p[i].isNotEmpty ? double.tryParse(p[i]) : null;
    int? n(int i) => i < p.length && p[i].isNotEmpty ? int.tryParse(p[i]) : null;
    return OcrQualityScore(
      bpc: d(0),
      junkPercent: d(1),
      vowellessPercent: d(2),
      weirdPermille: d(3),
      chars: n(4),
      referenceFiles: n(5),
      referenceChars: n(6),
    );
  }
}

final _ocrQualityCache = <String, OcrQualityScore?>{};
Future<void>? _ocrScoresLoad;
bool _ocrScoresLoaded = false;

/// Loads the deferred corpus OCR quality score table on first use so the
/// 16,666-entry map stays out of the initial web shell bundle.
Future<void> loadOcrQualityScores() async {
  if (_ocrScoresLoaded) return;
  await (_ocrScoresLoad ??= ocr_scores_lib.loadLibrary());
  _ocrScoresLoaded = true;
}

/// Ensures the deferred OCR quality score table is loaded and returns the
/// measured quality score for [id], or null when the volume was not scored.
Future<OcrQualityScore?> loadOcrQualityScoreFor(String id) async {
  if (_ocrQualityCache.containsKey(id)) return _ocrQualityCache[id];
  await loadOcrQualityScores();
  return ocrQualityScoreFor(id);
}

/// The measured quality score for [id], or null when not yet loaded or scored.
OcrQualityScore? ocrQualityScoreFor(String id) {
  if (_ocrQualityCache.containsKey(id)) return _ocrQualityCache[id];
  if (!_ocrScoresLoaded) return null;
  final raw = ocr_scores_lib.ocrQualityScoreRows[id];
  final score = raw == null ? null : OcrQualityScore.fromCompact(raw);
  _ocrQualityCache[id] = score;
  return score;
}
