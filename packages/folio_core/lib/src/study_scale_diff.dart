import 'dart:convert';
import 'dart:math' as math;

import 'licence.dart';
import 'methods_appendix.dart';
import 'pack.dart';
import 'research_reuse.dart';
import 'sidecar_index.dart';
import 'study_benchmark.dart';
import 'text_reuse.dart';

// ---------------------------------------------------------------------------
// STUDY-14: Multi-Scale Latency, Cancellation Parity & Privacy-Safe Run Diff
// Pure Dart, zero dart:io (works identically in CLI, MCP, Flutter & Browser).
// ---------------------------------------------------------------------------

double _r4(double v) => v.isFinite ? (v * 10000).roundToDouble() / 10000 : 0.0;

String _csvCell(String s) {
  final safe = s.isNotEmpty && const {'=', '+', '-', '@', '\t', '\r'}.contains(s[0]) ? "'$s" : s;
  if (safe.contains(',') || safe.contains('"') || safe.contains('\n') || safe.contains('\r')) {
    return '"${safe.replaceAll('"', '""')}"';
  }
  return safe;
}

double _pct(List<double> sorted, double p) {
  if (sorted.isEmpty) return 0.0;
  final idx = ((sorted.length - 1) * p).round().clamp(0, sorted.length - 1);
  return sorted[idx];
}

/// Cooperative cancellation token for long-running index/query/reuse jobs.
class StudyCancellationToken {
  bool _cancelled = false;
  int _checks = 0;

  bool get isCancelled => _cancelled;
  int get checkCount => _checks;

  void cancel() {
    _cancelled = true;
  }

  void check([int processed = 0]) {
    _checks++;
    if (_cancelled) {
      throw StudyCancelledException(processed: processed);
    }
  }
}

/// Thrown when a [StudyCancellationToken] cancels an in-flight study operation.
class StudyCancelledException implements Exception {
  const StudyCancelledException({this.processed = 0});

  final int processed;

  @override
  String toString() => 'Study operation cancelled after $processed units';
}

// ---------------------------------------------------------------------------
// Deterministic Distinct-Work Multi-Scale Corpus Generator
// ---------------------------------------------------------------------------

const _workAuthors = <String>[
  'Aurelius Severus',
  'Cassiodorus Minor',
  'Hildegardis Scriptrix',
  'Boethius Glossator',
  'Alcuinus Magister',
  'Anselmus Cantor',
  'Petrus Dialecticvs',
  'Gundissalinus Interpres',
  'Albertus Physicus',
  'Nicolaus Cosmographus',
];

const _workDomains = <({String topic, List<String> nouns, List<String> verbs, List<String> adjs})>[
  (
    topic: 'De Sapientia',
    nouns: ['sapientia', 'ratio', 'intellectus', 'veritas', 'scientia', 'principium'],
    verbs: ['docet', 'quaerit', 'illuminat', 'demonstrat', 'contemplatur', 'ordinat'],
    adjs: ['aeterna', 'certa', 'pura', 'prima', 'vera', 'divina'],
  ),
  (
    topic: 'De Natura Rerum',
    nouns: ['natura', 'motus', 'tempus', 'locus', 'elementum', 'corpus'],
    verbs: ['movet', 'mutat', 'generat', 'servat', 'mensurat', 'regit'],
    adjs: ['naturalis', 'perpetuus', 'continuus', 'caelestis', 'stabilis', 'simplex'],
  ),
  (
    topic: 'De Civitate et Lege',
    nouns: ['lex', 'civitas', 'iustitia', 'pax', 'populus', 'consilium'],
    verbs: ['regit', 'defendit', 'constituit', 'iudicat', 'servat', 'auget'],
    adjs: ['iusta', 'communis', 'publica', 'antiqua', 'salubris', 'recta'],
  ),
  (
    topic: 'De Anima et Sensu',
    nouns: ['anima', 'sensus', 'memoria', 'voluntas', 'virtus', 'habitus'],
    verbs: ['sentit', 'cogitat', 'meminit', 'eligit', 'perficit', 'discernit'],
    adjs: ['rationalis', 'interior', 'nobilis', 'activa', 'libera', 'clara'],
  ),
  (
    topic: 'De Musica et Numero',
    nouns: ['numerus', 'harmonia', 'proportio', 'modus', 'mensura', 'sonus'],
    verbs: ['consonat', 'numerat', 'temperat', 'dividit', 'coniungit', 'aequat'],
    adjs: ['consonus', 'duplex', 'harmonicus', 'ordinatus', 'aequalis', 'subtilis'],
  ),
  (
    topic: 'De Logica et Sermone',
    nouns: ['sermo', 'nomen', 'signum', 'syllogismus', 'terminus', 'propositio'],
    verbs: ['significat', 'probat', 'concludit', 'definit', 'distinguit', 'affirmat'],
    adjs: ['universalis', 'singularis', 'necessarius', 'manifestus', 'proprius', 'verus'],
  ),
  (
    topic: 'De Astris et Orbe',
    nouns: ['stella', 'orbis', 'lumen', 'cursus', 'caelum', 'centrum'],
    verbs: ['fulget', 'volvitur', 'ascendit', 'declinat', 'observat', 'describit'],
    adjs: ['lucidus', 'circularis', 'altus', 'fixus', 'regularis', 'splendidus'],
  ),
  (
    topic: 'De Historia Chronica',
    nouns: ['annus', 'regnum', 'urbs', 'chronica', 'testis', 'epistola'],
    verbs: ['narrat', 'scripsit', 'condidit', 'tradidit', 'memorat', 'testatur'],
    adjs: ['antiquus', 'fidelis', 'notus', 'memorabilis', 'vetustus', 'clarus'],
  ),
];

