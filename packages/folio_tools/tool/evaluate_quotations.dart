/// Test scanner accuracy at textually matched Homeric boundaries in Plato.
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'benchmark_metre.dart' show scheme;

Map<String, int> scoreQuotations(Iterable<String> rows, String? Function(String) scan) {
  final refs = <String>{};
  final distinct = <String, String>{};
  var uniqueExact = 0;
  var accepted = 0, exact = 0, shifted = 0, shiftHits = 0, ambiguous = 0, eligible = 0;
  for (final line in rows) {
    final row = jsonDecode(line) as Map<String, dynamic>;
    final ref = row['ref'] as String;
    final text = row['text'] as String;
    final gold = row['scheme'] as String;
    final shifts = (row['shifts'] as List).cast<String>();
    if (ref.isEmpty ||
        !refs.add(ref) ||
        text.isEmpty ||
        !RegExp(r'^[DS]{5}$').hasMatch(gold) ||
        shifts.length > 2 ||
        shifts.any((s) => s.split(' ').length != text.split(' ').length)) {
      throw FormatException('Invalid quotation $ref');
    }
    if (distinct.containsKey(text) && distinct[text] != gold) {
      throw FormatException('Conflicting schemes for $ref');
    }
    final result = scan(text);
    if (!distinct.containsKey(text) && result == gold) uniqueExact++;
    distinct[text] = gold;
    if (result != null) accepted++;
    if (result == gold) exact++;
    final hits = shifts.where((s) => scan(s) != null).length;
    shifted += shifts.length;
    shiftHits += hits;
    if (result == gold && shifts.isNotEmpty) {
      eligible++;
      if (hits > 0) ambiguous++;
    }
  }
  if (refs.isEmpty) throw const FormatException('Empty quotation sample');
  return {
    'quotes': refs.length,
    'distinct': distinct.length,
    'distinctExact': uniqueExact,
    'resolved': accepted,
    'exact': exact,
    'shifted': shifted,
    'shiftedResolved': shiftHits,
    'exactWithShifts': eligible,
    'exactWithResolvedShift': ambiguous,
  };
}

void main(List<String> args) {
  final rows = File(args.single).readAsLinesSync();
  for (final mixed in [false, true]) {
    final result = scoreQuotations(
      rows,
      (line) => scheme(scanGreekHexameter(line, mixedText: mixed)),
    );
    stdout.writeln(jsonEncode({'mixed': mixed, ...result}));
  }
}
