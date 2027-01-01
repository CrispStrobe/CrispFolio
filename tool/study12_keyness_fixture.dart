// Run from the repository root; the R reference consumes these unrounded
// observations from the production keyness implementation.
import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

Pack _pack(String id, List<String> words) {
  final builder = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Synthetic STUDY-12 fixture',
      source: 'tool/study12_keyness_fixture.json',
    ),
  )..passage('1');
  for (final word in words) {
    builder.token(word);
  }
  return Pack.open(builder.build());
}

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('Usage: dart run tool/study12_keyness_fixture.dart FIXTURE OUTPUT');
    exitCode = 64;
    return;
  }
  final fixture = jsonDecode(File(args[0]).readAsStringSync()) as Map<String, Object?>;
  if (fixture['schema_version'] != 1 || fixture['evidence_kind'] != 'synthetic_regression') {
    throw const FormatException('Unknown keyness fixture format');
  }
  final rows = <Map<String, Object?>>[];
  for (final entry in fixture['cases'] as List<Object?>) {
    final data = entry as Map<String, Object?>;
    final id = data['id'] as String;
    final corpora = {
      for (final name in ['target', 'reference'])
        name: Subcorpus.ofPacks(name, [
          _pack('synthetic.$id.$name', (data[name] as List<Object?>).cast<String>()),
        ]),
    };
    for (final name in corpora.keys) {
      final other = name == 'target' ? 'reference' : 'target';
      final result = corpusKeyness(
        corpora[name]!,
        corpora[other]!,
        unit: FeatureUnit.word,
        minTargetCount: 1,
        minTotalCount: 1,
        limit: (data[name] as List<Object?>).length + (data[other] as List<Object?>).length,
      );
      for (final item in result.items) {
        rows.add({
          'case_id': id,
          'target': name,
          'feature': item.term,
          'target_tokens': result.targetTokens,
          'reference_tokens': result.referenceTokens,
          'target_count': item.targetCount,
          'reference_count': item.referenceCount,
          'g2': item.logLikelihood,
          'log_ratio': item.logRatio,
        });
      }
    }
  }
  File(args[1]).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(rows)}\n');
}
