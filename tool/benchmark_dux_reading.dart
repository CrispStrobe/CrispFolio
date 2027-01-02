import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/latin_reading.dart';

Future<void> main(List<String> args) async {
  final manifest =
      jsonDecode(File('tool/dux_witnesses_published.json').readAsStringSync())
          as Map<String, dynamic>;
  final cache = args.isEmpty ? Directory.systemTemp.createTempSync('dux-') : Directory(args.first);
  final client = HttpClient()..autoUncompress = false;
  try {
    final packs = <Pack>[];
    for (final w in (manifest['witnesses'] as List<Object?>).cast<Map<String, dynamic>>()) {
      if (w['kind'] != 'print') continue;
      final path = w['pack_path'] as String;
      final file = File('${cache.path}/$path');
      if (!file.existsSync() && args.isEmpty) {
        final uri = Uri.https(
          'huggingface.co',
          '/datasets/${manifest['dataset']}/resolve/${manifest['revision']}/$path',
        );
        final response = await (await client.getUrl(uri)).close();
        if (response.statusCode != 200) throw HttpException('${response.statusCode} $path');
        file.parent.createSync(recursive: true);
        await response.pipe(file.openWrite());
      }
      final bytes = file.readAsBytesSync();
      if (sha256.convert(bytes).toString() != w['pack_sha256']) throw StateError(path);
      final pack = Pack.open(Uint8List.fromList(gzip.decode(bytes)));
      packs.add(pack);
    }
    if (packs.length != 4) throw StateError('Expected four Dux prints');
    for (final pack in packs) {
      final reading = compare(pack, packs);
      final output = Platform.environment['DUX_READING_OUTPUT'];
      if (output != null) {
        final file = File('$output/${reading.info.id}.folio');
        file.createSync(recursive: true, exclusive: true);
        file.writeAsBytesSync(reading.bytes);
      }
    }
  } finally {
    client.close();
    if (args.isEmpty) cache.deleteSync(recursive: true);
  }
}

