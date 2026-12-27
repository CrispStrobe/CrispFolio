import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_import/src/church_contents.dart';

/// Offline only. Keep the unmodified source bytes in `<directory>/<id>.source`.
Future<void> main(List<String> args) async {
  final folder = Directory(args.single);
  const expected = <String, (int, int)>{
    'church.friedberg-ii': (506082, 2620),
    'church.cic1917': (121019, 2414),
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
    'church.trent-la': (50240, 496),
    'church.trent-chanut-fr': (1138, 9),
    'church.trent': (89609, 766),
    'church.trent-history': (82718, 905),
    'church.vatican-i': (11743, 180),
    'church.leo-xiii': (189611, 1111),
    'church.augsburg-de': (11669, 28),
    'church.augsburg-en': (12581, 28),
    'church.apology-de': (92194, 633),
    'church.apology-en': (110432, 37),
    'church.heidelberg-de': (20271, 129),
    'church.heidelberg-en': (21900, 129),
  };
  final german = <String, Pack>{};
  final kwic = commands.singleWhere((c) => c.name == 'kwic');
  for (final id in expected.keys) {
    final entry = await findEntry(id);
    if (storeBuild &&
        (id.startsWith('church.lila-') ||
            const {'church.trent-la', 'church.trent-chanut-fr'}.contains(id))) {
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
    for (final work in churchContents[id] ?? const <WorkWithin>[]) {
      if (pack.find(work.place!).length != 1) throw StateError('Missing $id ${work.place}');
    }
    if (id == 'church.cic1917') {
      if (pack.annotations.length != 2414 ||
          pack.find('864').single != 863 ||
          pack.annotations[863].data['page'] != '201' ||
          pack.annotations.first.data['heading'] != 'LIBER PRIMUS. NORMAE GENERALES.' ||
          pack.annotations.last.data['book'] != '5') {
        throw StateError('Unexpected canon references');
      }
    }
    final pair = id.split('-').first;
    if (pair == 'church.augsburg' || pair == 'church.heidelberg') {
      if (id.endsWith('-de')) {
        german[pair] = pack;
      } else {
        final other = german[pair]!;
        for (var i = 0; i < pack.passageCount; i++) {
          if (alongside(pack, i, other).single != i || alongside(other, i, pack).single != i) {
            throw StateError('Unexpected correspondence at $id ${pack.refs[i]}');
          }
        }
      }
    }
    if (id == 'church.friedberg-ii') {
      final links = pack.annotations.where((a) => a.data.containsKey('parallel'));
      if (links.length != 1971 || links.map((a) => a.data['parallel']).toSet().length != 1971) {
        throw StateError('Unexpected Liber extra links');
      }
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
