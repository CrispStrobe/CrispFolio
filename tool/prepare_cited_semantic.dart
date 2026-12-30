/// Build local-only, edition-pinned semantic rosters. No text is published.
/// Usage: SOURCE_DIR RECEIPT E5_GGUF train|development|holdout|natural|confirmation OUTPUT_DIR [prior-holdout.json prior-natural.json]
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_translate/src/gguf.dart';
import 'package:folio_translate/src/meaning.dart';
// Workspace XML dependency is already pinned by folio_import.
// ignore: depend_on_referenced_packages
import 'package:xml/xml.dart';

const revision = '367369bf22532f512d5437ff9c759f08babc27b6';
const modelSha = '0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8';

// Whole Latin translator families, not random paragraph splits. Both Arabic
// witnesses of the two Great Introduction translations are held out together.
const stages = <String, Map<String, String>>{
  'train': {
    'alcorpus-fara-int.la': 'anonymous, surely Dominicus Gundisalvi',
    'alcorpus-juzjani-prol.la': 'Avendauth',
    'alcorpus-aver-mcint.la': 'anonymous, surely William of Luna',
    'alcorpus-avic-an.la': 'Dominicus Gundisalvi and Avendauth',
  },
  'development': {
    'alcorpus-alex-sens.la': 'Gerard of Cremona',
    'alcorpus-fara-scien-gc.la': 'Gerard of Cremona',
    'alcorpus-jazzar-obl.la': 'Constantine the African',
  },
  'holdout': {
    'alcorpus-albu-intro-her.la': 'Hermann of Carinthia',
    'alcorpus-albu-intro-js.la': 'John of Seville',
  },
  'confirmation': {
    'alcorpus-albu-intro-her.la': 'Hermann of Carinthia',
    'alcorpus-albu-intro-js.la': 'John of Seville',
  },
  'natural': {
    'alcorpus-albu-intro-her.la': 'Hermann of Carinthia',
    'alcorpus-albu-intro-js.la': 'John of Seville',
  },
};

