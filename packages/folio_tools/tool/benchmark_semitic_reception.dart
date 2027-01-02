/// Real-pack cross-tradition benchmark for `meaning-semitic` direction indexes
/// across Quran (PD Pickthall), Bible (KJV, Arabic Van Dyck, Hebrew WLC, Greek
/// SBLGNT, Greek LXX Swete), and Tier A CC-BY-4.0 Oxford-BYU Syriac witnesses.
///
/// Uses cached local packs/indexes or downloads digest-verified Tier A indexes
/// from `cstr/crispfolio-sources` via `finishedMeaning(..., 'meaning-semitic')`.
///
///     dart run tool/benchmark_semitic_reception.dart [--out=docs/semitic_reception_benchmark.json]
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:http/http.dart' as http;

typedef _Probe = ({
  String id,
  String category,
  String sourceId,
  String sourceRef,
  String targetId,
  List<String> expectedPrefixes,
  bool isNegative,
  int window,
});

/// Real cross-tradition motif probes + parallelomania negative controls.
/// Expected prefixes match book/chapter or exact verse/section without leaking
/// any reference IDs into the scorer.
const _probes = <_Probe>[
  // --- Quran (Pickthall) -> KJV (same-language cross-work!) ---
  (
    id: 'q-jonah-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '37.142',
    targetId: 'kjv',
    expectedPrefixes: ['JON.1.17', 'JON.2.', 'MAT.12.40'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-noah-ark-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '11.40',
    targetId: 'kjv',
    expectedPrefixes: ['GEN.6.', 'GEN.7.', 'GEN.8.'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-moses-staff-serpent-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '7.107',
    targetId: 'kjv',
    expectedPrefixes: ['EXO.4.3', 'EXO.4.4', 'EXO.7.10', 'EXO.7.12'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-moses-sea-parting-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '26.63',
    targetId: 'kjv',
    expectedPrefixes: ['EXO.14.16', 'EXO.14.21', 'EXO.14.22', 'EXO.14.27', 'EXO.14.28'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-golden-calf-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '7.148',
    targetId: 'kjv',
    expectedPrefixes: ['EXO.32.4', 'EXO.32.8', 'EXO.32.19', 'EXO.32.20', 'EXO.32.24', 'DEU.9.16'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-mary-annunciation-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '3.45',
    targetId: 'kjv',
    expectedPrefixes: ['LUK.1.28', 'LUK.1.30', 'LUK.1.31', 'LUK.1.32', 'LUK.1.35', 'MAT.1.21'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-zachariah-john-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '19.7',
    targetId: 'kjv',
    expectedPrefixes: ['LUK.1.13', 'LUK.1.18', 'LUK.1.19', 'LUK.1.20', 'LUK.1.60', 'LUK.1.63'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-joseph-dream-stars-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '12.4',
    targetId: 'kjv',
    expectedPrefixes: ['GEN.37.9', 'GEN.37.10'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-abraham-sacrifice-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '37.102',
    targetId: 'kjv',
    expectedPrefixes: ['GEN.22.2', 'GEN.22.7', 'GEN.22.8', 'GEN.22.10', 'GEN.22.12', 'GEN.22.13'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-cain-abel-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '5.27',
    targetId: 'kjv',
    expectedPrefixes: ['GEN.4.3', 'GEN.4.4', 'GEN.4.5', 'GEN.4.8', '1JN.3.12'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-david-goliath-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '2.251',
    targetId: 'kjv',
    expectedPrefixes: ['1SA.17.49', '1SA.17.50', '1SA.17.51'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-sodom-lot-kjv',
    category: 'quran_to_bible_same_lang',
    sourceId: 'pickthall',
    sourceRef: '11.82',
    targetId: 'kjv',
    expectedPrefixes: ['GEN.19.24', 'GEN.19.25', 'GEN.19.26', 'LUK.17.29'],
    isNegative: false,
    window: 1,
  ),
  // --- Quran (Pickthall, en) -> Arabic Bible (vandyck, ar) & Hebrew Bible (wlc, hbo) ---
  (
    id: 'q-jonah-vandyck',
    category: 'quran_to_semitic_bible',
    sourceId: 'pickthall',
    sourceRef: '37.142',
    targetId: 'vandyck',
    expectedPrefixes: ['JON.1.17', 'JON.2.', 'MAT.12.40'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-noah-ark-vandyck',
    category: 'quran_to_semitic_bible',
    sourceId: 'pickthall',
    sourceRef: '11.40',
    targetId: 'vandyck',
    expectedPrefixes: ['GEN.6.', 'GEN.7.', 'GEN.8.'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-moses-staff-wlc',
    category: 'quran_to_semitic_bible',
    sourceId: 'pickthall',
    sourceRef: '7.107',
    targetId: 'wlc',
    expectedPrefixes: ['EXO.4.3', 'EXO.4.4', 'EXO.7.10', 'EXO.7.12'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-joseph-dream-wlc',
    category: 'quran_to_semitic_bible',
    sourceId: 'pickthall',
    sourceRef: '12.4',
    targetId: 'wlc',
    expectedPrefixes: ['GEN.37.9', 'GEN.37.10'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-abraham-sacrifice-wlc',
    category: 'quran_to_semitic_bible',
    sourceId: 'pickthall',
    sourceRef: '37.102',
    targetId: 'wlc',
    expectedPrefixes: ['GEN.22.'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-mary-annunciation-sblgnt',
    category: 'quran_to_semitic_bible',
    sourceId: 'pickthall',
    sourceRef: '3.45',
    targetId: 'sblgnt',
    expectedPrefixes: ['LUK.1.28', 'LUK.1.30', 'LUK.1.31', 'LUK.1.32', 'LUK.1.35', 'MAT.1.21'],
    isNegative: false,
    window: 1,
  ),
  // --- Greek LXX -> Greek NT (same-language cross-work!) ---
  (
    id: 'lxx-deu25-4-sblgnt',
    category: 'lxx_to_sblgnt_same_lang',
    sourceId: 'lxx-swete',
    sourceRef: 'DEU.25.4',
    targetId: 'sblgnt',
    expectedPrefixes: ['1CO.9.9', '1TI.5.18'],
    isNegative: false,
    window: 0,
  ),
  (
    id: 'lxx-psa110-1-sblgnt',
    category: 'lxx_to_sblgnt_same_lang',
    sourceId: 'lxx-swete',
    sourceRef: 'PSA.109.1',
    targetId: 'sblgnt',
    expectedPrefixes: ['MAT.22.44', 'MRK.12.36', 'LUK.20.42', 'ACT.2.34', 'HEB.1.13'],
    isNegative: false,
    window: 0,
  ),
  (
    id: 'lxx-isa40-3-sblgnt',
    category: 'lxx_to_sblgnt_same_lang',
    sourceId: 'lxx-swete',
    sourceRef: 'ISA.40.3',
    targetId: 'sblgnt',
    expectedPrefixes: ['MAT.3.3', 'MRK.1.3', 'LUK.3.4', 'JHN.1.23'],
    isNegative: false,
    window: 0,
  ),
  (
    id: 'lxx-hab2-4-sblgnt',
    category: 'lxx_to_sblgnt_same_lang',
    sourceId: 'lxx-swete',
    sourceRef: 'HAB.2.4',
    targetId: 'sblgnt',
    expectedPrefixes: ['ROM.1.17', 'GAL.3.11', 'HEB.10.38'],
    isNegative: false,
    window: 0,
  ),
  // --- Quran (Pickthall, en) -> Tier A CC-BY-4.0 Syriac Patristics & Peshitta ---
  (
    id: 'q-jonah-narsai-syr',
    category: 'quran_to_syriac',
    sourceId: 'pickthall',
    sourceRef: '37.139',
    targetId: 'syriac-narsai-jonah',
    expectedPrefixes: ['1', '2', '3', '4', '5'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-noah-flood-narsai-syr',
    category: 'quran_to_syriac',
    sourceId: 'pickthall',
    sourceRef: '71.1',
    targetId: 'syriac-narsai-flood',
    expectedPrefixes: ['1', '2', '3', '4', '5'],
    isNegative: false,
    window: 1,
  ),
  (
    id: 'q-mary-peshitta-matt-syr',
    category: 'quran_to_syriac',
    sourceId: 'pickthall',
    sourceRef: '3.45',
    targetId: 'syriac-peshitta-matthew',
    expectedPrefixes: ['1', '2'],
    isNegative: false,
    window: 0,
  ),
  // --- Parallelomania Negative Controls (generic monotheistic praise / warning vs concrete narrative targets) ---
  (
    id: 'neg-praise-not-jonah-kjv',
    category: 'negative_parallelomania',
    sourceId: 'pickthall',
    sourceRef: '1.2',
    targetId: 'kjv',
    expectedPrefixes: ['JON.1.17', 'JON.2.'],
    isNegative: true,
    window: 0,
  ),
  (
    id: 'neg-praise-not-golden-calf-kjv',
    category: 'negative_parallelomania',
    sourceId: 'pickthall',
    sourceRef: '59.24',
    targetId: 'kjv',
    expectedPrefixes: ['EXO.32.4', 'EXO.32.8', 'EXO.32.19'],
    isNegative: true,
    window: 0,
  ),
  (
    id: 'neg-forgiving-not-flood-vandyck',
    category: 'negative_parallelomania',
    sourceId: 'pickthall',
    sourceRef: '2.163',
    targetId: 'vandyck',
    expectedPrefixes: ['GEN.6.14', 'GEN.7.17', 'GEN.8.4'],
    isNegative: true,
    window: 0,
  ),
  (
    id: 'neg-mercy-not-sacrifice-wlc',
    category: 'negative_parallelomania',
    sourceId: 'pickthall',
    sourceRef: '1.3',
    targetId: 'wlc',
    expectedPrefixes: ['GEN.22.2', 'GEN.22.10', 'GEN.22.13'],
    isNegative: true,
    window: 0,
  ),
];

bool _matchesAny(String ref, List<String> prefixes) =>
    prefixes.any((p) => p.endsWith('.') ? ref.startsWith(p) : ref == p);

Future<void> main(List<String> args) async {
  String? outPath;
  for (final a in args) {
    if (a.startsWith('--out=')) outPath = a.substring('--out='.length);
  }
  final benchDir = Directory('/tmp/crispfolio-bench');
  final packDir = Directory('/tmp/crispfolio-semitic-build/packs')..createSync(recursive: true);
  final idxDir = Directory('/tmp/crispfolio-semitic-verify')..createSync(recursive: true);

  final neededIds = {
    for (final p in _probes) ...[p.sourceId, p.targetId],
  };
  final byId = {for (final e in catalogue) e.info().id: e};
  final client = http.Client();
  final packs = <String, Pack>{};
  final semitic = <String, MeaningIndex>{};

  try {
    for (final id in neededIds) {
      var pf = File('${benchDir.path}/$id.folio');
      if (!pf.existsSync()) pf = File('${packDir.path}/$id.folio');
      if (!pf.existsSync()) {
        final imported = await download(byId[id]!, client);
        pf.writeAsBytesSync(imported.bytes);
      }
      final pack = Pack.open(pf.readAsBytesSync());
      packs[id] = pack;

      final mf = File('${idxDir.path}/$id.$finishedSemiticModel');
      if (!mf.existsSync()) {
        // Tier A editions resolve via finishedMeaning; lxx-swete (CC BY-SA 4.0)
        // is excluded from store downloads and resolved directly from the
        // archived build receipt for offline research benchmarking only.
        final uri =
            finishedMeaning(id, finishedSemiticModel) ??
            Uri.parse(
              'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
              '13f35a3453222f51cabac3b388d9a708fbb583bf/meaning-semitic/$id.$finishedSemiticModel',
            );
        final resp = await client.get(uri);
        if (resp.statusCode != 200) throw StateError('HTTP ${resp.statusCode} for $uri');
        mf.writeAsBytesSync(resp.bodyBytes);
      }
      final idx = MeaningIndex.read(pack, finishedSemiticModel, mf.readAsBytesSync());
      if (!idx.complete || idx.stated != await idx.digest()) {
        throw StateError('Digest or completeness mismatch for $id');
      }
      semitic[id] = idx;
    }

    final rows = <Map<String, Object?>>[];
    final stats = <String, ({int total, int top1, int top5, int top20})>{};

    for (final p in _probes) {
      final srcPack = packs[p.sourceId]!;
      final tgtPack = packs[p.targetId]!;
      final srcIdx = semitic[p.sourceId]!;
      final tgtIdx = semitic[p.targetId]!;
      final pIdx = srcPack.find(p.sourceRef).first;
      final sameLang = srcPack.info.language == tgtPack.info.language;

      // Compare window=0 vs configured window (0 or 1)
      final r0 = srcIdx.crossLanguageRankings(
        pIdx,
        tgtIdx,
        limit: 20,
        allowSameLanguage: sameLang,
        contextWindow: 0,
      );
      final rW = p.window == 0
          ? r0
          : srcIdx.crossLanguageRankings(
              pIdx,
              tgtIdx,
              limit: 20,
              allowSameLanguage: sameLang,
              contextWindow: p.window,
            );

      int? rankOf(List<MeaningHit> hits) {
        for (var i = 0; i < hits.length; i++) {
          if (_matchesAny(tgtPack.refs[hits[i].passage], p.expectedPrefixes)) return i + 1;
        }
        return null;
      }

      final rank0 = rankOf(r0.related);
      final rankW = rankOf(rW.related);
      final top5W = [
        for (final h in rW.related.take(5))
          {'ref': tgtPack.refs[h.passage], 'score': double.parse(h.score.toStringAsFixed(4))},
      ];
      rows.add({
        'id': p.id,
        'category': p.category,
        'source': '${p.sourceId}:${p.sourceRef}',
        'target': p.targetId,
        'window': p.window,
        'isNegative': p.isNegative,
        'counterpartConfirmed': rW.counterpart != null,
        'rank_window0': rank0,
        'rank_windowed': rankW,
        'top5': top5W,
      });

      final cur = stats[p.category] ?? (total: 0, top1: 0, top5: 0, top20: 0);
      stats[p.category] = (
        total: cur.total + 1,
        top1: cur.top1 + (rank0 == 1 ? 1 : 0),
        top5: cur.top5 + (rank0 != null && rank0 <= 5 ? 1 : 0),
        top20: cur.top20 + (rank0 != null && rank0 <= 20 ? 1 : 0),
      );
      stdout.writeln(
        '${p.id.padRight(30)} | w0=${(rank0?.toString() ?? '-').padLeft(2)} | w${p.window}=${(rankW?.toString() ?? '-').padLeft(2)} | top3=${r0.related.take(3).map((h) => tgtPack.refs[h.passage]).join(', ')}',
      );
    }

    stdout.writeln('\n=== SUMMARY BY CATEGORY ===');
    final summary = <String, Object?>{};
    for (final e in stats.entries) {
      final s = e.value;
      final pct5 = (100 * s.top5 / s.total).toStringAsFixed(1);
      stdout.writeln(
        '${e.key.padRight(26)}: #1=${s.top1}/${s.total}, @5=${s.top5}/${s.total} ($pct5%), @20=${s.top20}/${s.total}',
      );
      summary[e.key] = {
        'total': s.total,
        'top1': s.top1,
        'top5': s.top5,
        'top20': s.top20,
        'recall_at_5': double.parse((s.top5 / s.total).toStringAsFixed(4)),
      };
    }

    final report = {
      'model': finishedSemiticModel,
      'hf_revision': '13f35a3453222f51cabac3b388d9a708fbb583bf',
      'summary': summary,
      'probes': rows,
    };
    if (outPath != null) {
      File(outPath).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(report)}\n');
      stdout.writeln('Wrote $outPath');
    }
  } finally {
    client.close();
  }
}
