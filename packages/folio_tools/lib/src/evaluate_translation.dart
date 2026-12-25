import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';

import 'guide.dart';
import 'machine.dart';
import 'text_translation.dart';

/// Per-passage evaluation of one translation against a printed reference.
class PassageEvaluation {
  const PassageEvaluation({
    required this.ref,
    required this.chrf,
    required this.wordF1,
    required this.lengthRatio,
    required this.doubts,
  });

  final String ref;

  /// Character n-gram F-score (chrF, n = 1..4, beta = 2) against the reference, in `[0, 1]`.
  final double chrf;

  /// Token-level F1 overlap against the reference, in `[0, 1]`.
  final double wordF1;

  /// Candidate letter count divided by reference letter count.
  final double lengthRatio;

  /// Doubts raised by CrispFolio's automatic checks on this passage.
  final Set<Doubt> doubts;

  bool get doubtful => doubts.isNotEmpty;

  Map<String, Object?> toJson() => {
    'ref': ref,
    'chrf': double.parse((chrf * 100).toStringAsFixed(2)),
    'wordF1': double.parse((wordF1 * 100).toStringAsFixed(2)),
    'lengthRatio': double.parse(lengthRatio.toStringAsFixed(3)),
    'doubts': [for (final d in doubts) d.name],
  };
}

/// Summary metrics for one translation (or the printed reference itself) on a shared corpus.
class TranslationReport {
  const TranslationReport({
    required this.name,
    required this.language,
    required this.isReference,
    required this.passages,
    required this.meanChrf,
    required this.meanWordF1,
    required this.medianLengthRatio,
    required this.doubtCount,
    required this.doubtBreakdown,
    this.meanChrfClean,
    this.meanChrfDoubtful,
  });

  final String name;
  final String language;
  final bool isReference;
  final List<PassageEvaluation> passages;

  /// Mean chrF (0..1) across shared passages.
  final double meanChrf;

  /// Mean word F1 (0..1) across shared passages.
  final double meanWordF1;

  /// Median candidate/reference letter length ratio.
  final double medianLengthRatio;

  /// Number of passages that triggered at least one [Doubt].
  final int doubtCount;

  /// Count of passages triggering each [Doubt] kind.
  final Map<Doubt, int> doubtBreakdown;

  /// Mean chrF on passages with zero doubts (null if none).
  final double? meanChrfClean;

  /// Mean chrF on passages with at least one doubt (null if none).
  final double? meanChrfDoubtful;

  int get passageCount => passages.length;

  /// Fraction of passages that triggered at least one doubt, in `[0, 1]`.
  double get doubtRate => passageCount == 0 ? 0.0 : doubtCount / passageCount;

  Map<String, Object?> toJson({bool includePassages = false}) => {
    'name': name,
    'language': language,
    'isReference': isReference,
    'passages': passageCount,
    'chrf': double.parse((meanChrf * 100).toStringAsFixed(2)),
    'wordF1': double.parse((meanWordF1 * 100).toStringAsFixed(2)),
    'medianLengthRatio': double.parse(medianLengthRatio.toStringAsFixed(3)),
    'doubtCount': doubtCount,
    'doubtRate': double.parse((doubtRate * 100).toStringAsFixed(2)),
    'doubtBreakdown': {
      for (final d in Doubt.values)
        if ((doubtBreakdown[d] ?? 0) > 0) d.name: doubtBreakdown[d],
    },
    if (meanChrfClean != null) 'chrfClean': double.parse((meanChrfClean! * 100).toStringAsFixed(2)),
    if (meanChrfDoubtful != null)
      'chrfDoubtful': double.parse((meanChrfDoubtful! * 100).toStringAsFixed(2)),
    if (includePassages) 'items': [for (final p in passages) p.toJson()],
  };
}

/// Side-by-side comparison of candidate translations against a printed reference translation.
class TranslationComparison {
  const TranslationComparison({
    required this.sourceId,
    required this.sourceLanguage,
    required this.referenceId,
    required this.targetLanguage,
    required this.sharedPassages,
    required this.referenceReport,
    required this.reports,
  });

  final String sourceId;
  final String sourceLanguage;
  final String referenceId;
  final String targetLanguage;
  final int sharedPassages;
  final TranslationReport referenceReport;
  final List<TranslationReport> reports;

  Map<String, Object?> toJson({bool includePassages = false}) => {
    'source': sourceId,
    'sourceLanguage': sourceLanguage,
    'reference': referenceId,
    'targetLanguage': targetLanguage,
    'sharedPassages': sharedPassages,
    'referenceBaseline': referenceReport.toJson(includePassages: includePassages),
    'candidates': [for (final r in reports) r.toJson(includePassages: includePassages)],
  };

