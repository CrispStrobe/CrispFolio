// Read each of the 308 newly pinned DCGAS objects with the actual reader.
// No network or source text in the report.
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) throw ArgumentError('Verified HF snapshot directory required');
  const revision = 'c6459f543b665bd194b032e5097f57e5444a57a6';
  final collection = collections.singleWhere((c) => c.id == 'dcgas');
  final reports = <Map<String, Object>>[];
  for (final work in await worksOf(collection)) {
    final [path, digest, pin] = work.place.split('|');
    if (pin != revision) continue;
    final raw = File('${args.single}/$path').readAsBytesSync();
    if (sha256.convert(raw).toString() != digest) throw StateError('Wrong source: ${work.id}');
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
        result.warnings.isNotEmpty ||
        pack.info.licence.storeSafe != (work.licence == 'CC-BY-4.0')) {
      throw StateError('Invalid pack ${work.id}');
    }
    reports.add({
      'id': work.id,
      'sha256': digest,
      'passages': pack.passageCount,
      'tokens': pack.tokenCount,
      'warning_count': result.warnings.length,
    });
    if (reports.length % 25 == 0) stderr.writeln('Verified ${reports.length}/308');
  }
  if (reports.length != 308) throw StateError('Incomplete publication');
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({'revision': revision, 'editions': reports}),
  );
}
