import 'dart:typed_data';

import 'corpus_graph.dart';
import 'licence.dart';
import 'pack.dart';

/// Canonical Universal Dependencies layer names inside a CrispFolio [Pack].
const udLayers = ['lemma', 'pos', 'xpos', 'morph', 'head', 'relation', 'ner', 'ud_head_status'];

/// Parses Universal Dependencies CoNLL-U text into a [PackBuilder].
///
/// Maps `FORM` → `text`, `LEMMA` → `lemma`, `UPOS` → `pos`, `XPOS` → `xpos`,
/// `FEATS` → `morph`, `HEAD` → 0-based absolute token index in `head` (empty
/// for root), `DEPREL` → `relation`, and `NER=`/`Entity=` in `MISC` → `ner`.
/// Multi-word ranges (`1-2`) and enhanced empty nodes (`1.1`) are skipped cleanly.
PackBuilder parseConllu(String source, PackInfo info) {
  final builder = PackBuilder(info);
  final rawSentences = <({String? sentId, List<List<String>> rows})>[];
  String? currentId;
  var currentRows = <List<String>>[];

  void flushSentence() {
    if (currentRows.isEmpty) {
      currentId = null;
      return;
    }
    rawSentences.add((sentId: currentId, rows: currentRows));
    currentId = null;
    currentRows = <List<String>>[];
  }

  for (final rawLine in source.split('\n')) {
    final line = rawLine.trimRight();
    if (line.isEmpty) {
      flushSentence();
      continue;
    }
    if (line.startsWith('#')) {
      final m = _sentIdRe.firstMatch(line);
      if (m != null) currentId = m[1]!.trim();
      continue;
    }
    final cols = line.split('\t');
    if (cols.length < 2) continue;
    final id = cols[0].trim();
    // Skip multi-word token ranges (1-2) and empty enhanced nodes (1.1).
    if (id.contains('-') || id.contains('.')) continue;
    if (int.tryParse(id) == null) continue;
    currentRows.add(cols);
  }
  flushSentence();

  final allHeads = <String>[];
  var sentenceIndex = 0;
  for (final s in rawSentences) {
    sentenceIndex++;
    builder.passage(s.sentId ?? '$sentenceIndex');
    final sentStart = builder.tokenCount;
    final idToToken = <String, int>{};
    for (var i = 0; i < s.rows.length; i++) {
      idToToken[s.rows[i][0].trim()] = sentStart + i;
    }
    for (var i = 0; i < s.rows.length; i++) {
      final c = s.rows[i];
      String col(int idx) => idx < c.length && c[idx].trim() != '_' ? c[idx].trim() : '';
      final form = col(1);
      final lemma = col(2);
      final upos = col(3);
      final xpos = col(4);
      final feats = col(5);
      final headRaw = col(6);
      final deprel = col(7);
      final misc = col(9);

      final noSpace = misc.split('|').any((m) => m.trim() == 'SpaceAfter=No');
      final after = (i + 1 == s.rows.length || noSpace) ? '' : ' ';

      String ner = '';
      if (misc.isNotEmpty) {
        for (final part in misc.split('|')) {
          if (part.startsWith('NER=')) {
            ner = part.substring(4).trim();
          } else if (part.startsWith('Entity=') && ner.isEmpty) {
            ner = part.substring(7).trim();
          }
        }
      }

      final layers = <String, String>{
        if (lemma.isNotEmpty) 'lemma': lemma,
        if (upos.isNotEmpty) 'pos': upos,
        if (xpos.isNotEmpty) 'xpos': xpos,
        if (feats.isNotEmpty) 'morph': feats,
        if (deprel.isNotEmpty) 'relation': deprel,
        if (ner.isNotEmpty && ner != 'O') 'ner': ner,
      };
      final resolvedHead = headRaw == '0' || headRaw.isEmpty ? null : idToToken[headRaw];
      final validHead = resolvedHead != null && resolvedHead != sentStart + i;
      layers['ud_head_status'] = headRaw == '0' ? 'root' : (validHead ? 'head' : 'missing');
      builder.token(form, after: after, layers: layers);
      allHeads.add(validHead ? '$resolvedHead' : '');
    }
  }

  if (allHeads.any((h) => h.isNotEmpty)) {
    builder.layer('head', allHeads);
  }
  return builder;
}

final _sentIdRe = RegExp(r'^#\s*sent_id\s*=\s*(.+)$');

/// Exports [pack] (or [passages]) to lossless Universal Dependencies CoNLL-U format.
String exportConllu(Pack pack, {Iterable<int>? passages}) {
  final text = pack.layer('text')!;
  final after = pack.layer('after')!;
  final lemma = pack.layer('lemma');
  final pos = pack.layer('pos');
  final xpos = pack.layer('xpos');
  final morph = pack.layer('morph');
  final head = pack.layer('head');
  final headStatus = pack.layer('ud_head_status');
  final rel = pack.layer('relation') ?? pack.layer('deprel');
  final ner = pack.layer('ner');

  final chosen = passages ?? [for (var p = 0; p < pack.passageCount; p++) p];
  final out = StringBuffer();

  for (final p in chosen) {
    final pStart = pack.start(p), pEnd = pack.end(p);
    if (pStart >= pEnd) continue;
    out.writeln('# sent_id = ${pack.refs[p]}');
    out.writeln('# text = ${pack.passageText(p)}');
    for (var t = pStart; t < pEnd; t++) {
      final localId = t - pStart + 1;
      String val(Layer? l) {
        final v = l?.value(t).trim() ?? '';
        return v.isEmpty ? '_' : v;
      }

      var headStr = '_';
      if (headStatus?.value(t) == 'root') {
        headStr = '0';
      } else if (headStatus?.value(t) != 'missing' && head != null) {
        final raw = head.value(t).trim();
        if (raw.isEmpty) {
          headStr = rel?.value(t).trim() == 'root' ? '0' : '_';
        } else {
          final absHead = int.tryParse(raw);
          if (absHead != null && absHead >= pStart && absHead < pEnd && absHead != t) {
            headStr = '${absHead - pStart + 1}';
          } else {
            headStr = '_';
          }
        }
      } else if (headStatus == null && rel?.value(t).trim() == 'root') {
        headStr = '0';
      }

      final miscParts = <String>[];
      if (t + 1 < pEnd && after.value(t).isEmpty) miscParts.add('SpaceAfter=No');
      final nerVal = ner?.value(t).trim() ?? '';
      if (nerVal.isNotEmpty) miscParts.add('NER=$nerVal');
      final misc = miscParts.isEmpty ? '_' : miscParts.join('|');

      out.writeln(
        '$localId\t${text.value(t)}\t${val(lemma)}\t${val(pos)}\t${val(xpos)}\t'
        '${val(morph)}\t$headStr\t${val(rel)}\t_\t$misc',
      );
    }
    out.writeln();
  }
  return out.toString();
}

