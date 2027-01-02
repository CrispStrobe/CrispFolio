import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

/// Run the existing abbreviation rules without the separate typographic rules.
void main(List<String> arguments) {
  if (arguments.length != 2) {
    stderr.writeln(
      'Usage: dart run tool/dux_1520/salamanca_rules.dart PANEL OUTPUT',
    );
    exitCode = 64;
    return;
  }
  final panel =
      jsonDecode(File(arguments[0]).readAsStringSync()) as Map<String, dynamic>;
  final rules = reviewedMedievalExpansionRules()
      .skip(reviewedEarlyPrintExpansionRules().length)
      .toList();
  final words = RegExp(r'[\p{L}\p{M}]+', unicode: true);
  final predictions = [
    for (final item in panel['abbreviations'] as List)
      {
        'id': item['id'],
        'prediction': (item['text'] as String).replaceAllMapped(words, (match) {
          var word = match[0]!;
          for (final rule in rules) {
            word = rule.apply(word);
          }
          return word;
        }),
      },
  ];
  File(arguments[1]).writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(predictions)}\n',
  );
}
