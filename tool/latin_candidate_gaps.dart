import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'latin_diagnostic.dart' show latinComparisonFeatures;

/// Prefer the closest complete candidate. Never union features across readings.
String coverageReason(List<LatinReading> candidates, String lemma, String raw) {
  final same = candidates.where((r) => fold(r.lemma, 'la') == fold(lemma, 'la')).toList();
  if (same.isEmpty) return candidates.isEmpty ? 'noReading' : 'differentLemma';
  final strict = latinComparisonFeatures(raw, harmonize: false);
  final mapped = latinComparisonFeatures(raw, harmonize: true);
  final forms = same.map((r) => r.features.split('|').toSet()).toList();
  if (forms.any((tags) => tags.containsAll(strict))) return 'strict';
  if (forms.any((tags) => tags.containsAll(mapped))) return 'aspect';
  final single = <String>{};
  for (final tags in forms) {
    final missing = mapped.difference(tags);
    if (missing.length != 1) continue;
    final key = missing.single.split('=').first;
    final value = tags.where((t) => t.startsWith('$key=')).firstOrNull;
    single.add(value == null ? 'absent:$key' : 'conflict:$key');
  }
  if (single.isEmpty) return 'multiple';
  if (single.length > 1) return 'ambiguous';
  return single.single;
}

void main(List<String> args) {
  if (args.isEmpty) throw ArgumentError('Expected CoNLL-U paths');
  for (final path in args) {
    final counts = <String, Map<String, int>>{};
    final bytes = File(path).readAsBytesSync();
    for (final line in const LineSplitter().convert(utf8.decode(bytes))) {
      if (line.isEmpty || line.startsWith('#')) continue;
      final row = line.split('\t');
      if (row.length != 10) throw FormatException('Expected ten columns');
      if (int.tryParse(row[0]) == null ||
          row[2] == '_' ||
          row[3] == 'PUNCT' ||
          latinComparisonFeatures(row[5], harmonize: false).isEmpty) {
        continue;
      }
      final reason = coverageReason(latinReadings(row[1]), row[2], row[5]);
      for (final key in ['all', row[3]]) {
        (counts[key] ??= {}).update(reason, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    stdout.writeln(
      jsonEncode({
        'file': File(path).uri.pathSegments.last,
        'sha256': sha256.convert(bytes).toString(),
        'counts': counts,
      }),
    );
  }
}
