import 'dart:convert';
import 'dart:math' as math;

import 'fold.dart';
import 'lexical_exclusions.dart';
import 'pack.dart';
import 'term_concordance.dart';
import 'text_reuse.dart';

// ---------------------------------------------------------------------------
// Tesserae v5 Allusion Scoring, Intertextual Borrowing Heatmaps &
// Offline Reuse Gold-Pair Evaluation (Pure Dart, zero dart:io)
// ---------------------------------------------------------------------------

double _round4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

Map<String, Object?> _matchJson(ReuseMatch m) => {
  'source_id': m.sourceId,
  'source_ref': m.sourceRef,
  'source_start': m.sourceStart,
  'source_end': m.sourceEnd,
  'source_text': m.sourceText,
  'target_id': m.targetId,
  'target_ref': m.targetRef,
  'target_start': m.targetStart,
  'target_end': m.targetEnd,
  'target_text': m.targetText,
  'score': _round4(m.score),
  'identity': _round4(m.identity),
  'tier': m.tier,
  'aligned_tokens': m.alignedTokens,
  'significance': _round4(m.significance),
  'is_attributed': m.isAttributed,
  if (m.commonSource != null) 'common_source': m.commonSource,
};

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

/// Configuration for the Tesserae v5 literary allusion scorer.
class TesseraeConfig {
  const TesseraeConfig({
    this.minSharedTerms = 2,
    this.stopwordCount = 10,
    this.excludeTerms = const [],
    this.maxSourceDfRatio,
    this.soundWeight = 0.15,
    this.useConceptBridge = true,
    this.maxResults = 100,
  });

  /// Minimum distinct shared rare terms (or concepts) between two passages.
  final int minSharedTerms;

  /// Top-N most frequent corpus terms excluded as stopwords (clamped for small corpora).
  final int stopwordCount;

  /// Explicit lexical anchors to exclude, folded with the shared language convention.
  final List<String> excludeTerms;

  /// Maximum fraction of source passages containing an eligible lexical anchor.
  /// Null disables this source-only document-frequency filter.
  final double? maxSourceDfRatio;

  /// Weight of phonetic character-trigram echo bonus (`0` disables).
  final double soundWeight;

  /// Whether to bridge synonymous / cross-lingual terms via [pilotPhilosophicalTerms].
  final bool useConceptBridge;
  final int maxResults;

  Map<String, Object?> toJson() => {
    'min_shared_terms': minSharedTerms,
    'stopword_count': stopwordCount,
    'exclude_terms': excludeTerms,
    'max_source_df_ratio': maxSourceDfRatio,
    'sound_weight': soundWeight,
    'use_concept_bridge': useConceptBridge,
    'max_results': maxResults,
  };
}

/// One scored Tesserae v5 literary allusion with rare-word and concept provenance.
class TesseraeMatch {
  const TesseraeMatch({
    required this.match,
    required this.tesseraeScore,
    required this.soundBonus,
    required this.sharedTerms,
    required this.sharedConcepts,
    required this.sourceSpanDistance,
    required this.targetSpanDistance,
  });

  final ReuseMatch match;
  final double tesseraeScore;
  final double soundBonus;
  final List<String> sharedTerms;
  final List<String> sharedConcepts;
  final int sourceSpanDistance;
  final int targetSpanDistance;

  Map<String, Object?> toJson() => {
    ..._matchJson(match),
    'tesserae_score': _round4(tesseraeScore),
    'sound_bonus': _round4(soundBonus),
    'shared_terms': sharedTerms,
    'shared_concepts': sharedConcepts,
    'source_span_distance': sourceSpanDistance,
    'target_span_distance': targetSpanDistance,
  };
}

Map<String, List<String>>? _cachedTermToConcepts;

Map<String, List<String>> _conceptIndex() {
  if (_cachedTermToConcepts != null) return _cachedTermToConcepts!;
  final map = <String, List<String>>{};
  for (final concept in pilotPhilosophicalTerms) {
    for (final expr in concept.expressions) {
      for (final form in expr.allForms) {
        final f = fold(form, expr.language).trim();
        if (f.isEmpty || f.contains(' ')) continue;
        (map[f] ??= <String>[]).add(concept.id);
      }
    }
  }
  return _cachedTermToConcepts = map;
}