/// Generates genuinely distinct synthetic Latin works (unique pack IDs, titles,
/// authors, vocabularies, and byte hashes) totalling approximately [targetTokens]
/// tokens for reproducible `STUDY-14` scale benchmarking.
///
/// Plants a small number of shared cross-work motif passages between the first
/// two works so reuse & review-key cancellation parity checks exercise real
/// aligned candidate tables without duplicating any work.
List<Pack> generateDistinctScalePacks(
  int targetTokens, {
  int seed = 42,
  int? workCount,
  int tokensPerPassage = 20,
}) {
  if (targetTokens < 100) {
    throw ArgumentError.value(targetTokens, 'targetTokens', 'Must be at least 100');
  }
  final works = (workCount ?? (targetTokens >= 500000 ? 10 : (targetTokens >= 50000 ? 6 : 4)))
      .clamp(2, 20);
  final perPassage = tokensPerPassage.clamp(10, 80);
  final totalPassages = math.max(works * 2, (targetTokens / perPassage).ceil());
  final basePassagesPerWork = totalPassages ~/ works;
  final remainder = totalPassages % works;

  final rng = math.Random(seed);
  final packs = <Pack>[];

  // Shared 10-token motif planted cleanly in works 0 and 1 for real reuse rows.
  const sharedMotif = <(String, String, String, String)>[
    ('sapientia', 'sapientia', 'NOUN', 'Case=Nom|Number=Sing'),
    ('aeterna', 'aeternus', 'ADJ', 'Case=Nom|Number=Sing'),
    ('illuminat', 'illumino', 'VERB', 'Tense=Pres|Voice=Act'),
    ('mentem', 'mens', 'NOUN', 'Case=Acc|Number=Sing'),
    ('humanam', 'humanus', 'ADJ', 'Case=Acc|Number=Sing'),
    ('per', 'per', 'ADP', ''),
    ('rationem', 'ratio', 'NOUN', 'Case=Acc|Number=Sing'),
    ('rectam', 'rectus', 'ADJ', 'Case=Acc|Number=Sing'),
    ('et', 'et', 'CCONJ', ''),
    ('veritatem', 'veritas', 'NOUN', 'Case=Acc|Number=Sing'),
  ];

  for (var w = 0; w < works; w++) {
    final domain = _workDomains[w % _workDomains.length];
    final author = _workAuthors[w % _workAuthors.length];
    final passageCount = basePassagesPerWork + (w < remainder ? 1 : 0);
    final workId = 'scale_${targetTokens}_w${(w + 1).toString().padLeft(2, '0')}';
    final builder = PackBuilder(
      PackInfo(
        id: workId,
        title: '${domain.topic} (Liber ${w + 1})',
        author: author,
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'CrispFolio STUDY-14 Deterministic Scale Fixture (CC0-1.0)',
        source: 'builtin:study-14-scale:$workId',
      ),
    );

    final workTag = 'codex${w + 1}';
    for (var p = 0; p < passageCount; p++) {
      final book = (p ~/ 50) + 1;
      final section = (p % 50) + 1;
      builder.passage('$book.$section');

      // Plant distinct motif in passage 0 and passage 1 of works 0 & 1 so
      // cancellation/restart reuse checks verify real multi-row review keys.
      if ((w == 0 || w == 1) && (p == 0 || p == 1)) {
        for (var i = 0; i < sharedMotif.length; i++) {
          final (form, lemma, pos, morph) = sharedMotif[i];
          builder.token(
            form,
            after: i == sharedMotif.length - 1 ? '. ' : ' ',
            layers: {'lemma': lemma, 'pos': pos, if (morph.isNotEmpty) 'morph': morph},
          );
        }
        // Append distinct work-unique suffix tokens so passages & packs differ.
        final suffixCount = math.max(4, perPassage - sharedMotif.length);
        for (var t = 0; t < suffixCount; t++) {
          final n = domain.nouns[(p + t + w) % domain.nouns.length];
          final v = domain.verbs[(p + t * 2 + w) % domain.verbs.length];
          final a = domain.adjs[(p + t * 3 + w) % domain.adjs.length];
          final isLast = t == suffixCount - 1;
          if (t == 0) {
            builder.token(
              '${workTag}p$p',
              after: isLast ? '.' : ' ',
              layers: const {'lemma': 'codex', 'pos': 'PROPN', 'morph': 'Case=Nom|Number=Sing'},
            );
          } else if (t % 3 == 1) {
            builder.token(
              a,
              after: isLast ? '.' : ' ',
              layers: {'lemma': a, 'pos': 'ADJ', 'morph': 'Case=Nom|Number=Sing'},
            );
          } else if (t % 3 == 2) {
            builder.token(
              v,
              after: isLast ? '.' : ' ',
              layers: {'lemma': v, 'pos': 'VERB', 'morph': 'Tense=Past|Voice=Act'},
            );
          } else {
            builder.token(
              n,
              after: isLast ? '.' : ' ',
              layers: {'lemma': n, 'pos': 'NOUN', 'morph': 'Case=Acc|Number=Sing'},
            );
          }
        }
        continue;
      }

      // General distinct passage tokens with periodic target anchor (`sapientia`
      // + past-tense verb) so realistic multi-pack queries return non-trivial hits.
      final includeTarget = (p + w) % 25 == 0;
      for (var t = 0; t < perPassage; t++) {
        final isLast = t == perPassage - 1;
        final after = isLast ? '.' : (t % 10 == 9 ? '; ' : ' ');
        if (t == 0 && includeTarget) {
          builder.token(
            'sapientia',
            after: after,
            layers: const {'lemma': 'sapientia', 'pos': 'NOUN', 'morph': 'Case=Nom|Number=Sing'},
          );
        } else if (t == 1 && includeTarget) {
          builder.token(
            'demonstravit',
            after: after,
            layers: const {'lemma': 'demonstro', 'pos': 'VERB', 'morph': 'Tense=Past|Voice=Act'},
          );
        } else if (t == 2) {
          // Work-unique marker token guaranteeing distinct texts/hashes per work.
          builder.token(
            '$workTag${(p % 97) + 1}',
            after: after,
            layers: {'lemma': workTag, 'pos': 'PROPN', 'morph': 'Case=Gen|Number=Sing'},
          );
        } else {
          final roll = rng.nextInt(10);
          if (roll < 4) {
            final n = domain.nouns[rng.nextInt(domain.nouns.length)];
            final c = roll.isEven ? 'Case=Nom|Number=Sing' : 'Case=Acc|Number=Sing';
            builder.token(n, after: after, layers: {'lemma': n, 'pos': 'NOUN', 'morph': c});
          } else if (roll < 7) {
            final v = domain.verbs[rng.nextInt(domain.verbs.length)];
            final tense = roll == 4 ? 'Tense=Past|Voice=Pass' : 'Tense=Pres|Voice=Act';
            builder.token(v, after: after, layers: {'lemma': v, 'pos': 'VERB', 'morph': tense});
          } else if (roll < 9) {
            final a = domain.adjs[rng.nextInt(domain.adjs.length)];
            builder.token(
              a,
              after: after,
              layers: {'lemma': a, 'pos': 'ADJ', 'morph': 'Case=Nom|Number=Sing'},
            );
          } else {
            const preps = ['in', 'per', 'cum', 'ex', 'de'];
            final prep = preps[rng.nextInt(preps.length)];
            builder.token(prep, after: after, layers: {'lemma': prep, 'pos': 'ADP'});
          }
        }
      }
    }
    packs.add(Pack.open(builder.build()));
  }
  return packs;
}

// ---------------------------------------------------------------------------
// Streaming First-Hit vs. Full-Completion Query + Cooperative Cancellation
// ---------------------------------------------------------------------------

/// One materialized query hit row used for streaming timing and parity checks.
class StreamingQueryHit {
  const StreamingQueryHit({
    required this.packId,
    required this.passageIndex,
    required this.ref,
    required this.tokenOffset,
  });

  final String packId;
  final int passageIndex;
  final String ref;
  final int tokenOffset;

  Map<String, Object?> toJson() => {
    'pack_id': packId,
    'passage_index': passageIndex,
    'ref': ref,
    'token_offset': tokenOffset,
  };
}

/// Separate timing receipt for first visible hit vs. full query completion.
class StreamingQueryTiming {
  const StreamingQueryTiming({
    required this.hits,
    required this.firstHitMs,
    required this.fullQueryMs,
    required this.candidatesScanned,
  });

  final List<StreamingQueryHit> hits;
  final double? firstHitMs;
  final double fullQueryMs;
  final int candidatesScanned;
}

/// Executes [query] against [index] and materializes visible [StreamingQueryHit]
/// rows passage-by-passage, recording [StreamingQueryTiming.firstHitMs] at the
/// exact instant the first visible hit is produced — separately from
/// [StreamingQueryTiming.fullQueryMs] when every candidate passage completes.
///
/// Honors cooperative [cancel] on every candidate passage; if [cancelAfter] is
/// set, triggers [cancel] automatically after scanning that many passages (for
/// deterministic mid-flight cancellation tests).
StreamingQueryTiming measureStreamingQuery(
  List<Pack> packs,
  CorpusSidecarIndex index,
  String query, {
  StudyCancellationToken? cancel,
  int? cancelAfter,
}) {
  final byId = {for (final p in packs) p.info.id: p};
  final sw = Stopwatch()..start();
  final candidates = index.parseAndQuery(query);
  final hits = <StreamingQueryHit>[];
  double? firstHitMs;
  var scanned = 0;

  for (final cand in candidates) {
    if (cancelAfter != null && scanned >= cancelAfter && cancel != null) {
      cancel.cancel();
    }
    cancel?.check(scanned);
    scanned++;
    final pack = byId[cand.packId];
    if (pack == null || cand.token < 0 || cand.token >= pack.tokenCount) continue;
    final passage = pack.passageOf(cand.token);
    final ref = pack.refs[passage];
    hits.add(
      StreamingQueryHit(
        packId: cand.packId,
        passageIndex: passage,
        ref: ref,
        tokenOffset: cand.token,
      ),
    );
    firstHitMs ??= sw.elapsedMicroseconds / 1000.0;
  }
  sw.stop();
  return StreamingQueryTiming(
    hits: hits,
    firstHitMs: firstHitMs,
    fullQueryMs: sw.elapsedMicroseconds / 1000.0,
    candidatesScanned: scanned,
  );
}

// ---------------------------------------------------------------------------
// Cancellation & Restart Parity Verification
// ---------------------------------------------------------------------------

/// Verifies that cancelling a running query + reuse job mid-flight and
/// restarting cleanly produces byte-identical result tables and review keys.
class CancellationRestartReceipt {
  const CancellationRestartReceipt({
    required this.cancelledMidflight,
    required this.processedBeforeCancel,
    required this.totalCandidates,
    required this.tablesIdentical,
    required this.reviewKeysIdentical,
    required this.queryRowCount,
    required this.reuseRowCount,
    required this.reviewKeyCount,
    required this.baselineTableSha256,
    required this.restartedTableSha256,
    required this.baselineReviewKeysSha256,
    required this.restartedReviewKeysSha256,
  });