Pack compare(Pack pack, List<Pack> copies) {
  final lines = List.generate(pack.passageCount, pack.passageText);
  final reading = Pack.open(buildLatinReading(pack, copies: copies));
  final links = reading.annotations.where((a) => a.type == 'source-line').toList();
  final supported = links.where((a) => a.data.containsKey('witness')).length;
  final paragraphs = links.where((a) => a.data.containsKey('paragraph')).length;
  print('EVIDENCE ${pack.info.id} supported=$supported geometry=$paragraphs');
  final counts = <String, int>{};
  final joined = <String>{};
  if (links.length != lines.length) throw StateError('Lost lines');
  for (final (i, a) in links.indexed) {
    final kind = a.data['boundary']!;
    final ref = a.data['ref']!;
    if (ref != pack.refs[i]) throw StateError('Lost $ref');
    counts.update(kind, (v) => v + 1, ifAbsent: () => 1);
    if (kind != 'space' && kind != 'block') joined.add(ref);
  }
  // Replay every recorded decision and check the complete text of each block.
  var block = -1;
  var current = '';
  for (final (i, a) in links.indexed) {
    final kind = a.data['boundary'];
    if (kind == 'block') {
      if (block >= 0 && current != reading.passageText(block)) throw StateError('Block $block');
      current = '';
      block++;
    } else if (kind == 'space') {
      current += ' ';
    } else if (a.data['removed'] case final mark?) {
      if (!current.endsWith(mark)) throw StateError('Missing $mark');
      current = current.substring(0, current.length - 1);
    }
    if (current.length.toString() != a.data['offset']) throw StateError('Bad offset $i');
    current += lines[i].trim();
  }
  if (block + 1 != reading.passageCount || current != reading.passageText(block)) {
    throw StateError('Last block');
  }
  final signs = lines.where((s) => RegExp(r'[¬⸗‐\u00ad-]$').hasMatch(s.trim())).length;
  final id = pack.info.id;
  print(
    'RESULT $id ${lines.length} -> ${reading.passageCount} tokens=${pack.tokenCount} -> ${reading.tokenCount} signs=$signs $counts',
  );
  // A compact, text-free map can be distributed alongside the pinned pack.
  final map = links.map((a) => a.data['boundary']![0]).join();
  print('MAPHASH $id ${sha256.convert(utf8.encode(map))}');
  for (var i = 0; i < map.length; i += 1000) {
    final end = i + 1000 > map.length ? map.length : i + 1000;
    print('MAP $id $i ${map.substring(i, end)}');
  }
  // Withhold every fifth line from frequency estimation. Internal words and
  // spaces provide noisy proxy labels independent of our one-page check.
  final evidence = LatinEvidence([
    for (final (i, line) in lines.indexed)
      if (i % 5 != 0) line,
  ]);
  var synthetic = 0, recovered = 0, marked = 0;
  final clean = RegExp(r'^\p{Ll}{5,20}$', unicode: true);
  var negatives = 0, merged = 0;
  for (final (i, line) in lines.indexed) {
    if (i % 5 != 0) continue;
    final parts = line.split(' ');
    for (var j = 1; j < parts.length - 2; j++) {
      final word = parts[j];
      if (clean.hasMatch(word)) {
        final cut = word.length ~/ 2;
        final left = word.substring(0, cut);
        final right = word.substring(cut);
        synthetic++;
        if (evidence.decide(left, right) == LatinBoundary.inferred) recovered++;
        if (evidence.decide('$left-', right) == LatinBoundary.hyphen) marked++;
      }
      negatives++;
      if (evidence.decide(parts[j], parts[j + 1]) == LatinBoundary.inferred) merged++;
    }
  }
  print('SPLITS $id unmarked=$recovered hyphen=$marked total=$synthetic');
  print('CONTROL interior spaces merged=$merged/$negatives');
  final scan = {
    'bamberg': 214,
    'munich': 216,
    'regensburg': 218,
    'paris': 222,
  }[id.split('-').last]!;
  final page = [
    for (var i = 0; i < lines.length; i++)
      if (RegExp('^$scan[a-z]*[.]').hasMatch(pack.refs[i])) i,
  ];
  // Regensburg starts at body line 2. Paris has 26 extra detections before the body.
  final skip = scan == 222 ? 26 : 0;
  final missing = scan == 218 ? 1 : 0;
  if (page.length != 48 + skip - missing) throw StateError('Check alignment $scan');
  {
    // One-based body lines whose final word continues on the next line.
    const expected = {
      3,
      7,
      8,
      10,
      11,
      12,
      13,
      14,
      15,
      16,
      17,
      21,
      22,
      23,
      25,
      26,
      28,
      30,
      31,
      32,
      34,
      35,
      41,
      43,
      44,
      45,
      46,
      47,
    };
    final predicted = {
      for (var j = 1; j < page.length; j++)
        if (j > skip && joined.contains(pack.refs[page[j]])) j - skip + missing,
    };
    print(
      'CHECK $scan TP=${predicted.intersection(expected).length} FP=${predicted.difference(expected)} missed=${expected.difference(predicted)}',
    );
  }
  if (id.endsWith('bamberg')) {
    final old =
        jsonDecode(File('docs/benchmarks/dux-reading-v1/boundaries.json').readAsStringSync())
            as Map<String, dynamic>;
    final baseline =
        (old['witnesses'] as List<Object?>).cast<Map<String, dynamic>>().singleWhere(
              (w) => w['id'] == id,
            )['boundaries']
            as String;
    final solo = Pack.open(buildLatinReading(pack));
    final soloMap = solo.annotations.map((a) => a.data['boundary']![0]).join();
    final maps = {
      'published': 'b' * map.length,
      'v1': baseline,
      'solo': soloMap,
      'joint': map,
    };
    independent(pack, maps, 'bamberg');
    independent(pack, maps, 'heldout');
  }
  return reading;
}

void independent(Pack pack, Map<String, String> maps, String sampleName) {
  final sample =
      jsonDecode(File('docs/benchmarks/dux-reading-v2/$sampleName.json').readAsStringSync())
          as Map<String, dynamic>;
  final pages = (sample['pages'] as Map<String, dynamic>).cast<String, Map<String, dynamic>>();
  for (final entry in maps.entries) {
    final tp = <String>[], fp = <String>[], missed = <String>[];
    final blocks = <String>[], extra = <String>[], absent = <String>[];
    for (final page in pages.entries) {
      final labels = page.value;
      bool has(String key, int line) => (labels[key] as List<Object?>).contains(line);
      for (var line = 1; line < (labels['lines'] as int); line++) {
        if (has('ignore', line)) continue;
        final ref = '${page.key}.$line';
        final position = pack.findExact('${page.key}.${line + 1}')!;
        if (pack.refs[position - 1] != ref) throw StateError('Alignment changed $ref');
        final k = entry.value[position];
        if ('dhi'.contains(k)) {
          (has('join', line) ? tp : fp).add(ref);
        } else if (has('join', line)) {
          missed.add(ref);
        }
        if (k == 'b') {
          (has('block', line) ? blocks : extra).add(ref);
        } else if (has('block', line)) {
          absent.add(ref);
        }
      }
    }
    if (sampleName == 'bamberg' && entry.key == 'joint' &&
        (fp.isNotEmpty || tp.length < 44 || extra.isNotEmpty || absent.isNotEmpty)) {
      throw StateError('Boundary regression $fp $extra $absent');
    }
    print(
      'HELD $sampleName ${entry.key} joins=${tp.length} false=$fp missed=${missed.length} blocks=${blocks.length} extra=${extra.length} absent=$absent',
    );
  }
}