/// Applies Universal Dependencies annotations from a CoNLL-U document onto an
/// existing [pack], preserving its passages, text, apparatus, and TEI annotations.
///
/// Tokens are aligned sequentially within each sentence (or across the whole
/// pack when sentence boundaries match token counts). Records optional [provenance].
PackBuilder applyConlluAnnotations(Pack pack, String conllu, {String? provenance}) {
  final parsed = Pack.open(parseConllu(conllu, pack.info).build());
  final builder = PackBuilder.from(pack);
  final n = pack.tokenCount;

  if (parsed.tokenCount != n) {
    throw FormatException(
      'CoNLL-U token count (${parsed.tokenCount}) does not match pack token count ($n)',
    );
  }

  for (final name in udLayers) {
    final src = parsed.layer(name);
    if (src == null) continue;
    builder.layer(name, [for (var t = 0; t < n; t++) src.value(t)]);
  }
  if (provenance != null && provenance.trim().isNotEmpty) {
    builder.annotations.add(Annotation('nlp-provenance', 0, n, {'backend': provenance.trim()}));
  }
  return builder;
}

/// Exports [pack] as linguistically annotated TEI XML (`<w lemma="..." pos="..." msd="..." ana="...">`).
String exportTeiLing(Pack pack, {Iterable<int>? passages}) {
  final text = pack.layer('text')!;
  final after = pack.layer('after')!;
  final lemma = pack.layer('lemma');
  final pos = pack.layer('pos');
  final morph = pack.layer('morph');
  final rel = pack.layer('relation') ?? pack.layer('deprel');
  final head = pack.layer('head');
  final ner = pack.layer('ner');

  String esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  final chosen = passages ?? [for (var p = 0; p < pack.passageCount; p++) p];
  final out = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<TEI xmlns="http://www.tei-c.org/ns/1.0">')
    ..writeln('  <teiHeader>')
    ..writeln('    <fileDesc>')
    ..writeln('      <titleStmt><title>${esc(pack.info.title)}</title></titleStmt>')
    ..writeln('      <publicationStmt><p>${esc(pack.info.licence.id)}</p></publicationStmt>')
    ..writeln('      <sourceDesc><p>${esc(pack.info.attribution)}</p></sourceDesc>')
    ..writeln('    </fileDesc>')
    ..writeln('  </teiHeader>')
    ..writeln('  <text xml:lang="${esc(pack.info.language)}">')
    ..writeln('    <body>');

  for (final p in chosen) {
    final pStart = pack.start(p), pEnd = pack.end(p);
    out.write('      <ab n="${esc(pack.refs[p])}">');
    final lead = pack.lead(p);
    if (lead.isNotEmpty) out.write(esc(lead));
    for (var t = pStart; t < pEnd; t++) {
      final attrs = StringBuffer(' xml:id="t$t"');
      final l = lemma?.value(t).trim() ?? '';
      final u = pos?.value(t).trim() ?? '';
      final m = morph?.value(t).trim() ?? '';
      final r = rel?.value(t).trim() ?? '';
      final h = head?.value(t).trim() ?? '';
      final e = ner?.value(t).trim() ?? '';
      if (l.isNotEmpty) attrs.write(' lemma="${esc(l)}"');
      if (u.isNotEmpty) attrs.write(' pos="${esc(u)}"');
      if (m.isNotEmpty) attrs.write(' msd="${esc(m)}"');
      if (r.isNotEmpty) attrs.write(' ana="#$r"');
      if (h.isNotEmpty) attrs.write(' corresp="#t$h"');
      if (e.isNotEmpty) attrs.write(' type="${esc(e)}"');
      out.write('<w$attrs>${esc(text.value(t))}</w>');
      final aft = after.value(t);
      if (aft.isNotEmpty) out.write(esc(aft));
    }
    out.writeln('</ab>');
  }

  out
    ..writeln('    </body>')
    ..writeln('  </text>')
    ..writeln('</TEI>');
  return out.toString();
}

/// Snapshot of Universal Dependencies fields at one token inside a [Pack].
typedef UdTokenAnnotation = ({
  int token,
  String text,
  String lemma,
  String pos,
  String xpos,
  String morph,
  int? head,
  String relation,
  String ner,
});