  final bool cancelledMidflight;
  final int processedBeforeCancel;
  final int totalCandidates;
  final bool tablesIdentical;
  final bool reviewKeysIdentical;
  final int queryRowCount;
  final int reuseRowCount;
  final int reviewKeyCount;
  final String baselineTableSha256;
  final String restartedTableSha256;
  final String baselineReviewKeysSha256;
  final String restartedReviewKeysSha256;

  bool get passed => cancelledMidflight && tablesIdentical && reviewKeysIdentical;

  Map<String, Object?> toJson() => {
    'passed': passed,
    'cancelled_midflight': cancelledMidflight,
    'processed_before_cancel': processedBeforeCancel,
    'total_candidates': totalCandidates,
    'tables_identical': tablesIdentical,
    'review_keys_identical': reviewKeysIdentical,
    'query_row_count': queryRowCount,
    'reuse_row_count': reuseRowCount,
    'review_key_count': reviewKeyCount,
    'baseline_table_sha256': baselineTableSha256,
    'restarted_table_sha256': restartedTableSha256,
    'baseline_review_keys_sha256': baselineReviewKeysSha256,
    'restarted_review_keys_sha256': restartedReviewKeysSha256,
  };
}

/// Runs a full baseline (query table + reuse review keys), cancels a mid-flight
/// execution via [StudyCancellationToken], then restarts cleanly and asserts
/// identical table rows and review keys.
CancellationRestartReceipt verifyCancellationRestartParity(
  List<Pack> packs,
  CorpusSidecarIndex index,
  String query,
) {
  List<Map<String, Object?>> runReuse(List<Pack> input) {
    if (input.length < 2) return const [];
    // Bound reuse parity check to the first two works so even 1M-token runs
    // verify real review-key parity cleanly in milliseconds.
    final pair = input.take(2).toList();
    return researchReuse(
      [pair[0]],
      [pair[1]],
      recipe: const ReuseRecipe(mode: ReuseMode.verbatim, minAlignedTokens: 5, maxResults: 50),
      marking: 'all',
    );
  }

  ({String tableHash, String reviewHash, int qRows, int rRows, int keys}) runFull() {
    final q = measureStreamingQuery(packs, index, query);
    final reuseRows = runReuse(packs);
    // Strip passage text before hashing structural tables for determinism.
    final canonicalTable = {
      'query_hits': [for (final h in q.hits) h.toJson()],
      'reuse_rows': [
        for (final r in reuseRows)
          {
            'review_key': r['review_key'],
            'target_id': r['target_id'],
            'target_ref': r['target_ref'],
            'target_start': r['target_start'],
            'target_end': r['target_end'],
            'source_id': r['source_id'],
            'source_ref': r['source_ref'],
            'source_start': r['source_start'],
            'source_end': r['source_end'],
            'aligned_tokens': r['aligned_tokens'],
            'tier': r['tier'],
          },
      ],
    };
    final reviewKeys = [for (final r in reuseRows) r['review_key'] as String]..sort();
    return (
      tableHash: sha256Hex(utf8.encode(jsonEncode(canonicalTable))),
      reviewHash: sha256Hex(utf8.encode(jsonEncode(reviewKeys))),
      qRows: q.hits.length,
      rRows: reuseRows.length,
      keys: reviewKeys.length,
    );
  }

  final baseline = runFull();

  // Mid-flight cancellation check.
  var cancelledMidflight = false;
  var processedBeforeCancel = 0;
  final cancelPoint = baseline.qRows > 1 ? math.max(1, baseline.qRows ~/ 3) : 0;
  final token = StudyCancellationToken();
  try {
    measureStreamingQuery(packs, index, query, cancel: token, cancelAfter: cancelPoint);
  } on StudyCancelledException catch (e) {
    cancelledMidflight = true;
    processedBeforeCancel = e.processed;
  }
  // If the query returned 0 hits, still exercise explicit pre-flight cancellation.
  if (!cancelledMidflight && baseline.qRows == 0) {
    final preToken = StudyCancellationToken()..cancel();
    try {
      preToken.check(0);
    } on StudyCancelledException {
      cancelledMidflight = true;
      processedBeforeCancel = 0;
    }
  }

  final restarted = runFull();
  return CancellationRestartReceipt(
    cancelledMidflight: cancelledMidflight,
    processedBeforeCancel: processedBeforeCancel,
    totalCandidates: baseline.qRows,
    tablesIdentical: baseline.tableHash == restarted.tableHash,
    reviewKeysIdentical: baseline.reviewHash == restarted.reviewHash,
    queryRowCount: baseline.qRows,
    reuseRowCount: baseline.rRows,
    reviewKeyCount: baseline.keys,
    baselineTableSha256: baseline.tableHash,
    restartedTableSha256: restarted.tableHash,
    baselineReviewKeysSha256: baseline.reviewHash,
    restartedReviewKeysSha256: restarted.reviewHash,
  );
}

// ---------------------------------------------------------------------------
// Multi-Scale Benchmark Report (`STUDY-14`)
// ---------------------------------------------------------------------------

/// Timing, memory, size, and cancellation receipt for one corpus scale tier.
class StudyScaleTierResult {
  const StudyScaleTierResult({
    required this.scaleLabel,
    required this.targetTokens,
    required this.actualTokens,
    required this.workCount,
    required this.passageCount,
    required this.distinctWorksVerified,
    required this.sampleCount,
    required this.coldIndexMs,
    required this.warmIndexMs,
    required this.indexBytes,
    required this.tokensPerSecond,
    required this.hitCount,
    required this.firstHitP50Ms,
    required this.firstHitP95Ms,
    required this.fullQueryP50Ms,
    required this.fullQueryP95Ms,
    this.peakRssBytes,
    this.cancellationCheck,
  });

  final String scaleLabel;
  final int targetTokens;
  final int actualTokens;
  final int workCount;
  final int passageCount;
  final bool distinctWorksVerified;
  final int sampleCount;
  final double coldIndexMs;
  final double warmIndexMs;
  final int indexBytes;
  final double tokensPerSecond;
  final int hitCount;
  final double? firstHitP50Ms;
  final double? firstHitP95Ms;
  final double fullQueryP50Ms;
  final double fullQueryP95Ms;
  final int? peakRssBytes;
  final CancellationRestartReceipt? cancellationCheck;

  Map<String, Object?> toJson() => {
    'scale_label': scaleLabel,
    'target_tokens': targetTokens,
    'actual_tokens': actualTokens,
    'work_count': workCount,
    'passage_count': passageCount,
    'distinct_works_verified': distinctWorksVerified,
    'sample_count': sampleCount,
    'cold_index_ms': _r4(coldIndexMs),
    'warm_index_ms': _r4(warmIndexMs),
    'index_bytes': indexBytes,
    'tokens_per_second': _r4(tokensPerSecond),
    'hit_count': hitCount,
    'first_hit_p50_ms': firstHitP50Ms == null ? null : _r4(firstHitP50Ms!),
    'first_hit_p95_ms': firstHitP95Ms == null ? null : _r4(firstHitP95Ms!),
    'full_query_p50_ms': _r4(fullQueryP50Ms),
    'full_query_p95_ms': _r4(fullQueryP95Ms),
    'peak_rss_bytes': peakRssBytes,
    if (cancellationCheck != null) 'cancellation_check': cancellationCheck!.toJson(),
  };
}

/// Complete reproducible `STUDY-14` scale benchmark report.
class StudyScaleReport {
  const StudyScaleReport({
    required this.suiteId,
    required this.version,
    required this.evidenceKind,
    required this.environment,
    required this.query,
    required this.seed,
    required this.sampleCount,
    required this.tiers,
    required this.reproducibleCommand,
  });

  final String suiteId;
  final String version;
  final BenchmarkEvidenceKind evidenceKind;
  final BenchmarkEnvironment environment;
  final String query;
  final int seed;
  final int sampleCount;
  final List<StudyScaleTierResult> tiers;
  final String reproducibleCommand;

