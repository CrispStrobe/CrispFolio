// Offline verified dictionary CLI; stage is the directory containing lexical/v2.
// dart run packages/folio_tools/tool/compact_lexical_query.dart STAGE SOURCE form|lemma|root WORD [OFFSET [LIMIT]]
import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/src/compact_lexical_assets.dart';
import 'package:folio_tools/src/compact_lexical_io.dart';

Future<void> main(List<String> args) async {
  if (args.length < 4 || args.length > 6) {
    stderr.writeln('Expected STAGE SOURCE form|lemma|root WORD [OFFSET [LIMIT]]');
    exitCode = 2;
    return;
  }
  try {
    final asset = reviewedCompactLexicalAssets.firstWhere((a) => a.id == args[1]);
    final result = await lookupCompactFolder(
      Directory(args[0]),
      asset,
      args[3],
      field: CompactLexicalQuery.values.byName(args[2]),
      offset: args.length > 4 ? int.parse(args[4]) : 0,
      limit: args.length > 5 ? int.parse(args[5]) : 50,
    );
    stdout.writeln(
      jsonEncode({
        'source': result.source.toJson(),
        'total': result.page.total,
        'offset': result.page.offset,
        'hasMore': result.page.hasMore,
        'entries': result.page.entries,
      }),
    );
  } on Object catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
