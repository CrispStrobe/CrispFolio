/// Run with a local checkout of the exact reviewed Ugarit revision.
/// No network access, new data files, or model downloads.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_tools/folio_tools.dart';

const revision = '71ecd92479ae7025a6d3a3b340edf14ffe148281';
const repository = 'https://github.com/UgaritAlignment/Alignment-Gold-Standards';
const licence = 'CC-BY-SA-4.0';
const credit = 'Palladino, Shamsian, Yousef, Wright, d’Orange Ferreira and dos Reis';
const files = [
  (
    lang: 'eng',
    readerLang: 'en',
    bytes: 167981,
    hash: '20f274234b87e05aa04b43f3f7f4a3069e24d792856bfd01f0c5cc5622e2ce45',
    rows: 274,
    sure: 6036,
    possible: 1388,
  ),
  (
    lang: 'lat',
    readerLang: 'la',
    bytes: 51376,
    hash: '281ba6e9b0e49d08c21d0b3b303b76c700dda9f8c098579521395a102a362978',
    rows: 100,
    sure: 1380,
    possible: 213,
  ),
  (
    lang: 'por',
    readerLang: 'pt',
    bytes: 98184,
    hash: '0bf5c871f19f520efe92195f29760a7f91ea5377ed31c5a11352bd1a9d49c595',
    rows: 183,
    sure: 3028,
    possible: 864,
  ),
];

String checkedFile(String directory, String path, int length, String hash) {
  final bytes = File('$directory/$path').readAsBytesSync();
  if (bytes.length != length || sha256.convert(bytes).toString() != hash) {
    throw StateError('Unverified input: $path');
  }
  return utf8.decode(bytes);
}

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/benchmark_ugarit.dart <local Ugarit checkout>');
    exitCode = 64;
    return;
  }
  checkedFile(
    args.single,
    'LICENSE-CC-BY-SA.md',
    20132,
    'f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd',
  );
  // Verify all inputs and counts before evaluating any of them.
  final suites = [
    for (final f in files)
      parseUgaritGold(
        checkedFile(args.single, 'grc-${f.lang}/grc-${f.lang}-goldstandards.json', f.bytes, f.hash),
        targetLanguage: f.lang,
      ),
  ];
  final results = <Map<String, Object>>[];
  for (final (i, f) in files.indexed) {
    final gold = suites[i];
    final sure = gold.fold<int>(0, (n, g) => n + g.sure.length);
    final possible = gold.fold<int>(0, (n, g) => n + g.possible.length);
    if (gold.length != f.rows || sure != f.sure || possible != f.possible) {
      throw StateError('Unexpected label census for ${f.lang}');
    }
    final directions = <StatisticalAlignmentReport>[];
    for (final reverse in [false, true]) {
      final sourceLang = reverse ? f.readerLang : 'grc';
      final targetLang = reverse ? 'grc' : f.readerLang;
      final rows = reverse ? [for (final g in gold) g.reversed()] : gold;
      final pair = '$sourceLang-$targetLang';
      final stats = benchmarkStatisticalAlignment(
        pair: pair,
        sourceLang: sourceLang,
        targetLang: targetLang,
        gold: rows,
        licence: licence,
        attribution: credit,
        source: '$repository/tree/$revision',
      );
      directions.add(stats);
      results.addAll([
        benchmarkPositionAligner(pair: pair, gold: rows).toJson(),
        stats.all.toJson(),
        stats.sure.toJson(),
      ]);
    }
    final forward = directions[0], reverse = directions[1];
    // Evaluate symmetric evidence once in the original Greek coordinates.
    // A reversal preserves the scores of a symmetrised link set.
    for (final (name, links) in [
      ('direction-intersection', combineAlignmentDirections(forward.allLinks, reverse.allLinks)),
      (
        'direction-union',
        combineAlignmentDirections(forward.allLinks, reverse.allLinks, intersection: false),
      ),
      ('sure-intersection', combineAlignmentDirections(forward.sureLinks, reverse.sureLinks)),
    ]) {
      results.add(
        evaluateAlignment(
          pair: 'grc-${f.readerLang}',
          aligner: name,
          gold: gold,
          predicted: links,
        ).toJson(),
      );
    }
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'repository': repository,
      'revision': revision,
      'licence': licence,
      'licenceFile': {
        'path': 'LICENSE-CC-BY-SA.md',
        'bytes': 20132,
        'sha256': 'f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd',
      },
      'mode': 'transductive-word-alignment-no-gold-labels-in-learning',
      'inputs': [
        for (final f in files)
          {
            'path': 'grc-${f.lang}/grc-${f.lang}-goldstandards.json',
            'bytes': f.bytes,
            'sha256': f.hash,
            'rows': f.rows,
            'sure': f.sure,
            'additionalPossible': f.possible,
          },
      ],
      'results': results,
    }),
  );
}