  bool get allChecksPassed => tiers.every(
    (t) => t.distinctWorksVerified && (t.cancellationCheck == null || t.cancellationCheck!.passed),
  );

  Map<String, Object?> toJson() => {
    'report_kind': 'study_scale',
    'suite_id': suiteId,
    'version': version,
    'evidence_kind': evidenceKind.name,
    'environment': environment.toJson(),
    'query': query,
    'seed': seed,
    'sample_count': sampleCount,
    'all_checks_passed': allChecksPassed,
    'tiers': [for (final t in tiers) t.toJson()],
    'reproducible_command': reproducibleCommand,
  };

  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# CrispFolio Scale Benchmark Report (`$suiteId` v$version)')
      ..writeln()
      ..writeln(
        '- **Environment:** `${environment.surface}` on `${environment.platform}` '
        '(${environment.cpuCount} CPUs)'
        '${environment.notes.isEmpty ? '' : ' — ${environment.notes}'}',
      )
      ..writeln('- **Query:** `$query` · **Samples:** $sampleCount · **Seed:** $seed')
      ..writeln('- **All checks passed:** ${allChecksPassed ? 'yes' : 'NO'}')
      ..writeln()
      ..writeln(
        '| Scale | Works (distinct) | Tokens | Cold idx (ms) | Warm idx (ms) | '
        'First hit p50/p95 (ms) | Full query p50/p95 (ms) | Hits | Index (B) | Peak RSS (MiB) | Cancel parity |',
      )
      ..writeln('|---|---:|---:|---:|---:|---|---:|---:|---:|---:|---|');
    for (final t in tiers) {
      final fh = t.firstHitP50Ms == null
          ? 'n/a'
          : '${t.firstHitP50Ms!.toStringAsFixed(3)} / ${t.firstHitP95Ms!.toStringAsFixed(3)}';
      final fq = '${t.fullQueryP50Ms.toStringAsFixed(3)} / ${t.fullQueryP95Ms.toStringAsFixed(3)}';
      final rss = t.peakRssBytes == null
          ? 'n/a'
          : (t.peakRssBytes! / (1024 * 1024)).toStringAsFixed(1);
      final cancel = t.cancellationCheck == null
          ? 'skipped'
          : (t.cancellationCheck!.passed ? 'PASS' : 'FAIL');
      b.writeln(
        '| ${t.scaleLabel} | ${t.workCount} (${t.distinctWorksVerified ? 'yes' : 'NO'}) '
        '| ${t.actualTokens} | ${t.coldIndexMs.toStringAsFixed(2)} | ${t.warmIndexMs.toStringAsFixed(2)} '
        '| $fh | $fq | ${t.hitCount} | ${t.indexBytes} | $rss | $cancel |',
      );
    }
    b
      ..writeln()
      ..writeln('Reproduce: `$reproducibleCommand`');
    return b.toString();
  }

  String toCsv() {
    final b = StringBuffer()
      ..writeln(
        'scale_label,target_tokens,actual_tokens,work_count,passage_count,'
        'distinct_works_verified,sample_count,cold_index_ms,warm_index_ms,'
        'index_bytes,tokens_per_second,hit_count,first_hit_p50_ms,first_hit_p95_ms,'
        'full_query_p50_ms,full_query_p95_ms,peak_rss_bytes,cancel_parity_passed',
      );
    for (final t in tiers) {
      b.writeln(
        [
          t.scaleLabel,
          '${t.targetTokens}',
          '${t.actualTokens}',
          '${t.workCount}',
          '${t.passageCount}',
          '${t.distinctWorksVerified}',
          '${t.sampleCount}',
          '${_r4(t.coldIndexMs)}',
          '${_r4(t.warmIndexMs)}',
          '${t.indexBytes}',
          '${_r4(t.tokensPerSecond)}',
          '${t.hitCount}',
          t.firstHitP50Ms == null ? '' : '${_r4(t.firstHitP50Ms!)}',
          t.firstHitP95Ms == null ? '' : '${_r4(t.firstHitP95Ms!)}',
          '${_r4(t.fullQueryP50Ms)}',
          '${_r4(t.fullQueryP95Ms)}',
          t.peakRssBytes == null ? '' : '${t.peakRssBytes}',
          t.cancellationCheck == null ? '' : '${t.cancellationCheck!.passed}',
        ].map(_csvCell).join(','),
      );
    }
    return b.toString();
  }
}

/// Measures a single corpus tier (cold/warm indexing, index size, separate
/// first-hit vs. full-completion p50/p95 query latencies, peak RSS if provided,
/// and optional mid-flight cancellation + clean restart table/review-key parity).
StudyScaleTierResult measureStudyScaleTier(
  List<Pack> packs, {
  required String scaleLabel,
  required int targetTokens,
  String query = 'pos=VERB & feat.Tense=Past',
  int sampleCount = 9,
  bool checkCancellation = true,
  int? Function()? readPeakRssBytes,
}) {
  final samples = sampleCount.clamp(1, 100);
  final ids = <String>{};
  final hashes = <String>{};
  var totalTokens = 0;
  var totalPassages = 0;
  for (final p in packs) {
    ids.add(p.info.id);
    hashes.add(sha256Hex(p.bytes));
    totalTokens += p.tokenCount;
    totalPassages += p.passageCount;
  }
  final distinctVerified = ids.length == packs.length && hashes.length == packs.length;

  final swCold = Stopwatch()..start();
  final coldBuild = CorpusSidecarIndex.update(packs);
  swCold.stop();
  final coldIndexMs = swCold.elapsedMicroseconds / 1000.0;
  final serialized = coldBuild.index.toBytes();

  final swWarm = Stopwatch()..start();
  final warmBuild = CorpusSidecarIndex.update(packs, existing: coldBuild.index);
  swWarm.stop();
  final warmIndexMs = swWarm.elapsedMicroseconds / 1000.0;

  final firstSamples = <double>[];
  final fullSamples = <double>[];
  var hitCount = 0;

  for (var i = 0; i < samples; i++) {
    final m = measureStreamingQuery(packs, warmBuild.index, query);
    hitCount = m.hits.length;
    if (m.firstHitMs != null) firstSamples.add(m.firstHitMs!);
    fullSamples.add(m.fullQueryMs);
  }
  firstSamples.sort();
  fullSamples.sort();

  final cancelReceipt = checkCancellation
      ? verifyCancellationRestartParity(packs, warmBuild.index, query)
      : null;

  final tps = coldIndexMs > 0 ? totalTokens / (coldIndexMs / 1000.0) : totalTokens.toDouble();
  return StudyScaleTierResult(
    scaleLabel: scaleLabel,
    targetTokens: targetTokens,
    actualTokens: totalTokens,
    workCount: packs.length,
    passageCount: totalPassages,
    distinctWorksVerified: distinctVerified,
    sampleCount: samples,
    coldIndexMs: coldIndexMs,
    warmIndexMs: warmIndexMs,
    indexBytes: serialized.length,
    tokensPerSecond: tps,
    hitCount: hitCount,
    firstHitP50Ms: firstSamples.isEmpty ? null : _pct(firstSamples, 0.50),
    firstHitP95Ms: firstSamples.isEmpty ? null : _pct(firstSamples, 0.95),
    fullQueryP50Ms: _pct(fullSamples, 0.50),
    fullQueryP95Ms: _pct(fullSamples, 0.95),
    peakRssBytes: readPeakRssBytes?.call(),
    cancellationCheck: cancelReceipt,
  );
}

