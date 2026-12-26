import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:http/http.dart' as http;

import 'cancel.dart';
import 'folder.dart';
import 'historical_ocr.dart';
import 'library.dart';

const historicalBatchHelp =
    '''folio historical-ocr <folder> --id=<book> --out=<new directory> --service=<name>
  --manifest=<file>  JSON page map with id, image, printed_page and optional leaf
  --first-page=<n>   printed page of first image (default uses trailing digits)
  --first-leaf=<n>   first leaf number, independent of printed page
  --fraktur          require long ſ in full pages with many s characters
  --from-json        offline replay of saved pages/*.json from the supplied folder
  --from-raw         offline replay of captured pass1/2/3 text with --manifest
  --title, --author, --source, --language, --licence, --ocr-model, --review-model

Live OCR sends each image to the configured service. Without a manifest, files
are ordered by trailing number. Replay never contacts a service. Pass the
pages or raw directory itself for offline replay. Completed records are saved
before the next page starts.''';

Future<Map<String, dynamic>> _read(File file) async {
  final data = jsonDecode(await file.readAsString());
  if (data is! Map<String, dynamic>) throw FormatException('Expected an object in ${file.path}');
  return data;
}

Future<HistoricalOcrRecord> _raw(Directory dir, HistoricalOcrScan s, bool fraktur) async {
  final prefix = '${dir.path}/${s.id}';
  final pass = await File('$prefix.pass3.txt').exists() ? 3 : 2;
  Future<String> model(int i) async {
    final meta = File('$prefix.pass$i.meta.json');
    if (!await meta.exists()) return 'unknown';
    final data = (await _read(meta))['metadata'] as Map<String, dynamic>?;
    return data?['model'] as String? ?? 'unknown';
  }

  final response = File('$prefix.pass$pass.txt');
  if (!await response.exists()) throw UserError('Missing review for ${s.id}');
  final draft = extractOcrJsonObject(await File('$prefix.pass1.txt').readAsString());
  final finalPage = extractOcrJsonObject(await File('$prefix.pass$pass.txt').readAsString());
  return HistoricalOcrRecord.fromJson({
    ...finalPage,
    'schema_version': 1,
    'id': s.id,
    'draft': draft,
    'source': {'image_name': s.imageName, 'printed_page': s.printedPage, 'leaf': s.leaf},
    'provenance': {
      'ocr_model': await model(1),
      'review_model': await model(pass),
      'passes_used': pass,
      'replay': 'raw',
    },
  }, fraktur: fraktur);
}

