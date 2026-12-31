// Reopen the independently downloaded Hallberg mixed and wave 3 HF files.
// The two arguments are immutable-revision snapshot directories.
// For a single published batch, pass --scholarly PIN_FILE SNAPSHOT_DIR.
// Preserve the dataset paths under the snapshot directory.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

Future<void> main(List<String> args) async {
  final scholarly = args.length == 3 && args.first == '--scholarly';
  if (!scholarly && args.length != 2) throw ArgumentError('Two verified HF snapshots required');
  final pins = <String, Map<String, dynamic>>{};
  late final String revisionPin;
  if (scholarly) {
    final batch = jsonDecode(File(args[1]).readAsStringSync()) as Map;
    revisionPin = batch['revision'] as String;
    for (final row in (batch['files'] as List).cast<Map<String, dynamic>>()) {
      final id = row['id'] as String;
      if (pins.containsKey(id)) throw StateError('Duplicate work: $id');
      pins[id] = row;
    }
    if (pins.isEmpty) throw StateError('Empty publication');
  }
  final batches = scholarly
      ? [('scholarly-etexts', revisionPin, pins.length)]
      : const [
          ('hq-arabic', 'c6459f543b665bd194b032e5097f57e5444a57a6', 4),
          ('scholarly-etexts', '8e45b8afaef6474a904a29775c839bf718222163', 27),
        ];
  final report = <Map<String, Object>>[];
  for (var i = 0; i < batches.length; i++) {
    final (id, revision, count) = batches[i];
    final collection = collections.singleWhere((c) => c.id == id);
    var seen = 0;
    for (final work in await worksOf(collection)) {
      final fields = work.place.split('|');
      if (fields.length != 3 || !fields.contains(revision)) continue;
      final path = fields[0], digest = fields[id == 'hq-arabic' ? 1 : 2];
      final pin = pins.remove(work.id);
      if (scholarly &&
          (pin == null ||
              pin['language'] != work.language ||
              pin['title'] != work.title ||
              pin['author'] != work.author ||
              pin['licence'] != work.licence ||
              pin['path'] != path ||
              pin['sha256'] != digest)) {
        throw StateError('Wrong edition: ${work.id}');
      }
      final raw = File('${scholarly ? args.last : args[i]}/$path').readAsBytesSync();
      if (sha256.convert(raw).toString() != digest) throw StateError('Bad pin: ${work.id}');
      final entry = collection.entry(work);
      final result = await entry.build((uri, {range}) async {
        if (range != null ||
            uri.toString() !=
                'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$revision/$path') {
          throw StateError('Unexpected URL: $uri');
        }
        return raw;
      });
      final pack = Pack.open(result.pack.build());
      if (pack.passageCount < 1 ||
          pack.tokenCount < 1 ||
          pack.info.licence.storeSafe !=
              !const {'CC-BY-SA-4.0', 'CC-BY-NC-4.0', 'CC-BY-NC-SA-4.0'}.contains(work.licence)) {
        throw StateError('Invalid pack: ${work.id}');
      }
      if (scholarly) {
        final refs = {for (var j = 0; j < pack.refs.length; j++) pack.refs[j]};
        if (pack.info.id != work.id ||
            pack.info.revision != revision ||
            refs.length != pack.passageCount ||
            refs.contains('')) {
          throw StateError('Invalid identity or references: ${work.id}');
        }
      }
      report.add({
        'id': work.id,
        'revision': revision,
        'sha256': digest,
        'passages': pack.passageCount,
        'tokens': pack.tokenCount,
        'warnings': result.warnings.length,
        'licence': pack.info.licence.id,
      });
      seen++;
    }
    if (seen != count) throw StateError('Incomplete batch $id: $seen');
  }
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(report));
}
