import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_import/folio_import.dart';

/// Measures catalogue search on the actual current generated reader asset.
/// This is a Dart VM baseline, not a mobile or browser latency claim.
Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/benchmark_dataset_search.dart reader-index.tsv.gz');
    exitCode = 2;
    return;
  }
  final clock = Stopwatch()..start();
  final data = File(args.single).readAsBytesSync();
  final text = utf8.decode(gzip.decode(data));
  final decompressed = clock.elapsedMicroseconds;
  final lines = const LineSplitter().convert(text);
  final rows = lines.skip(1).where((line) => line.isNotEmpty).toList();
  final works = [for (final row in rows) Work(row.substring(row.indexOf('\t') + 1))];
  final parsed = clock.elapsedMicroseconds;
  final index = WorkSearchIndex(works);
  final indexed = clock.elapsedMicroseconds;
  const queries = [
    'Alfarabi',
    'al-Fārābī',
    'Alpharabius',
    'الفارابي',
    'Ibn Rusd',
    'Ibn Rushd',
    'Averroes',
    'ابن رشد',
    'אבן רשד',
    'De intellectu',
    'Virtuous City',
    'a',
    'th',
    'Aristotle',
    'Maimonides',
    'Plato',
    'Augustine',
    'Bonaventure',
    'zzzzzzz',
  ];
  // Compare exact rows, including language/edition variants, not just totals.
  for (final aliases in [
    ['Alfarabi', 'al-Fārābī', 'Alpharabius', 'الفارابي', 'אלפאראבי'],
    ['Ibn Rusd', 'Ibn Rushd', 'Averroes', 'ابن رشد', 'אבן רשד', 'אבן רושד'],
  ]) {
    final expected = index.search(aliases.first).map((w) => w.row).toList();
    if (expected.isEmpty) throw StateError('No works for ${aliases.first}');
    for (final alias in aliases) {
      final actual = index.search(alias).map((w) => w.row).toList();
      if (actual.length != expected.length ||
          actual.indexed.any((entry) => entry.$2 != expected[entry.$1])) {
        throw StateError('Author alias differs: $alias');
      }
    }
    stdout.writeln('EQUIVALENT AUTHOR ${aliases.first}: ${expected.length} rows');
  }
  final counts = <String, int>{};
  final times = <int>[];
  for (var round = 0; round < 31; round++) {
    for (final query in queries) {
      final timer = Stopwatch()..start();
      final results = index.search(query).toList();
      final micros = timer.elapsedMicroseconds;
      if (round > 0) times.add(micros);
      counts[query] = results.length;
    }
  }
  times.sort();
  int percentile(double n) => times[((times.length - 1) * n).round()];
  stdout.writeln(
    jsonEncode({
      'platform': 'Dart VM',
      'header': lines.first,
      'compressedBytes': data.length,
      'readerRows': works.length,
      'decompressMs': decompressed / 1000,
      'parseMs': (parsed - decompressed) / 1000,
      'indexConstructionMs': (indexed - parsed) / 1000,
      'warmQueryP50Ms': percentile(.50) / 1000,
      'warmQueryP95Ms': percentile(.95) / 1000,
      'warmQueryMaxMs': times.last / 1000,
      'queries': counts,
    }),
  );
  // Read actual pinned bytes for one ticket per generic parser, not only fixture
  // strings. Every import must be nonempty and pass the exact supplied digest.
  final byParser = <String, String>{};
  final openiti = <String>[];
  final compactAlto = <String>[];
  for (final row in rows.where((row) => row.startsWith('dataset-etext\t'))) {
    final parser = row.split('\t').last;
    if (parser == 'openiti') {
      openiti.add(row);
    } else if (parser == 'alto' && row.split('\t')[7].contains('-lines-alto.xml|')) {
      compactAlto.add(row);
    } else {
      byParser.putIfAbsent(parser, () => row);
    }
  }
  final client = HttpClient();
  try {
    if (openiti.isEmpty) throw StateError('No reviewed OpenITI rows in current dataset');
    final samples = [
      ...byParser.entries,
      for (final row in openiti) MapEntry('openiti', row),
      for (final row in compactAlto) MapEntry('alto-compact', row),
    ];
    for (final MapEntry(:key, :value) in samples) {
      final entry = entryOf(value);
      final result = await entry.build((uri, {range}) async {
        final request = await client.getUrl(uri);
        final response = await request.close();
        if (response.statusCode != 200) {
          throw HttpException('HTTP ${response.statusCode}', uri: uri);
        }
        return await response
            .fold(<int>[], (bytes, chunk) => bytes..addAll(chunk))
            .then((bytes) => Uint8List.fromList(bytes));
      });
      if (result.pack.tokenCount == 0) throw StateError('Empty sample for $key');
      if (key == 'openiti') {
        final info = entry.info();
        if (info.licence.id != 'CC-BY-NC-SA-4.0' || info.licence.storeSafe) {
          throw StateError('OpenITI edition escaped Tier B: ${info.id}');
        }
        stdout.writeln(
          'REAL OPENITI ${info.author} | ${info.title} | ${result.pack.tokenCount} tokens',
        );
      } else {
        stdout.writeln('REAL SAMPLE $key: ${result.pack.tokenCount} tokens');
      }
    }
  } finally {
    client.close(force: true);
  }
}
