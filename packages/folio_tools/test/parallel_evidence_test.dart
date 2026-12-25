import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _book(String id, {bool tagged = true, bool capital = false, bool extra = false}) {
  final info = PackInfo(
    id: id,
    title: id,
    edition: 'Edition $id',
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Credit $id',
    source: 'test',
  );
  final b = PackBuilder(info);
  b.passage('1');
  for (var i = 0; i < 1000; i++) {
    b.token('et');
  }
  void word(String form, String lemma) {
    b.token(form, layers: {if (tagged) 'lemma': lemma});
  }

  if (id == 'a') {
    word('arma', 'arma');
    word('cano', 'cano');
  } else {
    word(tagged ? 'canit' : 'cano', 'cano');
    word('arma', 'arma');
  }
  b.passage('2');
  word(capital ? 'Terra' : 'terra', 'terra');
  word('mare', 'mare');
  if (extra) {
    word('sol', 'sol');
    word('luna', 'luna');
  }
  word('arma', 'arma');
  return Pack.open(b.build());
}

void main() {
  final command = commands.singleWhere((c) => c.name == 'parallels');
  test('lemma mode never falls back to spelling', () async {
    final library = MemoryLibrary([_book('a'), _book('b', tagged: false)]);
    final result = await command.call(library, {'text': 'a', 'with': 'b', 'mode': 'lemma'});
    expect(result['places'], isEmpty);
    await expectLater(
      command.call(library, {'text': 'a', 'mode': 'unknown'}),
      throwsA(isA<UserError>()),
    );
  });

  test('exact, spelling and lemma distinguish case and inflection', () async {
    final library = MemoryLibrary([
      _book('a', extra: true),
      _book('b', capital: true, extra: true),
    ]);
    Future<List<Object?>> shared(String mode) async {
      final result = await command.call(library, {'text': 'a', 'with': 'b', 'mode': mode});
      final hit = (result['places'] as List<Object?>).single as Json;
      return hit['shared'] as List<Object?>;
    }

    expect(await shared('lemma'), ['arma', 'cano', 'terra', 'mare', 'sol', 'luna', 'arma']);
    expect(await shared('spelling'), ['arma', 'terra', 'mare', 'sol', 'luna', 'arma']);
    expect(await shared('exact'), ['arma', 'mare', 'sol', 'luna', 'arma']);
  });

  for (final tagged in [true, false]) {
    test('reordered and repeated words across passages, tagged = $tagged', () async {
      final library = MemoryLibrary([_book('a'), _book('b', tagged: tagged)]);
      final result = await command.call(library, {'text': 'a', 'with': 'b'});
      final hit = (result['places'] as List<Object?>).single as Json;
      expect(hit['ref'], '1');
      expect(hit['end_ref'], '2');
      expect(hit['other_end_ref'], '2');
      expect((hit['other_source'] as Json)['edition'], 'Edition b');
      expect((hit['other_source'] as Json)['licence'], 'CC0-1.0');
      expect((result['source'] as Json)['attribution'], 'Credit a');
      expect(command.show(result), contains('Edition a [CC0-1.0] Credit a'));
      expect(command.show(result), contains('Edition b [CC0-1.0] Credit b'));
      final pairs = (hit['matches'] as List<Object?>).cast<Json>();
      expect(pairs.map((m) => m['other_token']), [1001, 1000, 1002, 1003, 1004]);
      expect(pairs.map((m) => m['word']), hit['shared']);
      expect(pairs.map((m) => m['basis']), everyElement(tagged ? 'lemma' : 'form'));
      expect(command.show(result), contains(tagged ? 'cano ↔ canit' : 'cano ↔ cano'));
    });
  }
}
