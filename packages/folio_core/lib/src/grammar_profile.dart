import 'dart:math' as math;

import 'fold.dart';
import 'pack.dart';

// ---------------------------------------------------------------------------
// Morphosyntactic & Dependency Grammar Profiler (DH-57)
// Pure Dart, zero dart:io dependencies.
// ---------------------------------------------------------------------------

double _gpRound4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

String _gpCsvCell(String s) {
  if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

String _gpBaseRel(String rel) {
  final idx = rel.indexOf(':');
  return (idx >= 0 ? rel.substring(0, idx) : rel).trim().toLowerCase();
}

String _gpSnippet(String text, {int maxChars = 130}) {
  final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (clean.length <= maxChars) return clean;
  return '${clean.substring(0, maxChars - 1)}…';
}

/// Explicit annotation coverage disclosure so absent markup is never confused
/// with zero syntactic or morphological complexity.
class GrammarCoverage {
  const GrammarCoverage({
    required this.packCount,
    required this.totalTokens,
    required this.posTokens,
    required this.morphTokens,
    required this.lemmaTokens,
    required this.headTokens,
    required this.relationTokens,
  });

  final int packCount;
  final int totalTokens;
  final int posTokens;
  final int morphTokens;
  final int lemmaTokens;
  final int headTokens;
  final int relationTokens;

  double get posCoverage => totalTokens > 0 ? posTokens / totalTokens : 0.0;
  double get morphCoverage => totalTokens > 0 ? morphTokens / totalTokens : 0.0;
  double get lemmaCoverage => totalTokens > 0 ? lemmaTokens / totalTokens : 0.0;
  double get syntaxCoverage => totalTokens > 0 ? relationTokens / totalTokens : 0.0;

  bool get hasPos => posTokens > 0;
  bool get hasMorph => morphTokens > 0;
  bool get hasSyntax => headTokens > 0 || relationTokens > 0;

  Map<String, Object?> toJson() => {
    'pack_count': packCount,
    'total_tokens': totalTokens,
    'pos_tokens': posTokens,
    'morph_tokens': morphTokens,
    'lemma_tokens': lemmaTokens,
    'head_tokens': headTokens,
    'relation_tokens': relationTokens,
    'pos_coverage': _gpRound4(posCoverage),
    'morph_coverage': _gpRound4(morphCoverage),
    'lemma_coverage': _gpRound4(lemmaCoverage),
    'syntax_coverage': _gpRound4(syntaxCoverage),
  };
}

/// One frequency row for a UPOS tag, morphological feature, or dependency relation.
class GrammarCountEntry {
  const GrammarCountEntry({
    required this.label,
    required this.count,
    required this.per1000,
    required this.percent,
  });

  final String label;
  final int count;
  final double per1000;
  final double percent;

  Map<String, Object?> toJson() => {
    'label': label,
    'count': count,
    'per_1000': _gpRound4(per1000),
    'percent': _gpRound4(percent),
  };
}

/// Distribution of values within one UD morphological feature category
/// (for example `Case`, `Voice`, `Tense`, `Mood`, `Number`, `Gender`).
class MorphCategoryProfile {
  const MorphCategoryProfile({
    required this.category,
    required this.totalOccurrences,
    required this.entropyBits,
    required this.values,
  });

  final String category;
  final int totalOccurrences;
  final double entropyBits;
  final List<GrammarCountEntry> values;

  Map<String, Object?> toJson() => {
    'category': category,
    'total_occurrences': totalOccurrences,
    'entropy_bits': _gpRound4(entropyBits),
    'values': [for (final v in values) v.toJson()],
  };
}

/// Corpus-wide dependency-tree complexity metrics (Liu 2008 MDD, Lei & Jockers
/// 2020 NDD, tree depth, branching direction, subordination, non-projectivity).
class DependencySyntaxMetrics {
  const DependencySyntaxMetrics({
    required this.sentenceCount,
    required this.arcCount,
    required this.meanSentenceLength,
    required this.meanDependencyDistance,
    required this.normalizedDependencyDistance,
    required this.meanTreeDepth,
    required this.maxTreeDepth,
    required this.headInitialRatio,
    required this.headFinalRatio,
    required this.subordinationRatio,
    required this.coordinationRatio,
    required this.nonProjectiveArcs,
    required this.nonProjectiveRatio,
    required this.deprels,
  });

  final int sentenceCount;
  final int arcCount;
  final double meanSentenceLength;

  /// Mean Dependency Distance (MDD): average `|dep - head|` over non-punct arcs.
  final double meanDependencyDistance;

  /// Normalized Dependency Distance (NDD): `|ln(MDD / sqrt(rootDist * sentLen))|`.
  final double normalizedDependencyDistance;

  final double meanTreeDepth;
  final int maxTreeDepth;

  /// Fraction of arcs where `head < dep` (right-branching / head-initial).
  final double headInitialRatio;

  /// Fraction of arcs where `head > dep` (left-branching / head-final).
  final double headFinalRatio;

  /// Subordinate clauses (`advcl`, `acl`, `ccomp`, `xcomp`, `csubj`) per total clauses.
  final double subordinationRatio;

  /// Coordinated elements (`conj`) per clause.
  final double coordinationRatio;

  /// Number of crossing (non-projective) dependency arcs.
  final int nonProjectiveArcs;
  final double nonProjectiveRatio;

  final List<GrammarCountEntry> deprels;

  Map<String, Object?> toJson() => {
    'sentence_count': sentenceCount,
    'arc_count': arcCount,
    'mean_sentence_length': _gpRound4(meanSentenceLength),
    'mdd': _gpRound4(meanDependencyDistance),
    'ndd': _gpRound4(normalizedDependencyDistance),
    'mean_tree_depth': _gpRound4(meanTreeDepth),
    'max_tree_depth': maxTreeDepth,
    'head_initial_ratio': _gpRound4(headInitialRatio),
    'head_final_ratio': _gpRound4(headFinalRatio),
    'subordination_ratio': _gpRound4(subordinationRatio),
    'coordination_ratio': _gpRound4(coordinationRatio),
    'non_projective_arcs': nonProjectiveArcs,
    'non_projective_ratio': _gpRound4(nonProjectiveRatio),
    'deprels': [for (final d in deprels) d.toJson()],
  };
}

/// Clickable attestation for an extracted verb valency frame.
class ValencyExample {
  const ValencyExample({
    required this.packId,
    required this.ref,
    required this.verb,
    required this.snippet,
  });

  final String packId;
  final String ref;
  final String verb;
  final String snippet;

  Map<String, Object?> toJson() => {
    'pack_id': packId,
    'ref': ref,
    'verb': verb,
    'snippet': snippet,
  };
}

/// Attested verb argument frame (for example `[nsubj, obj, ccomp]`).
class VerbValencyFrame {
  const VerbValencyFrame({
    required this.frame,
    required this.count,
    required this.percentOfVerbs,
    required this.topVerbs,
    required this.examples,
  });

  /// Canonical sorted argument signature, e.g. `nsubj + obj + obl`.
  final String frame;
  final int count;
  final double percentOfVerbs;
  final List<({String lemma, int count})> topVerbs;
  final List<ValencyExample> examples;

  Map<String, Object?> toJson() => {
    'frame': frame,
    'count': count,
    'percent_of_verbs': _gpRound4(percentOfVerbs),
    'top_verbs': [
      for (final v in topVerbs) {'lemma': v.lemma, 'count': v.count},
    ],
    'examples': [for (final e in examples) e.toJson()],
  };
}

/// One grammatical contrast item comparing target vs. reference corpus via
/// Dunning's Log-Likelihood ($G^2$) and Hardie's Log Ratio ($\log_2$ RR).
class GrammarContrastItem {
  const GrammarContrastItem({
    required this.channel,
    required this.feature,
    required this.targetCount,
    required this.referenceCount,
    required this.targetPer1000,
    required this.referencePer1000,
    required this.logLikelihood,
    required this.logRatio,
  });

  /// `'upos'`, `'morph'`, `'deprel'`, or `'valency'`.
  final String channel;
  final String feature;
  final int targetCount;
  final int referenceCount;
  final double targetPer1000;
  final double referencePer1000;

  /// Signed Dunning $G^2$ (positive = overrepresented in target; negative = in reference).
  final double logLikelihood;

  /// Hardie's Log Ratio ($\log_2$ relative risk with 0.5 smoothing).
  final double logRatio;

  Map<String, Object?> toJson() => {
    'channel': channel,
    'feature': feature,
    'target_count': targetCount,
    'reference_count': referenceCount,
    'target_per_1000': _gpRound4(targetPer1000),
    'reference_per_1000': _gpRound4(referencePer1000),
    'log_likelihood': _gpRound4(logLikelihood),
    'log_ratio': _gpRound4(logRatio),
  };
}

/// Complete morphosyntactic & dependency grammar profile for a corpus (plus
/// optional comparative syntactic keyness against a reference corpus).
class GrammarProfileResult {
  const GrammarProfileResult({
    required this.packIds,
    required this.coverage,
    required this.uposEntropyBits,
    required this.morphBundleEntropyBits,
    required this.lexicalDensity,
    required this.nounToVerbRatio,
    required this.passiveVoiceRatio,
    required this.finiteVerbRatio,
    required this.upos,
    required this.morphCategories,
    required this.syntax,
    required this.valencyFrames,
    required this.verbFilter,
    required this.referencePackIds,
    required this.contrasts,
    required this.warnings,
  });

  final List<String> packIds;
  final GrammarCoverage coverage;
  final double? uposEntropyBits;
  final double? morphBundleEntropyBits;
  final double? lexicalDensity;
  final double? nounToVerbRatio;
  final double? passiveVoiceRatio;
  final double? finiteVerbRatio;
  final List<GrammarCountEntry> upos;
  final List<MorphCategoryProfile> morphCategories;

  /// `null` when no dependency head/relation annotations are present.
  final DependencySyntaxMetrics? syntax;

  final List<VerbValencyFrame> valencyFrames;
  final String? verbFilter;
  final List<String> referencePackIds;
  final List<GrammarContrastItem> contrasts;
  final List<String> warnings;

  String toCsv() {
    final buf = StringBuffer()..writeln('section,category,label,count,per_1000,metric_1,metric_2');
    for (final u in upos) {
      buf.writeln(
        'upos,UPOS,${_gpCsvCell(u.label)},${u.count},${u.per1000.toStringAsFixed(2)},'
        '${u.percent.toStringAsFixed(2)},',
      );
    }
    for (final cat in morphCategories) {
      for (final v in cat.values) {
        buf.writeln(
          'morph,${_gpCsvCell(cat.category)},${_gpCsvCell(v.label)},${v.count},'
          '${v.per1000.toStringAsFixed(2)},${v.percent.toStringAsFixed(2)},'
          '${cat.entropyBits.toStringAsFixed(4)}',
        );
      }
    }
    if (syntax case final syn?) {
      buf
        ..writeln(
          'syntax_summary,complexity,mdd,${syn.arcCount},,'
          '${syn.meanDependencyDistance.toStringAsFixed(4)},${syn.normalizedDependencyDistance.toStringAsFixed(4)}',
        )
        ..writeln(
          'syntax_summary,complexity,tree_depth,${syn.sentenceCount},,'
          '${syn.meanTreeDepth.toStringAsFixed(4)},${syn.maxTreeDepth}',
        )
        ..writeln(
          'syntax_summary,complexity,head_initial_ratio,${syn.arcCount},,'
          '${syn.headInitialRatio.toStringAsFixed(4)},${syn.headFinalRatio.toStringAsFixed(4)}',
        )
        ..writeln(
          'syntax_summary,complexity,subordination_ratio,${syn.sentenceCount},,'
          '${syn.subordinationRatio.toStringAsFixed(4)},${syn.coordinationRatio.toStringAsFixed(4)}',
        );
      for (final d in syn.deprels) {
        buf.writeln(
          'deprel,DEPREL,${_gpCsvCell(d.label)},${d.count},${d.per1000.toStringAsFixed(2)},'
          '${d.percent.toStringAsFixed(2)},',
        );
      }
    }
    for (final f in valencyFrames) {
      buf.writeln(
        'valency,frame,${_gpCsvCell(f.frame)},${f.count},,'
        '${f.percentOfVerbs.toStringAsFixed(2)},'
        '${_gpCsvCell(f.topVerbs.take(4).map((e) => '${e.lemma}(${e.count})').join(';'))}',
      );
    }
    for (final c in contrasts) {
      buf.writeln(
        'contrast,${_gpCsvCell(c.channel)},${_gpCsvCell(c.feature)},${c.targetCount},'
        '${c.targetPer1000.toStringAsFixed(2)},${c.logLikelihood.toStringAsFixed(3)},'
        '${c.logRatio.toStringAsFixed(3)}',
      );
    }
    return buf.toString();
  }

  String toMarkdown() {
    final buf = StringBuffer()
      ..writeln('# Morphosyntactic & Dependency Grammar Profile (${packIds.join(', ')})')
      ..writeln()
      ..writeln(
        '- **Coverage (${coverage.totalTokens} tokens across ${coverage.packCount} pack(s)):** '
        'POS ${(coverage.posCoverage * 100).toStringAsFixed(1)}% · '
        'Morph ${(coverage.morphCoverage * 100).toStringAsFixed(1)}% · '
        'Syntax ${(coverage.syntaxCoverage * 100).toStringAsFixed(1)}% · '
        'Lemma ${(coverage.lemmaCoverage * 100).toStringAsFixed(1)}%',
      );
    if (uposEntropyBits != null || morphBundleEntropyBits != null) {
      buf.writeln(
        '- **Grammatical complexity:** '
        'UPOS entropy = ${uposEntropyBits?.toStringAsFixed(3) ?? 'n/a'} bits · '
        'Morph entropy = ${morphBundleEntropyBits?.toStringAsFixed(3) ?? 'n/a'} bits · '
        'Lexical density = ${lexicalDensity != null ? '${(lexicalDensity! * 100).toStringAsFixed(1)}%' : 'n/a'} · '
        'Noun/Verb = ${nounToVerbRatio?.toStringAsFixed(2) ?? 'n/a'} · '
        'Passive = ${passiveVoiceRatio != null ? '${(passiveVoiceRatio! * 100).toStringAsFixed(1)}%' : 'n/a'} · '
        'Finite verbs = ${finiteVerbRatio != null ? '${(finiteVerbRatio! * 100).toStringAsFixed(1)}%' : 'n/a'}',
      );
    }
    for (final w in warnings) {
      buf.writeln('> Note: $w');
    }

    if (syntax case final syn?) {
      buf
        ..writeln()
        ..writeln('## Dependency Syntax Complexity')
        ..writeln(
          '| Sentences | Arcs | Mean Sent Len | MDD | NDD | Mean/Max Depth | Head-Initial | Subordination | Non-Projective |',
        )
        ..writeln('|---:|---:|---:|---:|---:|---:|---:|---:|---:|')
        ..writeln(
          '| ${syn.sentenceCount} | ${syn.arcCount} | ${syn.meanSentenceLength.toStringAsFixed(1)} | '
          '${syn.meanDependencyDistance.toStringAsFixed(3)} | ${syn.normalizedDependencyDistance.toStringAsFixed(3)} | '
          '${syn.meanTreeDepth.toStringAsFixed(2)} / ${syn.maxTreeDepth} | '
          '${(syn.headInitialRatio * 100).toStringAsFixed(1)}% | '
          '${(syn.subordinationRatio * 100).toStringAsFixed(1)}% | '
          '${syn.nonProjectiveArcs} (${(syn.nonProjectiveRatio * 100).toStringAsFixed(1)}%) |',
        );
    }

    if (upos.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('## UPOS Distribution')
        ..writeln('| UPOS | Count | Per 1,000 | Share |')
        ..writeln('|---|---:|---:|---:|');
      for (final u in upos.take(12)) {
        buf.writeln(
          '| ${u.label} | ${u.count} | ${u.per1000.toStringAsFixed(1)} | ${u.percent.toStringAsFixed(1)}% |',
        );
      }
    }

    if (morphCategories.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('## Morphological Feature Categories');
      for (final cat in morphCategories.take(8)) {
        final top = cat.values
            .take(5)
            .map((v) => '${v.label} ${(v.percent).toStringAsFixed(1)}%')
            .join(', ');
        buf.writeln(
          '- **${cat.category}** (n=${cat.totalOccurrences}, H=${cat.entropyBits.toStringAsFixed(2)} bits): $top',
        );
      }
    }

    if (valencyFrames.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('## Verb Valency Frames${verbFilter != null ? ' (verb: `$verbFilter`)' : ''}')
        ..writeln('| Frame | Count | Share of verbs | Top verbs | Example |')
        ..writeln('|---|---:|---:|---|---|');
      for (final f in valencyFrames.take(12)) {
        final verbs = f.topVerbs.take(4).map((v) => '${v.lemma} (${v.count})').join(', ');
        final ex = f.examples.isNotEmpty
            ? '`${f.examples.first.packId}` ${f.examples.first.ref}'
            : '—';
        buf.writeln(
          '| `${f.frame}` | ${f.count} | ${f.percentOfVerbs.toStringAsFixed(1)}% | $verbs | $ex |',
        );
      }
    }

    if (contrasts.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('## Comparative Syntactic Keyness (vs. ${referencePackIds.join(', ')})')
        ..writeln('| Channel | Feature | Target (/1k) | Ref (/1k) | Signed G² | Log Ratio |')
        ..writeln('|---|---|---:|---:|---:|---:|');
      for (final c in contrasts.take(15)) {
        final sign = c.logLikelihood >= 0 ? '+' : '';
        buf.writeln(
          '| ${c.channel} | `${c.feature}` | ${c.targetPer1000.toStringAsFixed(1)} | '
          '${c.referencePer1000.toStringAsFixed(1)} | $sign${c.logLikelihood.toStringAsFixed(2)} | '
          '${c.logRatio.toStringAsFixed(2)} |',
        );
      }
    }

    return buf.toString();
  }

  /// Generates a companion R (`udpipe` / `ggplot2`) analysis script.
  String toRScript({String csvPath = 'grammar_profile.csv'}) =>
      '''# CrispFolio Grammar Profile Script (R)
library(readr)
library(dplyr)
library(ggplot2)

gp <- read_csv("$csvPath", show_col_types = FALSE)

gp |>
  filter(section == "upos") |>
  ggplot(aes(x = reorder(label, per_1000), y = per_1000)) +
  geom_col(fill = "#2d5a7b") +
  coord_flip() +
  labs(title = "UPOS Profile (${packIds.join(', ')})", x = "UPOS", y = "Rate per 1,000 tokens") +
  theme_minimal()
''';

  /// Generates a companion Python (`pandas`) analysis script.
  String toPythonScript({String csvPath = 'grammar_profile.csv'}) =>
      '''# CrispFolio Grammar Profile Script (Python)
import pandas as pd

gp = pd.read_csv("$csvPath")
print("=== UPOS ===")
print(gp[gp["section"] == "upos"][["label", "count", "per_1000"]].head(12))
print("\\n=== Verb Valency Frames ===")
print(gp[gp["section"] == "valency"][["label", "count", "metric_1", "metric_2"]].head(12))
''';

  Map<String, Object?> toJson() => {
    'pack_ids': packIds,
    'coverage': coverage.toJson(),
    if (uposEntropyBits != null) 'upos_entropy_bits': _gpRound4(uposEntropyBits!),
    if (morphBundleEntropyBits != null)
      'morph_bundle_entropy_bits': _gpRound4(morphBundleEntropyBits!),
    if (lexicalDensity != null) 'lexical_density': _gpRound4(lexicalDensity!),
    if (nounToVerbRatio != null) 'noun_to_verb_ratio': _gpRound4(nounToVerbRatio!),
    if (passiveVoiceRatio != null) 'passive_voice_ratio': _gpRound4(passiveVoiceRatio!),
    if (finiteVerbRatio != null) 'finite_verb_ratio': _gpRound4(finiteVerbRatio!),
    'upos': [for (final u in upos) u.toJson()],
    'morph_categories': [for (final c in morphCategories) c.toJson()],
    'syntax': syntax?.toJson(),
    if (verbFilter != null) 'verb_filter': verbFilter,
    'valency_frames': [for (final f in valencyFrames) f.toJson()],
    if (referencePackIds.isNotEmpty) 'reference_pack_ids': referencePackIds,
    'contrasts': [for (final c in contrasts) c.toJson()],
    'warnings': warnings,
  };
}

double _shannonEntropy(Iterable<int> counts) {
  var total = 0;
  for (final c in counts) {
    if (c > 0) total += c;
  }
  if (total == 0) return 0.0;
  var h = 0.0;
  for (final c in counts) {
    if (c <= 0) continue;
    final p = c / total;
    h -= p * (math.log(p) / math.ln2);
  }
  return h;
}

({double g2, double logRatio}) _signedG2AndLogRatio(int o1, int n1, int o2, int n2) {
  final tot = n1 + n2;
  if (tot == 0 || n1 == 0 || n2 == 0) return (g2: 0.0, logRatio: 0.0);
  final e1 = n1 * (o1 + o2) / tot;
  final e2 = n2 * (o1 + o2) / tot;
  final term1 = (o1 > 0 && e1 > 0) ? o1 * math.log(o1 / e1) : 0.0;
  final term2 = (o2 > 0 && e2 > 0) ? o2 * math.log(o2 / e2) : 0.0;
  final g2Mag = 2.0 * (term1 + term2);
  final r1 = (o1 + 0.5) / (n1 + 1.0);
  final r2 = (o2 + 0.5) / (n2 + 1.0);
  final lr = math.log(r1 / r2) / math.ln2;
  final signedG2 = r1 >= r2 ? g2Mag : -g2Mag;
  return (g2: signedG2, logRatio: lr);
}

class _RawGrammarStats {
  int totalTokens = 0;
  int posTokens = 0;
  int morphTokens = 0;
  int lemmaTokens = 0;
  int headTokens = 0;
  int relationTokens = 0;

  final uposCounts = <String, int>{};
  final morphBundleCounts = <String, int>{};
  final morphCatValues = <String, Map<String, int>>{};
  final morphKvCounts = <String, int>{};
  final deprelCounts = <String, int>{};

  int sentenceCount = 0;
  int sentenceTokenSum = 0;
  int arcCount = 0;
  double depDistSum = 0.0;
  double nddSum = 0.0;
  int nddTrees = 0;
  double treeDepthSum = 0.0;
  int maxTreeDepth = 0;
  int headInitialCount = 0;
  int headFinalCount = 0;
  int subordinateClauseCount = 0;
  int totalClauseCount = 0;
  int coordinationCount = 0;
  int nonProjectiveArcs = 0;

  int totalVerbsWithFrames = 0;
  final valencyCounts = <String, int>{};
  final valencyVerbCounts = <String, Map<String, int>>{};
  final valencyExamples = <String, List<ValencyExample>>{};
}

const _subordinateRels = {'advcl', 'acl', 'ccomp', 'xcomp', 'csubj'};
const _valencyArgRels = {'nsubj', 'csubj', 'obj', 'iobj', 'ccomp', 'xcomp', 'obl', 'expl'};
const _standaloneMorphLayers = <String, String>{
  'case': 'Case',
  'voice': 'Voice',
  'tense': 'Tense',
  'mood': 'Mood',
  'number': 'Number',
  'gender': 'Gender',
  'person': 'Person',
  'verbform': 'VerbForm',
  'aspect': 'Aspect',
  'degree': 'Degree',
};

_RawGrammarStats _scanGrammar(
  List<Pack> packs, {
  required bool includePunctInSyntax,
  String? verbFilter,
}) {
  final stats = _RawGrammarStats();
  final normVerbFilter = verbFilter != null && verbFilter.trim().isNotEmpty
      ? fold(verbFilter.trim(), 'la')
      : null;

  for (final pack in packs) {
    final n = pack.tokenCount;
    stats.totalTokens += n;
    if (n == 0) continue;

    final posLayer = pack.layer('pos') ?? pack.layer('upos');
    final morphLayer = pack.layer('morph') ?? pack.layer('feats');
    final lemmaLayer = pack.layer('lemma~') ?? pack.layer('lemma');
    final formLayer = pack.layer('form') ?? pack.layer('word');
    final headLayer = pack.layer('head');
    final relLayer = pack.layer('relation') ?? pack.layer('deprel');
    final lang = pack.info.language;

    final extraMorphLayers = <(String, Layer)>[
      for (final e in _standaloneMorphLayers.entries)
        if (pack.layer(e.key) case final l?) (e.value, l),
    ];

    final heads = List<int>.filled(n, -1);
    final rels = List<String>.filled(n, '');
    final baseRels = List<String>.filled(n, '');
    final posTags = List<String>.filled(n, '');
    final children = List<List<int>>.generate(n, (_) => <int>[]);

    for (var t = 0; t < n; t++) {
      // POS
      final rawPos = posLayer?.value(t).trim() ?? '';
      if (rawPos.isNotEmpty && rawPos != '_') {
        final up = rawPos.toUpperCase();
        posTags[t] = up;
        stats.posTokens++;
        stats.uposCounts[up] = (stats.uposCounts[up] ?? 0) + 1;
      }

      // Lemma
      final rawLem = lemmaLayer?.value(t).trim() ?? '';
      if (rawLem.isNotEmpty && rawLem != '_') {
        stats.lemmaTokens++;
      }

      // Morph
      final rawMorph = morphLayer?.value(t).trim() ?? '';
      final tokenFeatures = <String, String>{};
      if (rawMorph.isNotEmpty && rawMorph != '_') {
        for (final part in rawMorph.split('|')) {
          final eq = part.indexOf('=');
          if (eq <= 0 || eq == part.length - 1) continue;
          final k = part.substring(0, eq).trim();
          final v = part.substring(eq + 1).trim();
          if (k.isNotEmpty && v.isNotEmpty) {
            tokenFeatures[k] = v;
          }
        }
      }
      if (tokenFeatures.isEmpty && extraMorphLayers.isNotEmpty) {
        for (final (catName, layer) in extraMorphLayers) {
          final v = layer.value(t).trim();
          if (v.isNotEmpty && v != '_') {
            tokenFeatures[catName] = v;
          }
        }
      }
      if (tokenFeatures.isNotEmpty) {
        stats.morphTokens++;
        final sortedKeys = tokenFeatures.keys.toList()..sort();
        final canonicalBundle = [for (final k in sortedKeys) '$k=${tokenFeatures[k]}'].join('|');
        stats.morphBundleCounts[canonicalBundle] =
            (stats.morphBundleCounts[canonicalBundle] ?? 0) + 1;
        for (final k in sortedKeys) {
          final v = tokenFeatures[k]!;
          final catMap = stats.morphCatValues.putIfAbsent(k, () => <String, int>{});
          catMap[v] = (catMap[v] ?? 0) + 1;
          final kv = '$k=$v';
          stats.morphKvCounts[kv] = (stats.morphKvCounts[kv] ?? 0) + 1;
        }
      }

      // Dependency head & relation
      final rawRel = relLayer?.value(t).trim() ?? '';
      if (rawRel.isNotEmpty && rawRel != '_') {
        stats.relationTokens++;
        rels[t] = rawRel;
        final bRel = _gpBaseRel(rawRel);
        baseRels[t] = bRel;
        stats.deprelCounts[rawRel] = (stats.deprelCounts[rawRel] ?? 0) + 1;
      }
      final rawHead = headLayer?.value(t).trim() ?? '';
      if (rawHead.isNotEmpty && rawHead != '_') {
        final h = int.tryParse(rawHead);
        if (h != null && h >= 0 && h < n && h != t) {
          heads[t] = h;
          children[h].add(t);
          stats.headTokens++;
        }
      }
    }

    // Dependency tree traversal & complexity metrics.
    if (headLayer != null || relLayer != null) {
      // Collect roots: explicit `root` relation OR head==-1 with at least one child.
      final roots = <int>[];
      for (var t = 0; t < n; t++) {
        if (baseRels[t] == 'root' || (heads[t] == -1 && children[t].isNotEmpty)) {
          roots.add(t);
        }
      }

      for (final root in roots) {
        // BFS with cycle protection to collect all nodes in this tree + depths.
        final queue = <(int, int)>[(root, 0)];
        final visited = <int>{root};
        final treeNodes = <int>[];
        var maxDepth = 0;
        var treeArcDistSum = 0;
        var treeArcCount = 0;
        final treeArcs = <(int, int)>[]; // (min, max) endpoints for projectivity check
        var rootDist = 1;

        while (queue.isNotEmpty) {
          final (node, depth) = queue.removeAt(0);
          treeNodes.add(node);
          if (depth > maxDepth) maxDepth = depth;
          for (final child in children[node]) {
            if (!visited.add(child)) continue;
            queue.add((child, depth + 1));
            final isPunct = baseRels[child] == 'punct' || posTags[child] == 'PUNCT';
            if (!includePunctInSyntax && isPunct) continue;

            final dist = (child - node).abs();
            treeArcDistSum += dist;
            treeArcCount++;
            stats.arcCount++;
            stats.depDistSum += dist;
            if (node < child) {
              stats.headInitialCount++;
            } else {
              stats.headFinalCount++;
            }
            final lo = node < child ? node : child;
            final hi = node < child ? child : node;
            treeArcs.add((lo, hi));
          }
        }

        // Count clauses and coordination in this sentence.
        stats.sentenceCount++;
        final sentLen = treeNodes.length;
        stats.sentenceTokenSum += sentLen;
        stats.treeDepthSum += maxDepth;
        if (maxDepth > stats.maxTreeDepth) stats.maxTreeDepth = maxDepth;

        // Root distance: 1-based position of root within sorted sentence tokens.
        treeNodes.sort();
        final rootPos = treeNodes.indexOf(root);
        rootDist = rootPos >= 0 ? rootPos + 1 : 1;
        if (treeArcCount > 0 && sentLen > 1) {
          final treeMdd = treeArcDistSum / treeArcCount;
          final denom = math.sqrt(rootDist * sentLen);
          if (treeMdd > 0 && denom > 0) {
            stats.nddSum += (math.log(treeMdd / denom)).abs();
            stats.nddTrees++;
          }
        }

        // Non-projective arcs: arc (a, b) crosses (c, d) iff a < c < b < d or c < a < d < b.
        if (treeArcs.length >= 2 && treeArcs.length <= 400) {
          for (var i = 0; i < treeArcs.length; i++) {
            final (a, b) = treeArcs[i];
            var crosses = false;
            for (var j = 0; j < treeArcs.length; j++) {
              if (i == j) continue;
              final (c, d) = treeArcs[j];
              if ((a < c && c < b && b < d) || (c < a && a < d && d < b)) {
                crosses = true;
                break;
              }
            }
            if (crosses) stats.nonProjectiveArcs++;
          }
        }

        var clausesInSent = 1; // main root clause
        for (final node in treeNodes) {
          final br = baseRels[node];
          if (_subordinateRels.contains(br)) {
            stats.subordinateClauseCount++;
            clausesInSent++;
          } else if (br == 'parataxis') {
            clausesInSent++;
          }
          if (br == 'conj') {
            stats.coordinationCount++;
          }
        }
        stats.totalClauseCount += clausesInSent;
      }

      // Verb valency frame extraction.
      for (var t = 0; t < n; t++) {
        final isVerb = posTags[t] == 'VERB' || (posTags[t].isEmpty && baseRels[t] == 'root');
        if (!isVerb) continue;
        final args = <String>[];
        for (final c in children[t]) {
          final r = rels[c];
          final br = baseRels[c];
          if (_valencyArgRels.contains(br)) {
            args.add(r.isNotEmpty ? r : br);
          }
        }
        if (args.isEmpty) continue;
        args.sort();
        final frame = args.join(' + ');

        final rawVerb = lemmaLayer?.value(t).trim().isNotEmpty == true
            ? lemmaLayer!.value(t).trim()
            : (formLayer?.value(t).trim() ?? '');
        final normVerb = rawVerb.isNotEmpty ? fold(rawVerb, lang) : 'verb';
        if (normVerbFilter != null && normVerb != normVerbFilter) continue;

        stats.totalVerbsWithFrames++;
        stats.valencyCounts[frame] = (stats.valencyCounts[frame] ?? 0) + 1;
        final vMap = stats.valencyVerbCounts.putIfAbsent(frame, () => <String, int>{});
        vMap[normVerb] = (vMap[normVerb] ?? 0) + 1;

        final exList = stats.valencyExamples.putIfAbsent(frame, () => <ValencyExample>[]);
        if (exList.length < 3) {
          final pIdx = pack.passageOf(t);
          final ref = pIdx >= 0 && pIdx < pack.passageCount ? pack.refs[pIdx] : '';
          final snippet = pIdx >= 0 && pIdx < pack.passageCount
              ? _gpSnippet(pack.passageText(pIdx))
              : '';
          exList.add(
            ValencyExample(packId: pack.info.id, ref: ref, verb: normVerb, snippet: snippet),
          );
        }
      }
    }
  }

  return stats;
}

List<GrammarCountEntry> _toSortedEntries(Map<String, int> map, int denom) {
  final list =
      [
        for (final e in map.entries)
          GrammarCountEntry(
            label: e.key,
            count: e.value,
            per1000: denom > 0 ? (e.value * 1000.0) / denom : 0.0,
            percent: denom > 0 ? (e.value * 100.0) / denom : 0.0,
          ),
      ]..sort((a, b) {
        final c = b.count.compareTo(a.count);
        return c != 0 ? c : a.label.compareTo(b.label);
      });
  return list;
}

/// Computes a corpus-wide morphosyntactic & dependency grammar profile for
/// [targetPacks], optionally contrasting grammatical features and valency
/// frames against [referencePacks] via Dunning's $G^2$ and Log Ratio.
GrammarProfileResult profileCorpusGrammar(
  List<Pack> targetPacks, {
  List<Pack> referencePacks = const [],
  String? verbFilter,
  bool includePunctInSyntax = false,
  int maxValencyFrames = 20,
  int maxContrasts = 25,
}) {
  if (targetPacks.isEmpty) {
    throw ArgumentError('At least one target pack is required for grammar profiling.');
  }

  final tStats = _scanGrammar(
    targetPacks,
    includePunctInSyntax: includePunctInSyntax,
    verbFilter: verbFilter,
  );
  final coverage = GrammarCoverage(
    packCount: targetPacks.length,
    totalTokens: tStats.totalTokens,
    posTokens: tStats.posTokens,
    morphTokens: tStats.morphTokens,
    lemmaTokens: tStats.lemmaTokens,
    headTokens: tStats.headTokens,
    relationTokens: tStats.relationTokens,
  );

  final warnings = <String>[];
  if (!coverage.hasPos) {
    warnings.add(
      'No POS layer found in target pack(s); run local NLP analysis or import CoNLL-U to compute UPOS and lexical-density metrics.',
    );
  }
  if (!coverage.hasMorph) {
    warnings.add(
      'No morphological feature layer (`morph`/`feats`) found; morphological entropy, voice, case, and tense distributions are withheld rather than reported as zero.',
    );
  }
  if (!coverage.hasSyntax) {
    warnings.add(
      'No dependency head/relation annotations found; MDD, NDD, tree depth, branching direction, subordination ratio, and verb valency frames are withheld.',
    );
  } else if (coverage.syntaxCoverage < 0.85) {
    warnings.add(
      'Partial syntactic coverage (${(coverage.syntaxCoverage * 100).toStringAsFixed(1)}% of tokens have dependency relations); tree complexity metrics reflect annotated tokens only.',
    );
  }

  final uposEntries = _toSortedEntries(tStats.uposCounts, tStats.posTokens);
  final uposEntropy = coverage.hasPos ? _shannonEntropy(tStats.uposCounts.values) : null;
  final morphEntropy = coverage.hasMorph ? _shannonEntropy(tStats.morphBundleCounts.values) : null;

  // Lexical density & Noun/Verb ratio.
  double? lexicalDensity;
  double? nounToVerb;
  if (coverage.hasPos) {
    final nonPunct = tStats.posTokens - (tStats.uposCounts['PUNCT'] ?? 0);
    final content =
        (tStats.uposCounts['NOUN'] ?? 0) +
        (tStats.uposCounts['VERB'] ?? 0) +
        (tStats.uposCounts['ADJ'] ?? 0) +
        (tStats.uposCounts['ADV'] ?? 0);
    if (nonPunct > 0) lexicalDensity = content / nonPunct;
    final verbs = tStats.uposCounts['VERB'] ?? 0;
    final nouns = tStats.uposCounts['NOUN'] ?? 0;
    if (verbs > 0) nounToVerb = nouns / verbs;
  }

  // Voice & VerbForm ratios.
  double? passiveRatio;
  double? finiteRatio;
  final voiceMap = tStats.morphCatValues['Voice'];
  if (voiceMap != null) {
    final pass = voiceMap['Pass'] ?? 0;
    final act = voiceMap['Act'] ?? 0;
    if (pass + act > 0) passiveRatio = pass / (pass + act);
  }
  final vfMap = tStats.morphCatValues['VerbForm'];
  if (vfMap != null) {
    final fin = vfMap['Fin'] ?? 0;
    final totalVf = vfMap.values.fold<int>(0, (a, b) => a + b);
    if (totalVf > 0) finiteRatio = fin / totalVf;
  }

  final morphCategories = <MorphCategoryProfile>[];
  final sortedCats = tStats.morphCatValues.keys.toList()..sort();
  for (final cat in sortedCats) {
    final valMap = tStats.morphCatValues[cat]!;
    final tot = valMap.values.fold<int>(0, (a, b) => a + b);
    morphCategories.add(
      MorphCategoryProfile(
        category: cat,
        totalOccurrences: tot,
        entropyBits: _shannonEntropy(valMap.values),
        values: _toSortedEntries(valMap, tot),
      ),
    );
  }

  DependencySyntaxMetrics? syntaxMetrics;
  if (coverage.hasSyntax && tStats.sentenceCount > 0) {
    final mdd = tStats.arcCount > 0 ? tStats.depDistSum / tStats.arcCount : 0.0;
    final ndd = tStats.nddTrees > 0 ? tStats.nddSum / tStats.nddTrees : 0.0;
    final headTotal = tStats.headInitialCount + tStats.headFinalCount;
    syntaxMetrics = DependencySyntaxMetrics(
      sentenceCount: tStats.sentenceCount,
      arcCount: tStats.arcCount,
      meanSentenceLength: tStats.sentenceTokenSum / tStats.sentenceCount,
      meanDependencyDistance: mdd,
      normalizedDependencyDistance: ndd,
      meanTreeDepth: tStats.treeDepthSum / tStats.sentenceCount,
      maxTreeDepth: tStats.maxTreeDepth,
      headInitialRatio: headTotal > 0 ? tStats.headInitialCount / headTotal : 0.0,
      headFinalRatio: headTotal > 0 ? tStats.headFinalCount / headTotal : 0.0,
      subordinationRatio: tStats.totalClauseCount > 0
          ? tStats.subordinateClauseCount / tStats.totalClauseCount
          : 0.0,
      coordinationRatio: tStats.totalClauseCount > 0
          ? tStats.coordinationCount / tStats.totalClauseCount
          : 0.0,
      nonProjectiveArcs: tStats.nonProjectiveArcs,
      nonProjectiveRatio: tStats.arcCount > 0 ? tStats.nonProjectiveArcs / tStats.arcCount : 0.0,
      deprels: _toSortedEntries(tStats.deprelCounts, tStats.relationTokens),
    );
  }

  // Valency frames sorted by frequency.
  final valencyFrames = <VerbValencyFrame>[];
  final sortedFrames = tStats.valencyCounts.entries.toList()
    ..sort((a, b) {
      final c = b.value.compareTo(a.value);
      return c != 0 ? c : a.key.compareTo(b.key);
    });
  for (final e in sortedFrames.take(maxValencyFrames.clamp(1, 100))) {
    final vCounts = tStats.valencyVerbCounts[e.key] ?? const {};
    final topVerbs = vCounts.entries.map((ve) => (lemma: ve.key, count: ve.value)).toList()
      ..sort((a, b) {
        final c = b.count.compareTo(a.count);
        return c != 0 ? c : a.lemma.compareTo(b.lemma);
      });
    valencyFrames.add(
      VerbValencyFrame(
        frame: e.key,
        count: e.value,
        percentOfVerbs: tStats.totalVerbsWithFrames > 0
            ? (e.value * 100.0) / tStats.totalVerbsWithFrames
            : 0.0,
        topVerbs: topVerbs.take(8).toList(),
        examples: tStats.valencyExamples[e.key] ?? const [],
      ),
    );
  }

  // Optional comparative syntactic & morphological keyness vs. referencePacks.
  final contrasts = <GrammarContrastItem>[];
  if (referencePacks.isNotEmpty) {
    final rStats = _scanGrammar(
      referencePacks,
      includePunctInSyntax: includePunctInSyntax,
      verbFilter: verbFilter,
    );

    void addChannel(
      String channel,
      Map<String, int> tMap,
      int tDen,
      Map<String, int> rMap,
      int rDen,
    ) {
      if (tDen == 0 || rDen == 0) return;
      final keys = <String>{...tMap.keys, ...rMap.keys};
      for (final k in keys) {
        final o1 = tMap[k] ?? 0;
        final o2 = rMap[k] ?? 0;
        if (o1 + o2 < 2) continue;
        final res = _signedG2AndLogRatio(o1, tDen, o2, rDen);
        contrasts.add(
          GrammarContrastItem(
            channel: channel,
            feature: k,
            targetCount: o1,
            referenceCount: o2,
            targetPer1000: (o1 * 1000.0) / tDen,
            referencePer1000: (o2 * 1000.0) / rDen,
            logLikelihood: res.g2,
            logRatio: res.logRatio,
          ),
        );
      }
    }

    addChannel('upos', tStats.uposCounts, tStats.posTokens, rStats.uposCounts, rStats.posTokens);
    addChannel(
      'morph',
      tStats.morphKvCounts,
      tStats.morphTokens,
      rStats.morphKvCounts,
      rStats.morphTokens,
    );
    addChannel(
      'deprel',
      tStats.deprelCounts,
      tStats.relationTokens,
      rStats.deprelCounts,
      rStats.relationTokens,
    );
    addChannel(
      'valency',
      tStats.valencyCounts,
      tStats.totalVerbsWithFrames,
      rStats.valencyCounts,
      rStats.totalVerbsWithFrames,
    );

    contrasts.sort((a, b) => b.logLikelihood.abs().compareTo(a.logLikelihood.abs()));
  }

  return GrammarProfileResult(
    packIds: [for (final p in targetPacks) p.info.id],
    coverage: coverage,
    uposEntropyBits: uposEntropy,
    morphBundleEntropyBits: morphEntropy,
    lexicalDensity: lexicalDensity,
    nounToVerbRatio: nounToVerb,
    passiveVoiceRatio: passiveRatio,
    finiteVerbRatio: finiteRatio,
    upos: uposEntries,
    morphCategories: morphCategories,
    syntax: syntaxMetrics,
    valencyFrames: valencyFrames,
    verbFilter: verbFilter != null && verbFilter.trim().isNotEmpty ? verbFilter.trim() : null,
    referencePackIds: [for (final p in referencePacks) p.info.id],
    contrasts: contrasts.take(maxContrasts.clamp(1, 200)).toList(),
    warnings: warnings,
  );
}
