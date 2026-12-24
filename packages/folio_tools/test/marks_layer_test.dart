import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

PackInfo _info(String id) => PackInfo(
  id: id,
  title: 'Title of $id',
  language: 'grc',
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'Someone',
  source: 'none',
  references: 'bible',
);

const _head = 'ref\ttext\tafter\tlemma\tstrong\tmorph\tgloss';

void main() {
  final edition = importMacula([
    _head,
    'JHN 1:1!1\tἘν\t \t\t\t\t',
    'JHN 1:1!2\tἀρχῇ\t \t\t\t\t',
    'JHN 1:1!3\tἦν\t \t\t\t\t',
    'JHN 1:1!4\tὁ\t \t\t\t\t',
    'JHN 1:1!5\tλόγος\t, \t\t\t\t',
    'JHN 1:1!6\tκαὶ\t \t\t\t\t',
    'JHN 1:1!7\tθεὸς\t.\t\t\t\t',
  ], _info('edition')).pack.build();
  // One written word in two parts, as in texts that divide prefixes.
  final bare =
      (PackBuilder(_info('bare'))
            ..passage('1', lead: '«')
            ..token('λο', after: '')
            ..token('γος', after: ' ')
            ..token('αγνωστον', after: ' ')
            ..token('ἀρχη', after: '.')
            ..passage('2')
            ..token('και', after: ''))
          .build();

  test('a text can be read with marks without storing them', () async {
    final library = MemoryLibrary([Pack.open(edition), Pack.open(bare)]);
    final read = await readWithMarks(library, await library.open('bare'));
    expect(read.passageText(1), 'καί');
    expect((await library.open('bare')).layerNames, isNot(contains('marked')));
    final alone = MemoryLibrary([Pack.open(bare)]);
    expect(
      () async => readWithMarks(alone, await alone.open('bare')),
      throwsA(isA<UserError>().having((e) => '$e', 'advice', contains('folio get sblgnt'))),
    );
  });

  test('Arabic can be shown without the vowels at the ends of words', () async {
    PackInfo info(String id) => PackInfo(
      id: id,
      title: 'Title of $id',
      language: 'ar',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Someone',
      source: 'none',
      references: 'plain',
    );
    Pack text(String id, String words) {
      final builder = PackBuilder(info(id))..passage('1');
      for (final w in words.split(' ')) {
        builder.token(w, after: w == 'وَ' || w == 'و' ? '' : ' ');
      }
      return Pack.open(builder.build());
    }

    final source = text('source', 'قَرَأَ كِتَابُ مَنْ كِتَابِ فِي كِتَابُ لَا وَ كَتَبَ');
    final bare = text('bare', 'كتاب و كتب كتابِ');
    final marked = Pack.open(
      withMarks(PackBuilder.from(bare).build(), [PackBuilder.from(source).build()]),
    );
    expect(marked.withAddedMarks.passageText(0).trim(), 'كِتَابُ وَكَتَبَ كِتَابِ');
    final read = marked.withoutAddedEndings;
    expect(read.hidesAddedEndings, isTrue);
    expect(marked.withAddedMarks.hidesAddedEndings, isFalse);
    expect(read.passageText(0).trim(), 'كِتَاب وَكَتَب كِتَابِ', reason: 'the last was printed');
    // Both readings are the same without the ending, so that is sure.
    expect(howMarked(marked, 0)!.readings, hasLength(2));
    final only = howMarked(read, 0)!.readings.single;
    expect(only.text, 'كِتَاب');
    expect(only.share, greaterThan(howMarked(marked, 0)!.readings.first.share));

    final library = MemoryLibrary([source, bare]);
    expect(
      (await readWithMarks(library, bare, endings: false)).passageText(0),
      read.passageText(0),
    );
    final command = commands.firstWhere((c) => c.name == 'marks');
    final result = await command.run(library, {
      for (final p in command.params) p.name: p.fallback,
      ...{'text': 'bare', 'ref': '1', 'endings': 'no'},
    });
    final passage = (result['passages']! as List).single as Map;
    expect((passage['text'] as String).trim(), read.passageText(0).trim());
    expect(((passage['words'] as List).first as Map)['text'], 'كِتَاب');
  });

  test('the marked words are a layer beside the printed ones', () {
    expect(lacksMarks(Pack.open(edition)), isFalse);
    expect(lacksMarks(Pack.open(bare)), isTrue);
    final marked = Pack.open(withMarks(bare, [edition]));
    expect(marked.text(0, marked.tokenCount), Pack.open(bare).text(0, 5));
    final layer = marked.layer('marked')!;
    expect([for (var t = 0; t < 5; t++) layer.value(t)], ['λό', '', '', 'ἀρχῇ', 'καί']);
    expect(howMarked(marked, 0)!.readings.single.text, 'λόγος');
    expect(howMarked(marked, 1), isNull, reason: 'told at the first part');
    expect(howMarked(marked, 2)!.readings, isEmpty, reason: 'never seen');
    expect(marked.info.notes.single, contains('Title of edition (CC-BY-4.0)'));
    expect(marked.searchLayers, allOf(contains('marked'), isNot(contains('marking'))));
    // Read with them, only the shown words differ.
    final read = marked.withAddedMarks;
    expect(read.showsAddedMarks, isTrue);
    expect(read.withAddedMarks, same(read));
    expect(read.passageText(0), '«λόγος αγνωστον ἀρχῇ.');
    expect(read.layer('text')!.terms[read.layer('text')!.id(0)], 'λο');
    expect(marked.passageText(0), '«λογος αγνωστον ἀρχη.');
    expect(Pack.open(bare).withAddedMarks.showsAddedMarks, isFalse);
    String written(Pack p) => utf8.decode(exportText(p, 'text'));
    expect(written(marked), allOf(contains('λογος'), isNot(contains(marksNote))));
    expect(written(read), allOf(contains('λόγος'), contains(marksNote)));
    // Doing it again replaces the note.
    expect(Pack.open(withMarks(withMarks(bare, [edition]), [edition])).info.notes, hasLength(1));
    expect(() => withMarks(bare, [bare]), throwsA(isA<UserError>()));
  });
}