/// Reads the Universal Dependencies fields of token [tokenIndex] in [pack].
UdTokenAnnotation udTokenAt(Pack pack, int tokenIndex) {
  if (tokenIndex < 0 || tokenIndex >= pack.tokenCount) {
    throw RangeError.range(tokenIndex, 0, pack.tokenCount - 1, 'tokenIndex');
  }
  String val(String name) => pack.layer(name)?.value(tokenIndex).trim() ?? '';
  final rel = val('relation').isNotEmpty ? val('relation') : val('deprel');
  final rawHead = val('head');
  return (
    token: tokenIndex,
    text: pack.layer('text')?.value(tokenIndex) ?? '',
    lemma: val('lemma'),
    pos: val('pos'),
    xpos: val('xpos'),
    morph: val('morph'),
    head: rawHead.isEmpty ? null : int.tryParse(rawHead),
    relation: rel,
    ner: val('ner'),
  );
}

/// Applies an editorial Universal Dependencies correction to a single token
/// [tokenIndex] in [pack], returning an updated [PackBuilder] that preserves
/// all passages, other tokens, apparatus, and TEI annotations (DH-23 / DH-07).
///
/// Pass a negative [head] (e.g. `-1`) to mark the token as sentence root
/// (empty `head` layer value); pass `null` to keep the existing head unchanged.
PackBuilder correctTokenAnnotation(
  Pack pack,
  int tokenIndex, {
  String? lemma,
  String? pos,
  String? xpos,
  String? morph,
  int? head,
  String? relation,
  String? ner,
  String provenance = 'manual-correction',
}) {
  final n = pack.tokenCount;
  if (tokenIndex < 0 || tokenIndex >= n) {
    throw RangeError.range(tokenIndex, 0, n - 1, 'tokenIndex');
  }
  if (head != null && head >= n) {
    throw RangeError.range(head, -1, n - 1, 'head');
  }

  final builder = PackBuilder.from(pack);

  void patchLayer(String name, String value) {
    final existing = pack.layer(name);
    final vals = [for (var t = 0; t < n; t++) existing?.value(t) ?? ''];
    vals[tokenIndex] = value.trim();
    builder.layer(name, vals);
  }

  if (lemma != null) patchLayer('lemma', lemma);
  if (pos != null) patchLayer('pos', pos);
  if (xpos != null) patchLayer('xpos', xpos);
  if (morph != null) patchLayer('morph', morph);
  if (head != null) {
    patchLayer('head', head < 0 ? '' : '$head');
    if (pack.layer('ud_head_status') != null) {
      patchLayer('ud_head_status', head < 0 ? 'root' : 'head');
    }
  }
  if (relation != null) patchLayer('relation', relation);
  if (ner != null) patchLayer('ner', ner);

  if (provenance.trim().isNotEmpty) {
    builder.annotations.add(
      Annotation('nlp-provenance', tokenIndex, tokenIndex + 1, {
        'backend': provenance.trim(),
        'corrected': 'true',
      }),
    );
  }
  return builder;
}

// ---------------------------------------------------------------------------
// Universal Dependencies / CoNLL-U Treebank Evaluator (DH-33 / DH-07 harness)
// ---------------------------------------------------------------------------

/// One token-level disagreement discovered by [evaluateUdPacks].
typedef UdEvalMismatch = ({
  int token,
  String ref,
  String form,
  String field,
  String gold,
  String predicted,
});

/// Precision / recall / F1 breakdown for a single UPOS or dependency relation.
typedef UdLabelStats = ({
  String label,
  int goldCount,
  int predictedCount,
  int correct,
  double precision,
  double recall,
  double f1,
});

/// CoNLL-2018-style evaluation report comparing predicted UD layers against
/// a held-out gold treebank (`DH-33` / `DH-07` qualification harness).
class UdEvalReport {
  const UdEvalReport({
    required this.evaluatedTokens,
    required this.goldTokens,
    required this.predictedTokens,
    required this.uposAccuracy,
    required this.xposAccuracy,
    required this.featsAccuracy,
    required this.lemmaAccuracy,
    required this.allTagsAccuracy,
    required this.uas,
    required this.las,
    required this.uposScored,
    required this.xposScored,
    required this.featsScored,
    required this.lemmaScored,
    required this.syntaxScored,
    required this.perDeprel,
    required this.uposConfusions,
    required this.mismatches,
    required this.lasScored,
    required this.alignmentMode,
    required this.textMatches,
    required this.goldSentences,
    required this.predictedSentences,
    required this.alignedSentences,
    required this.morphGoldFeatures,
    required this.morphPredictedFeatures,
    required this.morphCorrectFeatures,
  });

  final int lasScored;
  final String alignmentMode;
  final bool textMatches;
  final int goldSentences;
  final int predictedSentences;
  final int alignedSentences;
  final int morphGoldFeatures;
  final int morphPredictedFeatures;
  final int morphCorrectFeatures;

  double? get morphF1 => morphGoldFeatures + morphPredictedFeatures == 0
      ? null
      : 2 * morphCorrectFeatures / (morphGoldFeatures + morphPredictedFeatures);

  final int evaluatedTokens;
  final int goldTokens;
  final int predictedTokens;
  final double uposAccuracy;
  final double xposAccuracy;
  final double featsAccuracy;
  final double lemmaAccuracy;
  final double allTagsAccuracy;
  final double uas;
  final double las;
  final int uposScored;
  final int xposScored;
  final int featsScored;
  final int lemmaScored;
  final int syntaxScored;
  final List<UdLabelStats> perDeprel;

  /// Top `gold -> predicted` UPOS confusion pairs sorted by frequency.
  final List<({String gold, String predicted, int count})> uposConfusions;
  final List<UdEvalMismatch> mismatches;

  static double _pct(double v) => double.parse((v * 100.0).toStringAsFixed(2));
  static double? _scoredPct(double v, int count) => count == 0 ? null : _pct(v);
  static double? _coverage(int n, int d) => d == 0 ? null : _pct(n / d);
  static String _metric(double v, int n) => n == 0 ? 'unavailable' : _pct(v).toStringAsFixed(2);

