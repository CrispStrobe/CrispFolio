import 'dart:convert';
import 'dart:io';
import 'package:crisp_language/classical.dart' as shared;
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
  final compare = args.first == '--shared';
  for (final path in args.skip(compare ? 1 : 0)) {
    final cache = <String, List<LatinReading>>{};
    final coverage = <String, int>{}, cases = <String, int>{};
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
      final prior = latinReadings(row[1]);
      final reason = coverageReason(prior, row[2], row[5]);
      if (compare) {
        final portable = cache.putIfAbsent(
          row[1],
          () => [
            for (final r in shared.lookupLatin(row[1]))
              (lemma: r.lemma, features: r.features, pos: r.pos, form: r.form),
          ],
        );
        final other = coverageReason(portable, row[2], row[5]);
        final bucket = switch ((reason == 'strict', other == 'strict')) {
          (true, true) => 'both',
          (true, false) => 'folio',
          (false, true) => prior.isEmpty ? 'fallback' : 'sharedOnly',
          (false, false) => 'neither',
        };
        coverage.update(bucket, (n) => n + 1, ifAbsent: () => 1);
        if (reason == 'conflict:Case') {
          final gold = latinComparisonFeatures(row[5], harmonize: true);
          final target = gold.firstWhere((tag) => tag.startsWith('Case='));
          final rest = gold.difference({target});
          final observed = {
            for (final r in prior)
              if (fold(r.lemma, 'la') == fold(row[2], 'la') &&
                  r.features.split('|').toSet().containsAll(rest))
                ...r.features.split('|').where((tag) => tag.startsWith('Case=')),
          }.toList()..sort();
          cases.update('${observed.join("/")} -> $target', (n) => n + 1, ifAbsent: () => 1);
        }
      }
      for (final key in ['all', row[3]]) {
        (counts[key] ??= {}).update(reason, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    stdout.writeln(
      jsonEncode({
        'file': File(path).uri.pathSegments.last,
        'sha256': sha256.convert(bytes).toString(),
        'counts': counts,
        if (compare) ...{'strictComparison': coverage, 'caseConflicts': cases},
      }),
    );
  }
}
