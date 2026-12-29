import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

Future<void> main(List<String> args) async {
  final entry = entryOf('vulgata');
  final file = File(args.single);
  final imported = await entry.build((uri, {range}) => file.readAsBytes());
  final book = Pack.open(imported.pack.build());
  final counts = <String, int>{};
  final words = book.layer('text')!;
  for (var t = 0; t < book.tokenCount; t++) {
    final word = words.value(t).toLowerCase();
    counts.update(word, (n) => n + 1, ifAbsent: () => 1);
  }
  var hit = 0, forms = 0, multiple = 0;
  final missing = <String>[];
  for (final MapEntry(key: word, value: count) in counts.entries) {
    final readings = latinReadings(word);
    if (readings.isEmpty) {
      missing.add(word);
    } else {
      hit += count;
      forms++;
      if (readings.length > 1) multiple += count;
    }
  }
  missing.sort((a, b) => counts[b]!.compareTo(counts[a]!));
  stdout.writeln(
    'Tokens with candidates $hit/${book.tokenCount} · distinct forms $forms/${counts.length} · multiple candidates $multiple',
  );
  stdout.writeln(
    'Most frequent misses: ${missing.take(30).map((w) => "$w (${counts[w]})").join(", ")}',
  );
}
