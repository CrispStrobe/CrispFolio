/// Compare optional ranking signals against the unchanged default on paired rows.
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'benchmark_metre.dart' show scheme;

Map<String, int> frequencies(Iterable<String> rows) {
  final counts = <String, int>{};
  for (final row in rows) {
    final data = jsonDecode(row) as Map<String, dynamic>;
    final feet = data['scheme'] as String;
    if (!RegExp(r'^[DS]{5}$').hasMatch(feet)) throw FormatException('Invalid scheme $feet');
    counts.update(feet, (n) => n + 1, ifAbsent: () => 1);
  }
  if (counts.isEmpty) throw const FormatException('Empty training sample');
  return counts;
}

void main(List<String> args) {
  final audit = args.length == 3 && args.first == 'la' && args.last == '--audit';
  final quantity = args.length == 3 && args.first == 'la' && args.last == '--quantity';
  final evidence =
      args.length == 3 &&
      args.first == 'la' &&
      const ['--evidence', '--evidence-review', '--blind', '--guard'].contains(args.last);
  if ((!audit && !evidence && !quantity && args.length != 2) ||
      !['la', 'grc'].contains(args.first)) {
    stderr.writeln(
      'Usage: evaluate_ranking.dart la|grc FIXTURE_FOLDER [--quantity|--evidence|--evidence-review|--blind|--guard|--audit (Latin only)]',
    );
    exitCode = 2;
    return;
  }
  final lang = args.first;
  final latin = lang == 'la';
  final scan = latin ? scanLatinHexameter : scanGreekHexameter;
  List<String> rows(String split) => File('${args[1]}/$split.jsonl').readAsLinesSync();
  final hints = evidence || audit
      ? (jsonDecode(File('${args[1]}/hints.json').readAsStringSync())['hints'] as Map)
            .cast<String, String>()
      : null;
  final prior = evidence ? null : frequencies(rows(lang));
  final test = audit
      ? [
          'latin_authors',
          'latin_ranking',
          'latin_quantity',
          'latin_evidence',
          'latin_blind',
          'latin_guard',
        ].expand(rows).toList()
      : evidence
      ? switch (args.last) {
          '--guard' => rows('latin_guard'),
          '--blind' => rows('latin_blind'),
          '--evidence' => rows('latin_evidence'),
          _ => ['latin_authors', 'latin_ranking', 'latin_quantity'].expand(rows).toList(),
        }
      : rows(
          quantity
              ? 'latin_quantity'
              : latin
              ? 'latin_ranking'
              : 'greek_ranking',
        );
  if (test.isEmpty) throw const FormatException('Empty holdout');
  for (final mixed in [false, true]) {
    final byBook = <String, Map<String, int>>{};
    for (final line in test) {
      final row = jsonDecode(line) as Map<String, dynamic>;
      final text = row['text'] as String;
      final book = (row['ref'] as String).split('.').first;
      final gold = row['scheme'];
      final before = scheme(scan(text, mixedText: mixed));
      final after = scheme(
        evidence
            ? scanLatinHexameter(text, mixedText: mixed, quantityHints: hints)
            : scan(text, mixedText: mixed, schemePrior: prior),
      );
      final counts = byBook.putIfAbsent(
        book,
        () => {'total': 0, 'baseline': 0, 'ranked': 0, 'gained': 0, 'lost': 0, 'changed': 0},
      );
      void add(String k) => counts[k] = counts[k]! + 1;
      add('total');
      if (before == gold) add('baseline');
      if (after == gold) add('ranked');
      if (before != after) {
        add('changed');
        if (before == gold) add('lost');
        if (after == gold) add('gained');
        stderr.writeln(
          jsonEncode({
            'ref': row['ref'],
            'mixed': mixed,
            'before': before,
            'after': after,
            'gold': gold,
            if (audit) ...{
              'votes': scheme(scanLatinHexameter(text, mixedText: mixed, quantityHints: hints)),
              'combined': scheme(
                scanLatinHexameter(
                  text,
                  mixedText: mixed,
                  quantityHints: hints,
                  schemePrior: prior,
                ),
              ),
            },
          }),
        );
      }
    }
    stdout.writeln(jsonEncode({'mixed': mixed, 'books': byBook}));
  }
}