/// Runs the `STUDY-14` scale benchmark across one or more token scales (default
/// `10000` and `100000`, and supports `100000` + `1000000`) or an explicit list
/// of installed packs.
StudyScaleReport runStudyScaleBenchmark({
  List<int> tokenScales = const [10000, 100000],
  List<Pack>? installedPacks,
  String query = 'pos=VERB & feat.Tense=Past',
  int sampleCount = 9,
  int seed = 42,
  bool checkCancellation = true,
  BenchmarkEnvironment environment = const BenchmarkEnvironment(),
  int? Function()? readPeakRssBytes,
}) {
  final tiers = <StudyScaleTierResult>[];
  if (installedPacks != null && installedPacks.isNotEmpty) {
    final totalTok = installedPacks.fold<int>(0, (s, p) => s + p.tokenCount);
    tiers.add(
      measureStudyScaleTier(
        installedPacks,
        scaleLabel: 'installed (${installedPacks.length} packs)',
        targetTokens: totalTok,
        query: query,
        sampleCount: sampleCount,
        checkCancellation: checkCancellation,
        readPeakRssBytes: readPeakRssBytes,
      ),
    );
  } else {
    for (final scale in tokenScales) {
      final packs = generateDistinctScalePacks(scale, seed: seed);
      final label = scale >= 1000000
          ? '${(scale / 1000000).toStringAsFixed(scale % 1000000 == 0 ? 0 : 1)}M tokens'
          : scale >= 1000
          ? '${(scale / 1000).toStringAsFixed(scale % 1000 == 0 ? 0 : 1)}k tokens'
          : '$scale tokens';
      tiers.add(
        measureStudyScaleTier(
          packs,
          scaleLabel: label,
          targetTokens: scale,
          query: query,
          sampleCount: sampleCount,
          checkCancellation: checkCancellation,
          readPeakRssBytes: readPeakRssBytes,
        ),
      );
    }
  }

  final scalesArg = installedPacks != null && installedPacks.isNotEmpty
      ? 'installed'
      : tokenScales.join(',');
  return StudyScaleReport(
    suiteId: 'crispfolio-study-14-scale',
    version: '1.0.0',
    evidenceKind: installedPacks != null && installedPacks.isNotEmpty
        ? BenchmarkEvidenceKind.realEvaluation
        : BenchmarkEvidenceKind.syntheticRegression,
    environment: environment,
    query: query,
    seed: seed,
    sampleCount: sampleCount.clamp(1, 100),
    tiers: tiers,
    reproducibleCommand:
        'folio study-scale --scales=$scalesArg --samples=$sampleCount --seed=$seed '
        '--check_cancel=${checkCancellation ? 'yes' : 'no'} --format=markdown',
  );
}

// ---------------------------------------------------------------------------
// Privacy- & Rights-Safe Run-to-Run Release Diff (`STUDY-14`)
// ---------------------------------------------------------------------------

/// Classification of one case or metric change between two pinned runs.
enum StudyDiffChangeKind { regressed, improved, metricChanged, added, removed, unchanged }

/// One changed (or retained) case between baseline and candidate runs.
/// Strictly omits private reviewer notes and passage/restricted text.
class StudyDiffCaseEntry {
  const StudyDiffCaseEntry({
    required this.caseId,
    required this.category,
    required this.metric,
    required this.change,
    this.baselineStatus,
    this.candidateStatus,
    this.baselineValue,
    this.candidateValue,
    this.delta,
  });

  final String caseId;
  final String category;
  final String metric;
  final StudyDiffChangeKind change;
  final String? baselineStatus;
  final String? candidateStatus;
  final Object? baselineValue;
  final Object? candidateValue;
  final double? delta;

  Map<String, Object?> toJson() => {
    'case_id': caseId,
    'category': category,
    'metric': metric,
    'change': change.name,
    'baseline_status': baselineStatus,
    'candidate_status': candidateStatus,
    'baseline_value': baselineValue,
    'candidate_value': candidateValue,
    'delta': delta == null ? null : _r4(delta!),
  };
}

/// One timing/memory/size delta between two pinned runs at a matching scale.
class StudyDiffTimingEntry {
  const StudyDiffTimingEntry({
    required this.scale,
    required this.metric,
    required this.baselineValue,
    required this.candidateValue,
    required this.delta,
    this.percentChange,
  });

  final String scale;
  final String metric;
  final double baselineValue;
  final double candidateValue;
  final double delta;
  final double? percentChange;

  Map<String, Object?> toJson() => {
    'scale': scale,
    'metric': metric,
    'baseline_value': _r4(baselineValue),
    'candidate_value': _r4(candidateValue),
    'delta': _r4(delta),
    'percent_change': percentChange == null ? null : _r4(percentChange!),
  };
}

/// Proof receipt that private reviewer notes and restricted passage texts were
/// stripped before producing the run-to-run diff.
class StudyDiffSanitizationReceipt {
  const StudyDiffSanitizationReceipt({
    required this.privateNotesOmitted,
    required this.restrictedTextOmitted,
    required this.strippedNoteFields,
    required this.strippedTextFields,
  });

  final bool privateNotesOmitted;
  final bool restrictedTextOmitted;
  final int strippedNoteFields;
  final int strippedTextFields;

  Map<String, Object?> toJson() => {
    'private_notes_omitted': privateNotesOmitted,
    'restricted_text_omitted': restrictedTextOmitted,
    'stripped_note_fields': strippedNoteFields,
    'stripped_text_fields': strippedTextFields,
  };
}

/// Complete privacy- and rights-safe diff between two pinned runs.
class StudyRunDiffReport {
  const StudyRunDiffReport({
    required this.reportKind,
    required this.baselineLabel,
    required this.candidateLabel,
    required this.baselineSha256,
    required this.candidateSha256,
    required this.cases,
    required this.timings,
    required this.sanitization,
    required this.changedOnly,
  });

  final String reportKind;
  final String baselineLabel;
  final String candidateLabel;
  final String baselineSha256;
  final String candidateSha256;
  final List<StudyDiffCaseEntry> cases;
  final List<StudyDiffTimingEntry> timings;
  final StudyDiffSanitizationReceipt sanitization;
  final bool changedOnly;

  int get regressedCount => cases.where((c) => c.change == StudyDiffChangeKind.regressed).length;
  int get improvedCount => cases.where((c) => c.change == StudyDiffChangeKind.improved).length;
  int get metricChangedCount =>
      cases.where((c) => c.change == StudyDiffChangeKind.metricChanged).length;
  int get addedCount => cases.where((c) => c.change == StudyDiffChangeKind.added).length;
  int get removedCount => cases.where((c) => c.change == StudyDiffChangeKind.removed).length;
  int get unchangedCount => cases.where((c) => c.change == StudyDiffChangeKind.unchanged).length;
  bool get hasRegressions => regressedCount > 0;

  List<StudyDiffCaseEntry> get visibleCases =>
      changedOnly ? cases.where((c) => c.change != StudyDiffChangeKind.unchanged).toList() : cases;

  Map<String, Object?> toJson() => {
    'report_kind': 'study_diff',
    'compared_kind': reportKind,
    'baseline_label': baselineLabel,
    'candidate_label': candidateLabel,
    'baseline_sha256': baselineSha256,
    'candidate_sha256': candidateSha256,
    'changed_only': changedOnly,
    'summary': {
      'total_cases': cases.length,
      'regressed': regressedCount,
      'improved': improvedCount,
      'metric_changed': metricChangedCount,
      'added': addedCount,
      'removed': removedCount,
      'unchanged': unchangedCount,
      'has_regressions': hasRegressions,
    },
    'sanitization': sanitization.toJson(),
    'cases': [for (final c in visibleCases) c.toJson()],
    'timings': [for (final t in timings) t.toJson()],
  };

  String toText() {
    final b = StringBuffer()
      ..writeln('Study Run Diff ($reportKind): $baselineLabel → $candidateLabel')
      ..writeln(
        '  Summary: $regressedCount regressed · $improvedCount improved · '
        '$metricChangedCount changed · $addedCount added · $removedCount removed · '
        '$unchangedCount unchanged',
      )
      ..writeln(
        '  Privacy/rights: private notes & restricted passage text omitted '
        '(stripped ${sanitization.strippedNoteFields} note fields, '
        '${sanitization.strippedTextFields} text fields)',
      );
    final shown = visibleCases;
    if (shown.isEmpty) {
      b.writeln('  No case differences detected.');
    } else {
      for (final c in shown) {
        final d = c.delta == null ? '' : ' (delta=${_r4(c.delta!)})';
        b.writeln(
          '  [${c.change.name}] ${c.caseId} (${c.category}/${c.metric}): '
          '${c.baselineStatus ?? '-'} (${c.baselineValue ?? '-'}) → '
          '${c.candidateStatus ?? '-'} (${c.candidateValue ?? '-'})$d',
        );
      }
    }
    if (timings.isNotEmpty) {
      b.writeln('  Performance deltas:');
      for (final t in timings) {
        final pct = t.percentChange == null
            ? ''
            : ' (${t.percentChange! >= 0 ? '+' : ''}${t.percentChange!.toStringAsFixed(1)}%)';
        b.writeln(
          '    ${t.scale} · ${t.metric}: ${_r4(t.baselineValue)} → ${_r4(t.candidateValue)}$pct',
        );
      }
    }
    return b.toString().trimRight();
  }

