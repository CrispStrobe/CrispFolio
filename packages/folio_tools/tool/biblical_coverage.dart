import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';

/// One archive or volume per invocation to bound memory. Count entries by
/// starting book. A commentary on a verse range still counts as one entry.
Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln('dart run tool/biblical_coverage.dart ID publisher.zip');
    exitCode = 64;
    return;
  }
  final entry = catalogue.singleWhere((e) => e.info().id == args.first);
  final url = entry.verifiedArchive;
  if (url == null) throw ArgumentError('No verified archive for ${args.first}');
  final file = File(args.last);
  if (await file.length() > 64 * 1024 * 1024) throw ArgumentError('Archive too large');
  final built = await verifiedLocalArchive(entry, await file.readAsBytes());
  final pack = Pack.open(built.bytes);
  final info = pack.info;
  final counts = <String, int>{}, first = <String, String>{}, last = <String, String>{};
  for (var p = 0; p < pack.passageCount; p++) {
    final book = pack.partOf(p);
    counts.update(book, (n) => n + 1, ifAbsent: () => 1);
    first[book] ??= pack.refs[p];
    last[book] = pack.refs[p];
  }
  final report = {
    'id': info.id,
    'title': info.title,
    'volume': ?info.edition,
    'numbering': ?info.numbering,
    'source': info.source,
    'archive': url.toString(),
    'revision': info.revision,
    'credit': info.attribution,
    'licence': info.licence.id,
    'tier': info.licence.corpusTier.name,
    'entries': pack.passageCount,
    'tokens': pack.tokenCount,
    'warnings': built.warnings,
    'books': [
      for (final book in counts.keys)
        {'book': book, 'entries': counts[book], 'first': first[book], 'last': last[book]},
    ],
  };
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(report));
}