  /// Formats a Markdown summary table matching `docs/DESIGN.md` conventions.
  String toMarkdown() {
    String pct(double v) => '${(v * 100).toStringAsFixed(1)} %';
    String optPct(double? v) => v == null ? '—' : pct(v);
    String breakdown(TranslationReport r) {
      final parts = [
        for (final d in Doubt.values)
          if ((r.doubtBreakdown[d] ?? 0) > 0) '${d.name}:${r.doubtBreakdown[d]}',
      ];
      return parts.isEmpty ? 'none' : parts.join(', ');
    }

    final out = StringBuffer()
      ..writeln(
        'Source: `$sourceId` ($sourceLanguage) · Reference: `$referenceId` ($targetLanguage) · '
        'Shared passages: $sharedPassages',
      )
      ..writeln()
      ..writeln(
        '| Translation | chrF | Word F1 | Len ratio | Doubts | Clean chrF | Doubtful chrF | '
        'Breakdown |',
      )
      ..writeln('|---|---:|---:|---:|---:|---:|---:|---|');
    for (final r in [referenceReport, ...reports]) {
      final label = r.isReference ? '${r.name} *(ref)*' : r.name;
      out.writeln(
        '| $label | ${pct(r.meanChrf)} | ${pct(r.meanWordF1)} | '
        '${r.medianLengthRatio.toStringAsFixed(2)} | '
        '${r.doubtCount} (${pct(r.doubtRate)}) | '
        '${optPct(r.meanChrfClean)} | ${optPct(r.meanChrfDoubtful)} | ${breakdown(r)} |',
      );
    }
    return out.toString();
  }
}

/// Evaluates [candidates] against [source] and printed [reference] on their shared passages.
///
/// Uses CrispFolio's own [TextTranslation] doubt checks (including a baseline run on [reference]
/// itself to expose false positives), chrF-4 character n-gram F-score, token F1, and length ratio.
TranslationComparison compareTranslations({
  required Pack source,
  required Pack reference,
  required Map<String, Pack> candidates,
  Guide guide = const Guide(),
  Iterable<int>? passages,
}) {
  reference = _countedAs(source, reference);
  candidates = candidates.map((name, pack) => MapEntry(name, _countedAs(source, pack)));
  final targetLanguage = reference.info.language;
  final sourceIndices = passages?.toList() ?? [for (var i = 0; i < source.passageCount; i++) i];

  // Collect passages present with non-empty text in source, reference, and every candidate.
  final shared = <({int sourceIndex, String ref, String referenceText})>[];
  for (final p in sourceIndices) {
    if (source.end(p) <= source.start(p)) continue;
    final ref = source.refs[p];
    final refMatches = reference.find(ref);
    if (refMatches.isEmpty) continue;
    final refText = [for (final q in refMatches) reference.passageText(q)].join(' ').trim();
    if (refText.isEmpty) continue;
    var allHave = true;
    for (final cand in candidates.values) {
      final matches = cand.find(ref);
      if (matches.isEmpty ||
          [for (final q in matches) cand.passageText(q)].join(' ').trim().isEmpty) {
        allHave = false;
        break;
      }
    }
    if (!allHave) continue;
    shared.add((sourceIndex: p, ref: ref, referenceText: refText));
  }

  TranslationReport scoreOne(String name, Pack pack, {required bool isReference}) {
    final checker = TextTranslation(source, targetLanguage, earlier: pack, guide: guide);
    final evals = <PassageEvaluation>[];
    final breakdown = <Doubt, int>{};
    var chrfSum = 0.0, wordF1Sum = 0.0;
    var cleanChrfSum = 0.0, cleanCount = 0;
    var doubtChrfSum = 0.0, doubtCount = 0;
    final ratios = <double>[];

    for (final item in shared) {
      final matches = pack.find(item.ref);
      final text = [for (final q in matches) pack.passageText(q)].join(' ').trim();
      final doubts = checker.doubtsOf(item.sourceIndex);
      final score = isReference ? 1.0 : chrfScore(text, item.referenceText);
      final wf1 = isReference ? 1.0 : wordF1Score(text, item.referenceText, targetLanguage);
      final refLen = _letterCount(item.referenceText);
      final ratio = refLen == 0 ? 1.0 : _letterCount(text) / refLen;
      evals.add(
        PassageEvaluation(
          ref: item.ref,
          chrf: score,
          wordF1: wf1,
          lengthRatio: ratio,
          doubts: doubts,
        ),
      );
      chrfSum += score;
      wordF1Sum += wf1;
      ratios.add(ratio);
      if (doubts.isEmpty) {
        cleanChrfSum += score;
        cleanCount++;
      } else {
        doubtChrfSum += score;
        doubtCount++;
        for (final d in doubts) {
          breakdown[d] = (breakdown[d] ?? 0) + 1;
        }
      }
    }
    ratios.sort();
    final medianRatio = ratios.isEmpty ? 1.0 : ratios[ratios.length ~/ 2];
    final n = evals.length;
    return TranslationReport(
      name: name,
      language: pack.info.language,
      isReference: isReference,
      passages: evals,
      meanChrf: n == 0 ? 0.0 : chrfSum / n,
      meanWordF1: n == 0 ? 0.0 : wordF1Sum / n,
      medianLengthRatio: medianRatio,
      doubtCount: doubtCount,
      doubtBreakdown: breakdown,
      meanChrfClean: cleanCount == 0 ? null : cleanChrfSum / cleanCount,
      meanChrfDoubtful: doubtCount == 0 ? null : doubtChrfSum / doubtCount,
    );
  }

  final refReport = scoreOne(reference.info.id, reference, isReference: true);
  final reports = [
    for (final MapEntry(:key, :value) in candidates.entries)
      scoreOne(key, value, isReference: false),
  ]..sort((a, b) => b.meanChrf.compareTo(a.meanChrf));

  return TranslationComparison(
    sourceId: source.info.id,
    sourceLanguage: source.info.language,
    referenceId: reference.info.id,
    targetLanguage: targetLanguage,
    sharedPassages: shared.length,
    referenceReport: refReport,
    reports: reports,
  );
}