List<String> _packTermKeys(Pack pack) {
  final lang = pack.info.language;
  final lemma = pack.layer('lemma');
  final text = pack.layer('text');
  return List<String>.generate(pack.tokenCount, (t) {
    final raw = (lemma?.value(t).isNotEmpty ?? false) ? lemma!.value(t) : (text?.value(t) ?? '');
    return fold(raw, lang);
  });
}

Set<String> _charTrigrams(String text) {
  final compact = text.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  if (compact.length < 3) return const {};
  final out = <String>{};
  for (var i = 0; i <= compact.length - 3; i++) {
    out.add(compact.substring(i, i + 3));
  }
  return out;
}

double _trigramJaccard(String a, String b) {
  final sa = _charTrigrams(a);
  final sb = _charTrigrams(b);
  if (sa.isEmpty || sb.isEmpty) return 0.0;
  var inter = 0;
  for (final g in sa) {
    if (sb.contains(g)) inter++;
  }
  final union = sa.length + sb.length - inter;
  return union > 0 ? inter / union : 0.0;
}

/// Runs Tesserae v5 distance-penalized inverse-frequency allusion detection
/// between [source] and [target], optionally incorporating phonetic trigram
/// echo bonuses and cross-lingual / synonym conceptual bridging via
/// [pilotPhilosophicalTerms].
List<TesseraeMatch> scanTesseraeAllusions(
  Pack source,
  Pack target, {
  TesseraeConfig config = const TesseraeConfig(),
  void Function(Map<String, Object?>)? onAnchorSelection,
}) {
  if (config.minSharedTerms < 2 || config.stopwordCount < 0 || config.maxResults < 0) {
    throw const FormatException(
      'Tesserae requires at least two shared terms and non-negative limits',
    );
  }
  final maxDf = config.maxSourceDfRatio;
  if (maxDf != null && (!maxDf.isFinite || maxDf <= 0 || maxDf > 1)) {
    throw const FormatException('Tesserae source document-frequency ratio must be in (0, 1]');
  }
  final explicit = LexicalExclusions.forLanguages(
    parseLexicalExclusionTerms(config.excludeTerms.join(',')),
    [source.info.language, target.info.language],
  );
  if (source.tokenCount == 0 || target.tokenCount == 0) return const [];
  final srcKeys = _packTermKeys(source);
  final tgtKeys = _packTermKeys(target);

  final srcFreq = <String, int>{};
  final tgtFreq = <String, int>{};
  final combinedFreq = <String, int>{};
  var srcTot = 0;
  var tgtTot = 0;

  for (final k in srcKeys) {
    if (k.length < 2) continue;
    srcFreq[k] = (srcFreq[k] ?? 0) + 1;
    combinedFreq[k] = (combinedFreq[k] ?? 0) + 1;
    srcTot++;
  }
  for (final k in tgtKeys) {
    if (k.length < 2) continue;
    tgtFreq[k] = (tgtFreq[k] ?? 0) + 1;
    combinedFreq[k] = (combinedFreq[k] ?? 0) + 1;
    tgtTot++;
  }
  if (srcTot == 0 || tgtTot == 0) return const [];

  // Build automatic stoplist capped at <= 20% of unique vocabulary so small
  // test passages retain their rare terms.
  final stopCap = math.min(config.stopwordCount, combinedFreq.length ~/ 5);
  final sortedCombined = combinedFreq.entries.toList()
    ..sort((a, b) {
      final c = b.value.compareTo(a.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  final legacyStopwords = {
    for (final e in sortedCombined.take(stopCap))
      if (e.value >= 3) e.key,
  };
  final explicitStopwords = {
    for (final k in combinedFreq.keys)
      if (explicit.matches(k)) k,
  };
  final sourceDfStopwords = <String>{};
  if (maxDf != null && source.passageCount > 0) {
    final df = <String, int>{};
    for (var p = 0; p < source.passageCount; p++) {
      final keys = srcKeys.sublist(source.start(p), source.end(p)).toSet();
      for (final k in keys) {
        if (k.length >= 2) df.update(k, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    for (final e in df.entries) {
      if (e.value / source.passageCount > maxDf) sourceDfStopwords.add(e.key);
    }
  }
  final stopwords = {...legacyStopwords, ...explicitStopwords, ...sourceDfStopwords};
  if (onAnchorSelection != null) {
    onAnchorSelection({
      'policy': config.toJson(),
      'source_passages': source.passageCount,
      'source_tokens_for_rarity': srcTot,
      'target_tokens_for_rarity': tgtTot,
      'legacy_excluded': legacyStopwords.toList()..sort(),
      'explicit_excluded': explicitStopwords.toList()..sort(),
      'source_df_excluded': sourceDfStopwords.toList()..sort(),
      'effective_excluded': stopwords.toList()..sort(),
    });
  }

  final conceptMap = config.useConceptBridge ? _conceptIndex() : const <String, List<String>>{};

  // Build per-passage inverted index on source: featureKey -> list of (passageIdx, tokenIdx).
  final srcPostings = <String, List<({int passage, int token})>>{};
  final srcConceptFreq = <String, int>{};
  for (var p = 0; p < source.passageCount; p++) {
    final s = source.start(p);
    final e = source.end(p);
    for (var t = s; t < e; t++) {
      final k = srcKeys[t];
      if (k.length < 2 || stopwords.contains(k)) continue;
      (srcPostings[k] ??= []).add((passage: p, token: t));
      if (config.useConceptBridge) {
        final concepts = conceptMap[k];
        if (concepts != null) {
          for (final cid in concepts) {
            final ck = 'concept:$cid';
            (srcPostings[ck] ??= []).add((passage: p, token: t));
            srcConceptFreq[ck] = (srcConceptFreq[ck] ?? 0) + 1;
          }
        }
      }
    }
  }

  // Precompute target attribution spans (TEI <quote>/<cit>/<q> + fontes).
  final tgtAttrRanges = explicitCitationRanges(target);
  final tgtConceptFreq = <String, int>{};
  if (config.useConceptBridge) {
    for (final k in tgtKeys) {
      if (k.length < 2 || stopwords.contains(k)) continue;
      final concepts = conceptMap[k];
      if (concepts != null) {
        for (final cid in concepts) {
          final ck = 'concept:$cid';
          tgtConceptFreq[ck] = (tgtConceptFreq[ck] ?? 0) + 1;
        }
      }
    }
  }

  final out = <TesseraeMatch>[];
  for (var tp = 0; tp < target.passageCount; tp++) {
    final ts = target.start(tp);
    final te = target.end(tp);
    if (te <= ts) continue;

    // Collect candidate source passages sharing rare terms or concepts.
    final pairEvidence = <int, Map<String, ({List<int> srcToks, List<int> tgtToks})>>{};

    for (var t = ts; t < te; t++) {
      final k = tgtKeys[t];
      if (k.length < 2 || stopwords.contains(k)) continue;
      final post = srcPostings[k];
      if (post != null) {
        for (final hit in post) {
          if (source.info.id == target.info.id && hit.passage == tp) continue;
          final ev = (pairEvidence[hit.passage] ??= {});
          final slot = (ev[k] ??= (srcToks: <int>[], tgtToks: <int>[]));
          if (!slot.srcToks.contains(hit.token)) slot.srcToks.add(hit.token);
          if (!slot.tgtToks.contains(t)) slot.tgtToks.add(t);
        }
      }
      if (config.useConceptBridge) {
        final concepts = conceptMap[k];
        if (concepts != null) {
          for (final cid in concepts) {
            final ck = 'concept:$cid';
            final cPost = srcPostings[ck];
            if (cPost == null) continue;
            for (final hit in cPost) {
              if (source.info.id == target.info.id && hit.passage == tp) continue;
              // Skip if this exact token pair already matched lexically.
              if (srcKeys[hit.token] == k) continue;
              final ev = (pairEvidence[hit.passage] ??= {});
              final slot = (ev[ck] ??= (srcToks: <int>[], tgtToks: <int>[]));
              if (!slot.srcToks.contains(hit.token)) slot.srcToks.add(hit.token);
              if (!slot.tgtToks.contains(t)) slot.tgtToks.add(t);
            }
          }
        }
      }
    }

    for (final entry in pairEvidence.entries) {
      final sp = entry.key;
      final ev = entry.value;
      if (ev.length < config.minSharedTerms) continue;

      final sharedLex = <String>[];
      final sharedConcepts = <String>[];
      var invFreqSum = 0.0;
      final rarityRanked = <({String key, double weight, List<int> sToks, List<int> tToks})>[];

      for (final fe in ev.entries) {
        final key = fe.key;
        final isConcept = key.startsWith('concept:');
        final fa = isConcept ? (srcConceptFreq[key] ?? 1) / srcTot : (srcFreq[key] ?? 1) / srcTot;
        final fb = isConcept ? (tgtConceptFreq[key] ?? 1) / tgtTot : (tgtFreq[key] ?? 1) / tgtTot;
        final w = (1.0 / math.max(1e-6, fa)) + (1.0 / math.max(1e-6, fb));
        // Weight concept-bridge slightly lower than exact rare lemma echo (0.75x).
        final effW = isConcept ? w * 0.75 : w;
        invFreqSum += effW;
        rarityRanked.add((
          key: key,
          weight: effW,
          sToks: fe.value.srcToks,
          tToks: fe.value.tgtToks,
        ));
        if (isConcept) {
          sharedConcepts.add(key.substring('concept:'.length));
        } else {
          sharedLex.add(key);
        }
      }

      // Compute span distance d_A and d_B between the two rarest matched terms
      // (canonical Tesserae distance denominator).
      rarityRanked.sort((a, b) => b.weight.compareTo(a.weight));
      final r1 = rarityRanked[0];
      final r2 = rarityRanked[1];
      final dA = _minSpanDistance(r1.sToks, r2.sToks);
      final dB = _minSpanDistance(r1.tToks, r2.tToks);

      final tessScore = math.log(1.0 + invFreqSum / math.max(2, dA + dB));
      final ss = source.start(sp);
      final se = source.end(sp);
      final srcText = source.text(ss, se).trim();
      final tgtText = target.text(ts, te).trim();
      final sound = config.soundWeight > 0
          ? _trigramJaccard(srcText, tgtText) * config.soundWeight
          : 0.0;
      final totalScore = tessScore + sound;

      final isAttr = isSpanAttributed(ts, te, tgtAttrRanges);
      final minLen = math.max(1, math.min(se - ss, te - ts));
      final identity = (ev.length / minLen).clamp(0.0, 1.0);

      out.add(
        TesseraeMatch(
          match: ReuseMatch(
            sourceId: source.info.id,
            targetId: target.info.id,
            sourceStart: ss,
            sourceEnd: se,
            targetStart: ts,
            targetEnd: te,
            sourceRef: source.refs[sp],
            targetRef: target.refs[tp],
            sourceText: srcText,
            targetText: tgtText,
            score: totalScore,
            identity: identity,
            tier: 'tesserae',
            alignedTokens: ev.length,
            significance: tessScore,
            isAttributed: isAttr,
          ),
          tesseraeScore: tessScore,
          soundBonus: sound,
          sharedTerms: sharedLex..sort(),
          sharedConcepts: sharedConcepts..sort(),
          sourceSpanDistance: dA,
          targetSpanDistance: dB,
        ),
      );
    }
  }

  out.sort((a, b) => ReuseMatch.byScore(a.match, b.match));
  return out.take(config.maxResults).toList();
}

int _minSpanDistance(List<int> a, List<int> b) {
  var best = 1 << 30;
  for (final x in a) {
    for (final y in b) {
      final d = (x - y).abs();
      if (d < best) best = d;
    }
  }
  return math.max(1, best == (1 << 30) ? 1 : best);
}

// ---------------------------------------------------------------------------
// Intertextual Section-by-Section Borrowing Heatmap (CSV & SVG)
// ---------------------------------------------------------------------------

/// One non-zero cell in an intertextual borrowing heatmap.
class ReuseHeatmapCell {
  const ReuseHeatmapCell({
    required this.row,
    required this.column,
    required this.matchCount,
    required this.alignedTokens,
    required this.maxScore,
  });

  final String row;
  final String column;
  final int matchCount;
  final int alignedTokens;
  final double maxScore;

  Map<String, Object?> toJson() => {
    'source_section': row,
    'target_section': column,
    'matches': matchCount,
    'aligned_tokens': alignedTokens,
    'max_score': _round4(maxScore),
  };
}

/// 2D section-by-section intertextual borrowing density matrix.
class ReuseHeatmap {
  const ReuseHeatmap({
    required this.rows,
    required this.columns,
    required this.cells,
    required this.maxCount,
  });

  final List<String> rows;
  final List<String> columns;
  final List<ReuseHeatmapCell> cells;
  final int maxCount;

  ReuseHeatmapCell? cellAt(String row, String column) {
    for (final c in cells) {
      if (c.row == row && c.column == column) return c;
    }
    return null;
  }

  String toCsv() {
    final lookup = {for (final c in cells) '${c.row}\u0000${c.column}': c.matchCount};
    final out = StringBuffer()
      ..writeln(['source_section', for (final col in columns) _csvCell(col)].join(','));
    for (final row in rows) {
      out.writeln(
        [_csvCell(row), for (final col in columns) '${lookup['$row\u0000$col'] ?? 0}'].join(','),
      );
    }
    return out.toString();
  }

  /// Renders a self-contained publication-quality SVG heatmap with tooltips.
  String toSvg({String title = 'Intertextual Reuse Heatmap'}) {
    const cellW = 44;
    const cellH = 28;
    const leftPad = 150;
    const topPad = 90;
    const rightPad = 24;
    const bottomPad = 36;
    final width = leftPad + math.max(1, columns.length) * cellW + rightPad;
    final height = topPad + math.max(1, rows.length) * cellH + bottomPad;
    final lookup = {for (final c in cells) '${c.row}\u0000${c.column}': c};

    final buf = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 $width $height" '
        'width="$width" height="$height" font-family="system-ui, sans-serif">',
      )
      ..writeln('<rect width="100%" height="100%" fill="#ffffff"/>')
      ..writeln(
        '<text x="16" y="24" font-size="14" font-weight="600" fill="#1e293b">'
        '${_xmlEscape(title)}</text>',
      );

    for (var c = 0; c < columns.length; c++) {
      final cx = leftPad + c * cellW + cellW / 2;
      final cy = topPad - 8;
      buf.writeln(
        '<text x="${cx.toStringAsFixed(1)}" y="$cy" font-size="10" fill="#334155" '
        'text-anchor="start" transform="rotate(-35 ${cx.toStringAsFixed(1)} $cy)">'
        '${_xmlEscape(columns[c])}</text>',
      );
    }

    for (var r = 0; r < rows.length; r++) {
      final ry = topPad + r * cellH;
      buf.writeln(
        '<text x="${leftPad - 8}" y="${ry + 18}" font-size="11" fill="#334155" '
        'text-anchor="end">${_xmlEscape(rows[r])}</text>',
      );
      for (var c = 0; c < columns.length; c++) {
        final cx = leftPad + c * cellW;
        final cell = lookup['${rows[r]}\u0000${columns[c]}'];
        final count = cell?.matchCount ?? 0;
        final intensity = maxCount > 0 ? (count / maxCount).clamp(0.0, 1.0) : 0.0;
        final fill = count == 0 ? '#f8fafc' : _heatColor(intensity);
        final textFill = intensity > 0.55 ? '#ffffff' : '#0f172a';
        buf.write(
          '<rect x="$cx" y="$ry" width="${cellW - 2}" height="${cellH - 2}" '
          'rx="3" fill="$fill" stroke="#e2e8f0">',
        );
        if (cell != null) {
          buf.write(
            '<title>${_xmlEscape(cell.row)} -&gt; ${_xmlEscape(cell.column)}: '
            '${cell.matchCount} matches, ${cell.alignedTokens} aligned tokens, '
            'max score ${cell.maxScore.toStringAsFixed(2)}</title>',
          );
        }
        buf.writeln('</rect>');
        if (count > 0) {
          buf.writeln(
            '<text x="${cx + (cellW - 2) / 2}" y="${ry + 18}" font-size="11" '
            'font-weight="600" fill="$textFill" text-anchor="middle">$count</text>',
          );
        }
      }
    }

    buf.writeln('</svg>');
    return buf.toString();
  }

  Map<String, Object?> toJson() => {
    'rows': rows,
    'columns': columns,
    'max_count': maxCount,
    'cells': [for (final c in cells) c.toJson()],
  };
}

String _heatColor(double t) {
  // Interpolate light amber (#fef3c7) -> deep crimson (#991b1b).
  final r = (254 + (153 - 254) * t).round().clamp(0, 255);
  final g = (243 + (27 - 243) * t).round().clamp(0, 255);
  final b = (199 + (27 - 199) * t).round().clamp(0, 255);
  return '#${r.toRadixString(16).padLeft(2, '0')}'
      '${g.toRadixString(16).padLeft(2, '0')}'
      '${b.toRadixString(16).padLeft(2, '0')}';
}

String _sectionBucket(String packId, String ref, {required bool prefixPack}) {
  final trimmed = ref.trim();
  String sec;
  final dotParts = trimmed.split('.');
  if (dotParts.length >= 3) {
    sec = '${dotParts[0]}.${dotParts[1]}';
  } else if (dotParts.length == 2) {
    sec = dotParts[0];
  } else {
    final sp = trimmed.split(RegExp(r'[\s,:]+'));
    sec = sp.isNotEmpty ? sp.first : trimmed;
  }
  return prefixPack ? '$packId:$sec' : sec;
}

/// Aggregates [matches] into a 2D `source_section x target_section` heatmap.
ReuseHeatmap buildReuseHeatmap(List<ReuseMatch> matches, {int maxAxes = 30}) {
  if (matches.isEmpty) {
    return const ReuseHeatmap(rows: [], columns: [], cells: [], maxCount: 0);
  }
  final multiSource = matches.map((m) => m.sourceId).toSet().length > 1;
  final multiTarget = matches.map((m) => m.targetId).toSet().length > 1;

  final rowSet = <String>[];
  final colSet = <String>[];
  final rowSeen = <String>{};
  final colSeen = <String>{};
  final accum = <String, ({String r, String c, int n, int tok, double maxS})>{};

  for (final m in matches) {
    final r = _sectionBucket(m.sourceId, m.sourceRef, prefixPack: multiSource);
    final c = _sectionBucket(m.targetId, m.targetRef, prefixPack: multiTarget);
    if (rowSeen.add(r)) rowSet.add(r);
    if (colSeen.add(c)) colSet.add(c);
    final key = '$r\u0000$c';
    final prev = accum[key];
    if (prev == null) {
      accum[key] = (r: r, c: c, n: 1, tok: m.alignedTokens, maxS: m.score);
    } else {
      accum[key] = (
        r: r,
        c: c,
        n: prev.n + 1,
        tok: prev.tok + m.alignedTokens,
        maxS: math.max(prev.maxS, m.score),
      );
    }
  }

  final rows = rowSet.take(maxAxes).toList();
  final cols = colSet.take(maxAxes).toList();
  final rAllow = rows.toSet();
  final cAllow = cols.toSet();

  var maxCount = 0;
  final cells = <ReuseHeatmapCell>[];
  for (final a in accum.values) {
    if (!rAllow.contains(a.r) || !cAllow.contains(a.c)) continue;
    if (a.n > maxCount) maxCount = a.n;
    cells.add(
      ReuseHeatmapCell(
        row: a.r,
        column: a.c,
        matchCount: a.n,
        alignedTokens: a.tok,
        maxScore: a.maxS,
      ),
    );
  }
  cells.sort((a, b) => b.matchCount.compareTo(a.matchCount));
  return ReuseHeatmap(rows: rows, columns: cols, cells: cells, maxCount: maxCount);
}

// ---------------------------------------------------------------------------
// Offline Gold-Standard Reuse Evaluation Harness (`folio eval-reuse`)
// ---------------------------------------------------------------------------

/// One gold-standard attested text-reuse pair for offline evaluation.
class ReuseGoldPair {
  const ReuseGoldPair({
    required this.sourceId,
    required this.sourceRef,
    required this.targetId,
    required this.targetRef,
    this.label = '',
  });

  final String sourceId;
  final String sourceRef;
  final String targetId;
  final String targetRef;
  final String label;

  Map<String, Object?> toJson() => {
    'source_id': sourceId,
    'source_ref': sourceRef,
    'target_id': targetId,
    'target_ref': targetRef,
    if (label.isNotEmpty) 'label': label,
  };
}

/// Parses gold-standard reuse pairs from JSON (`[{source_id, source_ref, target_id, target_ref}]`)
/// or CSV/TSV (`source_id,source_ref,target_id,target_ref[,label]`).
List<ReuseGoldPair> parseReuseGoldPairs(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return const [];
  if (trimmed.startsWith('[')) {
    final decoded = jsonDecode(trimmed);
    if (decoded is! List) throw const FormatException('Expected JSON array');
    final out = <ReuseGoldPair>[];
    for (final item in decoded) {
      if (item is! Map) continue;
      final m = item.cast<String, Object?>();
      final sId = (m['source_id'] as String?)?.trim() ?? '';
      final sRef = (m['source_ref'] as String?)?.trim() ?? '';
      final tId = (m['target_id'] as String?)?.trim() ?? '';
      final tRef = (m['target_ref'] as String?)?.trim() ?? '';
      if (sId.isEmpty || tId.isEmpty) continue;
      out.add(
        ReuseGoldPair(
          sourceId: sId,
          sourceRef: sRef,
          targetId: tId,
          targetRef: tRef,
          label: (m['label'] as String?)?.trim() ?? '',
        ),
      );
    }
    return out;
  }

  final out = <ReuseGoldPair>[];
  for (final rawLine in const LineSplitter().convert(trimmed)) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final sep = line.contains('\t') ? '\t' : ',';
    final parts = line.split(sep).map((s) => s.trim().replaceAll('"', '')).toList();
    if (parts.length < 4) continue;
    if (parts[0].toLowerCase() == 'source_id' && parts[2].toLowerCase() == 'target_id') continue;
    out.add(
      ReuseGoldPair(
        sourceId: parts[0],
        sourceRef: parts[1],
        targetId: parts[2],
        targetRef: parts[3],
        label: parts.length > 4 ? parts[4] : '',
      ),
    );
  }
  return out;
}

/// Offline precision/recall/F1/MRR evaluation report for text-reuse predictions.
class ReuseEvalReport {
  const ReuseEvalReport({
    required this.goldCount,
    required this.predictedCount,
    required this.truePositives,
    required this.falsePositives,
    required this.falseNegatives,
    required this.precision,
    required this.recall,
    required this.f1,
    required this.mrr,
    required this.missedGold,
    required this.falsePositiveSamples,
  });

  final int goldCount;
  final int predictedCount;
  final int truePositives;
  final int falsePositives;
  final int falseNegatives;
  final double precision;
  final double recall;
  final double f1;
  final double mrr;
  final List<ReuseGoldPair> missedGold;
  final List<ReuseMatch> falsePositiveSamples;

  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# Text Reuse Evaluation Report')
      ..writeln()
      ..writeln('| Metric | Value |')
      ..writeln('|---|---|')
      ..writeln('| Gold pairs | $goldCount |')
      ..writeln('| Predicted matches | $predictedCount |')
      ..writeln('| True positives | $truePositives |')
      ..writeln('| False positives | $falsePositives |')
      ..writeln('| False negatives | $falseNegatives |')
      ..writeln('| Precision | ${(precision * 100).toStringAsFixed(2)}% |')
      ..writeln('| Recall | ${(recall * 100).toStringAsFixed(2)}% |')
      ..writeln('| F1 | ${(f1 * 100).toStringAsFixed(2)}% |')
      ..writeln('| MRR | ${mrr.toStringAsFixed(4)} |');
    if (missedGold.isNotEmpty) {
      b
        ..writeln()
        ..writeln('## Missed Gold Pairs (${missedGold.length})');
      for (final g in missedGold.take(20)) {
        b.writeln('- `${g.sourceId}` ${g.sourceRef} → `${g.targetId}` ${g.targetRef}');
      }
    }
    return b.toString();
  }

  Map<String, Object?> toJson() => {
    'gold_count': goldCount,
    'predicted_count': predictedCount,
    'true_positives': truePositives,
    'false_positives': falsePositives,
    'false_negatives': falseNegatives,
    'precision': _round4(precision),
    'recall': _round4(recall),
    'f1': _round4(f1),
    'mrr': _round4(mrr),
    'missed_gold': [for (final g in missedGold) g.toJson()],
    'false_positive_samples': [for (final fp in falsePositiveSamples) _matchJson(fp)],
  };
}

bool _refMatches(String predRef, String goldRef) {
  final p = predRef.trim().toLowerCase();
  final g = goldRef.trim().toLowerCase();
  if (g.isEmpty) return true;
  if (p == g) return true;
  if (p.startsWith('$g.') || p.startsWith('$g ') || p.startsWith('$g,')) return true;
  if (g.startsWith('$p.') || g.startsWith('$p ') || g.startsWith('$p,')) return true;
  return false;
}

bool _pairMatches(ReuseMatch pred, ReuseGoldPair gold, {required bool directed}) {
  final forward =
      pred.sourceId == gold.sourceId &&
      pred.targetId == gold.targetId &&
      _refMatches(pred.sourceRef, gold.sourceRef) &&
      _refMatches(pred.targetRef, gold.targetRef);
  if (forward || directed) return forward;
  return pred.sourceId == gold.targetId &&
      pred.targetId == gold.sourceId &&
      _refMatches(pred.sourceRef, gold.targetRef) &&
      _refMatches(pred.targetRef, gold.sourceRef);
}

/// Evaluates ranked [predicted] reuse matches against [gold] reference pairs.
ReuseEvalReport evaluateReusePredictions(
  List<ReuseMatch> predicted,
  List<ReuseGoldPair> gold, {
  bool directed = false,
  int maxFpSamples = 20,
}) {
  final matchedGoldIdx = <int>{};
  final goldBestRank = <int, int>{};
  final fpSamples = <ReuseMatch>[];
  var tpPredictions = 0;

  for (var rank = 0; rank < predicted.length; rank++) {
    final pred = predicted[rank];
    var hitAny = false;
    for (var gi = 0; gi < gold.length; gi++) {
      if (_pairMatches(pred, gold[gi], directed: directed)) {
        hitAny = true;
        matchedGoldIdx.add(gi);
        goldBestRank.putIfAbsent(gi, () => rank + 1);
      }
    }
    if (hitAny) {
      tpPredictions++;
    } else if (fpSamples.length < maxFpSamples) {
      fpSamples.add(pred);
    }
  }

  final tp = matchedGoldIdx.length;
  final fp = predicted.length - tpPredictions;
  final fn = gold.length - tp;
  final precision = predicted.isEmpty ? 0.0 : tpPredictions / predicted.length;
  final recall = gold.isEmpty ? 0.0 : tp / gold.length;
  final f1 = (precision + recall) > 0 ? 2.0 * precision * recall / (precision + recall) : 0.0;
  final mrr = gold.isEmpty
      ? 0.0
      : goldBestRank.values.fold(0.0, (s, r) => s + (1.0 / r)) / gold.length;

  final missed = [
    for (var gi = 0; gi < gold.length; gi++)
      if (!matchedGoldIdx.contains(gi)) gold[gi],
  ];

  return ReuseEvalReport(
    goldCount: gold.length,
    predictedCount: predicted.length,
    truePositives: tp,
    falsePositives: fp,
    falseNegatives: fn,
    precision: precision,
    recall: recall,
    f1: f1,
    mrr: mrr,
    missedGold: missed,
    falsePositiveSamples: fpSamples,
  );
}
