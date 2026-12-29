/// Compare local model extraction methods against independently annotated Ugarit
/// Greek sentence pairs. No training, network, or text/annotation export.
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'package:folio_translate/folio_translate.dart';
import 'alignment_model_eval.dart';
import 'benchmark_ugarit.dart' as ugarit;
import 'benchmark_xlwa.dart' as xlwa;

void main(List<String> args) {
  if (args.length != 2 && args.length != 4 && args.length != 5) {
    stderr.writeln(
      'Usage: dart run tool/benchmark_ugarit_models.dart <local Ugarit checkout> <GGUF> [devRows testRows [en|la|pt]]',
    );
    exitCode = 64;
    return;
  }
  final devLimit = args.length >= 4 ? int.parse(args[2]) : 12;
  final testLimit = args.length >= 4 ? int.parse(args[3]) : 24;
  if (devLimit < 1 || testLimit < 1) throw ArgumentError('Row limits must be positive');
  final requestedPair = args.length == 5 ? args[4] : null;
  if (requestedPair != null && !ugarit.files.any((f) => f.readerLang == requestedPair)) {
    throw ArgumentError('Unknown target language');
  }
  ugarit.checkedFile(
    args[0],
    'LICENSE-CC-BY-SA.md',
    20132,
    'f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd',
  );
  final suites = [
    for (final f in ugarit.files)
      parseUgaritGold(
        ugarit.checkedFile(
          args[0],
          'grc-${f.lang}/grc-${f.lang}-goldstandards.json',
          f.bytes,
          f.hash,
        ),
        targetLanguage: f.lang,
      ),
  ];
  for (final (i, f) in ugarit.files.indexed) {
    final gold = suites[i];
    if (gold.length != f.rows ||
        gold.fold<int>(0, (n, g) => n + g.sure.length) != f.sure ||
        gold.fold<int>(0, (n, g) => n + g.possible.length) != f.possible) {
      throw StateError('Unexpected label census: ${f.lang}');
    }
  }
  final model = WordMatcher.ofFile(xlwa.checked(args[1], xlwa.modelBytes, xlwa.modelSha));
  final results = <Map<String, Object?>>[];
  for (final (i, f) in ugarit.files.indexed) {
    if (requestedPair != null && requestedPair != f.readerLang) continue;
    final gold = suites[i];
    final split = groupedAlignmentSplit(gold);
    final dev = xlwa.sample([for (final at in split.development) gold[at]], devLimit);
    final test = xlwa.sample([for (final at in split.test) gold[at]], testLimit);
    verifyDisjointAlignmentSplits(dev, test);
    final pair = 'grc-${f.readerLang}';
    final statistical = benchmarkStatisticalAlignment(
      pair: pair,
      sourceLang: 'grc',
      targetLang: f.readerLang,
      gold: test,
      licence: ugarit.licence,
      attribution: ugarit.credit,
      source: '${ugarit.repository}/tree/${ugarit.revision}',
    );
    results.add({
      'pair': pair,
      'availableDevelopmentRows': split.development.length,
      'availableTestRows': split.test.length,
      'developmentRows': dev.length,
      'testRows': test.length,
      'testPosition': benchmarkPositionAligner(pair: pair, gold: test).toJson(),
      'testStatisticalTransductive': statistical.all.toJson(),
      ...evaluateModelMethods(model, pair, dev, test),
    });
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'repository': ugarit.repository,
      'revision': ugarit.revision,
      'licence': ugarit.licence,
      'licenceFile': {
        'path': 'LICENSE-CC-BY-SA.md',
        'bytes': 20132,
        'sha256': 'f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd',
      },
      'inputs': [
        for (final f in ugarit.files)
          {
            'path': 'grc-${f.lang}/grc-${f.lang}-goldstandards.json',
            'bytes': f.bytes,
            'sha256': f.hash,
            'rows': f.rows,
            'sure': f.sure,
            'additionalPossible': f.possible,
          },
      ],
      'model': 'cstr/awesome-align-co-GGUF',
      'modelRevision': xlwa.modelRevision,
      'modelBytes': xlwa.modelBytes,
      'modelSha256': xlwa.modelSha,
      'modelLicence': 'BSD-3-Clause',
      'mode':
          'experimental classical-language pairs; raw extraction scores; no fine-tuning, training overlap not exhaustively audited',
      'selection':
          'sampled evenly from duplicate-grouped development and test splits; thresholds and overall method chosen using development labels only',
      'methodGrid': [for (final m in methods) m.name],
      'thresholdGrid': xlwa.thresholds,
      'results': results,
    }),
  );
}
