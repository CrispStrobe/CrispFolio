import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';

// A targeted regression sample, not a random estimate of dictionary coverage.
// Spelling variants may point to different articles across dictionaries.
const _sample = {
  'creavit': 'creo creare',
  'principio': 'principium',
  'cælum': 'caelum',
  'terram': 'terra',
  'ferebatur': 'fero ferre',
  'dixitque': 'dico dicere',
  'lucem': 'lux',
  'fecerunt': 'facio facere',
  'dæmonia': 'daemonium',
  'tertium': 'tertius',
  'tribulatione': 'tribulatio',
  'holocausta': 'holocaustum',
  'peccatores': 'peccator',
  'assumpsit': 'adsumo assumo adsumere assumere',
  'afflictionem': 'afflictio adflictio',
  'habitaculum': 'habitaculum',
  'contritione': 'contritio',
  'dilectionis': 'dilectio',
  'occidentalem': 'occidentalis',
  'incredulitatem': 'incredulitas',
  'hebdomadarum': 'hebdomada',
  'buccellam': 'buccella',
  'odibilis': 'odibilis',
  'azymos': 'azymus',
};
const _packs = {
  'lewis-short': '5d4fbb5f2a5c23f61dca66535c7a5523415487100fa794508e20dca71560d320',
  'wikt-la': '42b95e83e7a3da5e539768843cdd7b0da3f747d57979083b07f62ad62f436068',
  'wikt-la-de': '9c0d395f40daebdd492a3ceb0c69a246a6ab9320079583c004fa3fcc812afebe',
};

Future<void> main(List<String> args) async {
  final dir = args.single;
  final define = commands.singleWhere((c) => c.name == 'define');
  Future<void> check(Pack pack) async {
    final library = MemoryLibrary([pack]);
    if (pack.info.id == 'whitaker-la') {
      // A lemma match alone cannot distinguish the two articles.
      for (final (word, expected) in [
        ('dixitque', 'dico#V3'),
        ('dicavit', 'dico#V1'),
        ('legimus', 'lego#V3'),
        ('legaverunt', 'lego#V1'),
        ('appellavit', 'appello#V1'),
        ('appulit', 'appello#V3'),
        ('voluit', 'volo#V6'),
        ('volavit', 'volo#V1'),
        ('vult', 'volo#V6'),
      ]) {
        final result = await define(library, {'word': word, 'language': 'la'});
        final refs = (result['entries'] as List)
            .cast<Json>()
            .map((e) => (e['ref'] as String).split('~').first)
            .where((ref) => ref.startsWith("${expected.split('#').first}#V"));
        if (refs.firstOrNull != expected || refs.toSet().length < 2) {
          throw StateError('$word expected $expected first, found ${refs.toList()}');
        }
      }
      stdout.writeln('WORDS: all nine conjugation checks passed');
    }
    var first = 0, any = 0;
    for (final MapEntry(key: word, value: expected) in _sample.entries) {
      final result = await define(library, {'word': word, 'language': 'la'});
      final heads = (result['entries'] as List).cast<Json>().map((e) => e['headword'] as String);
      final keys = expected.split(' ').map((s) => fold(s, 'la')).toSet();
      bool matches(String s) => keys.contains(fold(s, 'la'));
      if (heads.any(matches)) any++;
      if (heads.isNotEmpty && matches(heads.first)) {
        first++;
      } else {
        stdout.writeln('${pack.info.id} $word -> ${heads.toSet()} (expected $expected)');
      }
    }
    stdout.writeln('${pack.info.id}: first $first, any $any of ${_sample.length}');
  }

  final words = await entryOf(
    'whitaker-la',
  ).build((uri, {range}) => File('$dir/DICTLINE.GEN').readAsBytes());
  await check(Pack.open(words.pack.build()));
  for (final MapEntry(key: id, value: hash) in _packs.entries) {
    final data = File('$dir/$id.folio.gz').readAsBytesSync();
    if (sha256.convert(data).toString() != hash) throw FormatException('Unexpected $id revision');
    await check(Pack.open(Uint8List.fromList(gzip.decode(data))));
  }
}