  Map<String, Object?> toJson() => {
    'evaluated_tokens': evaluatedTokens,
    'gold_tokens': goldTokens,
    'predicted_tokens': predictedTokens,
    'alignment': {
      'mode': alignmentMode,
      'text_matches': textMatches,
      'aligned_tokens': evaluatedTokens,
      'gold_token_coverage_pct': _coverage(evaluatedTokens, goldTokens),
      'predicted_token_coverage_pct': _coverage(evaluatedTokens, predictedTokens),
      'tokenization_f1_pct': _coverage(2 * evaluatedTokens, goldTokens + predictedTokens),
      'gold_sentences': goldSentences,
      'predicted_sentences': predictedSentences,
      'aligned_sentences': alignedSentences,
      'sentence_f1_pct': _coverage(2 * alignedSentences, goldSentences + predictedSentences),
    },
    'metrics_pct': {
      'upos': _scoredPct(uposAccuracy, uposScored),
      'xpos': _scoredPct(xposAccuracy, xposScored),
      'feats': _scoredPct(featsAccuracy, featsScored),
      'lemma': _scoredPct(lemmaAccuracy, lemmaScored),
      'all_tags': _scoredPct(allTagsAccuracy, uposScored),
      'uas': _scoredPct(uas, syntaxScored),
      'las': _scoredPct(las, lasScored),
      'morph_f1': morphF1 == null ? null : _pct(morphF1!),
    },
    'scored_counts': {
      'upos': uposScored,
      'xpos': xposScored,
      'feats': featsScored,
      'lemma': lemmaScored,
      'syntax': syntaxScored,
      'uas': syntaxScored,
      'las': lasScored,
      'all_tags': uposScored,
      'morph_gold_features': morphGoldFeatures,
      'morph_predicted_features': morphPredictedFeatures,
      'morph_correct_features': morphCorrectFeatures,
    },
    'per_deprel': [
      for (final d in perDeprel)
        {
          'label': d.label,
          'gold': d.goldCount,
          'predicted': d.predictedCount,
          'correct': d.correct,
          'precision_pct': _pct(d.precision),
          'recall_pct': _pct(d.recall),
          'f1_pct': _pct(d.f1),
        },
    ],
    'upos_confusions': [
      for (final c in uposConfusions) {'gold': c.gold, 'predicted': c.predicted, 'count': c.count},
    ],
    'mismatches': [
      for (final m in mismatches)
        {
          'token': m.token,
          'ref': m.ref,
          'form': m.form,
          'field': m.field,
          'gold': m.gold,
          'predicted': m.predicted,
        },
    ],
  };

  String toMarkdown() {
    final out = StringBuffer()
      ..writeln(
        'Alignment: $alignmentMode; $evaluatedTokens/$goldTokens gold tokens '
        'and $evaluatedTokens/$predictedTokens predicted tokens; '
        '$alignedSentences/$goldSentences gold sentences; text matches: $textMatches.',
      )
      ..writeln()
      ..writeln('| Metric | Accuracy (%) | Scored tokens |')
      ..writeln('|---|---:|---:|')
      ..writeln('| UPOS | ${_metric(uposAccuracy, uposScored)} | $uposScored |')
      ..writeln('| XPOS | ${_metric(xposAccuracy, xposScored)} | $xposScored |')
      ..writeln('| UFeats | ${_metric(featsAccuracy, featsScored)} | $featsScored |')
      ..writeln('| Lemma | ${_metric(lemmaAccuracy, lemmaScored)} | $lemmaScored |')
      ..writeln('| AllTags | ${_metric(allTagsAccuracy, uposScored)} | $uposScored |')
      ..writeln('| UAS | ${_metric(uas, syntaxScored)} | $syntaxScored |')
      ..writeln('| LAS | ${_metric(las, lasScored)} | $lasScored |');
    out.writeln(
      'Morphology micro-F1: ${morphF1 == null ? 'unavailable' : _pct(morphF1!)}% '
      '($morphCorrectFeatures correct / $morphGoldFeatures gold / $morphPredictedFeatures predicted features).',
    );
    if (perDeprel.isNotEmpty) {
      out
        ..writeln()
        ..writeln('| DEPREL | Gold | Pred | Correct | F1 (%) |')
        ..writeln('|---|---:|---:|---:|---:|');
      for (final d in perDeprel.take(15)) {
        out.writeln(
          '| ${d.label} | ${d.goldCount} | ${d.predictedCount} | ${d.correct} | '
          '${_pct(d.f1).toStringAsFixed(2)} |',
        );
      }
    }
    return out.toString();
  }
}

String _normFeats(String raw) {
  final t = raw.trim();
  if (t.isEmpty || t == '_') return '';
  final parts = t.split('|').map((s) => s.trim()).where((s) => s.isNotEmpty).toList()..sort();
  return parts.join('|');
}

String _baseDeprel(String raw) {
  final t = raw.trim();
  if (t.isEmpty || t == '_') return '';
  final colon = t.indexOf(':');
  return (colon < 0 ? t : t.substring(0, colon)).toLowerCase();
}

