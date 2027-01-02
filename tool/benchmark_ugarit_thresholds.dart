/// Independent-label operating-point evaluation of the existing HMM aligner
/// over the reviewed gold standard (folded lexical tokens, no reader heuristics).
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_tools/folio_tools.dart';
import 'benchmark_ugarit.dart' as ugarit;

const thresholds = [.025, .05, .1, .2, .3, .4, .5, .6, .7, .8, .9];

Map<String, Object> result(AlignmentThresholdResult r) => {
  'threshold': r.threshold,
  ...r.score.toJson(),
};

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/benchmark_ugarit_thresholds.dart <local Ugarit checkout>');
    exitCode = 64;
    return;
  }
  ugarit.checkedFile(
    args.single,
    'LICENSE-CC-BY-SA.md',
    20132,
    'f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd',
  );
  final results = <Map<String, Object?>>[];
  for (final f in ugarit.files) {
    final gold = parseUgaritGold(
      ugarit.checkedFile(
        args.single,
        'grc-${f.lang}/grc-${f.lang}-goldstandards.json',
        f.bytes,
        f.hash,
      ),
      targetLanguage: f.lang,
    );
    if (gold.length != f.rows ||
        gold.fold<int>(0, (n, g) => n + g.sure.length) != f.sure ||
        gold.fold<int>(0, (n, g) => n + g.possible.length) != f.possible) {
      throw StateError('Unexpected label census');
    }
    final split = groupedAlignmentSplit(gold);
    final dev = [for (final i in split.development) gold[i]];
    final test = [for (final i in split.test) gold[i]];
    final pair = 'grc-${f.readerLang}';
    final matrices = scoreFoldedStatisticalAlignment(
      gold,
      sourceLang: 'grc',
      targetLang: f.readerLang,
    );
    final sweep = alignmentThresholdSweep(
      pair: pair,
      gold: dev,
      scored: [for (final i in split.development) matrices[i]],
      thresholds: thresholds,
    );
    final best = chooseAlignmentThreshold(sweep, minPredictions: 30);
    final precise = chooseAlignmentThreshold(sweep, minPrecision: .8, minPredictions: 30);
    final fixed = {
      .3,
      .5,
      if (best != null) best.threshold,
      if (precise != null) precise.threshold,
    };
    final testSweep = alignmentThresholdSweep(
      pair: pair,
      gold: test,
      scored: [for (final i in split.test) matrices[i]],
      thresholds: fixed.toList(),
    );
    results.add({
      'pair': pair,
      'developmentRows': dev.length,
      'testRows': test.length,
      'development': [for (final r in sweep) result(r)],
      'devMinAerThreshold': best?.threshold,
      'devPrecision80Threshold': precise?.threshold,
      'test': [for (final r in testSweep) result(r)],
    });
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'repository': ugarit.repository,
      'revision': ugarit.revision,
      'licence': ugarit.licence,
      'inputs': [
        for (final f in ugarit.files)
          {
            'path': 'grc-${f.lang}/grc-${f.lang}-goldstandards.json',
            'bytes': f.bytes,
            'sha256': f.hash,
            'rows': f.rows,
            'sure': f.sure,
            'possible': f.possible,
          },
      ],
      'mode': 'transductive-on-all-paired-texts-not-gold-links; folded-lexical-raw-HMM',
      'split':
          'every fourth connected component of exact source or target duplicates for development; no dropped rows',
      'results': results,
    }),
  );
}
