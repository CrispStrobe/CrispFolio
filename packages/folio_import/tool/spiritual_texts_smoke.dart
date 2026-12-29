import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/collections.dart';

Future<void> main(List<String> args) async {
  final c = collections.singleWhere((c) => c.id == 'spiritual-texts');
  final works = await worksOf(c);
  var tokens = 0, passages = 0;
  for (final work in works) {
    final entry = c.entry(work);
    final [path, rev, _] = work.place.split('|');
    final direct = path == 'pg';
    final url = direct
        ? 'https://www.gutenberg.org/cache/epub/$rev/pg$rev.txt'
        : 'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$rev/$path';
    final result = await entry.build((uri, {range}) async {
      if (range != null || uri.toString() != url) throw StateError('Unexpected URL $uri');
      return File('${args.single}/${direct ? '$rev.txt' : path}').readAsBytes();
    });
    final pack = Pack.open(result.pack.build());
    if (pack.info.id != work.id ||
        pack.tokenCount < 10000 ||
        pack.passageCount < 100 ||
        (!direct && pack.info.revision != rev)) {
      throw StateError('Invalid pack ${work.id}');
    }
    tokens += pack.tokenCount;
    passages += pack.passageCount;
    try {
      await entry.build((uri, {range}) async => Uint8List(4));
      throw StateError('Accepted changed edition');
    } on FormatException catch (error) {
      if (!error.message.contains('verified copy')) rethrow;
    }
  }
  if (works.length != 10 || passages != 9865 || tokens != 890499) {
    throw StateError('Unexpected coverage ${works.length}, $passages, $tokens');
  }
  print('Verified ${works.length} packs, $passages passages and $tokens tokens');
}