  String toMarkdown() {
    final b = StringBuffer()
      ..writeln('# Study Run Diff (`$reportKind`)')
      ..writeln()
      ..writeln('- **Baseline:** `$baselineLabel` (`${baselineSha256.substring(0, 12)}`)')
      ..writeln('- **Candidate:** `$candidateLabel` (`${candidateSha256.substring(0, 12)}`)')
      ..writeln(
        '- **Summary:** **$regressedCount** regressed, **$improvedCount** improved, '
        '**$metricChangedCount** metric changed, **$addedCount** added, '
        '**$removedCount** removed, **$unchangedCount** unchanged',
      )
      ..writeln(
        '- **Sanitization:** Private notes and restricted passage text omitted '
        '(stripped `${sanitization.strippedNoteFields}` note fields, '
        '`${sanitization.strippedTextFields}` text fields).',
      )
      ..writeln();
    final shown = visibleCases;
    if (shown.isNotEmpty) {
      b
        ..writeln('## Cases')
        ..writeln()
        ..writeln('| Change | Case ID | Category | Metric | Baseline | Candidate | Delta |')
        ..writeln('|---|---|---|---|---|---|---:|');
      for (final c in shown) {
        b.writeln(
          '| `${c.change.name}` | `${c.caseId}` | `${c.category}` | `${c.metric}` '
          '| ${c.baselineStatus ?? '-'} (${c.baselineValue ?? '-'}) '
          '| ${c.candidateStatus ?? '-'} (${c.candidateValue ?? '-'}) '
          '| ${c.delta == null ? '' : _r4(c.delta!)} |',
        );
      }
      b.writeln();
    }
    if (timings.isNotEmpty) {
      b
        ..writeln('## Performance Deltas')
        ..writeln()
        ..writeln('| Scale | Metric | Baseline | Candidate | Delta | Change % |')
        ..writeln('|---|---|---:|---:|---:|---:|');
      for (final t in timings) {
        final pct = t.percentChange == null ? '' : '${t.percentChange!.toStringAsFixed(1)}%';
        b.writeln(
          '| ${t.scale} | `${t.metric}` | ${_r4(t.baselineValue)} | ${_r4(t.candidateValue)} '
          '| ${_r4(t.delta)} | $pct |',
        );
      }
    }
    return b.toString().trimRight();
  }

  String toCsv() {
    final b = StringBuffer()
      ..writeln(
        'section,id,category_or_scale,metric,change,baseline_status,candidate_status,'
        'baseline_value,candidate_value,delta,percent_change',
      );
    for (final c in visibleCases) {
      b.writeln(
        [
          'case',
          c.caseId,
          c.category,
          c.metric,
          c.change.name,
          c.baselineStatus ?? '',
          c.candidateStatus ?? '',
          '${c.baselineValue ?? ''}',
          '${c.candidateValue ?? ''}',
          c.delta == null ? '' : '${_r4(c.delta!)}',
          '',
        ].map(_csvCell).join(','),
      );
    }
    for (final t in timings) {
      b.writeln(
        [
          'timing',
          '${t.scale}:${t.metric}',
          t.scale,
          t.metric,
          t.delta == 0 ? 'unchanged' : 'metricChanged',
          '',
          '',
          '${_r4(t.baselineValue)}',
          '${_r4(t.candidateValue)}',
          '${_r4(t.delta)}',
          t.percentChange == null ? '' : '${_r4(t.percentChange!)}',
        ].map(_csvCell).join(','),
      );
    }
    return b.toString();
  }
}

const _privateNoteKeys = <String>{
  'note',
  'notes',
  'private_note',
  'private_notes',
  'reviewer_note',
  'comment',
};

const _restrictedTextKeys = <String>{
  'text',
  'target_text',
  'source_text',
  'passage_text',
  'sample_text',
  'snippet',
  'left',
  'match',
  'right',
  'context',
  'evidence',
  'quote',
};

({Object? sanitized, int strippedNotes, int strippedTexts}) _sanitizePayload(Object? value) {
  var notes = 0;
  var texts = 0;
  Object? walk(Object? node) {
    if (node is Map) {
      final out = <String, Object?>{};
      for (final entry in node.entries) {
        final k = '${entry.key}';
        final lower = k.toLowerCase();
        if (_privateNoteKeys.contains(lower)) {
          if (entry.value != null && '${entry.value}'.trim().isNotEmpty) notes++;
          continue;
        }
        if (_restrictedTextKeys.contains(lower)) {
          if (entry.value != null && '${entry.value}'.trim().isNotEmpty) texts++;
          continue;
        }
        out[k] = walk(entry.value);
      }
      return out;
    }
    if (node is List) {
      return [for (final item in node) walk(item)];
    }
    return node;
  }

  return (sanitized: walk(value), strippedNotes: notes, strippedTexts: texts);
}

String _detectRunKind(Map<String, Object?> data) {
  final explicit = (data['report_kind'] as String?)?.trim();
  if (explicit == 'study_scale') return 'study_scale';
  if (data['assertions'] is List && data['provenance'] is Map) return 'study_benchmark';
  if (data['tiers'] is List) return 'study_scale';
  if (data['tables'] is Map || data['steps'] is List) return 'research_run';
  throw const FormatException(
    'Unrecognized run JSON: expected a study-benchmark report, study-scale report, or research run.',
  );
}

double? _asDouble(Object? v) => v is num ? v.toDouble() : null;

/// Compares two pinned JSON runs (`study-benchmark`, `study-scale`, or
/// `research`), returning a structured diff that strictly omits private notes
/// and restricted passage text.
StudyRunDiffReport compareStudyRuns(
  String baselineJson,
  String candidateJson, {
  double tolerance = 1e-4,
  bool changedOnly = false,
  String? baselineName,
  String? candidateName,
}) {
  final Object? rawBase;
  final Object? rawCand;
  try {
    rawBase = jsonDecode(baselineJson);
  } on FormatException catch (e) {
    throw FormatException('Invalid baseline JSON: ${e.message}');
  }
  try {
    rawCand = jsonDecode(candidateJson);
  } on FormatException catch (e) {
    throw FormatException('Invalid candidate JSON: ${e.message}');
  }
  if (rawBase is! Map<String, Object?>) {
    throw const FormatException('Baseline JSON must be an object.');
  }
  if (rawCand is! Map<String, Object?>) {
    throw const FormatException('Candidate JSON must be an object.');
  }

  final baseSha = sha256Hex(utf8.encode(baselineJson));
  final candSha = sha256Hex(utf8.encode(candidateJson));

  final cleanBase = _sanitizePayload(rawBase);
  final cleanCand = _sanitizePayload(rawCand);
  final base = cleanBase.sanitized as Map<String, Object?>;
  final cand = cleanCand.sanitized as Map<String, Object?>;

  final baseKind = _detectRunKind(base);
  final candKind = _detectRunKind(cand);
  if (baseKind != candKind) {
    throw FormatException(
      'Cannot compare different run types: baseline is "$baseKind" but candidate is "$candKind".',
    );
  }

  final sanitization = StudyDiffSanitizationReceipt(
    privateNotesOmitted: true,
    restrictedTextOmitted: true,
    strippedNoteFields: cleanBase.strippedNotes + cleanCand.strippedNotes,
    strippedTextFields: cleanBase.strippedTexts + cleanCand.strippedTexts,
  );

  if (baseKind == 'study_benchmark') {
    return _diffBenchmarkReports(
      base,
      cand,
      baseSha: baseSha,
      candSha: candSha,
      baselineName: baselineName,
      candidateName: candidateName,
      tolerance: tolerance,
      changedOnly: changedOnly,
      sanitization: sanitization,
    );
  }
  if (baseKind == 'study_scale') {
    return _diffScaleReports(
      base,
      cand,
      baseSha: baseSha,
      candSha: candSha,
      baselineName: baselineName,
      candidateName: candidateName,
      tolerance: tolerance,
      changedOnly: changedOnly,
      sanitization: sanitization,
    );
  }
  return _diffResearchRuns(
    base,
    cand,
    baseSha: baseSha,
    candSha: candSha,
    baselineName: baselineName,
    candidateName: candidateName,
    tolerance: tolerance,
    changedOnly: changedOnly,
    sanitization: sanitization,
  );
}

