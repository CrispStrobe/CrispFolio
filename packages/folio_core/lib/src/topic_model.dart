import 'dart:math' as math;

import 'diachronic.dart';
import 'fold.dart';
import 'lexical_exclusions.dart';
import 'lexical_profile.dart';
import 'methods_appendix.dart' show sha256Hex;
import 'pack.dart';
import 'textometry.dart';

// ---------------------------------------------------------------------------
// Unsupervised Topic Modeling (Collapsed Gibbs LDA & Multiplicative-Update NMF)
// Pure Dart, zero dart:io dependencies.
// ---------------------------------------------------------------------------

double _tmRound4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

String _tmCsvCell(String s) {
  if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

/// Topic modeling estimation algorithm.
enum TopicAlgorithm {
  /// Collapsed Gibbs Sampling Latent Dirichlet Allocation (Griffiths & Steyvers).
  lda,

  /// Multiplicative-Update Non-Negative Matrix Factorization on TF-IDF matrix.
  nmf,
}

/// How source packs are segmented into modeling documents.
enum TopicUnit {
  /// Automatically chooses `pack`, `passage`, or `chunk` based on corpus shape.
  auto,

  /// One document per installed pack.
  pack,

  /// One document per passage.
  passage,

  /// Fixed-size token chunks across each pack.
  chunk,
}

/// One ranked term within a discovered topic.
class TopicTerm {
  const TopicTerm({
    required this.term,
    required this.probability,
    required this.frex,
    required this.count,
  });

  final String term;

  /// Probability $P(w \mid z)$ (normalized topic-word weight).
  final double probability;

  /// FREX (FRequency and EXclusivity) harmonic-mean rank score (`0..1`).
  final double frex;

  /// Estimated/observed count of [term] assigned to this topic.
  final double count;

  Map<String, Object?> toJson() => {
    'term': term,
    'probability': _tmRound4(probability),
    'frex': _tmRound4(frex),
    'count': _tmRound4(count),
  };
}

/// Representative document/passage for a topic (clickable into the Reader).
class TopicTopDocument {
  const TopicTopDocument({
    required this.packId,
    required this.docId,
    required this.ref,
    required this.label,
    required this.proportion,
    required this.tokens,
    required this.snippet,
  });

  final String packId;
  final String docId;
  final String ref;
  final String label;
  final double proportion;
  final int tokens;
  final String snippet;

  Map<String, Object?> toJson() => {
    'pack_id': packId,
    'doc_id': docId,
    'ref': ref,
    'label': label,
    'proportion': _tmRound4(proportion),
    'tokens': tokens,
    'snippet': snippet,
  };
}

/// Summary of one inferred topic with coherence metrics and evidence passages.
class TopicSummary {
  const TopicSummary({
    required this.topicId,
    required this.label,
    required this.corpusShare,
    required this.umassCoherence,
    required this.npmiCoherence,
    required this.topTerms,
    required this.frexTerms,
    required this.topDocuments,
  });

  /// 1-based topic number (`1..K`).
  final int topicId;

  /// Automatic short label derived from the top 3 FREX terms.
  final String label;

  /// Mean proportion of this topic across all modeled documents (`0..1`).
  final double corpusShare;

  /// UMass coherence over the top terms (higher / closer to 0 is better).
  final double umassCoherence;

  /// Normalized Pointwise Mutual Information (NPMI) coherence (`-1..+1`).
  final double npmiCoherence;

  /// Top terms ranked by topic-word probability $P(w \mid z)$.
  final List<TopicTerm> topTerms;

  /// Top terms ranked by FREX exclusivity score.
  final List<TopicTerm> frexTerms;

  /// Highest-proportion passages/documents exemplifying this topic.
  final List<TopicTopDocument> topDocuments;

  Map<String, Object?> toJson() => {
    'topic_id': topicId,
    'label': label,
    'corpus_share': _tmRound4(corpusShare),
    'umass_coherence': _tmRound4(umassCoherence),
    'npmi_coherence': _tmRound4(npmiCoherence),
    'top_terms': [for (final t in topTerms) t.toJson()],
    'frex_terms': [for (final t in frexTerms) t.toJson()],
    'top_documents': [for (final d in topDocuments) d.toJson()],
  };
}

/// Topic proportion vector $\theta_d$ for a single modeled document/chunk/passage.
class TopicDocumentDistribution {
  const TopicDocumentDistribution({
    required this.docId,
    required this.packId,
    required this.ref,
    required this.label,
    required this.tokens,
    required this.proportions,
    required this.dominantTopic,
    this.year,
  });

  final String docId;
  final String packId;
  final String ref;
  final String label;
  final int? year;
  final int tokens;
  final List<double> proportions;

  /// 1-based index of the highest-proportion topic.
  final int dominantTopic;

  Map<String, Object?> toJson() => {
    'doc_id': docId,
    'pack_id': packId,
    'ref': ref,
    'label': label,
    if (year != null) 'year': year,
    'tokens': tokens,
    'dominant_topic': dominantTopic,
    'proportions': [for (final p in proportions) _tmRound4(p)],
  };
}

/// Mean topic proportions aggregated into one chronological time bin.
class TopicDiachronicBin {
  const TopicDiachronicBin({
    required this.binLabel,
    required this.startYear,
    required this.endYear,
    required this.docCount,
    required this.meanProportions,
  });

  final String binLabel;
  final int startYear;
  final int endYear;
  final int docCount;
  final List<double> meanProportions;

  Map<String, Object?> toJson() => {
    'bin': binLabel,
    'start_year': startYear,
    'end_year': endYear,
    'doc_count': docCount,
    'mean_proportions': [for (final p in meanProportions) _tmRound4(p)],
  };
}

/// Complete deterministic topic modeling result (LDA or NMF).
class TopicModelResult {
  const TopicModelResult({
    required this.algorithm,
    required this.topicCount,
    required this.unit,
    required this.featureUnit,
    required this.seed,
    required this.iterations,
    required this.alpha,
    required this.beta,
    required this.documentCount,
    required this.vocabularySize,
    required this.totalTokens,
    required this.meanUmassCoherence,
    required this.meanNpmiCoherence,
    required this.fitMetricName,
    required this.fitMetricValue,
    required this.topics,
    required this.documents,
    required this.diachronicBins,
    required this.warnings,
    this.preprocessing = const {},
  });

  final TopicAlgorithm algorithm;
  final int topicCount;
  final TopicUnit unit;
  final FeatureUnit featureUnit;
  final int seed;
  final int iterations;
  final double alpha;
  final double beta;
  final int documentCount;
  final int vocabularySize;
  final int totalTokens;
  final double meanUmassCoherence;
  final double meanNpmiCoherence;

  /// `'perplexity'` for LDA or `'frobenius_error'` for NMF.
  final String fitMetricName;
  final double fitMetricValue;

  final List<TopicSummary> topics;
  final List<TopicDocumentDistribution> documents;
  final List<TopicDiachronicBin> diachronicBins;
  final List<String> warnings;

  /// Effective vocabulary selection policy and pre-/post-filter token counts.
  final Map<String, Object?> preprocessing;

  String topicsToCsv() {
    final buf = StringBuffer()
      ..writeln('topic_id,label,corpus_share,umass_coherence,npmi_coherence,top_terms,frex_terms');
    for (final t in topics) {
      final topStr = t.topTerms
          .map((e) => '${e.term}:${e.probability.toStringAsFixed(4)}')
          .join('; ');
      final frexStr = t.frexTerms.map((e) => '${e.term}:${e.frex.toStringAsFixed(4)}').join('; ');
      buf.writeln(
        [
          '${t.topicId}',
          _tmCsvCell(t.label),
          t.corpusShare.toStringAsFixed(4),
          t.umassCoherence.toStringAsFixed(4),
          t.npmiCoherence.toStringAsFixed(4),
          _tmCsvCell(topStr),
          _tmCsvCell(frexStr),
        ].join(','),
      );
    }
    return buf.toString();
  }

  String documentsToCsv() {
    final headers = <String>[
      'doc_id',
      'pack_id',
      'ref',
      'label',
      'year',
      'tokens',
      'dominant_topic',
      for (var k = 1; k <= topicCount; k++) 'topic_$k',
    ];
    final buf = StringBuffer()..writeln(headers.join(','));
    for (final d in documents) {
      buf.writeln(
        [
          _tmCsvCell(d.docId),
          _tmCsvCell(d.packId),
          _tmCsvCell(d.ref),
          _tmCsvCell(d.label),
          d.year == null ? '' : '${d.year}',
          '${d.tokens}',
          '${d.dominantTopic}',
          for (var k = 0; k < topicCount; k++)
            (k < d.proportions.length ? d.proportions[k] : 0.0).toStringAsFixed(4),
        ].join(','),
      );
    }
    return buf.toString();
  }

  String toMarkdown() {
    final buf = StringBuffer()
      ..writeln(
        '# Topic Model (${algorithm.name.toUpperCase()}, K=$topicCount, unit=${unit.name}, feature=${featureUnit.name})',
      )
      ..writeln()
      ..writeln(
        '- **Documents:** $documentCount  |  **Vocabulary:** $vocabularySize  |  **Modeled tokens:** $totalTokens',
      )
      ..writeln(
        '- **Coherence:** mean NPMI = ${meanNpmiCoherence.toStringAsFixed(4)}, '
        'mean UMass = ${meanUmassCoherence.toStringAsFixed(4)}  |  '
        '**$fitMetricName:** ${fitMetricValue.toStringAsFixed(4)}  |  **Seed:** $seed',
      );
    if (preprocessing.isNotEmpty) {
      buf.writeln(
        '- **Preprocessing:** `${preprocessing['stopword_policy']}`; '
        'defaults=${preprocessing['defaults_enabled']}; input tokens=${preprocessing['input_pack_tokens']}; '
        'eligible=${preprocessing['tokens_after_lexical_and_pos_filter']}',
      );
    }
    if (warnings.isNotEmpty) {
      buf.writeln();
      for (final w in warnings) {
        buf.writeln('> Note: $w');
      }
    }
    buf
      ..writeln()
      ..writeln('| Topic | Share | NPMI | UMass | Top terms (prob) | FREX distinctive terms |')
      ..writeln('|---:|---:|---:|---:|---|---|');
    for (final t in topics) {
      final sharePct = '${(t.corpusShare * 100).toStringAsFixed(1)}%';
      final topStr = t.topTerms.take(6).map((e) => e.term).join(', ');
      final frexStr = t.frexTerms.take(5).map((e) => e.term).join(', ');
      buf.writeln(
        '| **T${t.topicId}** (${t.label}) | $sharePct | '
        '${t.npmiCoherence.toStringAsFixed(3)} | ${t.umassCoherence.toStringAsFixed(3)} | '
        '$topStr | $frexStr |',
      );
    }
    if (topics.any((t) => t.topDocuments.isNotEmpty)) {
      buf
        ..writeln()
        ..writeln('## Representative Passages');
      for (final t in topics) {
        if (t.topDocuments.isEmpty) continue;
        final lead = t.topDocuments.first;
        buf.writeln(
          '- **T${t.topicId} (${t.label}):** `${lead.packId}` ${lead.ref} '
          '(${(lead.proportion * 100).toStringAsFixed(1)}%) — ${lead.snippet}',
        );
      }
    }
    if (diachronicBins.isNotEmpty) {
      buf
        ..writeln()
        ..writeln('## Diachronic Topic Proportions');
      final hdr = ['Period', 'Docs', for (var k = 1; k <= topicCount; k++) 'T$k'];
      buf
        ..writeln('| ${hdr.join(' | ')} |')
        ..writeln('|${hdr.map((_) => '---').join('|')}|');
      for (final b in diachronicBins) {
        buf.writeln(
          '| ${b.binLabel} | ${b.docCount} | '
          '${b.meanProportions.map((p) => '${(p * 100).toStringAsFixed(1)}%').join(' | ')} |',
        );
      }
    }
    return buf.toString();
  }

  /// Generates a ready-to-run R (`topicmodels` / `stm` / `ggplot2`) script.
  String toRScript({
    String docCsvPath = 'topic_documents.csv',
    String topicCsvPath = 'topics.csv',
  }) {
    return '''# CrispFolio Topic Model Companion Script (R)
# Generated for ${algorithm.name.toUpperCase()} (K=$topicCount, seed=$seed, unit=${unit.name})
library(readr)
library(dplyr)
library(tidyr)
library(ggplot2)

topics <- read_csv("$topicCsvPath", show_col_types = FALSE)
docs   <- read_csv("$docCsvPath", show_col_types = FALSE)

print(topics)

# Pivot document-topic proportions for plotting or regression
long_theta <- docs |>
  pivot_longer(starts_with("topic_"), names_to = "topic", values_to = "proportion")

if (any(!is.na(long_theta\$year))) {
  p <- long_theta |>
    filter(!is.na(year)) |>
    ggplot(aes(x = year, y = proportion, color = topic)) +
    geom_smooth(se = TRUE) +
    labs(title = "CrispFolio Diachronic Topic Proportions (K=$topicCount)",
         x = "Year", y = "Topic proportion") +
    theme_minimal()
  print(p)
}
''';
  }

  /// Generates a ready-to-run Python (`pandas` / `scikit-learn` / `matplotlib`) script.
  String toPythonScript({
    String docCsvPath = 'topic_documents.csv',
    String topicCsvPath = 'topics.csv',
  }) {
    return '''# CrispFolio Topic Model Companion Script (Python)
# Generated for ${algorithm.name.toUpperCase()} (K=$topicCount, seed=$seed, unit=${unit.name})
import pandas as pd

topics = pd.read_csv("$topicCsvPath")
docs = pd.read_csv("$docCsvPath")

print(topics[["topic_id", "label", "corpus_share", "npmi_coherence", "top_terms"]])

topic_cols = [c for c in docs.columns if c.startswith("topic_")]
print("\\nMean topic shares by pack:")
print(docs.groupby("pack_id")[topic_cols].mean().round(4))
''';
  }

  Map<String, Object?> toJson() => {
    'algorithm': algorithm.name,
    'topic_count': topicCount,
    'unit': unit.name,
    'feature': featureUnit.name,
    'seed': seed,
    'iterations': iterations,
    'alpha': _tmRound4(alpha),
    'beta': _tmRound4(beta),
    'document_count': documentCount,
    'vocabulary_size': vocabularySize,
    'total_tokens': totalTokens,
    'mean_umass_coherence': _tmRound4(meanUmassCoherence),
    'mean_npmi_coherence': _tmRound4(meanNpmiCoherence),
    fitMetricName: _tmRound4(fitMetricValue),
    'warnings': warnings,
    if (preprocessing.isNotEmpty) 'preprocessing': preprocessing,
    'topics': [for (final t in topics) t.toJson()],
    'documents': [for (final d in documents) d.toJson()],
    'diachronic_bins': [for (final b in diachronicBins) b.toJson()],
  };
}

/// Legacy multilingual union, retained for source compatibility only.
/// New models use language-specific [commonFunctionWordsV1] defaults.
const Set<String> defaultTopicStopwords = {
  // Latin
  'et', 'in', 'est', 'non', 'ad', 'ut', 'cum', 'sed', 'per', 'qui', 'quae', 'quod', 'autem',
  'enim', 'ex', 'de', 'ab', 'si', 'vel', 'aut', 'nec', 'neque', 'hoc', 'haec', 'hic', 'ille',
  'illa', 'illud', 'ipse', 'ipsa', 'ipsum', 'sum', 'esse', 'sunt', 'erat', 'fuit', 'quia',
  'quoniam', 'ita', 'etiam', 'ergo', 'igitur', 'tamen', 'quoque', 'inter', 'super', 'sub',
  'pro', 'sine', 'contra', 'nam', 'velut', 'sicut', 'tam', 'quam', 'magis', 'minus', 'omnis',
  'alius', 'suus', 'eius', 'eorum', 'nos', 'vos', 'ego', 'tu', 'is', 'ea', 'id',
  // Classical Greek (folded / diacritic-stripped)
  'και', 'δε', 'μεν', 'γαρ', 'ουν', 'τε', 'το', 'του', 'τω', 'τον', 'τα', 'των', 'τοις',
  'τους', 'η', 'της', 'τη', 'την', 'αι', 'τας', 'ο', 'οι', 'εν', 'εις', 'εκ', 'εξ', 'απο',
  'προς', 'επι', 'κατα', 'δια', 'μετα', 'παρα', 'περι', 'υπο', 'υπερ', 'αν', 'ει', 'ως',
  'οτι', 'ου', 'ουκ', 'ουχ', 'μη', 'αλλα', 'ηδη', 'ετι', 'αυτος', 'ουτος', 'εκεινος',
  'εστι', 'εστιν', 'ειναι', 'ην', 'τις', 'τι', 'ος',
  // Arabic (folded / unvocalized)
  'في', 'من', 'على', 'الى', 'عن', 'ان', 'أن', 'إن', 'ما', 'لا', 'لم', 'لن', 'قد', 'هو',
  'هي', 'هم', 'هذا', 'هذه', 'ذلك', 'تلك', 'التي', 'الذي', 'الذين', 'كان', 'كانت', 'يكون',
  'او', 'أو', 'ثم', 'بل', 'لكن', 'كل', 'بعض', 'عند', 'مع', 'بين', 'حتى', 'اذا', 'إذا',
  'اذ', 'إذ', 'فإن', 'فان', 'وقد', 'وهو', 'وهي', 'كما', 'لما', 'اما', 'أما',
  // Hebrew (unvocalized)
  'את', 'של', 'על', 'אל', 'מן', 'כי', 'לא', 'גם', 'או', 'אם', 'הוא', 'היא', 'הם', 'הן',
  'זה', 'זאת', 'אלה', 'אשר', 'כל', 'בין', 'אחר', 'לפני', 'אחרי', 'עד', 'עם', 'היה', 'היתה',
  // English
  'the', 'and', 'of', 'to', 'it', 'that', 'for', 'as', 'with', 'was', 'were',
  'are', 'be', 'been', 'being', 'by', 'on', 'at', 'from', 'or', 'an', 'this', 'which', 'not',
  'but', 'have', 'has', 'had', 'its', 'their', 'his', 'her', 'they', 'them', 'we', 'you',
  'all', 'one', 'more', 'also', 'into', 'than', 'then', 'when', 'where', 'who', 'what', 'there',
  // German
  'der', 'die', 'das', 'und', 'den', 'von', 'zu', 'mit', 'sich', 'des', 'auf', 'für',
  'ist', 'im', 'dem', 'nicht', 'ein', 'eine', 'als', 'auch', 'es', 'werden', 'aus',
  'er', 'hat', 'dass', 'sie', 'nach', 'wird', 'bei', 'einer', 'um', 'am', 'sind', 'noch',
  'wie', 'einem', 'über', 'einen', 'so', 'zum', 'war', 'haben', 'nur', 'oder', 'aber', 'vor',
  'zur', 'bis', 'mehr', 'durch', 'man', 'sein', 'wurde', 'sei', 'hatte', 'kann', 'gegen',
  // French
  'le', 'la', 'les', 'du', 'un', 'une', 'en', 'que', 'dans',
  'pour', 'par', 'sur', 'pas', 'plus', 'avec', 'tout', 'faire', 'son', 'ses', 'aux', 'mais',
  'nous', 'vous', 'ils', 'elles', 'cette', 'cet', 'ces', 'sont', 'comme', 'ou', 'où', 'ne',
  'se', 'ce', 'au', 'sans', 'sous', 'entre', 'dont', 'être', 'avoir', 'ainsi', 'donc',
};

class _RawTopicDoc {
  const _RawTopicDoc({
    required this.docId,
    required this.packId,
    required this.ref,
    required this.label,
    required this.year,
    required this.terms,
    required this.snippet,
  });

  final String docId;
  final String packId;
  final String ref;
  final String label;
  final int? year;
  final List<String> terms;
  final String snippet;
}

List<String> _tmExtractPassageTerms(
  Pack pack,
  List<int> tokenIndices, {
  required FeatureUnit feature,
  required Set<String> stopwords,
  required Set<String> posAllow,
  required int minTermLength,
}) {
  if (tokenIndices.isEmpty) return const [];
  var indices = tokenIndices;
  if (posAllow.isNotEmpty) {
    final posLayer = pack.layer('pos') ?? pack.layer('upos');
    if (posLayer != null) {
      indices = [
        for (final t in tokenIndices)
          if (posAllow.contains(posLayer.value(t).trim().toUpperCase())) t,
      ];
    }
  }
  if (indices.isEmpty) return const [];
  final stream = extractFeatureStream(pack, indices, feature);
  final lang = pack.info.language;
  final lexical =
      feature != FeatureUnit.pos && feature != FeatureUnit.morph && feature != FeatureUnit.deprel;
  final out = <String>[];
  for (final item in stream) {
    final norm = lexical ? fold(item, lang).trim() : item.trim();
    if (norm.isEmpty) continue;
    if (lexical) {
      if (norm.length < minTermLength) continue;
      if (stopwords.contains(norm)) continue;
      if (RegExp(r'^[0-9]+$').hasMatch(norm)) continue;
    }
    out.add(norm);
  }
  return out;
}

String _tmMakeSnippet(String text, {int maxChars = 140}) {
  final clean = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (clean.length <= maxChars) return clean;
  return '${clean.substring(0, maxChars - 1)}…';
}

/// Fits a deterministic unsupervised topic model (Collapsed Gibbs LDA or
/// Multiplicative-Update NMF) across [packs].
///
/// Throws [ArgumentError] if [packs] is empty or [topicCount] < 2.
TopicModelResult fitTopicModel(
  Map<String, Pack> packs, {
  TopicAlgorithm algorithm = TopicAlgorithm.lda,
  int topicCount = 5,
  TopicUnit unit = TopicUnit.auto,
  FeatureUnit feature = FeatureUnit.auto,
  int chunkTokens = 120,
  int minDocFreq = 2,
  double maxDocFreqRatio = 0.85,
  int minTermLength = 3,
  bool removeStopwords = true,
  Set<String> stopwords = const {},
  List<String> allowedPos = const [],
  int iterations = 80,
  double? alpha,
  double beta = 0.01,
  int seed = 42,
  int topWords = 10,
  int topDocs = 5,
  int dateBinWidth = 100,
  Map<String, int>? packYears,
  TopicVocabularyProfile? vocabularyProfile,
}) {
  if (packs.isEmpty) {
    throw ArgumentError('At least one pack is required for topic modeling.');
  }
  if (topicCount < 2) {
    throw ArgumentError('topicCount must be at least 2 (got $topicCount).');
  }
  if (vocabularyProfile != null) {
    vocabularyProfile.check(packs.values.map((p) => p.info.language));
    feature = FeatureUnit.values.byName(vocabularyProfile.feature);
    unit = TopicUnit.values.byName(vocabularyProfile.documentUnit);
    for (final pack in packs.values) {
      if (feature == FeatureUnit.lemma && !pack.hasLayer('lemma~')) {
        throw FormatException('${pack.info.id} lacks the requested lemma layer');
      }
      if (vocabularyProfile.allowedPos.isNotEmpty &&
          pack.layer('pos') == null &&
          pack.layer('upos') == null) {
        throw FormatException('${pack.info.id} lacks the requested POS layer');
      }
    }
    minDocFreq = vocabularyProfile.minDocFreq;
    maxDocFreqRatio = vocabularyProfile.maxDocFreqRatio;
    minTermLength = vocabularyProfile.minTermLength;
    chunkTokens = vocabularyProfile.chunkTokens;
    stopwords = vocabularyProfile.excludeTerms.toSet();
    allowedPos = vocabularyProfile.allowedPos;
    removeStopwords = vocabularyProfile.presetTerms.isNotEmpty;
  }
  final effectiveIters = iterations.clamp(10, 1000);
  final effectiveChunk = chunkTokens.clamp(15, 5000);
  final effectiveTopWords = topWords.clamp(3, 50);
  final effectiveTopDocs = topDocs.clamp(1, 30);
  final effectiveAlpha = (alpha ?? (50.0 / topicCount).clamp(0.05, 1.0)).clamp(0.001, 10.0);
  final effectiveBeta = beta.clamp(0.0001, 2.0);

  final customStops = parseLexicalExclusionTerms(stopwords.join(','));
  final lexical =
      feature != FeatureUnit.pos && feature != FeatureUnit.morph && feature != FeatureUnit.deprel;
  final languages = packs.values.map((p) => p.info.language).toSet().toList()..sort();
  final defaultsByLanguage = {
    for (final lang in languages)
      lang:
          vocabularyProfile?.presetTerms ??
          (removeStopwords && lexical ? commonFunctionWordsV1(lang) : const <String>[]),
  };
  final stopsByLanguage = {
    for (final lang in languages)
      lang: <String>{
        if (lexical)
          for (final s in [...defaultsByLanguage[lang]!, ...customStops])
            if (fold(s, lang).trim().isNotEmpty) fold(s, lang).trim(),
      },
  };
  final unsupported = [
    if (removeStopwords && lexical)
      for (final lang in languages)
        if (defaultsByLanguage[lang]!.isEmpty) lang,
  ];
  final preprocessing = <String, Object?>{
    'stopword_policy': vocabularyProfile == null
        ? 'language_common_function_words_v1'
        : 'frozen_topic_vocabulary_v1',
    'normalization': 'pack-search-fold-v1',
    'algorithm_version': 'topic-model-v1',
    'input_sha256': {
      for (final id in (packs.keys.toList()..sort())) id: sha256Hex(packs[id]!.bytes),
    },
    'fit_settings': {
      'top_words': effectiveTopWords,
      'top_docs': effectiveTopDocs,
      'date_bin_width': dateBinWidth,
    },
    'defaults_enabled': removeStopwords,
    'applied_to_lexical_features': lexical,
    'custom_stopwords': customStops,
    'effective_stopwords': {
      for (final lang in languages) lang: stopsByLanguage[lang]!.toList()..sort(),
    },
    'unsupported_default_languages': unsupported,
    'input_pack_tokens': packs.values.fold<int>(0, (n, p) => n + p.tokenCount),
    'min_term_length': minTermLength,
    'min_doc_freq_requested': minDocFreq,
    'max_doc_freq_ratio_requested': maxDocFreqRatio,
    'chunk_tokens': effectiveChunk,
  };
  final posAllow = {for (final p in allowedPos) p.trim().toUpperCase()}..remove('');
  preprocessing['allowed_pos'] = posAllow.toList()..sort();

  // Choose effective segmentation unit.
  TopicUnit resolvedUnit = unit;
  if (resolvedUnit == TopicUnit.auto) {
    final totalPassages = packs.values.fold<int>(0, (s, p) => s + p.passageCount);
    if (packs.length >= topicCount * 2) {
      resolvedUnit = TopicUnit.pack;
    } else if (totalPassages >= topicCount * 2) {
      resolvedUnit = TopicUnit.passage;
    } else {
      resolvedUnit = TopicUnit.chunk;
    }
  }

  // Export a portable policy only if the feature layer is uniform and
  // explicit. Auto/mixed-layer runs still retain their ordinary receipt.
  final effectiveFeatures = {
    for (final pack in packs.values)
      feature == FeatureUnit.auto
          ? (pack.hasLayer('lemma~') ? FeatureUnit.lemma : FeatureUnit.word)
          : feature,
  };
  if (vocabularyProfile != null) {
    preprocessing['vocabulary_profile'] = vocabularyProfile.toJson();
  } else if (languages.length == 1 &&
      effectiveFeatures.length == 1 &&
      const {FeatureUnit.word, FeatureUnit.lemma}.contains(effectiveFeatures.single) &&
      (effectiveFeatures.single != FeatureUnit.lemma ||
          packs.values.every((pack) => pack.hasLayer('lemma~'))) &&
      (posAllow.isEmpty ||
          packs.values.every((pack) => pack.layer('pos') != null || pack.layer('upos') != null))) {
    // Unusual legacy settings remain usable, but are not exported as a v1 profile.
    try {
      final profile = TopicVocabularyProfile(
        language: languages.single,
        feature: effectiveFeatures.single.name,
        documentUnit: resolvedUnit.name,
        presetTerms: defaultsByLanguage[languages.single]!,
        excludeTerms: customStops,
        minDocFreq: minDocFreq,
        maxDocFreqRatio: maxDocFreqRatio,
        minTermLength: minTermLength,
        chunkTokens: effectiveChunk,
        allowedPos: posAllow.toList(),
      );
      preprocessing['vocabulary_profile'] = profile.toJson();
    } on FormatException {
      // The unprofiled legacy run retains its recorded effective settings.
    }
  }
  preprocessing['feature_by_pack'] = {
    for (final entry in packs.entries)
      entry.key:
          (feature == FeatureUnit.auto
                  ? (entry.value.hasLayer('lemma~') ? FeatureUnit.lemma : FeatureUnit.word)
                  : feature)
              .name,
  };
  final rawDocs = <_RawTopicDoc>[];
  final sortedIds = packs.keys.toList()..sort();
  for (final packId in sortedIds) {
    final pack = packs[packId]!;
    final dateInfo = resolveDiachronicDate(pack, packYears: packYears);
    final year = dateInfo.year;
    final title = pack.info.title;
    final stopSet = stopsByLanguage[pack.info.language]!;

    if (resolvedUnit == TopicUnit.pack) {
      final allIdx = List<int>.generate(pack.tokenCount, (i) => i);
      final terms = _tmExtractPassageTerms(
        pack,
        allIdx,
        feature: feature,
        stopwords: stopSet,
        posAllow: posAllow,
        minTermLength: minTermLength,
      );
      if (terms.isNotEmpty) {
        final firstRef = pack.passageCount > 0 ? pack.refs[0] : '';
        final snippet = pack.passageCount > 0 ? _tmMakeSnippet(pack.passageText(0)) : '';
        rawDocs.add(
          _RawTopicDoc(
            docId: packId,
            packId: packId,
            ref: firstRef,
            label: title,
            year: year,
            terms: terms,
            snippet: snippet,
          ),
        );
      }
    } else if (resolvedUnit == TopicUnit.passage) {
      for (var p = 0; p < pack.passageCount; p++) {
        final s = pack.start(p);
        final e = pack.end(p);
        final idx = [for (var i = s; i < e; i++) i];
        final terms = _tmExtractPassageTerms(
          pack,
          idx,
          feature: feature,
          stopwords: stopSet,
          posAllow: posAllow,
          minTermLength: minTermLength,
        );
        if (terms.isEmpty) continue;
        final ref = pack.refs[p];
        rawDocs.add(
          _RawTopicDoc(
            docId: '$packId:$ref',
            packId: packId,
            ref: ref,
            label: '$title ($ref)',
            year: year,
            terms: terms,
            snippet: _tmMakeSnippet(pack.passageText(p)),
          ),
        );
      }
    } else {
      // Fixed-size token chunks across pack passages, recording starting passage ref.
      var currentTerms = <String>[];
      var currentRef = pack.passageCount > 0 ? pack.refs[0] : '';
      var currentSnippet = pack.passageCount > 0 ? _tmMakeSnippet(pack.passageText(0)) : '';
      var chunkIndex = 1;
      for (var p = 0; p < pack.passageCount; p++) {
        final s = pack.start(p);
        final e = pack.end(p);
        final pTerms = _tmExtractPassageTerms(
          pack,
          [for (var i = s; i < e; i++) i],
          feature: feature,
          stopwords: stopSet,
          posAllow: posAllow,
          minTermLength: minTermLength,
        );
        for (final term in pTerms) {
          if (currentTerms.isEmpty) {
            currentRef = pack.refs[p];
            currentSnippet = _tmMakeSnippet(pack.passageText(p));
          }
          currentTerms.add(term);
          if (currentTerms.length >= effectiveChunk) {
            rawDocs.add(
              _RawTopicDoc(
                docId: '$packId#chunk$chunkIndex',
                packId: packId,
                ref: currentRef,
                label: '$title [chunk $chunkIndex @ $currentRef]',
                year: year,
                terms: currentTerms,
                snippet: currentSnippet,
              ),
            );
            currentTerms = <String>[];
            chunkIndex++;
          }
        }
      }
      if (currentTerms.isNotEmpty) {
        rawDocs.add(
          _RawTopicDoc(
            docId: '$packId#chunk$chunkIndex',
            packId: packId,
            ref: currentRef,
            label: '$title [chunk $chunkIndex @ $currentRef]',
            year: year,
            terms: currentTerms,
            snippet: currentSnippet,
          ),
        );
      }
    }
  }

  preprocessing['tokens_after_lexical_and_pos_filter'] = rawDocs.fold<int>(
    0,
    (n, d) => n + d.terms.length,
  );
  preprocessing['documents_before_df_filter'] = rawDocs.length;
  final warnings = <String>[
    if (unsupported.isNotEmpty)
      'No default stopword preset for: ${unsupported.join(', ')}; custom terms still apply.',
  ];
  if (rawDocs.isEmpty) {
    return TopicModelResult(
      algorithm: algorithm,
      topicCount: topicCount,
      unit: resolvedUnit,
      featureUnit: feature,
      seed: seed,
      iterations: effectiveIters,
      alpha: effectiveAlpha,
      beta: effectiveBeta,
      documentCount: 0,
      vocabularySize: 0,
      totalTokens: 0,
      meanUmassCoherence: 0.0,
      meanNpmiCoherence: 0.0,
      fitMetricName: algorithm == TopicAlgorithm.lda ? 'perplexity' : 'frobenius_error',
      fitMetricValue: 0.0,
      topics: const [],
      documents: const [],
      diachronicBins: const [],
      warnings: [...warnings, 'No eligible tokens remained after stopword/length/POS filtering.'],
      preprocessing: Map.unmodifiable(preprocessing),
    );
  }

  // Compute document frequency and filter vocabulary.
  final df = <String, int>{};
  for (final d in rawDocs) {
    for (final w in d.terms.toSet()) {
      df[w] = (df[w] ?? 0) + 1;
    }
  }
  var maxDf = math.max(1, (rawDocs.length * maxDocFreqRatio).floor());
  var effMinDf = minDocFreq.clamp(1, rawDocs.length);

  List<String> buildVocab(int minDfBound, int maxDfBound) {
    final v = <String>[];
    for (final e in df.entries) {
      if (e.value >= minDfBound && e.value <= maxDfBound) v.add(e.key);
    }
    v.sort();
    return v;
  }

  var vocab = buildVocab(effMinDf, maxDf);
  if (vocab.length < topicCount * 2) {
    // Relax thresholds gracefully on tiny corpora, disclosing honestly.
    if (effMinDf != 1 || maxDf != rawDocs.length) {
      effMinDf = 1;
      maxDf = rawDocs.length;
      vocab = buildVocab(effMinDf, maxDf);
      warnings.add(
        'Relaxed minDocFreq/maxDocFreqRatio to retain vocabulary (${vocab.length} terms) for K=$topicCount.',
      );
    }
  }
  preprocessing['min_doc_freq_effective'] = effMinDf;
  preprocessing['max_doc_freq_effective'] = maxDf;
  if (vocab.isEmpty) {
    warnings.add('Vocabulary is empty after filtering.');
    return TopicModelResult(
      algorithm: algorithm,
      topicCount: topicCount,
      unit: resolvedUnit,
      featureUnit: feature,
      seed: seed,
      iterations: effectiveIters,
      alpha: effectiveAlpha,
      beta: effectiveBeta,
      documentCount: rawDocs.length,
      vocabularySize: 0,
      totalTokens: 0,
      meanUmassCoherence: 0.0,
      meanNpmiCoherence: 0.0,
      fitMetricName: algorithm == TopicAlgorithm.lda ? 'perplexity' : 'frobenius_error',
      fitMetricValue: 0.0,
      topics: const [],
      documents: const [],
      diachronicBins: const [],
      warnings: warnings,
      preprocessing: Map.unmodifiable(preprocessing),
    );
  }

  final vocabIndex = <String, int>{for (var i = 0; i < vocab.length; i++) vocab[i]: i};
  final keptDocs = <_RawTopicDoc>[];
  final docWordIds = <List<int>>[];
  var totalTokens = 0;
  for (final d in rawDocs) {
    final ids = <int>[];
    for (final t in d.terms) {
      final idx = vocabIndex[t];
      if (idx != null) ids.add(idx);
    }
    if (ids.isNotEmpty) {
      keptDocs.add(d);
      docWordIds.add(ids);
      totalTokens += ids.length;
    }
  }

  if (keptDocs.length < topicCount) {
    warnings.add(
      'Document count (${keptDocs.length}) is smaller than K=$topicCount; consider fewer topics or --unit=chunk.',
    );
  }

  final D = keptDocs.length;
  final V = vocab.length;
  final K = topicCount;

  // Estimate phi (K x V topic-word probabilities), theta (D x K doc-topic
  // proportions), topicWordCounts (K x V), and fitMetricValue.
  late List<List<double>> phi;
  late List<List<double>> theta;
  late List<List<double>> topicWordWeights;
  late double fitMetricValue;
  final String fitMetricName = algorithm == TopicAlgorithm.lda ? 'perplexity' : 'frobenius_error';

  if (algorithm == TopicAlgorithm.lda) {
    final ldaOut = _runCollapsedGibbsLda(
      docWordIds: docWordIds,
      vocabSize: V,
      topicCount: K,
      iterations: effectiveIters,
      alpha: effectiveAlpha,
      beta: effectiveBeta,
      seed: seed,
    );
    phi = ldaOut.phi;
    theta = ldaOut.theta;
    topicWordWeights = ldaOut.topicWordCounts;
    fitMetricValue = ldaOut.perplexity;
  } else {
    final nmfOut = _runMultiplicativeNmf(
      docWordIds: docWordIds,
      vocabSize: V,
      topicCount: K,
      iterations: effectiveIters,
      seed: seed,
    );
    phi = nmfOut.phi;
    theta = nmfOut.theta;
    topicWordWeights = nmfOut.topicWordWeights;
    fitMetricValue = nmfOut.frobeniusError;
  }

  // Canonicalize topic order deterministically by descending corpus share (tie-break top term).
  final shares = List<double>.filled(K, 0.0);
  for (var d = 0; d < D; d++) {
    for (var k = 0; k < K; k++) {
      shares[k] += theta[d][k];
    }
  }
  for (var k = 0; k < K; k++) {
    shares[k] = D > 0 ? shares[k] / D : 0.0;
  }
  final order = List<int>.generate(K, (i) => i)..sort((a, b) => shares[b].compareTo(shares[a]));

  final orderedPhi = [for (final k in order) phi[k]];
  final orderedWeights = [for (final k in order) topicWordWeights[k]];
  final orderedShares = [for (final k in order) shares[k]];
  final orderedTheta = [
    for (var d = 0; d < D; d++) [for (final k in order) theta[d][k]],
  ];

  // Compute FREX scores (Bischof & Airoldi 2012, w = 0.5).
  final frexMatrix = _computeFrex(orderedPhi, w: 0.5);

  // Precompute document-term presence sets for UMass & NPMI coherence.
  final docSets = [for (final ids in docWordIds) ids.toSet()];
  final wordDocFreq = List<int>.filled(V, 0);
  for (final s in docSets) {
    for (final v in s) {
      wordDocFreq[v]++;
    }
  }

  // Build topic summaries.
  final summaries = <TopicSummary>[];
  var sumUmass = 0.0;
  var sumNpmi = 0.0;

  for (var k = 0; k < K; k++) {
    final probIdx = List<int>.generate(V, (i) => i)
      ..sort((a, b) {
        final c = orderedPhi[k][b].compareTo(orderedPhi[k][a]);
        return c != 0 ? c : vocab[a].compareTo(vocab[b]);
      });
    final frexIdx = List<int>.generate(V, (i) => i)
      ..sort((a, b) {
        final c = frexMatrix[k][b].compareTo(frexMatrix[k][a]);
        return c != 0 ? c : orderedPhi[k][b].compareTo(orderedPhi[k][a]);
      });

    final topTermIndices = probIdx.take(effectiveTopWords).toList();
    final frexTermIndices = frexIdx.take(effectiveTopWords).toList();

    final topTerms = [
      for (final v in topTermIndices)
        TopicTerm(
          term: vocab[v],
          probability: orderedPhi[k][v],
          frex: frexMatrix[k][v],
          count: orderedWeights[k][v],
        ),
    ];
    final frexTerms = [
      for (final v in frexTermIndices)
        TopicTerm(
          term: vocab[v],
          probability: orderedPhi[k][v],
          frex: frexMatrix[k][v],
          count: orderedWeights[k][v],
        ),
    ];

    final coh = _topicCoherence(
      topWordIndices: topTermIndices.take(10).toList(),
      docSets: docSets,
      wordDocFreq: wordDocFreq,
    );
    sumUmass += coh.umass;
    sumNpmi += coh.npmi;

    // Representative documents for topic k.
    final docOrder = List<int>.generate(D, (i) => i)
      ..sort((a, b) => orderedTheta[b][k].compareTo(orderedTheta[a][k]));
    final topDocuments = <TopicTopDocument>[];
    for (final d in docOrder.take(effectiveTopDocs)) {
      if (orderedTheta[d][k] <= 0) continue;
      final raw = keptDocs[d];
      topDocuments.add(
        TopicTopDocument(
          packId: raw.packId,
          docId: raw.docId,
          ref: raw.ref,
          label: raw.label,
          proportion: orderedTheta[d][k],
          tokens: docWordIds[d].length,
          snippet: raw.snippet,
        ),
      );
    }

    final labelWords = frexTerms.take(3).map((e) => e.term).toList();
    final label = labelWords.isNotEmpty
        ? labelWords.join(' / ')
        : topTerms.take(3).map((e) => e.term).join(' / ');

    summaries.add(
      TopicSummary(
        topicId: k + 1,
        label: label,
        corpusShare: orderedShares[k],
        umassCoherence: coh.umass,
        npmiCoherence: coh.npmi,
        topTerms: topTerms,
        frexTerms: frexTerms,
        topDocuments: topDocuments,
      ),
    );
  }

  // Document distributions.
  final docDists = <TopicDocumentDistribution>[];
  for (var d = 0; d < D; d++) {
    var bestK = 0;
    var bestVal = -1.0;
    for (var k = 0; k < K; k++) {
      if (orderedTheta[d][k] > bestVal) {
        bestVal = orderedTheta[d][k];
        bestK = k;
      }
    }
    final raw = keptDocs[d];
    docDists.add(
      TopicDocumentDistribution(
        docId: raw.docId,
        packId: raw.packId,
        ref: raw.ref,
        label: raw.label,
        year: raw.year,
        tokens: docWordIds[d].length,
        proportions: orderedTheta[d],
        dominantTopic: bestK + 1,
      ),
    );
  }

  // Diachronic topic-over-time bins when at least one document has a date.
  final diachronicBins = <TopicDiachronicBin>[];
  final datedDocs = docDists.where((d) => d.year != null).toList();
  if (datedDocs.isNotEmpty) {
    final binW = dateBinWidth.clamp(10, 500);
    final grouped = <int, List<TopicDocumentDistribution>>{};
    for (final d in datedDocs) {
      final y = d.year!;
      final start = (y >= 0 ? (y ~/ binW) : ((y - binW + 1) ~/ binW)) * binW;
      (grouped[start] ??= []).add(d);
    }
    final binStarts = grouped.keys.toList()..sort();
    for (final start in binStarts) {
      final items = grouped[start]!;
      final means = List<double>.filled(K, 0.0);
      for (final d in items) {
        for (var k = 0; k < K; k++) {
          means[k] += d.proportions[k];
        }
      }
      for (var k = 0; k < K; k++) {
        means[k] /= items.length;
      }
      final end = start + binW - 1;
      diachronicBins.add(
        TopicDiachronicBin(
          binLabel: '${_formatYear(start)}–${_formatYear(end)}',
          startYear: start,
          endYear: end,
          docCount: items.length,
          meanProportions: means,
        ),
      );
    }
    final undated = docDists.length - datedDocs.length;
    if (undated > 0) {
      warnings.add(
        '$undated of ${docDists.length} modeled documents had no date metadata and were omitted from diachronic topic bins.',
      );
    }
  }

  return TopicModelResult(
    algorithm: algorithm,
    topicCount: K,
    unit: resolvedUnit,
    featureUnit: feature,
    seed: seed,
    iterations: effectiveIters,
    alpha: effectiveAlpha,
    beta: effectiveBeta,
    documentCount: D,
    vocabularySize: V,
    totalTokens: totalTokens,
    meanUmassCoherence: K > 0 ? sumUmass / K : 0.0,
    meanNpmiCoherence: K > 0 ? sumNpmi / K : 0.0,
    fitMetricName: fitMetricName,
    fitMetricValue: fitMetricValue,
    topics: summaries,
    documents: docDists,
    diachronicBins: diachronicBins,
    warnings: warnings,
    preprocessing: Map.unmodifiable(preprocessing),
  );
}

String _formatYear(int y) => y < 0 ? '${-y} BCE' : '$y CE';

({
  List<List<double>> phi,
  List<List<double>> theta,
  List<List<double>> topicWordCounts,
  double perplexity,
})
_runCollapsedGibbsLda({
  required List<List<int>> docWordIds,
  required int vocabSize,
  required int topicCount,
  required int iterations,
  required double alpha,
  required double beta,
  required int seed,
}) {
  final rng = math.Random(seed);
  final D = docWordIds.length;
  final V = vocabSize;
  final K = topicCount;
  final vBeta = V * beta;
  final kAlpha = K * alpha;

  final z = <List<int>>[];
  final nDocTopic = List.generate(D, (_) => List<int>.filled(K, 0));
  final nTopicWord = List.generate(K, (_) => List<int>.filled(V, 0));
  final nTopicTotal = List<int>.filled(K, 0);
  final nDocTotal = List<int>.filled(D, 0);

  for (var d = 0; d < D; d++) {
    final words = docWordIds[d];
    final zd = List<int>.filled(words.length, 0);
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      final k = rng.nextInt(K);
      zd[i] = k;
      nDocTopic[d][k]++;
      nTopicWord[k][w]++;
      nTopicTotal[k]++;
      nDocTotal[d]++;
    }
    z.add(zd);
  }

  final probs = List<double>.filled(K, 0.0);
  final burnIn = (iterations * 0.6).floor();
  final phiAccum = List.generate(K, (_) => List<double>.filled(V, 0.0));
  final thetaAccum = List.generate(D, (_) => List<double>.filled(K, 0.0));
  var samples = 0;

  for (var iter = 0; iter < iterations; iter++) {
    for (var d = 0; d < D; d++) {
      final words = docWordIds[d];
      final zd = z[d];
      final docCounts = nDocTopic[d];
      for (var i = 0; i < words.length; i++) {
        final w = words[i];
        final oldK = zd[i];
        docCounts[oldK]--;
        nTopicWord[oldK][w]--;
        nTopicTotal[oldK]--;

        var sum = 0.0;
        for (var k = 0; k < K; k++) {
          final p = (docCounts[k] + alpha) * ((nTopicWord[k][w] + beta) / (nTopicTotal[k] + vBeta));
          probs[k] = p;
          sum += p;
        }
        var u = rng.nextDouble() * sum;
        var newK = K - 1;
        for (var k = 0; k < K; k++) {
          u -= probs[k];
          if (u <= 0) {
            newK = k;
            break;
          }
        }
        zd[i] = newK;
        docCounts[newK]++;
        nTopicWord[newK][w]++;
        nTopicTotal[newK]++;
      }
    }

    if (iter >= burnIn && (iter - burnIn) % 2 == 0) {
      samples++;
      for (var k = 0; k < K; k++) {
        final denom = nTopicTotal[k] + vBeta;
        for (var v = 0; v < V; v++) {
          phiAccum[k][v] += (nTopicWord[k][v] + beta) / denom;
        }
      }
      for (var d = 0; d < D; d++) {
        final denom = nDocTotal[d] + kAlpha;
        for (var k = 0; k < K; k++) {
          thetaAccum[d][k] += (nDocTopic[d][k] + alpha) / denom;
        }
      }
    }
  }

  if (samples == 0) {
    samples = 1;
    for (var k = 0; k < K; k++) {
      final denom = nTopicTotal[k] + vBeta;
      for (var v = 0; v < V; v++) {
        phiAccum[k][v] = (nTopicWord[k][v] + beta) / denom;
      }
    }
    for (var d = 0; d < D; d++) {
      final denom = nDocTotal[d] + kAlpha;
      for (var k = 0; k < K; k++) {
        thetaAccum[d][k] = (nDocTopic[d][k] + alpha) / denom;
      }
    }
  }

  final phi = List.generate(K, (k) => List.generate(V, (v) => phiAccum[k][v] / samples));
  final theta = List.generate(D, (d) => List.generate(K, (k) => thetaAccum[d][k] / samples));
  final counts = List.generate(K, (k) => List.generate(V, (v) => nTopicWord[k][v].toDouble()));

  // Compute training log-likelihood perplexity exp(-sum log P(w|d) / N).
  var logLik = 0.0;
  var nTok = 0;
  for (var d = 0; d < D; d++) {
    for (final w in docWordIds[d]) {
      var p = 0.0;
      for (var k = 0; k < K; k++) {
        p += theta[d][k] * phi[k][w];
      }
      logLik += math.log(p > 1e-12 ? p : 1e-12);
      nTok++;
    }
  }
  final perplexity = nTok > 0 ? math.exp(-logLik / nTok) : 0.0;
  return (phi: phi, theta: theta, topicWordCounts: counts, perplexity: perplexity);
}

