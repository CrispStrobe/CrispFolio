import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';

/// Offline replay from the original Mat-Jhn and Act-Rev files, in that order.
/// Compare Git blob IDs over the unmodified bytes before importing either pack.
const _revision = '5de0a47f35f0fc13dfe1430d104e5db8a4285f9c';
const _blobs = {
  'Mat-Jhn': '3348f4ce1d1ca03405e2c3a5fd6a3cf1817fb9d6',
  'Act-Rev': '08efc474124d3b243b73c1a681a244290d0ae05c',
};

void check(bool ok, String message) {
  if (!ok) throw StateError(message);
}

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln('dart run tool/check_tagnt.dart Mat-Jhn.txt Act-Rev.txt');
    exitCode = 64;
    return;
  }
  final files = <String, Uint8List>{};
  for (final (i, part) in _blobs.keys.indexed) {
    final bytes = await File(args[i]).readAsBytes();
    final blob = BytesBuilder(copy: false)
      ..add(ascii.encode('blob ${bytes.length}\x00'))
      ..add(bytes);
    final digest = sha1.convert(blob.takeBytes());
    check(digest.toString() == _blobs[part], 'Wrong source bytes for $part');
    files[part] = bytes;
  }

  final command = commands.singleWhere((c) => c.name == 'variants');
  for (final id in ['tagnt', 'tagnt-notes']) {
    final entry = catalogue.singleWhere((e) => e.info().id == id);
    final used = <String>{};
    final result = await entry.build((url, {range}) async {
      check(range == null && url.pathSegments.contains(_revision), 'Unexpected source $url');
      final part = url.pathSegments.last.split(' ')[1];
      check(used.add(part), 'Repeated source $part');
      return files[part]!;
    });
    check(used.length == 2, 'Incomplete sources for $id');
    final pack = Pack.open(result.pack.build());
    final library = MemoryLibrary([pack]);
    final base = id == 'tagnt';
    check(pack.passageCount == (base ? 7918 : 4818), '$id passage count');
    if (base) {
      check(pack.tokenCount == 137645, 'Alternative words entered the running text');
      check(studyWord(pack, 'G3056').total == 329, 'Unexpected G3056 concordance');
    }
    Future<Json> query(Json filters) => command(library, {'text': id, ...filters});
    final all = await query({'limit': 0});
    final counts = all['counts'] as Json;
    check(counts['base'] == 6166, '$id base readings');
    check(counts['meaning'] == (base ? 3917 : 3932), '$id meaning variants');
    check(counts['spelling'] == (base ? 2529 : 2535), '$id spelling variants');
    check(counts['additional'] == (base ? 3872 : 4450), '$id additional words');
    check(all['total'] == (base ? 16484 : 17083), '$id total');
    final tr = await query({'kind': 'spelling', 'witness': 'TR', 'limit': 0});
    check(tr['total'] == (base ? 1165 : 1168), '$id TR spelling variants');
    for (final (ref, siglum, number, morph, form) in [
      ('JHN.1.18', 'TR', 'G5207', 'N-NSM', 'θεὸς'),
      ('MAT.13.4', 'Treg', 'G2064', 'V-2AAI-3P', 'ἐλθόντα'),
    ]) {
      final hit = await query({
        'within': ref,
        'witness': siglum,
        'strong': number,
        'morph': morph,
        'kind': 'meaning',
      });
      check(hit['total'] == 1, '$id $ref $siglum');
      final row = (hit['readings'] as List).single as Json;
      final counterpart = row['base'] as Json;
      check(counterpart['text'] == form, '$id $ref base form');
      check(counterpart['position'] == (row['data'] as Json)['position'], '$id $ref row');
    }
    stdout.writeln(jsonEncode({'id': id, 'revision': _revision, 'counts': counts}));
  }
}
