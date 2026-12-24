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
    // Doing it again replaces the note.
    expect(Pack.open(withMarks(withMarks(bare, [edition]), [edition])).info.notes, hasLength(1));
    expect(() => withMarks(bare, [bare]), throwsA(isA<UserError>()));
  });
}
