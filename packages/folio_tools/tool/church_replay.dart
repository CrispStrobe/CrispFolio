import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';

/// Offline only. Keep the unmodified source bytes in `<directory>/<id>.source`.
Future<void> main(List<String> args) async {
  final folder = Directory(args.single);
  const expected = <String, (int, int)>{
    'church.friedberg-ii': (506082, 2620),
    'church.cic1917-864-865': (70, 4),
    'church.gratian-viaticum': (58, 1),
    'church.eusebius-grc': (97291, 500),
    'church.constantine-grc': (49994, 867),
    'church.eusebius-de': (115396, 761),
    'church.augustine-de': (108910, 451),
    'church.augustine-fr': (126840, 1907),
    'church.npnf2-01': (344680, 4994),
    'church.npnf2-02': (334571, 2373),
    'church.npnf2-03': (440010, 5512),
    'church.npnf2-04': (470348, 3544),
    'church.npnf2-14': (355634, 7650),
    'church.lila-2013': (13767, 815),
    'church.lila-2015': (29477, 1609),
    'church.lila-2020': (29727, 1976),
  };
  final kwic = commands.singleWhere((c) => c.name == 'kwic');
  for (final id in expected.keys) {
    final entry = await findEntry(id);
    if (storeBuild && id.startsWith('church.lila-')) {
      if (entry != null) throw StateError('Unexpected Tier B entry $id');
      continue;
    }
    if (entry == null) throw StateError('Missing $id');
    final result = await entry.build((url, {range}) async {
      if (url.toString() != entry.info().source || range != null) {
        throw StateError('Unexpected fetch for $id');
      }
      return File('${folder.path}/$id.source').readAsBytes();
    });
    final pack = Pack.open(result.pack.build());
    if (pack.info.id != id || (pack.tokenCount, pack.passageCount) != expected[id]) {
      throw StateError('Unexpected coverage for $id');
    }
    if (id == 'church.friedberg-ii') {
      for (final ref in ['X.pr', 'VI.pr', 'Clem.pr', 'X.3.5.12', 'VI.5.13.88']) {
        if (pack.resolve(ref).length != 1) throw StateError('Missing $ref');
      }
    }
    final word = pack.layer('text')!.value(pack.tokenCount ~/ 2);
    final r = await kwic(MemoryLibrary([pack]), {'text': 'all', 'word': word, 'mode': 'exact'});
    if ((r['occurrences'] as int) < 1) throw StateError('No concordance hit in $id');
    stdout.writeln(
      '$id ${pack.tokenCount} tokens, ${pack.passageCount} passages, ${pack.annotations.length} annotations',
    );
  }
}
