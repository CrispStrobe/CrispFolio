/// Compare cross-encoder agreement on exactly the previous classical samples.
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_tools/folio_tools.dart' hide Sentence;
import 'alignment_agreement_eval.dart';
import 'alignment_model_eval.dart';
import 'benchmark_alpheios_alignment.dart' as alpheios;
import 'benchmark_ugarit.dart' as ugarit;
import 'benchmark_ugarit_models.dart' as ugarit_models;
import 'benchmark_xlwa.dart' as xlwa;

void main(List<String> args) {
  if (args.length != 5 || args[0] != 'ugarit' && args[0] != 'alpheios') {
    stderr.writeln(
      'Usage: benchmark_classical_agreement.dart <ugarit|alpheios> <source> <en|la|pt> <awesome-align GGUF> <E5-small GGUF>',
    );
    exitCode = 64;
    return;
  }
  late final List<GoldSentence> dev, test;
  late final String pair;
  late final Map<String, Object> input;
  if (args[0] == 'ugarit') {
    final suites = ugarit_models.loadVerifiedUgarit(directory: args[1]);
    final i = ugarit.files.indexWhere((f) => f.readerLang == args[2]);
    if (i < 0) throw ArgumentError.value(args[2]);
    final f = ugarit.files[i], gold = suites[i];
    final split = groupedAlignmentSplit(gold);
    dev = xlwa.sample([for (final at in split.development) gold[at]], 12);
    test = xlwa.sample([for (final at in split.test) gold[at]], 24);
    pair = 'grc-${f.readerLang}';
    input = {
      'repository': ugarit.repository,
      'revision': ugarit.revision,
      'licence': ugarit.licence,
      'bytes': f.bytes,
      'sha256': f.hash,
      'split': 'same duplicate-grouped, evenly sampled development and test rows',
    };
  } else {
    if (args[2] != 'en') throw ArgumentError.value(args[2]);
    final rows = alpheios.loadVerifiedAlpheios(args[1]);
    dev = rows.dev;
    test = rows.test;
    pair = 'la-en';
    input = {
      'source': alpheios.source,
      'licence': alpheios.licence,
      'bytes': alpheios.inputBytes,
      'sha256': alpheios.inputSha,
      'split': 'poem 1 development, poem 2 test; same reciprocal-link reference proxy',
    };
  }
  verifyDisjointAlignmentSplits(dev, test);
  // Release the large model after each encoder pass. Only local score rows
  // remain; no model matrices, source text or individual links are emitted.
  ({MethodScores dev, MethodScores test}) run(BenchmarkEncoder kind, String path) {
    final model = kind.load(path);
    return (
      dev: score(model, dev, '$pair ${kind.id} development'),
      test: score(model, test, '$pair ${kind.id} held-out'),
    );
  }

  final a = run(BenchmarkEncoder.awesomeAlign, args[3]);
  final b = run(BenchmarkEncoder.e5Small, args[4]);
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'pair': pair,
      'input': input,
      'developmentRows': dev.length,
      'testRows': test.length,
      'encoders': [
        for (final encoder in [BenchmarkEncoder.awesomeAlign, BenchmarkEncoder.e5Small])
          {
            'id': encoder.id,
            'repository': encoder.repository,
            'revision': encoder.revision,
            'bytes': encoder.bytes,
            'sha256': encoder.sha,
            'licence': encoder.licence,
          },
      ],
      'e5Note': 'contextual token states; not pooled sentence embeddings',
      'selection':
          'fixed inter/.7 and independently development-minimum-AER points; development-only 80% intersection gate',
      ...evaluateAgreement(
        pair: pair,
        dev: dev,
        test: test,
        firstDev: a.dev,
        secondDev: b.dev,
        firstTest: a.test,
        secondTest: b.test,
      ),
    }),
  );
}
