/// CAT-11 reproducible CPU, accuracy, and pack-storage benchmark for the
/// existing pure-Dart Crisp Arabic pipeline (`arabic_morph.dart`,
/// `search_export.dart` clitic expansion, and `.folio` `PackBuilder`).
///
/// Run:
///   dart run tool/benchmark_arabic_pipeline.dart
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

class _EvalCase {
  const _EvalCase({
    required this.category,
    required this.surface,
    required this.expectedRoot,
    this.expectedProclitics = const [],
    this.expectedEnclitics = const [],
    this.baseWordForCliticSearch,
  });

  final String category;
  final String surface;
  final String expectedRoot;
  final List<String> expectedProclitics;
  final List<String> expectedEnclitics;
  final String? baseWordForCliticSearch;
}

const _cases = <_EvalCase>[
  // 1. Clitic segmentation (multi-clitic proclitics & enclitics)
  _EvalCase(
    category: 'clitic_segmentation',
    surface: 'وبالعلم',
    expectedRoot: 'علم',
    expectedProclitics: ['و', 'ب', 'ال'],
    baseWordForCliticSearch: 'علم',
  ),
  _EvalCase(
    category: 'clitic_segmentation',
    surface: 'والكتاب',
    expectedRoot: 'كتب',
    expectedProclitics: ['و', 'ال'],
    baseWordForCliticSearch: 'كتاب',
  ),
  _EvalCase(
    category: 'clitic_segmentation',
    surface: 'كالكتاب',
    expectedRoot: 'كتب',
    expectedProclitics: ['ك', 'ال'],
    baseWordForCliticSearch: 'كتاب',
  ),
  _EvalCase(
    category: 'clitic_segmentation',
    surface: 'بالحكمة',
    expectedRoot: 'حكم',
    expectedProclitics: ['ب', 'ال'],
    baseWordForCliticSearch: 'حكمة',
  ),
  _EvalCase(
    category: 'clitic_segmentation',
    surface: 'فالعقل',
    expectedRoot: 'عقل',
    expectedProclitics: ['ف', 'ال'],
    baseWordForCliticSearch: 'عقل',
  ),
  _EvalCase(
    category: 'clitic_segmentation',
    surface: 'وكتبهم',
    expectedRoot: 'كتب',
    expectedProclitics: ['و'],
    expectedEnclitics: ['هم'],
    baseWordForCliticSearch: 'كتب',
  ),
  _EvalCase(
    category: 'clitic_segmentation',
    surface: 'بعلومهم',
    expectedRoot: 'علم',
    expectedProclitics: ['ب'],
    expectedEnclitics: ['هم'],
  ),
  _EvalCase(
    category: 'clitic_segmentation',
    surface: 'وسيذكرون',
    expectedRoot: 'ذكر',
    expectedProclitics: ['و', 'س'],
    expectedEnclitics: ['ون'],
  ),
  // 2. Alternate vocalized readings & hamza/orthographic variants
  _EvalCase(category: 'alternate_readings', surface: 'الْعِلْمِ', expectedRoot: 'علم'),
  _EvalCase(category: 'alternate_readings', surface: 'الْعَلَمُ', expectedRoot: 'علم'),
  _EvalCase(category: 'alternate_readings', surface: 'أَعْلَمَ', expectedRoot: 'علم'),
  _EvalCase(category: 'alternate_readings', surface: 'اعلم', expectedRoot: 'علم'),
  _EvalCase(category: 'alternate_readings', surface: 'سَأَلَ', expectedRoot: 'سال'),
  _EvalCase(category: 'alternate_readings', surface: 'الْحِكْمَةُ', expectedRoot: 'حكم'),
  _EvalCase(category: 'alternate_readings', surface: 'الرحمٰن', expectedRoot: 'رحم'),
  _EvalCase(category: 'alternate_readings', surface: 'المؤمنون', expectedRoot: 'امن'),
  // 3. Archaic / philosophical & theological vocabulary
  _EvalCase(
    category: 'archaic_philosophical',
    surface: 'الموجودات',
    expectedRoot: 'وجد',
    expectedProclitics: ['ال'],
  ),
  _EvalCase(
    category: 'archaic_philosophical',
    surface: 'والاستحالة',
    expectedRoot: 'حول',
    expectedProclitics: ['و', 'ال'],
  ),
  _EvalCase(
    category: 'archaic_philosophical',
    surface: 'المتصورات',
    expectedRoot: 'صور',
    expectedProclitics: ['ال'],
  ),
  _EvalCase(
    category: 'archaic_philosophical',
    surface: 'الاستنباط',
    expectedRoot: 'نبط',
    expectedProclitics: ['ال'],
  ),
  _EvalCase(
    category: 'archaic_philosophical',
    surface: 'كالممكنات',
    expectedRoot: 'مكن',
    expectedProclitics: ['ك', 'ال'],
  ),
  _EvalCase(
    category: 'archaic_philosophical',
    surface: 'الاستدلال',
    expectedRoot: 'دلل',
    expectedProclitics: ['ال'],
  ),
  _EvalCase(
    category: 'archaic_philosophical',
    surface: 'والبرهان',
    expectedRoot: 'برهن',
    expectedProclitics: ['و', 'ال'],
  ),
  _EvalCase(
    category: 'archaic_philosophical',
    surface: 'العلل',
    expectedRoot: 'علل',
    expectedProclitics: ['ال'],
  ),
  // 4. Print OCR & tatweel / dot-confusion stress cases
  _EvalCase(category: 'ocr_and_tatweel', surface: 'العـــلم', expectedRoot: 'علم'),
  _EvalCase(category: 'ocr_and_tatweel', surface: 'والكتـــاب', expectedRoot: 'كتب'),
  _EvalCase(category: 'ocr_and_tatweel', surface: 'الموجوذات', expectedRoot: 'وجد'),
  _EvalCase(category: 'ocr_and_tatweel', surface: 'بالحكمه', expectedRoot: 'حكم'),
  _EvalCase(category: 'ocr_and_tatweel', surface: 'العفل', expectedRoot: 'عقل'),
  _EvalCase(category: 'ocr_and_tatweel', surface: 'البرهاں', expectedRoot: 'برهن'),
];

