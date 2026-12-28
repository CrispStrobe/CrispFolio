import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

Future<void> main(List<String> args) async {
  final collection = collections.singleWhere(
    (c) => c.id == 'vn-independent-replacements',
  );
  final works = await worksOf(collection);
  final work = works.singleWhere(
    (w) => w.id == 'vn-independent-replacements.davidson-1887-adfontes',
  );
  final [path, revision, _] = work.place.split('|');
  final source = File(args.single).readAsBytesSync();
  final result = await collection.entry(work).build((uri, {range}) async {
    if (uri.path !=
        '/datasets/cstr/crispfolio-sources/resolve/$revision/$path') {
      throw StateError('Unpinned witness');
    }
    return source;
  });
  final pack = Pack.open(result.pack.build());
  print('Passages: ${pack.passageCount}, tokens: ${pack.tokenCount}');
  if (pack.passageCount != 69 ||
      pack.tokenCount < 13000 ||
      pack.refs[0] != '0.1' ||
      pack.refs[pack.passageCount - 1] != '7.6') {
    throw StateError('Truncated pack or unstable references');
  }
}
