import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  String line(String stem, String codes, String frequency, String gloss) =>
      '${stem.padRight(76)}${codes.padRight(24)}X X X $frequency O $gloss';
  final data = [
    line('cre', 'V 1 1 TRANS', 'B', 'create;'),
    line('cre', 'V 1 1 TRANS', 'B', '|produce;'),
    line('cre', 'V 1 1 TRANS', 'B', '||elect;'),
    line('De', 'N 2 1 M N', 'A', 'God'),
    line('cael', 'N 2 2 N T', 'C', 'chisel'),
    line('cael', 'N 2 2 N T', 'A', 'sky'),
    line('terr', 'N 1 1 F T', 'A', 'earth'),
  ].join('\n');
  final dictionary = entryOf('whitaker-la').info();
  final lib = MemoryLibrary([Pack.open(importWordsLexicon(data, dictionary).pack.build())]);
  Future<List<Json>> define(String word, {String? fallbacks}) async {
    final result = await commands.singleWhere((c) => c.name == 'define')(lib, {
      'word': word,
      'language': 'lat',
      'fallbacks': ?fallbacks,
    });
    return (result['entries'] as List).cast<Json>();
  }

  test('Latin form lookup keeps exact hits separate from inferred lemmas', () async {
    final verb = (await define('creāvit')).single;
    expect(verb['headword'], 'creo');
    expect(verb['possibleMatch'], true);
    expect(verb['text'], 'create; produce; elect;');
    expect(verb['gloss'], verb['text']);
    expect((await define('Deus')).single['possibleMatch'], isNull);
    expect((await define('creavit', fallbacks: 'Deus')).single['text'], 'God');
  });

  test('folded homographs preserve all senses, most frequent first', () async {
    for (final word in ['cælum', 'caelum', 'CAELVM']) {
      expect((await define(word)).map((row) => row['text']), ['sky', 'chisel']);
    }
  });
}