void main(List<String> args) {
  final outPath = args.isNotEmpty
      ? args.first
      : 'docs/benchmarks/cat11-arabic-pipeline-benchmark.json';

  final byCategory = <String, Map<String, Object?>>{};
  final details = <Map<String, Object?>>[];
  var totalCorrectRoot = 0;
  var totalCliticChecks = 0;
  var totalCliticMatched = 0;
  var totalSearchExpChecks = 0;
  var totalSearchExpMatched = 0;

  for (final c in _cases) {
    final m = analyzeArabicWord(c.surface);
    final rootOk = m?.root == c.expectedRoot;
    if (rootOk) totalCorrectRoot++;

    bool? procOk;
    if (c.expectedProclitics.isNotEmpty) {
      totalCliticChecks++;
      procOk = (m?.proclitics.join('+') ?? '') == c.expectedProclitics.join('+');
      if (procOk) totalCliticMatched++;
    }

    bool? cliticExpandHit;
    if (c.baseWordForCliticSearch != null) {
      totalSearchExpChecks++;
      final alts = expandArabicClitics(c.baseWordForCliticSearch!);
      cliticExpandHit = alts.any((a) => normalizeArabic(a) == normalizeArabic(c.surface));
      if (cliticExpandHit) totalSearchExpMatched++;
    }

    final bucket = byCategory.putIfAbsent(
      c.category,
      () => {'cases': 0, 'root_exact_matches': 0, 'proclitic_checks': 0, 'proclitic_matches': 0},
    );
    bucket['cases'] = (bucket['cases']! as int) + 1;
    if (rootOk) bucket['root_exact_matches'] = (bucket['root_exact_matches']! as int) + 1;
    if (procOk != null) {
      bucket['proclitic_checks'] = (bucket['proclitic_checks']! as int) + 1;
      if (procOk) bucket['proclitic_matches'] = (bucket['proclitic_matches']! as int) + 1;
    }

    details.add({
      'category': c.category,
      'surface': c.surface,
      'expected_root': c.expectedRoot,
      'observed_root': m?.root,
      'root_match': rootOk,
      'segmentation': m?.segmentation,
      'proclitic_match': ?procOk,
      'clitic_search_expansion_hit': ?cliticExpandHit,
    });
  }

  // CPU throughput benchmark: 50,000 tokens over our classical Arabic sample vocabulary.
  final vocab = [for (final c in _cases) c.surface];
  const iterations = 50000;
  final sw = Stopwatch()..start();
  var sink = 0;
  for (var i = 0; i < iterations; i++) {
    sink += analyzeArabicWord(vocab[i % vocab.length])?.root.length ?? 0;
  }
  sw.stop();
  final elapsedUs = sw.elapsedMicroseconds;
  final usPerToken = elapsedUs / iterations;
  final tokensPerSec = (iterations * 1000000.0 / elapsedUs).round();

  // Pack storage & compression benchmark: 10,000-token classical Arabic edition
  // (plain vs. text+lemma+root+pos layers, raw vs. gzip transfer size).
  const packTokens = 10000;
  final baseInfo = PackInfo(
    id: 'cat11-bench-ar',
    title: 'Benchmark Arabic Treatise',
    language: 'ar',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution: 'CAT-11 benchmark fixture',
    source: 'local',
  );

  final plainBuilder = PackBuilder(baseInfo);
  final morphBuilder = PackBuilder(baseInfo);
  for (var p = 0; p < 200; p++) {
    plainBuilder.passage('${p + 1}');
    morphBuilder.passage('${p + 1}');
    for (var j = 0; j < 50; j++) {
      final tok = vocab[(p * 50 + j) % vocab.length];
      final m = analyzeArabicWord(tok);
      plainBuilder.token(tok, after: j == 49 ? '.' : ' ');
      morphBuilder.token(
        tok,
        after: j == 49 ? '.' : ' ',
        layers: {
          if (m != null) 'lemma': m.stem,
          if (m != null) 'root': m.root,
          if (m?.pos != null) 'pos': m!.pos!,
        },
      );
    }
  }
  final plainBytes = plainBuilder.build();
  final morphBytes = morphBuilder.build();
  final plainGzip = gzip.encode(plainBytes);
  final morphGzip = gzip.encode(morphBytes);

  // Also measure query latency on the 10,000-token indexed morphological pack.
  final morphPack = Pack.open(morphBytes);
  final rootQuery = Query.parse('root:علم');
  final qSw = Stopwatch()..start();
  var hitsCount = 0;
  for (var r = 0; r < 100; r++) {
    hitsCount = rootQuery.run(morphPack).length;
  }
  qSw.stop();
  final queryUs = qSw.elapsedMicroseconds / 100.0;

  // Extrapolation to a 100M-token multi-work corpus (e.g. ~1,000 average 100k-token works).
  final morphBytesPerToken = morphBytes.length / packTokens;
  final morphGzipBytesPerToken = morphGzip.length / packTokens;
  final avg100kWorkRawMb = (morphBytesPerToken * 100000) / (1024 * 1024);
  final avg100kWorkGzipMb = (morphGzipBytesPerToken * 100000) / (1024 * 1024);

  final report = {
    'schema': 1,
    'lane': 'CAT-11',
    'pipeline': 'crisp_pure_dart_arabic_morph',
    'model_download_mb': 0,
    'mandatory_corpus_download_gb': 0,
    'delivery_architecture':
        'On-demand per-work .folio packs (zero mandatory 10 GB bulk download; optional offline CAMeL reranking documented in tool/arabic_camelbert/README.md).',
    'accuracy_summary': {
      'total_cases': _cases.length,
      'root_exact_matches': totalCorrectRoot,
      'root_accuracy': double.parse((totalCorrectRoot / _cases.length).toStringAsFixed(4)),
      'proclitic_checks': totalCliticChecks,
      'proclitic_exact_matches': totalCliticMatched,
      'clitic_search_expansion_checks': totalSearchExpChecks,
      'clitic_search_expansion_hits': totalSearchExpMatched,
      'by_category': byCategory,
    },
    'cpu_benchmark': {
      'tokens_analyzed': iterations,
      'elapsed_ms': double.parse((elapsedUs / 1000.0).toStringAsFixed(2)),
      'us_per_token': double.parse(usPerToken.toStringAsFixed(3)),
      'tokens_per_second': tokensPerSec,
      'root_query_10k_pack_us': double.parse(queryUs.toStringAsFixed(1)),
      'root_query_hits': hitsCount,
      'sink_checksum': sink,
    },
    'storage_benchmark_10k_tokens': {
      'tokens': packTokens,
      'plain_pack_bytes': plainBytes.length,
      'plain_pack_gzip_bytes': plainGzip.length,
      'morph_indexed_pack_bytes': morphBytes.length,
      'morph_indexed_pack_gzip_bytes': morphGzip.length,
      'morph_overhead_ratio': double.parse(
        (morphBytes.length / plainBytes.length).toStringAsFixed(3),
      ),
      'morph_bytes_per_token': double.parse(morphBytesPerToken.toStringAsFixed(2)),
      'morph_gzip_bytes_per_token': double.parse(morphGzipBytesPerToken.toStringAsFixed(2)),
      'estimated_100k_token_work_raw_mb': double.parse(avg100kWorkRawMb.toStringAsFixed(2)),
      'estimated_100k_token_work_gzip_mb': double.parse(avg100kWorkGzipMb.toStringAsFixed(2)),
    },
    'camel_comparison_reference': {
      'readme': 'tool/arabic_camelbert/README.md',
      'held_out_readings': 1002,
      'finding':
          'Full offline CAMeL candidate lists improved coverage over top-6 cutoffs (38->49 Munqidh, 22->35 Hayy), while frozen CAMeLBERT-CA context gave negligible cross-work top-1 lift (9/40 vs 10/40) relative to its ~436 MB neural checkpoint; keep Crisp pure-Dart rule/clitic pipeline as zero-download default and optional offline CAMeL annotation strictly per-edition.',
    },
    'cases': details,
  };

  final file = File(outPath);
  file.parent.createSync(recursive: true);
  file.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(report)}\n');
  stdout.writeln(
    'CAT-11 benchmark: $totalCorrectRoot/${_cases.length} roots, '
    '$totalCliticMatched/$totalCliticChecks proclitics, '
    '${usPerToken.toStringAsFixed(2)} us/tok ($tokensPerSec tok/s), '
    'morph pack ${morphBytes.length} B (${morphGzip.length} B gzip) -> $outPath',
  );
}
