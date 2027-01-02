import 'dart:math' as math;

import 'multivariate.dart';
import 'pack.dart';
import 'query.dart';
import 'text_reuse.dart';
import 'textometry.dart';

// ---------------------------------------------------------------------------
// Diachronic Corpus Explorer (STUDY-04) — Pure Dart, zero dart:io
// ---------------------------------------------------------------------------

double _round4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

String _csvCell(String s) {
  if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

String _xmlEscape(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

/// Resolved chronological attribution for one installed pack.
class DiachronicDateInfo {
  const DiachronicDateInfo({
    required this.packId,
    required this.title,
    required this.language,
    required this.tokens,
    this.year,
    this.isUncertain = false,
    this.evidence = 'undated',
  });

  final String packId;
  final String title;
  final String language;
  final int tokens;
  final int? year;
  final bool isUncertain;
  final String evidence;

  Map<String, Object?> toJson() => {
    'pack_id': packId,
    'title': title,
    'language': language,
    'tokens': tokens,
    if (year != null) 'year': year,
    'uncertain': isUncertain,
    'evidence': evidence,
  };
}

/// Resolves a pack's chronological year conservatively without fabricating
/// dates for undated works.
DiachronicDateInfo resolveDiachronicDate(Pack pack, {Map<String, int>? packYears}) {
  final info = pack.info;
  final override = packYears?[info.id];
  if (override != null) {
    return DiachronicDateInfo(
      packId: info.id,
      title: info.title,
      language: info.language,
      tokens: pack.tokenCount,
      year: override,
      isUncertain: false,
      evidence: 'explicit_override',
    );
  }
  final inferred = inferPackYear(info);
  if (inferred == null) {
    return DiachronicDateInfo(
      packId: info.id,
      title: info.title,
      language: info.language,
      tokens: pack.tokenCount,
      isUncertain: true,
      evidence: 'undated',
    );
  }
  final metaText = '${info.title} ${info.edition ?? ''} ${info.attribution} ${info.notes.join(' ')}'
      .toLowerCase();
  final uncertain = RegExp(
    r'(?:^|[^a-z])(c\.|ca\.|circa\b|fl\.|approx\.?|century\b|cent\.|s\.|jh\.|uncertain\b)|\?|\d{3,4}\s*[-–]\s*\d{3,4}',
  ).hasMatch(metaText);
  return DiachronicDateInfo(
    packId: info.id,
    title: info.title,
    language: info.language,
    tokens: pack.tokenCount,
    year: inferred,
    isUncertain: uncertain,
    evidence: uncertain ? 'metadata_uncertain' : 'metadata',
  );
}

/// Sample concordance hit anchored to one diachronic bin so users can click
/// from a chart point directly to underlying passages.
class DiachronicSampleHit {
  const DiachronicSampleHit({required this.packId, required this.ref, required this.snippet});

  final String packId;
  final String ref;
  final String snippet;

  Map<String, Object?> toJson() => {'pack_id': packId, 'ref': ref, 'snippet': snippet};
}

/// Per-bin measurements for one query, including document-level uncertainty.
class DiachronicBinPoint {
  const DiachronicBinPoint({
    required this.binLabel,
    required this.startYear,
    required this.endYear,
    required this.isGap,
    required this.documentCount,
    required this.uncertainDateDocs,
    required this.tokens,
    required this.hits,
    required this.ratePer10k,
    required this.docStdError,
    required this.ciLowPer10k,
    required this.ciHighPer10k,
    required this.docIds,
    required this.sampleHits,
  });

  final String binLabel;
  final int startYear;
  final int endYear;
  final bool isGap;
  final int documentCount;
  final int uncertainDateDocs;
  final int tokens;
  final int hits;
  final double ratePer10k;
  final double docStdError;
  final double ciLowPer10k;
  final double ciHighPer10k;
  final List<String> docIds;
  final List<DiachronicSampleHit> sampleHits;

  Map<String, Object?> toJson() => {
    'bin': binLabel,
    'start_year': startYear,
    'end_year': endYear,
    'is_gap': isGap,
    'documents': documentCount,
    'uncertain_date_docs': uncertainDateDocs,
    'tokens': tokens,
    'hits': hits,
    'rate_per_10k': _round4(ratePer10k),
    'doc_std_error': _round4(docStdError),
    'ci_low_per_10k': _round4(ciLowPer10k),
    'ci_high_per_10k': _round4(ciHighPer10k),
    'doc_ids': docIds,
    'samples': [for (final s in sampleHits) s.toJson()],
  };
}

/// Early-vs-late period contrast for one query at a split year.
class DiachronicContrast {
  const DiachronicContrast({
    required this.query,
    required this.splitYear,
    required this.earlyHits,
    required this.earlyTokens,
    required this.earlyRatePer10k,
    required this.lateHits,
    required this.lateTokens,
    required this.lateRatePer10k,
    required this.logLikelihood,
    required this.logRatio,
  });

  final String query;
  final int splitYear;
  final int earlyHits;
  final int earlyTokens;
  final double earlyRatePer10k;
  final int lateHits;
  final int lateTokens;
  final double lateRatePer10k;

  /// Signed Dunning $G^2$ (positive = higher in late period, negative = higher in early period).
  final double logLikelihood;

  /// $\log_2(\text{late rate} / \text{early rate})$ with Laplace smoothing.
  final double logRatio;

  Map<String, Object?> toJson() => {
    'query': query,
    'split_year': splitYear,
    'early_hits': earlyHits,
    'early_tokens': earlyTokens,
    'early_rate_per_10k': _round4(earlyRatePer10k),
    'late_hits': lateHits,
    'late_tokens': lateTokens,
    'late_rate_per_10k': _round4(lateRatePer10k),
    'log_likelihood': _round4(logLikelihood),
    'log_ratio': _round4(logRatio),
  };
}

/// Diachronic trajectory and diagnostics for one query expression.
class DiachronicSeries {
  const DiachronicSeries({
    required this.query,
    required this.totalHits,
    required this.undatedHits,
    required this.points,
    required this.mannKendallTau,
    required this.spearmanRho,
    required this.trendPValue,
    required this.trajectory,
    this.contrast,
  });

  final String query;
  final int totalHits;
  final int undatedHits;
  final List<DiachronicBinPoint> points;
  final double mannKendallTau;
  final double spearmanRho;
  final double trendPValue;
  final TrajectoryAnalysis trajectory;
  final DiachronicContrast? contrast;

  Map<String, Object?> toJson() => {
    'query': query,
    'total_hits': totalHits,
    'undated_hits': undatedHits,
    'mann_kendall_tau': _round4(mannKendallTau),
    'spearman_rho': _round4(spearmanRho),
    'trend_p_value': _round4(trendPValue),
    ...trajectory.toJson(),
    if (contrast != null) 'contrast': contrast!.toJson(),
    'bins': [for (final p in points) p.toJson()],
  };
}

/// Complete output of [analyzeDiachronicCorpus].
class DiachronicCorpusResult {
  const DiachronicCorpusResult({
    required this.binYears,
    required this.includedPacks,
    required this.undatedPacks,
    required this.excludedPackIds,
    required this.gapBinCount,
    required this.series,
    this.contrastSplitYear,
  });

  final int binYears;
  final List<DiachronicDateInfo> includedPacks;
  final List<DiachronicDateInfo> undatedPacks;
  final List<String> excludedPackIds;
  final int gapBinCount;
  final List<DiachronicSeries> series;
  final int? contrastSplitYear;

  String toCsv() {
    final out = StringBuffer()
      ..writeln(
        'query,bin,start_year,end_year,is_gap,documents,uncertain_date_docs,tokens,hits,rate_per_10k,doc_std_error,ci_low_per_10k,ci_high_per_10k',
      );
    for (final s in series) {
      for (final p in s.points) {
        out.writeln(
          [
            _csvCell(s.query),
            _csvCell(p.binLabel),
            '${p.startYear}',
            '${p.endYear}',
            '${p.isGap}',
            '${p.documentCount}',
            '${p.uncertainDateDocs}',
            '${p.tokens}',
            '${p.hits}',
            p.ratePer10k.toStringAsFixed(4),
            p.docStdError.toStringAsFixed(4),
            p.ciLowPer10k.toStringAsFixed(4),
            p.ciHighPer10k.toStringAsFixed(4),
          ].join(','),
        );
      }
    }
    return out.toString();
  }

  /// Renders a publication-ready SVG chart with shaded chronological gaps,
  /// 95% confidence error bars, and change-point markers.
  String toSvg({String title = 'Diachronic Corpus Explorer'}) {
    const width = 760;
    const height = 340;
    const padL = 62.0;
    const padR = 24.0;
    const padT = 48.0;
    const padB = 64.0;
    const palette = ['#1d4ed8', '#b91c1c', '#047857', '#7c3aed', '#b45309'];
    final plotW = width - padL - padR;
    final plotH = height - padT - padB;
    final bins = series.isEmpty ? const <DiachronicBinPoint>[] : series.first.points;

    var maxY = 1.0;
    for (final s in series) {
      for (final p in s.points) {
        if (!p.isGap) {
          maxY = math.max(maxY, math.max(p.ratePer10k, p.ciHighPer10k));
        }
      }
    }
    maxY *= 1.15;

    final buf = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $width $height" '
        'width="$width" height="$height" font-family="system-ui, sans-serif">',
      )
      ..writeln('<rect width="100%" height="100%" fill="#ffffff"/>')
      ..writeln(
        '<text x="16" y="24" font-size="14" font-weight="600" fill="#0f172a">'
        '${_xmlEscape(title)} (bin=${binYears}y, ${includedPacks.length} dated, '
        '${undatedPacks.length} undated)</text>',
      );

    if (bins.isNotEmpty) {
      final stepX = bins.length > 1 ? plotW / (bins.length - 1) : plotW;
      // Shade chronological gaps.
      for (var i = 0; i < bins.length; i++) {
        final cx = padL + (bins.length > 1 ? i * stepX : plotW / 2);
        if (bins[i].isGap) {
          final gw = math.max(10.0, stepX * 0.55);
          buf.writeln(
            '<rect x="${(cx - gw / 2).toStringAsFixed(1)}" y="$padT" '
            'width="${gw.toStringAsFixed(1)}" height="$plotH" fill="#f1f5f9"/>',
          );
        }
        buf.writeln(
          '<text x="${cx.toStringAsFixed(1)}" y="${(padT + plotH + 18).toStringAsFixed(1)}" '
          'font-size="9" fill="#475569" text-anchor="middle">${_xmlEscape(bins[i].binLabel)}</text>',
        );
      }

      // Axes.
      buf
        ..writeln('<line x1="$padL" y1="$padT" x2="$padL" y2="${padT + plotH}" stroke="#94a3b8"/>')
        ..writeln(
          '<line x1="$padL" y1="${padT + plotH}" x2="${padL + plotW}" y2="${padT + plotH}" stroke="#94a3b8"/>',
        )
        ..writeln(
          '<text x="${padL - 8}" y="${padT + 8}" font-size="9" fill="#475569" text-anchor="end">'
          '${maxY.toStringAsFixed(1)}/10k</text>',
        );

      for (var si = 0; si < series.length; si++) {
        final s = series[si];
        final color = palette[si % palette.length];
        final pathPts = <String>[];
        for (var i = 0; i < s.points.length; i++) {
          final p = s.points[i];
          if (p.isGap) continue;
          final cx = padL + (s.points.length > 1 ? i * stepX : plotW / 2);
          final cy = padT + plotH - (p.ratePer10k / maxY) * plotH;
          final yLow = padT + plotH - (p.ciLowPer10k / maxY) * plotH;
          final yHigh = padT + plotH - (p.ciHighPer10k / maxY) * plotH;
          pathPts.add('${cx.toStringAsFixed(1)},${cy.toStringAsFixed(1)}');
          // Error bar
          buf.writeln(
            '<line x1="${cx.toStringAsFixed(1)}" y1="${yHigh.toStringAsFixed(1)}" '
            'x2="${cx.toStringAsFixed(1)}" y2="${yLow.toStringAsFixed(1)}" '
            'stroke="$color" stroke-opacity="0.45" stroke-width="1.5"/>',
          );
          buf.writeln(
            '<circle cx="${cx.toStringAsFixed(1)}" cy="${cy.toStringAsFixed(1)}" r="3.5" fill="$color">'
            '<title>${_xmlEscape(s.query)} @ ${_xmlEscape(p.binLabel)}: '
            '${p.ratePer10k.toStringAsFixed(2)}/10k (${p.hits}/${p.tokens}, ${p.documentCount} docs)</title>'
            '</circle>',
          );
        }
        if (pathPts.length >= 2) {
          buf.writeln(
            '<polyline fill="none" stroke="$color" stroke-width="2" points="${pathPts.join(' ')}"/>',
          );
        }
      }
    }

    buf.writeln('</svg>');
    return buf.toString();
  }

  Map<String, Object?> toJson() => {
    'bin_years': binYears,
    'included_dated_count': includedPacks.length,
    'undated_count': undatedPacks.length,
    'excluded_count': excludedPackIds.length,
    'gap_bin_count': gapBinCount,
    if (contrastSplitYear != null) 'contrast_split_year': contrastSplitYear,
    'included_packs': [for (final p in includedPacks) p.toJson()],
    'undated_packs': [for (final p in undatedPacks) p.toJson()],
    if (excludedPackIds.isNotEmpty) 'excluded_pack_ids': excludedPackIds,
    'series': [for (final s in series) s.toJson()],
  };
}

double _signedG2(int a, int nA, int b, int nB) {
  if (nA <= 0 || nB <= 0 || (a == 0 && b == 0)) return 0.0;
  final total = (nA + nB).toDouble();
  final eA = nA * (a + b) / total;
  final eB = nB * (a + b) / total;
  var g2 = 0.0;
  if (a > 0 && eA > 0) g2 += a * math.log(a / eA);
  if (b > 0 && eB > 0) g2 += b * math.log(b / eB);
  g2 *= 2.0;
  final rA = a / nA;
  final rB = b / nB;
  return rB >= rA ? g2 : -g2;
}

/// Runs a chronological diachronic analysis of [queries] across [packs],
/// preserving empty time-bin gaps, undated works, document-level 95% confidence
/// intervals, OLS + Pettitt/CUSUM change-points, optional period contrasts, and
/// sample concordance hits behind every bin.
DiachronicCorpusResult analyzeDiachronicCorpus(
  List<Pack> packs,
  List<String> queries, {
  int binYears = 100,
  int? fromYear,
  int? toYear,
  String? language,
  String? authorContains,
  int? contrastSplitYear,
  Map<String, int>? packYears,
  int samplesPerBin = 5,
}) {
  final step = binYears.clamp(1, 1000);
  final cleanQueries = [
    for (final q in queries)
      if (q.trim().isNotEmpty) q.trim(),
  ];
  final langFilter = language?.trim().toLowerCase();
  final authorFilter = authorContains?.trim().toLowerCase();

  final datedPacks = <({Pack pack, DiachronicDateInfo meta})>[];
  final undatedPacks = <({Pack pack, DiachronicDateInfo meta})>[];
  final excludedIds = <String>[];

  for (final pack in packs) {
    if (langFilter != null &&
        langFilter.isNotEmpty &&
        pack.info.language.toLowerCase() != langFilter) {
      excludedIds.add(pack.info.id);
      continue;
    }
    if (authorFilter != null && authorFilter.isNotEmpty) {
      final hay = '${pack.info.title} ${pack.info.attribution} ${pack.info.id}'.toLowerCase();
      if (!hay.contains(authorFilter)) {
        excludedIds.add(pack.info.id);
        continue;
      }
    }
    final meta = resolveDiachronicDate(pack, packYears: packYears);
    if (meta.year == null) {
      undatedPacks.add((pack: pack, meta: meta));
      continue;
    }
    final y = meta.year!;
    if ((fromYear != null && y < fromYear) || (toYear != null && y > toYear)) {
      excludedIds.add(pack.info.id);
      continue;
    }
    datedPacks.add((pack: pack, meta: meta));
  }

  datedPacks.sort((a, b) => a.meta.year!.compareTo(b.meta.year!));

  // Build contiguous time bins from minBinStart..maxBinStart (inclusive of gaps).
  final binStarts = <int>[];
  if (datedPacks.isNotEmpty) {
    int binFloor(int y) {
      final rem = y % step;
      return rem >= 0 ? y - rem : y - (step + rem);
    }

    final minStart = binFloor(datedPacks.first.meta.year!);
    final maxStart = binFloor(datedPacks.last.meta.year!);
    // Guard against absurd ranges (> 200 bins) by clamping.
    final totalBins = ((maxStart - minStart) ~/ step) + 1;
    if (totalBins <= 200) {
      for (var s = minStart; s <= maxStart; s += step) {
        binStarts.add(s);
      }
    } else {
      final seen = <int>{};
      for (final d in datedPacks) {
        final bs = binFloor(d.meta.year!);
        if (seen.add(bs)) binStarts.add(bs);
      }
      binStarts.sort();
    }
  }

  final packsByBin = <int, List<({Pack pack, DiachronicDateInfo meta})>>{
    for (final bs in binStarts) bs: [],
  };
  for (final d in datedPacks) {
    final y = d.meta.year!;
    final bs = binStarts.lastWhere((b) => b <= y, orElse: () => binStarts.first);
    packsByBin[bs]!.add(d);
  }
  final gapCount = binStarts.where((bs) => packsByBin[bs]!.isEmpty).length;

  final seriesOut = <DiachronicSeries>[];
  for (final qStr in cleanQueries) {
    final q = Query.parse(qStr);
    final hitsByPack = <String, List<Hit>>{};
    for (final d in datedPacks) {
      hitsByPack[d.pack.info.id] = q.run(d.pack);
    }
    var undatedHits = 0;
    for (final u in undatedPacks) {
      for (final h in q.run(u.pack)) {
        undatedHits += math.max(1, h.spans.length);
      }
    }

    var totalDatedHits = 0;
    final points = <DiachronicBinPoint>[];
    final populatedRates = <double>[];
    final populatedLabels = <String>[];

    for (final bs in binStarts) {
      final endY = bs + step - 1;
      final label = '$bs..$endY';
      final members = packsByBin[bs]!;
      if (members.isEmpty) {
        points.add(
          DiachronicBinPoint(
            binLabel: label,
            startYear: bs,
            endYear: endY,
            isGap: true,
            documentCount: 0,
            uncertainDateDocs: 0,
            tokens: 0,
            hits: 0,
            ratePer10k: 0.0,
            docStdError: 0.0,
            ciLowPer10k: 0.0,
            ciHighPer10k: 0.0,
            docIds: const [],
            sampleHits: const [],
          ),
        );
        continue;
      }

      var binTokens = 0;
      var binHits = 0;
      var uncDocs = 0;
      final docRates = <double>[];
      final samples = <DiachronicSampleHit>[];
      final docIds = <String>[];

      for (final m in members) {
        docIds.add(m.pack.info.id);
        if (m.meta.isUncertain) uncDocs++;
        final hList = hitsByPack[m.pack.info.id] ?? const <Hit>[];
        final nTok = m.pack.tokenCount;
        var docHits = 0;
        for (final h in hList) {
          docHits += math.max(1, h.spans.length);
        }
        binTokens += nTok;
        binHits += docHits;
        docRates.add(nTok > 0 ? (docHits / nTok) * 10000.0 : 0.0);

        for (final h in hList) {
          if (samples.length >= samplesPerBin) break;
          final ref = m.pack.refs[h.passage];
          final firstSpan = h.spans.isNotEmpty ? h.spans.first : null;
          final lo = firstSpan != null ? math.max(0, firstSpan.start - 4) : m.pack.start(h.passage);
          final hi = firstSpan != null
              ? math.min(m.pack.tokenCount, firstSpan.end + 4)
              : m.pack.end(h.passage);
          samples.add(
            DiachronicSampleHit(
              packId: m.pack.info.id,
              ref: ref,
              snippet: m.pack.text(lo, hi).trim(),
            ),
          );
        }
      }
      totalDatedHits += binHits;
      final rate = binTokens > 0 ? (binHits / binTokens) * 10000.0 : 0.0;

      // Document-level standard error & 95% confidence interval.
      double se;
      if (docRates.length >= 2) {
        final mean = docRates.fold(0.0, (a, b) => a + b) / docRates.length;
        var sq = 0.0;
        for (final r in docRates) {
          final d = r - mean;
          sq += d * d;
        }
        final sd = math.sqrt(sq / (docRates.length - 1));
        se = sd / math.sqrt(docRates.length);
      } else {
        // Single-document Poisson/binomial SE approximation.
        se = binTokens > 0 ? (math.sqrt(math.max(1, binHits)) / binTokens) * 10000.0 : 0.0;
      }
      final ciLow = math.max(0.0, rate - 1.96 * se);
      final ciHigh = rate + 1.96 * se;

      populatedRates.add(rate);
      populatedLabels.add(label);
      points.add(
        DiachronicBinPoint(
          binLabel: label,
          startYear: bs,
          endYear: endY,
          isGap: false,
          documentCount: members.length,
          uncertainDateDocs: uncDocs,
          tokens: binTokens,
          hits: binHits,
          ratePer10k: rate,
          docStdError: se,
          ciLowPer10k: ciLow,
          ciHighPer10k: ciHigh,
          docIds: docIds,
          sampleHits: samples,
        ),
      );
    }

    final mk = mannKendallTrend(populatedRates);
    final traj = analyzeTrajectoryChangePoint(populatedRates, labels: populatedLabels);

    DiachronicContrast? contrast;
    if (contrastSplitYear != null) {
      var eHits = 0;
      var eTok = 0;
      var lHits = 0;
      var lTok = 0;
      for (final d in datedPacks) {
        var hCount = 0;
        for (final h in hitsByPack[d.pack.info.id] ?? const <Hit>[]) {
          hCount += math.max(1, h.spans.length);
        }
        if (d.meta.year! < contrastSplitYear) {
          eHits += hCount;
          eTok += d.pack.tokenCount;
        } else {
          lHits += hCount;
          lTok += d.pack.tokenCount;
        }
      }
      final eRate = eTok > 0 ? (eHits / eTok) * 10000.0 : 0.0;
      final lRate = lTok > 0 ? (lHits / lTok) * 10000.0 : 0.0;
      final smoothE = eTok > 0 ? ((eHits + 0.5) / eTok) * 10000.0 : 0.5;
      final smoothL = lTok > 0 ? ((lHits + 0.5) / lTok) * 10000.0 : 0.5;
      contrast = DiachronicContrast(
        query: qStr,
        splitYear: contrastSplitYear,
        earlyHits: eHits,
        earlyTokens: eTok,
        earlyRatePer10k: eRate,
        lateHits: lHits,
        lateTokens: lTok,
        lateRatePer10k: lRate,
        logLikelihood: _signedG2(eHits, eTok, lHits, lTok),
        logRatio: math.log(smoothL / smoothE) / math.ln2,
      );
    }

    seriesOut.add(
      DiachronicSeries(
        query: qStr,
        totalHits: totalDatedHits,
        undatedHits: undatedHits,
        points: points,
        mannKendallTau: mk.tau,
        spearmanRho: mk.spearmanRho,
        trendPValue: mk.pValue,
        trajectory: traj,
        contrast: contrast,
      ),
    );
  }

  return DiachronicCorpusResult(
    binYears: step,
    includedPacks: [for (final d in datedPacks) d.meta],
    undatedPacks: [for (final u in undatedPacks) u.meta],
    excludedPackIds: excludedIds,
    gapBinCount: gapCount,
    series: seriesOut,
    contrastSplitYear: contrastSplitYear,
  );
}