/// [pack] with the references of [source], for Bibles count their verses in
/// different ways.
Pack _countedAs(Pack source, Pack pack) {
  if (source.info.references != 'bible' || pack.info.numbering == source.info.numbering) {
    return pack;
  }
  return Pack.open(
    machinePack(source, '', pack.info.language, id: pack.info.id, [
      for (var p = 0; p < source.passageCount; p++)
        if (alongside(source, p, pack) case final there when there.isNotEmpty)
          (passage: p, text: there.map(pack.passageText).join(' '), links: const []),
    ]),
  );
}

/// Character n-gram F-score (chrF, n = 1..[maxOrder], [beta] = 2.0) between
/// [hypothesis] and [reference], ignoring whitespace runs and the two ways to
/// encode an accented letter, in `[0, 1]`.
double chrfScore(String hypothesis, String reference, {int maxOrder = 4, double beta = 2.0}) {
  final hyp = compose(hypothesis).replaceAll(RegExp(r'\s+'), '');
  final ref = compose(reference).replaceAll(RegExp(r'\s+'), '');
  if (hyp.isEmpty && ref.isEmpty) return 1.0;
  if (hyp.isEmpty || ref.isEmpty) return 0.0;
  final hypChars = hyp.runes.toList(growable: false);
  final refChars = ref.runes.toList(growable: false);
  final betaSq = beta * beta;
  var precisionSum = 0.0, recallSum = 0.0;
  var orders = 0;

  for (var n = 1; n <= maxOrder; n++) {
    if (hypChars.length < n && refChars.length < n) break;
    orders++;
    final hypNgrams = _charNgrams(hypChars, n);
    final refNgrams = _charNgrams(refChars, n);
    final hypTotal = hypChars.length >= n ? hypChars.length - n + 1 : 0;
    final refTotal = refChars.length >= n ? refChars.length - n + 1 : 0;
    var overlap = 0;
    for (final MapEntry(:key, :value) in hypNgrams.entries) {
      final refCount = refNgrams[key];
      if (refCount != null) overlap += math.min(value, refCount);
    }
    if (hypTotal > 0) precisionSum += overlap / hypTotal;
    if (refTotal > 0) recallSum += overlap / refTotal;
  }
  if (orders == 0) return 0.0;
  final avgP = precisionSum / orders;
  final avgR = recallSum / orders;
  final denom = betaSq * avgP + avgR;
  return denom == 0 ? 0.0 : (1 + betaSq) * avgP * avgR / denom;
}

/// Bag-of-words F1 overlap between [hypothesis] and [reference] after language folding.
double wordF1Score(String hypothesis, String reference, String language) {
  final hypWords = _foldedWords(hypothesis, language);
  final refWords = _foldedWords(reference, language);
  if (hypWords.isEmpty && refWords.isEmpty) return 1.0;
  if (hypWords.isEmpty || refWords.isEmpty) return 0.0;
  final hypCounts = <String, int>{};
  for (final w in hypWords) {
    hypCounts[w] = (hypCounts[w] ?? 0) + 1;
  }
  final refCounts = <String, int>{};
  for (final w in refWords) {
    refCounts[w] = (refCounts[w] ?? 0) + 1;
  }
  var overlap = 0;
  for (final MapEntry(:key, :value) in hypCounts.entries) {
    final rc = refCounts[key];
    if (rc != null) overlap += math.min(value, rc);
  }
  if (overlap == 0) return 0.0;
  final p = overlap / hypWords.length;
  final r = overlap / refWords.length;
  return 2 * p * r / (p + r);
}

Map<String, int> _charNgrams(List<int> runes, int n) {
  final counts = <String, int>{};
  for (var i = 0; i + n <= runes.length; i++) {
    final key = String.fromCharCodes(runes, i, i + n);
    counts[key] = (counts[key] ?? 0) + 1;
  }
  return counts;
}

List<String> _foldedWords(String text, String language) => [
  for (final m in wordPattern.allMatches(text))
    if (fold(m[0]!, language) case final w when w.isNotEmpty) w,
];

int _letterCount(String text) => text.runes.where((r) => !isMark(r)).length;