Map<String, dynamic> obj(dynamic value) => (value as Map).cast<String, dynamic>();
String hash(List<int> data) => sha256.convert(data).toString();
String space(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

Future<void> main(List<String> args) async {
  if (args.length < 5 ||
      !stages.containsKey(args[3]) ||
      args.length != (args[3] == 'confirmation' ? 7 : 5)) {
    throw ArgumentError(
      'SOURCE_DIR RECEIPT E5_GGUF train|development|holdout|natural|confirmation OUTPUT_DIR [prior-holdout.json prior-natural.json]',
    );
  }
  final (dir, stage, output) = (Directory(args[0]), args[3], Directory(args[4]));
  final rawReceipt = File(args[1]).readAsBytesSync();
  final receipt = obj(jsonDecode(utf8.decode(rawReceipt)));
  if (receipt['schema'] != 'alcorpus-cited-reader-ranges-v1' ||
      receipt['revision'] != revision ||
      receipt['licence'] != 'CC-BY-SA-4.0' ||
      receipt['tier'] != 'B') {
    throw const FormatException('Unexpected citation receipt');
  }
  final selected = stages[stage]!;
  final modelBytes = File(args[2]).readAsBytesSync();
  if (modelBytes.length != 131624960 || hash(modelBytes) != modelSha) {
    throw const FormatException('Unverified reader E5 model');
  }
  final encoder = stage == 'train' ? null : MeaningModel(GgufFile(modelBytes));
  final collection = collections.singleWhere((c) => c.id == 'alcorpus');
  final works = {for (final w in await worksOf(collection)) w.id: w};
  final pins = obj(receipt['packs']);
  final packs = <String, Pack>{};
  final proven = <String, dynamic>{};
  Future<Pack> load(String id) async {
    if (packs[id] case final old?) return old;
    final pin = obj(pins[id]);
    final work = works[id]!;
    final bytes = File('${dir.path}/$id.xml').readAsBytesSync();
    final digest = hash(bytes);
    if (digest != pin['sourceSha256']) throw FormatException('Unverified source $id');
    final parts = work.place.split('|');
    if (parts.length != 3 || parts[1] != digest || parts[2] != revision) {
      throw FormatException('Catalogue pin differs for $id');
    }
    final uri = Uri.parse(
      'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$revision/${parts.first}',
    );
    final entry = collection.entry(work);
    var requests = 0;
    final result = await entry.build((address, {range}) async {
      if (address != uri || range != null || ++requests != 1) {
        throw FormatException('Unexpected source request $id');
      }
      return bytes;
    });
    final packRevision = 'sha256:${hash(utf8.encode('$uri $digest'))}';
    if (requests != 1 || packRevision != pin['revision']) {
      throw FormatException('Changed revision $id');
    }
    result.pack.info.revision = packRevision;
    final encoded = result.pack.build();
    final pack = Pack.open(encoded);
    if (hash(encoded) != pin['sha256'] ||
        pack.tokenCount != pin['tokens'] ||
        pack.passageCount != pin['passages']) {
      throw FormatException('Changed pack $id');
    }
    if (id.endsWith('.la')) {
      final doc = XmlDocument.parse(utf8.decode(bytes));
      final title = doc.descendantElements.firstWhere((e) => e.localName == 'titleStmt');
      final translator = <String>[];
      var translating = false;
      for (final stmt in title.childElements.where((e) => e.localName == 'respStmt')) {
        final role = space(stmt.childElements.firstWhere((r) => r.localName == 'resp').innerText);
        if (role != 'and') translating = role == 'translated by';
        if (translating) {
          translator.add(
            space(
              stmt.childElements
                  .where((r) => r.localName == 'name')
                  .map((r) => r.innerText)
                  .join(' '),
            ),
          );
        }
      }
      final actual = translator.join(' and ');
      if (actual != selected[id]) {
        throw FormatException('Translator metadata differs for $id: $actual');
      }
    }
    proven[id] = {'sha256': digest, 'packSha256': pin['sha256']};
    return packs[id] = pack;
  }

  final panels = <String, dynamic>{};
  // The natural diagnostic is distinct from synthetic split/merge rosters.
  // Both translations cite the very same Arabic witness. Find a Hermann
  // interval whose actual Arabic half-open coordinates equal the exact
  // union of TWO consecutive John intervals; no artificial text joining.
  if (stage == 'natural' || stage == 'confirmation') {
    const her = 'alcorpus-albu-intro-her.la';
    const john = 'alcorpus-albu-intro-js.la';
    const arabic = 'alcorpus-albu-intro.ar';
    final pairs = (receipt['pairs'] as List).map(obj).toList();
    List<List<dynamic>> ranges(String id) {
      final p = pairs.singleWhere((p) => p['source'] == id && p['target'] == arabic);
      return (p['ranges'] as List).map((r) => (r as List).cast<dynamic>()).toList();
    }

    final h = ranges(her), j = ranges(john);
    final ar = await load(arabic), hp = await load(her), jp = await load(john);
    Map<String, dynamic> item(List<dynamic> r, int index, Pack latin) => {
      'id': '$index:$index',
      'source': space(ar.text(r[2] as int, r[3] as int)),
      'target': space(latin.text(r[0] as int, r[1] as int)),
      'arabic': [r[2], r[3]],
      'latin': [r[0], r[1]],
    };
    bool short(Map<String, dynamic> u) => ['source', 'target'].every((side) {
      final t = u[side] as String;
      final n = t.split(' ').length;
      return n >= 4 && n <= 100 && encoder!.encode('query: $t', longest: 257).length <= 256;
    });
    final starts = {for (final (i, r) in j.indexed) r[2] as int: i};
    final excluded = <(int, int)>[];
    final priorHashes = <String, String>{};
    if (stage == 'confirmation') {
      for (final (i, path) in args.skip(5).indexed) {
        final bytes = File(path).readAsBytesSync();
        final old = obj(jsonDecode(utf8.decode(bytes)));
        final expected = ['holdout', 'natural'][i];
        if (old['stage'] != expected || old['receiptSha256'] != hash(rawReceipt)) {
          throw FormatException('Different prior roster');
        }
        priorHashes[expected] = hash(bytes);
        for (final panel in obj(old['pairs']).values.map(obj)) {
          if (panel['arabicId'] != arabic) throw FormatException('Wrong prior Arabic edition');
          for (final row in (panel['rows'] as List).map(obj)) {
            final cut = (row['arabic'] as List).cast<int>();
            excluded.add((cut.first, cut.last));
          }
        }
      }
    }
    var exactTwo = 0;
    final groups = <(Map<String, dynamic>, List<Map<String, dynamic>>)>[];
    for (final (i, r) in h.indexed) {
      final k = starts[r[2] as int];
      if (k == null) continue;
      var last = k;
      while (last + 1 < j.length &&
          j[last][3] != r[3] &&
          (j[last][3] as int) < (r[3] as int) &&
          j[last][3] == j[last + 1][2]) {
        last++;
      }
      final n = last - k + 1;
      if (j[last][3] != r[3] || (stage == 'natural' ? n != 2 : n < 3 || n > 4)) continue;
      if (excluded.any((cut) => cut.$1 < (r[3] as int) && (r[2] as int) < cut.$2)) continue;
      exactTwo++;
      final whole = item(r, i, hp);
      final fine = [for (var m = k; m <= last; m++) item(j[m], m, jp)];
      if (short(whole) && fine.every(short)) groups.add((whole, fine));
    }
    final n = groups.length < 16 ? groups.length : 16;
    if (n < 3) throw StateError('Too few genuine independent splits: $n');
    final sample = [for (var k = 0; k < n; k++) groups[((2 * k + 1) * groups.length) ~/ (2 * n)]];
    for (final la in [her, john]) {
      final blocks = [
        for (final g in sample) la == her ? [g.$1] : g.$2,
      ];
      panels[la] = {
        'arabicId': arabic,
        'latinId': la,
        'translator': selected[la],
        if (stage == 'natural') 'exactTwoGroups': exactTwo else 'exactFreshGroups': exactTwo,
        if (stage == 'confirmation') 'priorInputs': priorHashes,
        'eligibleGroups': groups.length,
        'naturalBlocks': blocks,
        'rows': [for (final group in blocks) ...group],
      };
    }
  } else {
    for (final p in (receipt['pairs'] as List).map(obj)) {
      final ids = [p['source'] as String, p['target'] as String];
      final ar = ids.singleWhere((id) => id.endsWith('.ar'));
      final la = ids.singleWhere((id) => id.endsWith('.la'));
      if (!selected.containsKey(la)) continue;
      final a = await load(ar), b = await load(la);
      final raw = (p['ranges'] as List).map((r) => (r as List)).toList();
      final arOffset = ids.first == ar ? 0 : 2;
      final laOffset = 2 - arOffset;
      int start(List<dynamic> r, int offset) => r[offset] as int;
      int end(List<dynamic> r, int offset) => r[offset + 1] as int;
      String excerpt(Pack pack, int from, int to) => space(pack.text(from, to));
      Map<String, dynamic> unit(int i, int j) => {
        'id': '$i:$j',
        'source': excerpt(a, start(raw[i], arOffset), end(raw[j], arOffset)),
        'target': excerpt(b, start(raw[i], laOffset), end(raw[j], laOffset)),
        'arabic': [start(raw[i], arOffset), end(raw[j], arOffset)],
        'latin': [start(raw[i], laOffset), end(raw[j], laOffset)],
      };
      bool short(Map<String, dynamic> u, {required int min, required int max}) =>
          ['source', 'target'].every((side) {
            final s = u[side] as String;
            final n = s.split(' ').length;
            return s.isNotEmpty &&
                n >= min &&
                n <= max &&
                (encoder == null || encoder.encode('query: $s', longest: 257).length <= 256);
          });
      if (stage == 'train') {
        panels[la] = {
          'arabicId': ar,
          'latinId': la,
          'translator': selected[la],
          'rows': [
            for (var i = 0; i < raw.length; i++)
              if (short(unit(i, i), min: 4, max: 800)) unit(i, i),
          ],
        };
        continue;
      }
      final blocks = <List<Map<String, dynamic>>>[];
      for (var i = 0; i + 1 < raw.length; i++) {
        if (end(raw[i], arOffset) != start(raw[i + 1], arOffset) ||
            end(raw[i], laOffset) != start(raw[i + 1], laOffset)) {
          continue;
        }
        final rows = [unit(i, i), unit(i + 1, i + 1), unit(i, i + 1)];
        if (!short(rows[0], min: 5, max: 65) ||
            !short(rows[1], min: 5, max: 65) ||
            !short(rows[2], min: 10, max: 100)) {
          continue;
        }
        blocks.add(rows);
        i++;
      }
      // Evenly sample from the full admissible set, without inspecting scores.
      // Each group contains distinct neighboring closed citation intervals.
      final count = stage == 'development' ? 10 : 16;
      final n = blocks.length < count ? blocks.length : count;
      if (n < 2) throw StateError('Too few eligible blocks in $la: ${blocks.length}');
      final sample = [for (var k = 0; k < n; k++) blocks[((2 * k + 1) * blocks.length) ~/ (2 * n)]];
      panels[la] = {
        'arabicId': ar,
        'latinId': la,
        'translator': selected[la],
        'eligibleBlocks': blocks.length,
        'blocks': sample,
        'rows': [for (final block in sample) ...block],
      };
    }
  }
  if (panels.length != selected.length) throw StateError('Missing panel');
  output.createSync(recursive: true);
  final local = {
    'schema': 'ari06-cited-semantic-local-v1',
    'stage': stage,
    'revision': revision,
    'receiptSha256': hash(rawReceipt),
    'packs': proven,
    'pairs': panels,
  };
  File('${output.path}/encoding.json').writeAsStringSync(jsonEncode(local));
  for (final e in panels.entries) {
    final v = obj(e.value);
    stdout.writeln('${e.key}: ${(v['rows'] as List).length} rows');
  }
}
