/// Check verified Latin TEI pins against a local mirror of the HF authors tree.
/// Run from the repository root with the mirror directory as argument.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/collections.dart';

Future<void> main(List<String> args) async {
  final mirror = Directory(args.single);
  var count = 0, passages = 0, tokens = 0;
  for (final name in ['scta', 'lta']) {
    final collection = collections.singleWhere(
      (c) => c.id == (name == 'scta' ? name : 'lta-annotated'),
    );
    final works = {for (final w in await worksOf(collection)) w.id: w};
    final registry =
        jsonDecode(await File('tool/medieval_${name}_doctrina_published.json').readAsString())
            as Map<String, dynamic>;
    final revision = registry['revision'] as String;
    for (final pin in (registry['files'] as List).cast<Map<String, dynamic>>()) {
      final work = works[pin['id']]!;
      final entry = collection.entry(work);
      final path = pin['path'] as String;
      final expected =
          'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$revision/$path';
      final result = await entry.build((uri, {range}) async {
        if (range != null || uri.toString() != expected) throw StateError('Unexpected URL $uri');
        return File('${mirror.path}/$path').readAsBytes();
      });
      final pack = Pack.open(result.pack.build());
      final tierA = const {'CC-BY-4.0', 'LicenseRef-Public-Domain'}.contains(pin['licence']);
      if (pack.info.id != work.id ||
          pack.info.revision != revision ||
          pack.info.licence.id != pin['licence'] ||
          !pack.info.licence.openCorpus ||
          pack.info.licence.storeSafe != tierA ||
          pack.passageCount == 0 ||
          pack.tokenCount == 0 ||
          (name == 'lta' && pack.layer('lemma') == null)) {
        throw StateError('Invalid pack ${work.id}');
      }
      try {
        await entry.build((uri, {range}) async => Uint8List(4));
        throw StateError('Accepted changed edition ${work.id}');
      } on FormatException catch (error) {
        if (!error.message.contains('verified copy')) rethrow;
      }
      count++;
      tokens += pack.tokenCount;
      passages += pack.passageCount;
      print('Verified ${work.id} ${pack.tokenCount}');
    }
  }
  if (count != 52 || passages != 23252 || tokens != 2910601) {
    throw StateError('Unexpected coverage $count, $passages, $tokens');
  }
  print('Verified $count packs, $passages passages and $tokens tokens');
}
