import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/io.dart';

/// Profile one real installed collection at a time. No text leaves the machine.
/// Usage: dart run tool/profile_usage.dart PACK TOKEN [OTHER_PACK ...]
Future<void> main(List<String> args) async {
  if (args.length < 2) throw ArgumentError('Provide a pack ID and zero-based token number');
  final library = FolderLibrary.standard();
  final pack = await library.open(args.first);
  final token = int.parse(args[1]);
  RangeError.checkValueInInterval(token, 0, pack.tokenCount - 1);
  final before = ProcessInfo.currentRss;
  final timer = Stopwatch()..start();
  final first = WordUsage(pack, token);
  final cold = timer.elapsedMicroseconds;
  final samples = <int>[];
  for (var i = 0; i < 7; i++) {
    timer.reset();
    final usage = WordUsage(pack, token);
    samples.add(timer.elapsedMicroseconds);
    if (usage.count != first.count) throw StateError('Inconsistent token counts');
  }
  samples.sort();
  final byLemma = first.lemmaCount != null;
  final value = pack.layer(byLemma ? 'lemma' : 'text')!.value(token);
  final books = <Map<String, Object?>>[];
  final ids = {args.first, ...args.skip(2)};
  for (final id in ids) {
    timer.reset();
    final book = id == args.first ? pack : await library.open(id);
    final open = timer.elapsedMicroseconds;
    if (book.info.language.split('-').first != pack.info.language.split('-').first) {
      throw ArgumentError('Different primary language for $id');
    }
    timer.reset();
    final count = WordUsage.occurrences(book, value, byLemma: byLemma);
    final elapsed = timer.elapsedMicroseconds;
    books.add({
      'id': id,
      'edition': ?book.info.edition,
      'revision': ?book.info.revision,
      'tokens': book.tokenCount,
      'open_us': open,
      'count_us': elapsed,
      'occurrences': count,
    });
  }
  stdout.writeln(
    jsonEncode({
      'source': pack.info.id,
      'token': token,
      'basis': byLemma ? 'lemma' : 'form',
      'cold_usage_us': cold,
      'warm_median_us': samples[3],
      'warm_max_us': samples.last,
      'collocations_before': first.collocationsBefore.length,
      'collocations_after': first.collocationsAfter.length,
      'os': Platform.operatingSystem,
      'dart': Platform.version,
      'peak_rss_bytes': ProcessInfo.maxRss,
      'rss_before': before,
      'rss_after': ProcessInfo.currentRss,
      'books': books,
    }),
  );
}