({
  List<List<double>> phi,
  List<List<double>> theta,
  List<List<double>> topicWordWeights,
  double frobeniusError,
})
_runMultiplicativeNmf({
  required List<List<int>> docWordIds,
  required int vocabSize,
  required int topicCount,
  required int iterations,
  required int seed,
}) {
  final rng = math.Random(seed);
  final D = docWordIds.length;
  final V = vocabSize;
  final K = topicCount;

  // Build TF-IDF matrix X (D x V).
  final df = List<int>.filled(V, 0);
  final tf = List.generate(D, (_) => <int, int>{});
  for (var d = 0; d < D; d++) {
    final map = tf[d];
    for (final w in docWordIds[d]) {
      map[w] = (map[w] ?? 0) + 1;
    }
    for (final w in map.keys) {
      df[w]++;
    }
  }
  final idf = List<double>.generate(V, (v) => math.log((1.0 + D) / (1.0 + df[v])) + 1.0);
  final X = List.generate(D, (d) {
    final row = List<double>.filled(V, 0.0);
    var normSq = 0.0;
    for (final e in tf[d].entries) {
      final val = (1.0 + math.log(e.value.toDouble())) * idf[e.key];
      row[e.key] = val;
      normSq += val * val;
    }
    final norm = normSq > 0 ? math.sqrt(normSq) : 1.0;
    for (final k in tf[d].keys) {
      row[k] /= norm;
    }
    return row;
  });

  // Initialize W (D x K) and H (K x V) strictly positive.
  final W = List.generate(D, (_) => List.generate(K, (_) => 0.1 + rng.nextDouble()));
  final H = List.generate(K, (_) => List.generate(V, (_) => 0.1 + rng.nextDouble()));
  const eps = 1e-10;

  for (var iter = 0; iter < iterations; iter++) {
    // Update H: H <- H * (W^T X) / (W^T W H + eps)
    final wtW = List.generate(K, (_) => List<double>.filled(K, 0.0));
    for (var i = 0; i < K; i++) {
      for (var j = 0; j < K; j++) {
        var s = 0.0;
        for (var d = 0; d < D; d++) {
          s += W[d][i] * W[d][j];
        }
        wtW[i][j] = s;
      }
    }
    for (var k = 0; k < K; k++) {
      for (var v = 0; v < V; v++) {
        var num = 0.0;
        for (var d = 0; d < D; d++) {
          num += W[d][k] * X[d][v];
        }
        var den = eps;
        for (var j = 0; j < K; j++) {
          den += wtW[k][j] * H[j][v];
        }
        H[k][v] = H[k][v] * (num / den);
      }
    }

    // Update W: W <- W * (X H^T) / (W H H^T + eps)
    final hHt = List.generate(K, (_) => List<double>.filled(K, 0.0));
    for (var i = 0; i < K; i++) {
      for (var j = 0; j < K; j++) {
        var s = 0.0;
        for (var v = 0; v < V; v++) {
          s += H[i][v] * H[j][v];
        }
        hHt[i][j] = s;
      }
    }
    for (var d = 0; d < D; d++) {
      for (var k = 0; k < K; k++) {
        var num = 0.0;
        for (var v = 0; v < V; v++) {
          num += X[d][v] * H[k][v];
        }
        var den = eps;
        for (var j = 0; j < K; j++) {
          den += W[d][j] * hHt[j][k];
        }
        W[d][k] = W[d][k] * (num / den);
      }
    }
  }

  // Frobenius reconstruction error ||X - WH||_F.
  var errSq = 0.0;
  for (var d = 0; d < D; d++) {
    for (var v = 0; v < V; v++) {
      var pred = 0.0;
      for (var k = 0; k < K; k++) {
        pred += W[d][k] * H[k][v];
      }
      final diff = X[d][v] - pred;
      errSq += diff * diff;
    }
  }

  // Normalize rows of H -> phi and rows of W -> theta.
  final phi = List.generate(K, (k) {
    final sum = H[k].fold<double>(0.0, (a, b) => a + b);
    if (sum <= 0) return List<double>.filled(V, 1.0 / V);
    return [for (final x in H[k]) x / sum];
  });
  final theta = List.generate(D, (d) {
    final sum = W[d].fold<double>(0.0, (a, b) => a + b);
    if (sum <= 0) return List<double>.filled(K, 1.0 / K);
    return [for (final x in W[d]) x / sum];
  });

  return (phi: phi, theta: theta, topicWordWeights: H, frobeniusError: math.sqrt(errSq));
}

