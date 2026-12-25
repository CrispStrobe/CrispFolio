import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

import 'benchmark_metre.dart' show scheme;

/// TSV columns are reference, five-foot key and unsegmented verse.
/// Only the verse is provided to the predictor. Abstentions count as misses.
Map<String, Object> evaluate(Iterable<String> rows, HexameterLineScan Function(String) scan) {
  final byBook = <String, Map<String, int>>{};
  final seen = <String>{};
  final missed = <String>[];
  final errors = <String, String>{};
  final correct = List.filled(5, 0);
  for (final row in rows) {
    final fields = row.split('\t');
    if (fields.length != 3 ||
        fields.first.isEmpty ||
        !seen.add(fields.first) ||
        !RegExp(r'^[DS]{5}$').hasMatch(fields[1]) ||
        fields.last.trim().isEmpty ||
        fields.last.contains(RegExp('[|/]'))) {
      throw FormatException('Invalid or duplicate fixture', row);
    }
    final [ref, key, line] = fields;
    final guess = scheme(scan(line));
    final separator = ref.lastIndexOf('.');
    final book = separator < 0 ? ref : ref.substring(0, separator);
    final counts = byBook.putIfAbsent(book, () => {'total': 0, 'resolved': 0, 'exact': 0});
    counts['total'] = counts['total']! + 1;
    if (guess == null) {
      missed.add(ref);
      continue;
    }
    counts['resolved'] = counts['resolved']! + 1;
    if (guess == key) counts['exact'] = counts['exact']! + 1;
    if (guess != key) errors[ref] = '$guess vs $key';
    for (var i = 0; i < 5; i++) {
      if (guess[i] == key[i]) correct[i]++;
    }
  }
  if (seen.isEmpty) throw const FormatException('No verses');
  final resolved = seen.length - missed.length;
  final exact = resolved - errors.length;
  return {
    'total': seen.length,
    'resolved': resolved,
    'exact': exact,
    'accuracy': exact / seen.length,
    'correctByFoot': correct,
    'byBook': byBook,
    'unresolved': missed,
    'wrong': errors,
  };
}

void main(List<String> args) {
  if (args.length != 2 || !const ['la', 'grc'].contains(args.first)) {
    stderr.writeln('Usage: dart run tool/evaluate_hexameter.dart la|grc FILE.tsv');
    exitCode = 64;
    return;
  }
  final rows = File(args.last).readAsLinesSync();
  final result = args.first == 'grc'
      ? evaluate(rows, scanGreekHexameter)
      : evaluate(rows, scanLatinHexameter);
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(result));
}