/// Evaluates Universal Dependencies predictions in [predicted] against a held-out
/// gold-annotated [gold] pack. Pretokenized evaluation requires the same
/// sentence boundaries and token forms; never score only a matching prefix.
UdEvalReport evaluateUdPacks(
  Pack predicted,
  Pack gold, {
  int maxMismatches = 50,
  bool rawText = false,
}) {
  if (gold.tokenCount == 0 || predicted.tokenCount == 0) {
    throw const FormatException('UD evaluation requires nonempty inputs');
  }
  final goldText = gold.layer('text')!;
  final predictedText = predicted.layer('text')!;
  final aligned = <int, int>{};
  var textMatches = true;
  var alignedSentences = 0;
  if (rawText) {
    // Compare concatenated basic token forms, then align exact character
    // ranges. No grammar score is reported for different character streams.
    // Multiword-token surface ranges are not retained in packs; this is not
    // the official CoNLL-2018 MWT alignment algorithm.
    final gSpans = <(int, int)>[];
    final pSpans = <(int, int)>[];
    String ranges(Pack pack, Layer layer, List<(int, int)> spans) {
      final buffer = StringBuffer();
      var offset = 0;
      for (var t = 0; t < pack.tokenCount; t++) {
        final form = layer.value(t);
        spans.add((offset, offset + form.length));
        offset += form.length;
        buffer.write(form);
      }
      return buffer.toString();
    }

    textMatches = ranges(gold, goldText, gSpans) == ranges(predicted, predictedText, pSpans);
    if (textMatches) {
      final predictedBySpan = {for (final (i, span) in pSpans.indexed) span: i};
      for (final (i, span) in gSpans.indexed) {
        if (predictedBySpan[span] case final int p) aligned[i] = p;
      }
      Set<(int, int)> boundaries(Pack pack, List<(int, int)> spans) => {
        for (var i = 0; i < pack.passageCount; i++)
          if (pack.start(i) < pack.end(i)) (spans[pack.start(i)].$1, spans[pack.end(i) - 1].$2),
      };
      alignedSentences = boundaries(
        gold,
        gSpans,
      ).intersection(boundaries(predicted, pSpans)).length;
    }
  } else {
    final sentences = gold.passageCount < predicted.passageCount
        ? gold.passageCount
        : predicted.passageCount;
    for (var p = 0; p < sentences; p++) {
      final gs = gold.start(p), ps = predicted.start(p);
      final gn = gold.end(p) - gs, pn = predicted.end(p) - ps;
      final common = gn < pn ? gn : pn;
      for (var t = 0; t < common; t++) {
        final g = goldText.value(gs + t);
        final v = predictedText.value(ps + t);
        if (g != v) {
          throw FormatException(
            'UD alignment mismatch at sentence ${p + 1} (${gold.refs[p]}), '
            'token ${t + 1}: expected "$g", observed "$v"',
          );
        }
      }
      if (gn != pn) {
        throw FormatException(
          'UD alignment mismatch at sentence ${p + 1} (${gold.refs[p]}), '
          'token ${common + 1}: gold has $gn tokens, prediction has $pn',
        );
      }
    }
    if (gold.passageCount != predicted.passageCount) {
      throw FormatException(
        'UD alignment mismatch at sentence ${sentences + 1}: '
        'gold has ${gold.passageCount} sentences, prediction has ${predicted.passageCount}',
      );
    }
    if (gold.tokenCount == 0 || predicted.tokenCount != gold.tokenCount) {
      throw const FormatException('UD evaluation requires nonempty aligned sentence tokens');
    }
    alignedSentences = gold.passageCount;
    for (var t = 0; t < gold.tokenCount; t++) {
      aligned[t] = t;
    }
  }
  final n = aligned.length;
  var uposScored = 0, uposOk = 0;
  var xposScored = 0, xposOk = 0;
  var featsScored = 0, featsOk = 0;
  var lemmaScored = 0, lemmaOk = 0;
  var allTagsOk = 0;
  var syntaxScored = 0, lasScored = 0, uasOk = 0, lasOk = 0;
  var morphGold = 0, morphPred = 0, morphCorrect = 0;

  final deprelGold = <String, int>{};
  final deprelPred = <String, int>{};
  final deprelOk = <String, int>{};
  final confusions = <String, int>{};
  final mismatches = <UdEvalMismatch>[];

  void addMismatch(int t, String ref, String form, String field, String g, String p) {
    if (mismatches.length >= maxMismatches) return;
    mismatches.add((token: t, ref: ref, form: form, field: field, gold: g, predicted: p));
  }

  bool knownHead(Pack pack, int t, UdTokenAnnotation annotation) {
    final status = pack.layer('ud_head_status')?.value(t);
    if (status != null && status.isNotEmpty) {
      return status == 'root' || (status == 'head' && annotation.head != null);
    }
    // Older packs stored both root and missing HEAD as empty. Only an
    // explicit root relation is sufficient evidence of a legacy root.
    return annotation.head != null || _baseDeprel(annotation.relation) == 'root';
  }

  for (final entry in aligned.entries) {
    final t = entry.key, pt = entry.value;
    final g = udTokenAt(gold, t);
    final p = udTokenAt(predicted, pt);
    final ref = gold.passageCount == 0 ? '$t' : gold.refs[gold.passageOf(t)];

    final gPos = g.pos.trim().toUpperCase();
    final pPos = p.pos.trim().toUpperCase();
    var posMatch = true;
    if (gPos.isNotEmpty) {
      uposScored++;
      posMatch = gPos == pPos;
      if (posMatch) {
        uposOk++;
      } else {
        final key = '$gPos\u0000${pPos.isEmpty ? '_' : pPos}';
        confusions[key] = (confusions[key] ?? 0) + 1;
        addMismatch(t, ref, g.text, 'upos', gPos, pPos);
      }
    }

    final gXpos = g.xpos.trim();
    final pXpos = p.xpos.trim();
    var xposMatch = true;
    if (gXpos.isNotEmpty) {
      xposScored++;
      xposMatch = gXpos == pXpos;
      if (xposMatch) {
        xposOk++;
      } else {
        addMismatch(t, ref, g.text, 'xpos', gXpos, pXpos);
      }
    }

    final gFeats = _normFeats(g.morph);
    final pFeats = _normFeats(p.morph);
    if (gold.layer('morph') != null) {
      final gf = gFeats.isEmpty ? <String>{} : gFeats.split('|').toSet();
      final pf = pFeats.isEmpty ? <String>{} : pFeats.split('|').toSet();
      morphGold += gf.length;
      morphPred += pf.length;
      morphCorrect += gf.intersection(pf).length;
    }
    var featsMatch = true;
    if (gFeats.isNotEmpty) {
      featsScored++;
      featsMatch = gFeats == pFeats;
      if (featsMatch) {
        featsOk++;
      } else {
        addMismatch(t, ref, g.text, 'feats', gFeats, pFeats);
      }
    }

    if (gPos.isNotEmpty && posMatch && xposMatch && featsMatch) {
      allTagsOk++;
    }

    final gLemma = g.lemma.trim();
    final pLemma = p.lemma.trim();
    if (gLemma.isNotEmpty) {
      lemmaScored++;
      if (gLemma == pLemma) {
        lemmaOk++;
      } else {
        addMismatch(t, ref, g.text, 'lemma', g.lemma, p.lemma);
      }
    }

    final gRel = _baseDeprel(g.relation);
    final pRel = _baseDeprel(p.relation);
    if (knownHead(gold, t, g)) {
      syntaxScored++;
      if (gRel.isNotEmpty) {
        lasScored++;
        deprelGold[gRel] = (deprelGold[gRel] ?? 0) + 1;
        if (pRel.isNotEmpty) deprelPred[pRel] = (deprelPred[pRel] ?? 0) + 1;
      }
      final headMatch =
          knownHead(predicted, pt, p) &&
          (g.head == null
              ? p.head == null
              : aligned.containsKey(g.head) && aligned[g.head] == p.head);
      if (headMatch) {
        uasOk++;
        if (gRel.isNotEmpty && gRel == pRel) {
          lasOk++;
          if (gRel.isNotEmpty) deprelOk[gRel] = (deprelOk[gRel] ?? 0) + 1;
        } else if (gRel.isNotEmpty) {
          addMismatch(t, ref, g.text, 'deprel', gRel, pRel);
        }
      } else {
        addMismatch(
          t,
          ref,
          g.text,
          'head',
          '${g.head ?? 'root'}',
          knownHead(predicted, pt, p) ? '${p.head ?? 'root'}' : 'missing',
        );
      }
    }
  }

  double ratio(int num, int den) => den == 0 ? 0.0 : num / den;

  final labels = {...deprelGold.keys, ...deprelPred.keys}.toList()..sort();
  final perDeprel = <UdLabelStats>[
    for (final lbl in labels)
      () {
        final gc = deprelGold[lbl] ?? 0;
        final pc = deprelPred[lbl] ?? 0;
        final ok = deprelOk[lbl] ?? 0;
        final prec = ratio(ok, pc);
        final rec = ratio(ok, gc);
        final f1 = (prec + rec) == 0 ? 0.0 : (2 * prec * rec) / (prec + rec);
        return (
          label: lbl,
          goldCount: gc,
          predictedCount: pc,
          correct: ok,
          precision: prec,
          recall: rec,
          f1: f1,
        );
      }(),
  ]..sort((a, b) => b.goldCount.compareTo(a.goldCount));

  final confList = [
    for (final e in confusions.entries)
      () {
        final parts = e.key.split('\u0000');
        return (gold: parts[0], predicted: parts[1], count: e.value);
      }(),
  ]..sort((a, b) => b.count.compareTo(a.count));

  return UdEvalReport(
    evaluatedTokens: n,
    goldTokens: gold.tokenCount,
    predictedTokens: predicted.tokenCount,
    uposAccuracy: ratio(uposOk, uposScored),
    xposAccuracy: ratio(xposOk, xposScored),
    featsAccuracy: ratio(featsOk, featsScored),
    lemmaAccuracy: ratio(lemmaOk, lemmaScored),
    allTagsAccuracy: ratio(allTagsOk, uposScored),
    uas: ratio(uasOk, syntaxScored),
    las: ratio(lasOk, lasScored),
    uposScored: uposScored,
    xposScored: xposScored,
    featsScored: featsScored,
    lemmaScored: lemmaScored,
    syntaxScored: syntaxScored,
    lasScored: lasScored,
    alignmentMode: rawText ? 'raw_text' : 'pretokenized',
    textMatches: textMatches,
    goldSentences: gold.passageCount,
    predictedSentences: predicted.passageCount,
    alignedSentences: alignedSentences,
    morphGoldFeatures: morphGold,
    morphPredictedFeatures: morphPred,
    morphCorrectFeatures: morphCorrect,
    perDeprel: perDeprel,
    uposConfusions: confList.take(20).toList(),
    mismatches: mismatches,
  );
}