StudyRunDiffReport _diffBenchmarkReports(
  Map<String, Object?> base,
  Map<String, Object?> cand, {
  required String baseSha,
  required String candSha,
  required String? baselineName,
  required String? candidateName,
  required double tolerance,
  required bool changedOnly,
  required StudyDiffSanitizationReceipt sanitization,
}) {
  String labelOf(Map<String, Object?> m, String? override, String fallback) {
    if (override != null && override.trim().isNotEmpty) return override.trim();
    final prov = m['provenance'] as Map<String, Object?>?;
    final suite = (prov?['suite_id'] as String?) ?? fallback;
    final ver = (prov?['version'] as String?) ?? '';
    return ver.isEmpty ? suite : '$suite@$ver';
  }

  final baseAssertions = <String, Map<String, Object?>>{};
  for (final item in (base['assertions'] as List? ?? const [])) {
    if (item is Map<String, Object?>) {
      final id = (item['case_id'] as String?) ?? '';
      if (id.isNotEmpty) baseAssertions[id] = item;
    }
  }
  final candAssertions = <String, Map<String, Object?>>{};
  for (final item in (cand['assertions'] as List? ?? const [])) {
    if (item is Map<String, Object?>) {
      final id = (item['case_id'] as String?) ?? '';
      if (id.isNotEmpty) candAssertions[id] = item;
    }
  }

  final allIds = {...baseAssertions.keys, ...candAssertions.keys}.toList()..sort();
  final cases = <StudyDiffCaseEntry>[];
  for (final id in allIds) {
    final b = baseAssertions[id];
    final c = candAssertions[id];
    if (b == null && c != null) {
      cases.add(
        StudyDiffCaseEntry(
          caseId: id,
          category: (c['category'] as String?) ?? 'assertion',
          metric: (c['metric'] as String?) ?? 'value',
          change: StudyDiffChangeKind.added,
          candidateStatus: c['passed'] == true ? 'pass' : ((c['status'] as String?) ?? 'fail'),
          candidateValue: c['observed'],
        ),
      );
      continue;
    }
    if (b != null && c == null) {
      cases.add(
        StudyDiffCaseEntry(
          caseId: id,
          category: (b['category'] as String?) ?? 'assertion',
          metric: (b['metric'] as String?) ?? 'value',
          change: StudyDiffChangeKind.removed,
          baselineStatus: b['passed'] == true ? 'pass' : ((b['status'] as String?) ?? 'fail'),
          baselineValue: b['observed'],
        ),
      );
      continue;
    }
    final bPass = b!['passed'] == true;
    final cPass = c!['passed'] == true;
    final bStatus = bPass ? 'pass' : ((b['status'] as String?) ?? 'fail');
    final cStatus = cPass ? 'pass' : ((c['status'] as String?) ?? 'fail');
    final bv = _asDouble(b['observed']);
    final cv = _asDouble(c['observed']);
    final delta = (bv != null && cv != null) ? cv - bv : null;
    final StudyDiffChangeKind kind;
    if (bPass && !cPass) {
      kind = StudyDiffChangeKind.regressed;
    } else if (!bPass && cPass) {
      kind = StudyDiffChangeKind.improved;
    } else if (delta != null && delta.abs() > tolerance) {
      kind = StudyDiffChangeKind.metricChanged;
    } else if (b['observed'] != c['observed']) {
      kind = StudyDiffChangeKind.metricChanged;
    } else {
      kind = StudyDiffChangeKind.unchanged;
    }
    cases.add(
      StudyDiffCaseEntry(
        caseId: id,
        category: (c['category'] as String?) ?? (b['category'] as String?) ?? 'assertion',
        metric: (c['metric'] as String?) ?? (b['metric'] as String?) ?? 'value',
        change: kind,
        baselineStatus: bStatus,
        candidateStatus: cStatus,
        baselineValue: b['observed'],
        candidateValue: c['observed'],
        delta: delta,
      ),
    );
  }

  final timings = _diffTimingMaps(
    base['timings'] as List? ?? const [],
    cand['timings'] as List? ?? const [],
    scaleKey: 'scale',
    metrics: const [
      'cold_index_ms',
      'warm_index_ms',
      'warm_query_p50_ms',
      'warm_query_p95_ms',
      'index_bytes',
    ],
  );

  return StudyRunDiffReport(
    reportKind: 'study_benchmark',
    baselineLabel: labelOf(base, baselineName, 'baseline'),
    candidateLabel: labelOf(cand, candidateName, 'candidate'),
    baselineSha256: baseSha,
    candidateSha256: candSha,
    cases: cases,
    timings: timings,
    sanitization: sanitization,
    changedOnly: changedOnly,
  );
}

StudyRunDiffReport _diffScaleReports(
  Map<String, Object?> base,
  Map<String, Object?> cand, {
  required String baseSha,
  required String candSha,
  required String? baselineName,
  required String? candidateName,
  required double tolerance,
  required bool changedOnly,
  required StudyDiffSanitizationReceipt sanitization,
}) {
  final baseTiers = <String, Map<String, Object?>>{};
  for (final item in (base['tiers'] as List? ?? const [])) {
    if (item is Map<String, Object?>) {
      final key = (item['scale_label'] as String?) ?? '${item['target_tokens'] ?? ''}';
      if (key.isNotEmpty) baseTiers[key] = item;
    }
  }
  final candTiers = <String, Map<String, Object?>>{};
  for (final item in (cand['tiers'] as List? ?? const [])) {
    if (item is Map<String, Object?>) {
      final key = (item['scale_label'] as String?) ?? '${item['target_tokens'] ?? ''}';
      if (key.isNotEmpty) candTiers[key] = item;
    }
  }

  final cases = <StudyDiffCaseEntry>[];
  final allScales = {...baseTiers.keys, ...candTiers.keys}.toList()..sort();
  for (final scale in allScales) {
    final b = baseTiers[scale];
    final c = candTiers[scale];
    final bCancel = (b?['cancellation_check'] as Map<String, Object?>?)?['passed'] as bool?;
    final cCancel = (c?['cancellation_check'] as Map<String, Object?>?)?['passed'] as bool?;
    if (b == null && c != null) {
      cases.add(
        StudyDiffCaseEntry(
          caseId: '$scale:scale_tier',
          category: 'scale',
          metric: 'actual_tokens',
          change: StudyDiffChangeKind.added,
          candidateStatus: cCancel == false ? 'fail' : 'pass',
          candidateValue: c['actual_tokens'],
        ),
      );
      continue;
    }
    if (b != null && c == null) {
      cases.add(
        StudyDiffCaseEntry(
          caseId: '$scale:scale_tier',
          category: 'scale',
          metric: 'actual_tokens',
          change: StudyDiffChangeKind.removed,
          baselineStatus: bCancel == false ? 'fail' : 'pass',
          baselineValue: b['actual_tokens'],
        ),
      );
      continue;
    }
    final bPass = b!['distinct_works_verified'] != false && bCancel != false;
    final cPass = c!['distinct_works_verified'] != false && cCancel != false;
    final bHits = _asDouble(b['hit_count']);
    final cHits = _asDouble(c['hit_count']);
    final delta = (bHits != null && cHits != null) ? cHits - bHits : null;
    final StudyDiffChangeKind kind;
    if (bPass && !cPass) {
      kind = StudyDiffChangeKind.regressed;
    } else if (!bPass && cPass) {
      kind = StudyDiffChangeKind.improved;
    } else if (delta != null && delta.abs() > tolerance) {
      kind = StudyDiffChangeKind.metricChanged;
    } else {
      kind = StudyDiffChangeKind.unchanged;
    }
    cases.add(
      StudyDiffCaseEntry(
        caseId: '$scale:parity',
        category: 'scale',
        metric: 'hit_count',
        change: kind,
        baselineStatus: bPass ? 'pass' : 'fail',
        candidateStatus: cPass ? 'pass' : 'fail',
        baselineValue: b['hit_count'],
        candidateValue: c['hit_count'],
        delta: delta,
      ),
    );
  }

  final timings = _diffTimingMaps(
    base['tiers'] as List? ?? const [],
    cand['tiers'] as List? ?? const [],
    scaleKey: 'scale_label',
    metrics: const [
      'cold_index_ms',
      'warm_index_ms',
      'first_hit_p50_ms',
      'first_hit_p95_ms',
      'full_query_p50_ms',
      'full_query_p95_ms',
      'index_bytes',
      'peak_rss_bytes',
    ],
  );

  return StudyRunDiffReport(
    reportKind: 'study_scale',
    baselineLabel: baselineName ?? ((base['suite_id'] as String?) ?? 'baseline'),
    candidateLabel: candidateName ?? ((cand['suite_id'] as String?) ?? 'candidate'),
    baselineSha256: baseSha,
    candidateSha256: candSha,
    cases: cases,
    timings: timings,
    sanitization: sanitization,
    changedOnly: changedOnly,
  );
}