List<List<double>> _computeFrex(List<List<double>> phi, {double w = 0.5}) {
  final K = phi.length;
  if (K == 0) return const [];
  final V = phi[0].length;

  // Exclusivity: phi[k][v] / sum_j phi[j][v].
  final excl = List.generate(K, (_) => List<double>.filled(V, 0.0));
  for (var v = 0; v < V; v++) {
    var colSum = 0.0;
    for (var k = 0; k < K; k++) {
      colSum += phi[k][v];
    }
    for (var k = 0; k < K; k++) {
      excl[k][v] = colSum > 0 ? phi[k][v] / colSum : 0.0;
    }
  }

  List<double> ecdfRank(List<double> vals) {
    final n = vals.length;
    final idx = List<int>.generate(n, (i) => i)..sort((a, b) => vals[a].compareTo(vals[b]));
    final ranks = List<double>.filled(n, 0.0);
    for (var r = 0; r < n; r++) {
      ranks[idx[r]] = (r + 1) / n;
    }
    return ranks;
  }

  final out = List.generate(K, (_) => List<double>.filled(V, 0.0));
  for (var k = 0; k < K; k++) {
    final rFreq = ecdfRank(phi[k]);
    final rExcl = ecdfRank(excl[k]);
    for (var v = 0; v < V; v++) {
      final denom = (w / (rExcl[v] + 1e-9)) + ((1.0 - w) / (rFreq[v] + 1e-9));
      out[k][v] = denom > 0 ? 1.0 / denom : 0.0;
    }
  }
  return out;
}