/// Evaluates raw CoNLL-U text [predictedConllu] directly against [goldConllu].
UdEvalReport evaluateConllu(
  String predictedConllu,
  String goldConllu, {
  String language = 'und',
  int maxMismatches = 50,
  bool rawText = false,
}) {
  final info = PackInfo(
    id: 'eval.tmp',
    title: 'UD Eval',
    language: language,
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Evaluation',
    source: 'memory',
  );
  final predPack = Pack.open(parseConllu(predictedConllu, info).build());
  final goldPack = Pack.open(parseConllu(goldConllu, info).build());
  return evaluateUdPacks(predPack, goldPack, maxMismatches: maxMismatches, rawText: rawText);
}

/// Builds a non-destructive stand-off `.folio-layer` [GraphOverlay] binary from
/// Universal Dependencies CoNLL-U output aligned to [base], leaving [base.bytes]
/// untouched and preserving separate overlay attribution and licence (DH-41).
Uint8List buildNlpGraphOverlay(
  Pack base,
  String conllu, {
  required String overlayId,
  String? title,
  String? backend,
  Licence? licence,
  String? attribution,
  String? source,
}) {
  final cleanId = overlayId.trim();
  if (cleanId.isEmpty) {
    throw const FormatException('overlayId must not be empty');
  }
  final overlayInfo = PackInfo(
    id: cleanId,
    title: (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : '${base.info.title} (${backend ?? cleanId} NLP overlay)',
    language: base.info.language,
    licence: licence ?? Licence.parse('CC0-1.0'),
    attribution: (attribution != null && attribution.trim().isNotEmpty)
        ? attribution.trim()
        : 'Automated UD annotation via ${backend ?? cleanId}',
    source: (source != null && source.trim().isNotEmpty) ? source.trim() : (backend ?? cleanId),
  );
  final parsed = Pack.open(parseConllu(conllu, overlayInfo).build());
  final n = base.tokenCount;
  if (parsed.tokenCount != n) {
    throw FormatException(
      'CoNLL-U token count (${parsed.tokenCount}) does not match base pack token count ($n)',
    );
  }

  final builder = GraphOverlayBuilder(info: overlayInfo, baseId: base.info.id, tokenCount: n);
  for (final name in const ['lemma', 'pos', 'xpos', 'morph', 'relation', 'ner']) {
    final layer = parsed.layer(name);
    if (layer == null) continue;
    for (var t = 0; t < n; t++) {
      final v = layer.value(t).trim();
      if (v.isNotEmpty) {
        builder.graph.setNodeFeature(name, t, v, description: 'UD $name (${backend ?? cleanId})');
      }
    }
  }
  final headLayer = parsed.layer('head');
  final relLayer = parsed.layer('relation');
  if (headLayer != null) {
    for (var t = 0; t < n; t++) {
      final rawHead = headLayer.value(t).trim();
      if (rawHead.isEmpty) continue;
      final headTok = int.tryParse(rawHead);
      if (headTok == null || headTok < 0 || headTok >= n || headTok == t) continue;
      final rel = relLayer?.value(t).trim();
      final relVal = (rel != null && rel.isNotEmpty) ? rel : null;
      builder.graph.addEdge(
        'dep',
        t,
        headTok,
        value: relVal,
        description: 'UD dependency edge (${backend ?? cleanId})',
      );
      builder.graph.addEdge(
        'head',
        t,
        headTok,
        value: relVal,
        description: 'UD dependency head (${backend ?? cleanId})',
      );
    }
  }
  return builder.build();
}

/// One token-level disagreement between two NLP annotation sets (DH-41).
typedef NlpDisagreement = ({
  int token,
  String ref,
  String form,
  String field,
  String aValue,
  String bValue,
});

/// Inter-tagger agreement report comparing UPOS, lemma, morphology, UAS, and LAS
/// across two UD-annotated packs or a base pack vs a stand-off `.folio-layer` overlay.
class NlpAgreementReport {
  const NlpAgreementReport({
    required this.sourceA,
    required this.sourceB,
    required this.tokenCount,
    required this.uposEvaluated,
    required this.uposAgree,
    required this.lemmaEvaluated,
    required this.lemmaAgree,
    required this.morphEvaluated,
    required this.morphAgree,
    required this.syntaxEvaluated,
    required this.uasAgree,
    required this.lasAgree,
    required this.disagreements,
  });

  final String sourceA;
  final String sourceB;
  final int tokenCount;
  final int uposEvaluated;
  final int uposAgree;
  final int lemmaEvaluated;
  final int lemmaAgree;
  final int morphEvaluated;
  final int morphAgree;
  final int syntaxEvaluated;
  final int uasAgree;
  final int lasAgree;
  final List<NlpDisagreement> disagreements;

  double get uposAgreement => uposEvaluated == 0 ? 0.0 : (uposAgree * 100.0) / uposEvaluated;
  double get lemmaAgreement => lemmaEvaluated == 0 ? 0.0 : (lemmaAgree * 100.0) / lemmaEvaluated;
  double get morphAgreement => morphEvaluated == 0 ? 0.0 : (morphAgree * 100.0) / morphEvaluated;
  double get uas => syntaxEvaluated == 0 ? 0.0 : (uasAgree * 100.0) / syntaxEvaluated;
  double get las => syntaxEvaluated == 0 ? 0.0 : (lasAgree * 100.0) / syntaxEvaluated;

  Map<String, Object?> toJson() => {
    'source_a': sourceA,
    'source_b': sourceB,
    'tokens': tokenCount,
    'upos_evaluated': uposEvaluated,
    'upos_agreement': double.parse(uposAgreement.toStringAsFixed(2)),
    'lemma_evaluated': lemmaEvaluated,
    'lemma_agreement': double.parse(lemmaAgreement.toStringAsFixed(2)),
    'morph_evaluated': morphEvaluated,
    'morph_agreement': double.parse(morphAgreement.toStringAsFixed(2)),
    'syntax_evaluated': syntaxEvaluated,
    'uas': double.parse(uas.toStringAsFixed(2)),
    'las': double.parse(las.toStringAsFixed(2)),
    'disagreements': [
      for (final d in disagreements)
        {
          'token': d.token,
          'ref': d.ref,
          'form': d.form,
          'field': d.field,
          'a': d.aValue,
          'b': d.bValue,
        },
    ],
  };
}

NlpAgreementReport _compareUdStreams({
  required Pack referencePack,
  required String sourceA,
  required String sourceB,
  required String Function(int t, String field) getA,
  required String Function(int t, String field) getB,
  required int? Function(int t) headA,
  required int? Function(int t) headB,
  int maxDisagreements = 50,
}) {
  final n = referencePack.tokenCount;
  var uposEval = 0, uposOk = 0;
  var lemmaEval = 0, lemmaOk = 0;
  var morphEval = 0, morphOk = 0;
  var synEval = 0, uasOk = 0, lasOk = 0;
  final diffs = <NlpDisagreement>[];

  void recordDiff(int t, String field, String aVal, String bVal) {
    if (diffs.length >= maxDisagreements) return;
    final ref = referencePack.passageCount > 0
        ? referencePack.refs[referencePack.passageOf(t)]
        : '$t';
    diffs.add((
      token: t,
      ref: ref,
      form: referencePack.layer('text')?.value(t) ?? '',
      field: field,
      aValue: aVal,
      bValue: bVal,
    ));
  }

  for (var t = 0; t < n; t++) {
    final pA = getA(t, 'pos');
    final pB = getB(t, 'pos');
    if (pA.isNotEmpty || pB.isNotEmpty) {
      uposEval++;
      if (pA.toUpperCase() == pB.toUpperCase()) {
        uposOk++;
      } else {
        recordDiff(t, 'pos', pA, pB);
      }
    }

    final lA = getA(t, 'lemma');
    final lB = getB(t, 'lemma');
    if (lA.isNotEmpty || lB.isNotEmpty) {
      lemmaEval++;
      if (lA == lB) {
        lemmaOk++;
      } else {
        recordDiff(t, 'lemma', lA, lB);
      }
    }

    final mA = getA(t, 'morph');
    final mB = getB(t, 'morph');
    if (mA.isNotEmpty || mB.isNotEmpty) {
      morphEval++;
      if (mA == mB) {
        morphOk++;
      } else {
        recordDiff(t, 'morph', mA, mB);
      }
    }

    final hA = headA(t);
    final hB = headB(t);
    final rA = getA(t, 'relation');
    final rB = getB(t, 'relation');
    if (hA != null || hB != null || rA.isNotEmpty || rB.isNotEmpty) {
      synEval++;
      final headMatch = hA == hB;
      if (headMatch) uasOk++;
      if (headMatch && rA == rB) {
        lasOk++;
      } else {
        recordDiff(t, 'syntax', '${hA ?? 'root'}:$rA', '${hB ?? 'root'}:$rB');
      }
    }
  }

  return NlpAgreementReport(
    sourceA: sourceA,
    sourceB: sourceB,
    tokenCount: n,
    uposEvaluated: uposEval,
    uposAgree: uposOk,
    lemmaEvaluated: lemmaEval,
    lemmaAgree: lemmaOk,
    morphEvaluated: morphEval,
    morphAgree: morphOk,
    syntaxEvaluated: synEval,
    uasAgree: uasOk,
    lasAgree: lasOk,
    disagreements: diffs,
  );
}

/// Compares UD annotations (UPOS, lemma, morph, UAS, LAS) across two aligned [Pack]s.
NlpAgreementReport compareNlpAnnotations(Pack a, Pack b, {int maxDisagreements = 50}) {
  if (a.tokenCount != b.tokenCount) {
    throw FormatException(
      'Cannot compare packs with different token counts (${a.tokenCount} vs ${b.tokenCount})',
    );
  }
  String layerVal(Pack p, int t, String field) {
    if (field == 'relation') {
      final r = p.layer('relation')?.value(t).trim() ?? '';
      return r.isNotEmpty ? r : (p.layer('deprel')?.value(t).trim() ?? '');
    }
    return p.layer(field)?.value(t).trim() ?? '';
  }

  int? layerHead(Pack p, int t) {
    final raw = p.layer('head')?.value(t).trim() ?? '';
    return raw.isEmpty ? null : int.tryParse(raw);
  }

  return _compareUdStreams(
    referencePack: a,
    sourceA: a.info.id,
    sourceB: b.info.id,
    getA: (t, f) => layerVal(a, t, f),
    getB: (t, f) => layerVal(b, t, f),
    headA: (t) => layerHead(a, t),
    headB: (t) => layerHead(b, t),
    maxDisagreements: maxDisagreements,
  );
}

/// Compares UD annotations on [base] against a stand-off `.folio-layer` [overlay]
/// without modifying [base] (DH-41).
NlpAgreementReport compareNlpGraphOverlay(
  Pack base,
  GraphOverlay overlay, {
  int maxDisagreements = 50,
}) {
  if (base.tokenCount != overlay.tokenCount) {
    throw FormatException(
      'Overlay "${overlay.info.id}" token count (${overlay.tokenCount}) does not match '
      'base pack "${base.info.id}" (${base.tokenCount})',
    );
  }
  final mergedGraph = CorpusGraph.of(base, overlays: [overlay]);
  String baseVal(int t, String field) {
    if (field == 'relation') {
      final r = base.layer('relation')?.value(t).trim() ?? '';
      return r.isNotEmpty ? r : (base.layer('deprel')?.value(t).trim() ?? '');
    }
    return base.layer(field)?.value(t).trim() ?? '';
  }

  int? baseHead(int t) {
    final raw = base.layer('head')?.value(t).trim() ?? '';
    return raw.isEmpty ? null : int.tryParse(raw);
  }

  String overlayVal(int t, String field) {
    if (field == 'relation') {
      final depEdges = mergedGraph.edgesOut('dep', t);
      if (depEdges.isNotEmpty && (depEdges.last.value?.isNotEmpty ?? false)) {
        return depEdges.last.value!;
      }
    }
    return mergedGraph.featureValue(field, t)?.trim() ?? '';
  }

  int? overlayHead(int t) {
    final depEdges = mergedGraph.edgesOut('dep', t);
    if (depEdges.isNotEmpty) return depEdges.last.to;
    final headEdges = mergedGraph.edgesOut('head', t);
    if (headEdges.isNotEmpty) return headEdges.last.to;
    return null;
  }

  return _compareUdStreams(
    referencePack: base,
    sourceA: base.info.id,
    sourceB: overlay.info.id,
    getA: baseVal,
    getB: overlayVal,
    headA: baseHead,
    headB: overlayHead,
    maxDisagreements: maxDisagreements,
  );
}
