import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

const _id = 'marks-tashkeel';

class _Library extends MemoryLibrary implements MarkingLibrary {
  _Library([super.books = const <Pack>[]]);

  @override
  final installedModels = <String>{_id};

  @override
  Future<List<List<Reading>>> mark(MarkModel model, List<String> texts) async => [
    for (final _ in texts)
      [
        Reading('كَتَبَ', 0.999, weakest: 0.998, others: ['كُتُبٌ']),
      ],
  ];
}

void main() {
  final info = PackInfo(
    id: 'plain',
    title: 'Plain',
    language: 'ar',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'Test',
    source: 'test',
  );
  final pilot = markModels.singleWhere((m) => m.id == _id);
  Command command(String name) => commands.singleWhere((c) => c.name == name);

  test('experimental Arabic marker is offered but never selected by default', () {
    final library = _Library();
    expect(pilot.licence, 'CC-BY-4.0');
    expect(pilot.measured, isEmpty);
    expect(pilot.experimental, isTrue);
    expect(pilot.address, endsWith('/arabic-q8_0.gguf'));
    expect(pilot.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(marksGain(info, _id, (_) => false), isNull);
    expect(markModelsFor('ara').map((m) => m.id), ['marks-arabic', _id]);
    expect(markModelFor(library, 'ar'), isNull);
    library.installedModels.add('marks-arabic');
    expect(markModelFor(library, 'ar')?.id, 'marks-arabic');
  });

  test('an uncalibrated score is never presented as measured word accuracy', () async {
    final library = _Library();
    final result = await command('marks')(library, {'words': 'كتب', 'model': _id});
    final passage = (result['passages']! as List<Json>).single;
    final word = (passage['words']! as List<Json>).single;
    expect(word['text'], 'كَتَبَ');
    expect(word['uncalibrated'], isTrue);
    expect(word['doubtful'], isTrue);
    expect(word.containsKey('share'), isFalse);
    expect(showMarks(result), contains('كَتَبَ (uncalibrated)'));
    await expectLater(
      command('marks')(library, {'words': 'ברא', 'model': _id}),
      throwsA(isA<UserError>()),
    );
    library.installedModels.clear();
    await expectLater(
      command('marks')(library, {'words': 'كتب', 'model': _id}),
      throwsA(isA<UserError>()),
    );
  });

  test('a stored pilot suggestion stays doubtful and separate from the edition', () async {
    final book = PackBuilder(info)
      ..passage('1')
      ..token('كتب');
    final library = _Library([Pack.open(book.build())]);
    final result = await command('add-marks')(library, {'text': 'plain', 'model': _id});
    expect(result['doubtful'], 1);
    final pack = await library.open('plain');
    expect(pack.layer('text')!.value(0), 'كتب');
    expect(shownWord(pack, 0), 'كَتَبَ');
    expect(isUncalibratedMark(pack.info, AddedMarks.of(pack, 0)!), isTrue);
    final choose = command('choose-reading');
    final choices = await choose(library, {'text': 'plain', 'ref': '1'});
    expect(choose.show(choices), contains('(uncalibrated)'));
    expect(choose.show(choices), isNot(contains('0 %')));
  });
}