({double umass, double npmi}) _topicCoherence({
  required List<int> topWordIndices,
  required List<Set<int>> docSets,
  required List<int> wordDocFreq,
}) {
  final m = topWordIndices.length;
  final D = docSets.length;
  if (m < 2 || D == 0) return (umass: 0.0, npmi: 0.0);

  var umassSum = 0.0;
  var npmiSum = 0.0;
  var pairs = 0;
  const eps = 1e-9;

  for (var i = 1; i < m; i++) {
    final wi = topWordIndices[i];
    final dfI = wordDocFreq[wi];
    for (var j = 0; j < i; j++) {
      final wj = topWordIndices[j];
      final dfJ = wordDocFreq[wj];
      var coDoc = 0;
      for (final s in docSets) {
        if (s.contains(wi) && s.contains(wj)) coDoc++;
      }
      // UMass: log((D(wi, wj) + 1) / D(wj))
      umassSum += math.log((coDoc + 1.0) / (dfJ + eps));

      // NPMI: pmi / -log(p(wi, wj))
      final pI = (dfI + eps) / D;
      final pJ = (dfJ + eps) / D;
      final pIJ = (coDoc + eps) / D;
      final pmi = math.log(pIJ / (pI * pJ));
      final denom = -math.log(pIJ);
      final npmi = denom > 1e-9 ? (pmi / denom).clamp(-1.0, 1.0) : 0.0;
      npmiSum += npmi;
      pairs++;
    }
  }
  return (umass: pairs > 0 ? umassSum / pairs : 0.0, npmi: pairs > 0 ? npmiSum / pairs : 0.0);
}