StudyRunDiffReport _diffResearchRuns(
  Map<String, Object?> base,
  Map<String, Object?> cand, {
  required String baseSha,
  required String candSha,
  required String? baselineName,
  required String? candidateName,
  required double tolerance,
  required bool changedOnly,
  required StudyDiffSanitizationReceipt sanitization,
}) {
  final cases = <StudyDiffCaseEntry>[];

  // 1. Compare checks tables if present.
  Map<String, Map<String, Object?>> checksOf(Map<String, Object?> run) {
    final tables = run['tables'] as Map<String, Object?>? ?? const {};
    final rows = tables['checks'] as List? ?? const [];
    final out = <String, Map<String, Object?>>{};
    for (final row in rows) {
      if (row is Map<String, Object?>) {
        final id = (row['id'] as String?) ?? '';
        if (id.isNotEmpty) out[id] = row;
      }
    }
    return out;
  }

  final baseChecks = checksOf(base);
  final candChecks = checksOf(cand);
  final checkIds = {...baseChecks.keys, ...candChecks.keys}.toList()..sort();
  for (final id in checkIds) {
    final b = baseChecks[id];
    final c = candChecks[id];
    if (b == null && c != null) {
      cases.add(
        StudyDiffCaseEntry(
          caseId: 'check:$id',
          category: 'research_check',
          metric: (c['column'] as String?) ?? 'rows',
          change: StudyDiffChangeKind.added,
          candidateStatus: c['passed'] == true ? 'pass' : 'fail',
          candidateValue: c['actual'],
        ),
      );
      continue;
    }
    if (b != null && c == null) {
      cases.add(
        StudyDiffCaseEntry(
          caseId: 'check:$id',
          category: 'research_check',
          metric: (b['column'] as String?) ?? 'rows',
          change: StudyDiffChangeKind.removed,
          baselineStatus: b['passed'] == true ? 'pass' : 'fail',
          baselineValue: b['actual'],
        ),
      );
      continue;
    }
    final bPass = b!['passed'] == true;
    final cPass = c!['passed'] == true;
    final bv = _asDouble(b['actual']);
    final cv = _asDouble(c['actual']);
    final delta = (bv != null && cv != null) ? cv - bv : null;
    final kind = bPass && !cPass
        ? StudyDiffChangeKind.regressed
        : !bPass && cPass
        ? StudyDiffChangeKind.improved
        : (delta != null && delta.abs() > tolerance) || b['actual'] != c['actual']
        ? StudyDiffChangeKind.metricChanged
        : StudyDiffChangeKind.unchanged;
    cases.add(
      StudyDiffCaseEntry(
        caseId: 'check:$id',
        category: 'research_check',
        metric: (c['column'] as String?) ?? (b['column'] as String?) ?? 'rows',
        change: kind,
        baselineStatus: bPass ? 'pass' : 'fail',
        candidateStatus: cPass ? 'pass' : 'fail',
        baselineValue: b['actual'],
        candidateValue: c['actual'],
        delta: delta,
      ),
    );
  }

  // 2. Compare table row counts & review_key sets (strictly without text/notes).
  final baseTables = base['tables'] as Map<String, Object?>? ?? const {};
  final candTables = cand['tables'] as Map<String, Object?>? ?? const {};
  final tableNames = {...baseTables.keys, ...candTables.keys}..remove('checks');
  final sortedTables = tableNames.toList()..sort();
  for (final name in sortedTables) {
    final bRows = (baseTables[name] as List?) ?? const [];
    final cRows = (candTables[name] as List?) ?? const [];
    final delta = (cRows.length - bRows.length).toDouble();
    final kind = !baseTables.containsKey(name)
        ? StudyDiffChangeKind.added
        : !candTables.containsKey(name)
        ? StudyDiffChangeKind.removed
        : delta != 0
        ? StudyDiffChangeKind.metricChanged
        : StudyDiffChangeKind.unchanged;
    cases.add(
      StudyDiffCaseEntry(
        caseId: 'table:$name',
        category: 'research_table',
        metric: 'row_count',
        change: kind,
        baselineStatus: baseTables.containsKey(name) ? 'present' : null,
        candidateStatus: candTables.containsKey(name) ? 'present' : null,
        baselineValue: baseTables.containsKey(name) ? bRows.length : null,
        candidateValue: candTables.containsKey(name) ? cRows.length : null,
        delta: baseTables.containsKey(name) && candTables.containsKey(name) ? delta : null,
      ),
    );

    // Compare review keys & review statuses if this table holds reuse rows.
    Map<String, String> keysOf(List<Object?> rows) {
      final out = <String, String>{};
      for (final r in rows) {
        if (r is Map<String, Object?> && r['review_key'] is String) {
          out[r['review_key'] as String] = (r['status'] as String?) ?? 'candidate';
        }
      }
      return out;
    }

    final bKeys = keysOf(bRows);
    final cKeys = keysOf(cRows);
    final allKeys = {...bKeys.keys, ...cKeys.keys}.toList()..sort();
    for (final k in allKeys) {
      final bs = bKeys[k];
      final cs = cKeys[k];
      final keyKind = bs == null
          ? StudyDiffChangeKind.added
          : cs == null
          ? StudyDiffChangeKind.removed
          : bs != cs
          ? StudyDiffChangeKind.metricChanged
          : StudyDiffChangeKind.unchanged;
      cases.add(
        StudyDiffCaseEntry(
          caseId: 'review_key:$k',
          category: 'review_key',
          metric: 'status',
          change: keyKind,
          baselineStatus: bs,
          candidateStatus: cs,
          baselineValue: bs,
          candidateValue: cs,
        ),
      );
    }
  }

  return StudyRunDiffReport(
    reportKind: 'research_run',
    baselineLabel: baselineName ?? 'baseline-research',
    candidateLabel: candidateName ?? 'candidate-research',
    baselineSha256: baseSha,
    candidateSha256: candSha,
    cases: cases,
    timings: const [],
    sanitization: sanitization,
    changedOnly: changedOnly,
  );
}

List<StudyDiffTimingEntry> _diffTimingMaps(
  List<Object?> baseList,
  List<Object?> candList, {
  required String scaleKey,
  required List<String> metrics,
}) {
  Map<String, Map<String, Object?>> byScale(List<Object?> list) {
    final out = <String, Map<String, Object?>>{};
    for (final item in list) {
      if (item is Map<String, Object?>) {
        final key = (item[scaleKey] as String?) ?? '';
        if (key.isNotEmpty) out[key] = item;
      }
    }
    return out;
  }

  final bMap = byScale(baseList);
  final cMap = byScale(candList);
  final scales = bMap.keys.where(cMap.containsKey).toList()..sort();
  final out = <StudyDiffTimingEntry>[];
  for (final scale in scales) {
    final b = bMap[scale]!;
    final c = cMap[scale]!;
    for (final metric in metrics) {
      final bv = _asDouble(b[metric]);
      final cv = _asDouble(c[metric]);
      if (bv == null || cv == null) continue;
      final delta = cv - bv;
      final pct = bv != 0 ? (delta / bv) * 100.0 : null;
      out.add(
        StudyDiffTimingEntry(
          scale: scale,
          metric: metric,
          baselineValue: bv,
          candidateValue: cv,
          delta: delta,
          percentChange: pct,
        ),
      );
    }
  }
  return out;
}