Future<int> historicalBatchCli(
  FolderLibrary shelf,
  List<String> args,
  CancellationToken cancel,
  http.Client? client,
) async {
  final parser = ArgParser();
  for (final flag in ['from-json', 'from-raw', 'fraktur']) {
    parser.addFlag(flag, negatable: false);
  }
  for (final key in [
    'out',
    'manifest',
    'id',
    'title',
    'author',
    'source',
    'language',
    'licence',
    'first-page',
    'first-leaf',
    'ocr-model',
    'review-model',
    'service',
  ]) {
    parser.addOption(key);
  }
  final options = parser.parse(args);
  final replay = options.flag('from-json'),
      raw = options.flag('from-raw'),
      fraktur = options.flag('fraktur');
  final dest = options.option('out');
  final manifestPath = options.option('manifest');
  if (options.rest.length != 1 ||
      dest == null ||
      dest.trim().isEmpty ||
      (raw && (replay || manifestPath == null)) ||
      ((replay || raw) && options.option('service') != null)) {
    throw UserError(historicalBatchHelp);
  }
  final dir = Directory(options.rest.single);
  if (!await dir.exists()) throw UserError('Cannot find input folder ${dir.path}');
  final out = Directory(dest);
  if (await out.exists() && !await out.list().isEmpty) {
    throw UserError('Choose a new or empty output directory');
  }
  final manifest = manifestPath == null
      ? null
      : jsonDecode(await File(manifestPath).readAsString());
  final meta = manifest is Map<String, dynamic> ? manifest : <String, dynamic>{};
  final Object? mapping = manifest is List<Object?> ? manifest : meta['pages'];
  String opt(String key, [String fallback = '']) =>
      options.option(key)?.trim() ?? meta[key]?.toString() ?? fallback;
  int? number(String key) {
    final arg = options.option(key);
    if (arg == null) return null;
    final n = int.tryParse(arg);
    if (n == null || n < 0) throw UserError('Invalid --$key');
    return n;
  }

  final id = opt('id'),
      title = opt('title', id),
      author = opt('author'),
      source = opt('source'),
      language = opt('language', 'de'),
      licence = opt('licence', 'LicenseRef-Unknown');
  if (id.isEmpty) throw UserError(historicalBatchHelp);
  final names = <String>[];
  await for (final file in dir.list(followLinks: false)) {
    if (file is File) names.add(file.uri.pathSegments.last);
  }
  int suffix(String s) => int.tryParse(RegExp(r'(\d+)\.[^.]+$').firstMatch(s)?.group(1) ?? '') ?? 0;
  names.sort((a, b) => suffix(a) == suffix(b) ? a.compareTo(b) : suffix(a).compareTo(suffix(b)));
  final scans = <HistoricalOcrScan>[];
  if (manifestPath != null) {
    if (mapping is! List<Object?> ||
        mapping.isEmpty ||
        options.option('first-page') != null ||
        options.option('first-leaf') != null) {
      throw UserError('Give a nonempty manifest instead of first-page or first-leaf');
    }
    for (final item in mapping) {
      if (item is! Map<String, dynamic> ||
          item['image'] is! String ||
          item['printed_page'] == null) {
        throw UserError('Missing manifest image or printed_page');
      }
      final image = item['image'] as String;
      final scan = HistoricalOcrScan(
        id: item['id']?.toString() ?? historicalOcrScans([image]).single.id,
        printedPage: item['printed_page'].toString(),
        imageName: image,
        leaf: item['leaf']?.toString(),
      );
      if (!names.contains(
        raw
            ? '${scan.id}.pass1.txt'
            : replay
            ? '${scan.id}.json'
            : image,
      )) {
        throw UserError('Missing scan file for ${scan.id}');
      }
      scans.add(scan);
    }
  } else if (!replay) {
    scans.addAll(
      historicalOcrScans(
        names
            .where((s) => RegExp(r'\.(?:png|jpe?g|webp)$', caseSensitive: false).hasMatch(s))
            .toList(),
        firstPage: number('first-page'),
        firstLeaf: number('first-leaf'),
      ),
    );
  }
  const encoder = JsonEncoder.withIndent('  ');
  Future<void> save(String path, List<int> bytes) async {
    final f = File('$dest/$path');
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsBytes(bytes);
    await tmp.rename(f.path);
  }

  Future<void> text(String path, String content) => save(path, utf8.encode(content));
  Future<void> checkpoint(HistoricalOcrRecord p) async {
    final stem = 'pages/${p.scan.id}';
    await text('$stem.json', encoder.convert(p.toJson()));
    await text('$stem.diplomatic.txt', p.result.diplomaticText);
    await text('$stem.reading.txt', p.result.readingText);
  }

  final HistoricalOcrBook book;
  if (replay || raw) {
    final records = <HistoricalOcrRecord>[];
    if (scans.isEmpty) {
      for (final name in names.where((s) => s.endsWith('.json'))) {
        cancel.throwIfCancelled();
        records.add(
          HistoricalOcrRecord.fromJson(await _read(File('${dir.path}/$name')), fraktur: fraktur),
        );
      }
    } else {
      for (final s in scans) {
        cancel.throwIfCancelled();
        final p = raw
            ? await _raw(dir, s, fraktur)
            : HistoricalOcrRecord.fromJson(
                await _read(File('${dir.path}/${s.id}.json')),
                fraktur: fraktur,
              );
        if (s.id != p.scan.id ||
            s.imageName != p.scan.imageName ||
            s.printedPage != p.scan.printedPage ||
            s.leaf != null && s.leaf != p.scan.leaf) {
          throw UserError('Manifest mismatch for ${s.id}');
        }
        records.add(p);
      }
    }
    book = HistoricalOcrBook(
      id: id,
      title: title,
      author: author,
      source: source,
      licence: licence,
      language: language,
      pages: records,
    );
    for (final p in book.pages) {
      await checkpoint(p);
    }
  } else {
    final service = options.option('service');
    if (service == null || service.trim().isEmpty) throw UserError(historicalBatchHelp);
    final provider = shelf.serviceNamed(service);
    if (provider == null) throw UserError('Unknown service $service');
    book = await runHistoricalOcrBatch(
      service: provider,
      scans: scans,
      readImage: (s) => File('${dir.path}/${s.imageName}').readAsBytes(),
      id: id,
      title: title,
      author: author,
      source: source,
      licence: licence,
      language: language,
      ocrModel: options.option('ocr-model') ?? defaultLlmOcrModel,
      reviewModel: options.option('review-model') ?? defaultLlmReviewModel,
      client: client,
      fraktur: fraktur,
      onPage: checkpoint,
      onProgress: (i, pass, stage) {
        cancel.throwIfCancelled();
        stderr.writeln('${i + 1}/${scans.length} $stage');
      },
    );
  }
  cancel.throwIfCancelled();
  await text('alto/$id.alto.xml', book.alto());
  await text('tei/$id.tei.xml', book.tei());
  await text('reading/$id.txt', book.readingText);
  await save('packs/$id.folio', book.pack());
  await text(
    '$id.manifest.json',
    encoder.convert({...book.manifest(), 'folio_pack': 'packs/$id.folio'}),
  );
  stdout.writeln('Exported ${book.pages.length} pages to $dest');
  return 0;
}
