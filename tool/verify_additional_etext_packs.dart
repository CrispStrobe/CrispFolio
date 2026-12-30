// Reopen the independently downloaded Hallberg mixed and wave 3 HF files.
// The two arguments are immutable-revision snapshot directories.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) throw ArgumentError('Two verified HF snapshots required');
  const batches = [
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
      final raw = File('${args[i]}/$path').readAsBytesSync();
      if (sha256.convert(raw).toString() != digest) throw StateError('Bad pin: ${work.id}');
      final entry = collection.entry(work);
      final result = await entry.build((uri, {range}) async {
        if (uri.toString() !=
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
