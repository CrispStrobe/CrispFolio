import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

import 'benchmark_metre.dart' show scheme;

/// The scanner receives only punctuation-free text. A hit requires the same
/// foot, within-foot offset, active syllable count and source word boundary.
Map<String, int> scoreCuts(Iterable<String> rows, HexameterLineScan Function(String) scan) {
  final seen = <String>{};
  final totals = <String, int>{
    'lines': 0,
    'elisionLines': 0,
    'elisionExact': 0,
    'goldElisions': 0,
    'predictedElisions': 0,
    'matchedElisions': 0,
    'contextualMarkedExact': 0,
    'contextualAmbiguousExact': 0,
    'contextualPunctuatedExact': 0,
    'sourceMarked': 0,
    'sourceMarkedExact': 0,
    'resolved': 0,
    'schemeExact': 0,
    'withCandidate': 0,
    'multiple': 0,
    'suggested': 0,
    'validPosition': 0,
    'unique': 0,
    'uniqueExact': 0,
    'punctuated': 0,
    'punctuatedExact': 0,
    'ambiguousWithPunctuation': 0,
    'ambiguousExact': 0,
  };
  void count(String key) => totals[key] = totals[key]! + 1;
  for (final row in rows) {
    final data = jsonDecode(row) as Map<String, dynamic>;
    final ref = data['ref'] as String;
    final text = data['text'] as String;
    final cuts = (data['cuts'] as List<Object?>).cast<String>();
    final marked = (data['marked'] as List<Object?>? ?? const []).cast<String>();
    final punct = (data['punctuated'] as List<Object?>).cast<String>();
    if (!seen.add(ref) ||
        ref.isEmpty ||
        text.isEmpty ||
        !RegExp(r'^[\p{L}\p{M} ]+$', unicode: true).hasMatch(text) ||
        !RegExp(r'^[DS]{5}$').hasMatch(data['scheme'] as String) ||
        cuts.toSet().length != cuts.length ||
        !punct.every(cuts.contains)) {
      throw FormatException('Invalid fixture $ref');
    }
    final elisions = (data['elisions'] as List<Object?>?)?.cast<int>();
    if (elisions != null &&
        (elisions.toSet().length != elisions.length ||
            elisions.any((i) => i < 0 || i >= text.split(' ').length - 1))) {
      throw FormatException('Invalid elisions in $ref');
    }
    final result = scan(text);
    if (elisions != null) {
      final expected = elisions.toSet();
      final actual = result.elisions.map((e) => e.fromWord).toSet();
      final matched = actual.intersection(expected).length;
      count('elisionLines');
      if (matched == actual.length && matched == expected.length) count('elisionExact');
      totals['goldElisions'] = totals['goldElisions']! + expected.length;
      totals['predictedElisions'] = totals['predictedElisions']! + actual.length;
      totals['matchedElisions'] = totals['matchedElisions']! + matched;
    }
    count('lines');
    if (result.resolved) count('resolved');
    if (scheme(result) == data['scheme']) count('schemeExact');
    final c = result.suggestedCaesura;
    final predicted = c == null ? null : '${c.foot}.${c.offset}.${c.after}.${c.wordIndex}';
    final alternative = result.contextualCaesura;
    final contextual = alternative == null
        ? null
        : '${alternative.foot}.${alternative.offset}.${alternative.after}.${alternative.wordIndex}';
    if (marked.length == 1) {
      if (alternative != null && marked.single == '${alternative.after}.${alternative.wordIndex}') {
        count('contextualMarkedExact');
      }
      count('sourceMarked');
      if (c != null && marked.single == '${c.after}.${c.wordIndex}') count('sourceMarkedExact');
    }
    if (predicted != null) count('suggested');
    if (cuts.isNotEmpty) count('withCandidate');
    if (cuts.contains(predicted)) count('validPosition');
    if (cuts.length > 1) count('multiple');
    if (cuts.length == 1) {
      count('unique');
      if (predicted == cuts.single) count('uniqueExact');
    }
    if (punct.length == 1) {
      count('punctuated');
      if (contextual == punct.single) count('contextualPunctuatedExact');
      if (predicted == punct.single) count('punctuatedExact');
      if (cuts.length > 1) {
        count('ambiguousWithPunctuation');
        if (contextual == punct.single) count('contextualAmbiguousExact');
        if (predicted == punct.single) count('ambiguousExact');
      }
    }
  }
  if (seen.isEmpty) throw const FormatException('Empty fixture');
  return totals;
}

void main(List<String> args) {
  if (args.length != 2 || !const ['la', 'la-mixed', 'grc', 'grc-mixed'].contains(args.first)) {
    stderr.writeln(
      'Usage: dart run tool/evaluate_caesura.dart la|la-mixed|grc|grc-mixed FILE.jsonl',
    );
    exitCode = 64;
    return;
  }
  final rows = File(args.last).readAsLinesSync();
  final result = switch (args.first) {
    'la' => scoreCuts(rows, scanLatinHexameter),
    'la-mixed' => scoreCuts(rows, (line) => scanLatinHexameter(line, mixedText: true)),
    'grc-mixed' => scoreCuts(rows, (line) => scanGreekHexameter(line, mixedText: true)),
    _ => scoreCuts(rows, scanGreekHexameter),
  };
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(result));
}
