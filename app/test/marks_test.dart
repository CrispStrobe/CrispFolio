import 'package:crispfolio/data/mark.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('a place is marked, gets a note and is found again', (tester) async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([greek()], storage: storage);
    await show(tester, shelf, desktop);
    expect(find.text('Bookmarks and notes'), findsNothing);
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Details of John 1:2').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mark this place'));
    await tester.pumpAndSettle();
    expect(shelf.marks.single.ref, 'JHN.1.2');
    expect(find.byTooltip('Remove the bookmark'), findsOneWidget);

    await tester.tap(find.byTooltip('Write a note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Compare Genesis 1 ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Compare Genesis 1'), findsOneWidget);
    final bar = await shelf.open('gnt');
    await shelf.setMark(Mark.at(bar, 0));

    // The notes are still there the next time.
    final again = await shelfWith([], storage: storage);
    expect(
      [for (final m in again.marks) '${m.place}: ${m.note}'],
      ['John 1:1: ', 'John 1:2: Compare Genesis 1'],
    );
    expect(marksAsMarkdown(again.marks), contains('**John 1:2** λόγος.\n\nCompare Genesis 1\n'));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('2 places, 1 with a note'), findsOneWidget);
    await tester.tap(find.text('Bookmarks and notes'));
    await tester.pumpAndSettle();
    // Taking away a note asks first, taking away a bookmark does not.
    await tester.tap(find.byTooltip('Remove the bookmark').first);
    await tester.pumpAndSettle();
    expect(shelf.marks, hasLength(1));
    await tester.tap(find.byTooltip('Remove the bookmark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();
    expect(shelf.marks, hasLength(1));

    await shelf.remove('gnt');
    await tester.pumpAndSettle();
    expect(find.text('Compare Genesis 1'), findsOneWidget);
    expect(find.textContaining('not on this device any more'), findsOneWidget);
  });

  testWidgets('the sentence of a word is shown as a tree', (tester) async {
    final text = importConllu(info('tree', 'la', 'plain'), [
      '1\tArma\tarma\tNOUN\t_\t_\t2\tobj\t_\t_\n'
          '2\tcano\tcano\tVERB\t_\t_\t0\troot\t_\t_\n',
    ]);
    final shelf = await shelfWith([text]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of tree'));
    await tester.pumpAndSettle();
    await tapWord(tester, 'Arma');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('The sentence as a tree'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Arma  object', findRichText: true), findsOneWidget);
    expect(find.text('from arma', findRichText: true), findsOneWidget);
    await tester.tap(find.text('cano', findRichText: true).last);
    await tester.pumpAndSettle();
    expect(find.textContaining('1st person, singular'), findsOneWidget);
    expect(find.byTooltip('Hide the sentence'), findsOneWidget);
  });

  test('bookmarks, notes and reading places round-trip and merge safely via JSON backup', () async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([greek()], storage: storage);
    final pack = await shelf.open('gnt');
    await shelf.setMark(Mark.at(pack, 1, 'Existing note'));
    shelf.places['gnt'] = 'JHN.1.3';
    await shelf.saveSettings();

    final exported = marksAsJson(
      [Mark.at(pack, 0, 'First verse'), Mark.at(pack, 1, 'Imported note')],
      places: const {'gnt': 'JHN.1.1', 'other': '1.2'},
    );
    final parsed = marksFromJson(exported);
    expect(parsed.marks, hasLength(2));
    expect(parsed.places, {'gnt': 'JHN.1.1', 'other': '1.2'});

    final summary = await shelf.importMarksBackup(parsed);
    expect(summary, (added: 1, updated: 1, places: 1, readings: 0));
    expect(shelf.marks.map((m) => m.ref).toList(), ['JHN.1.1', 'JHN.1.2']);
    expect(shelf.marks[0].note, 'First verse');
    expect(shelf.marks[1].note, 'Existing note\n\nImported note');
    // Existing reading place on this device is preserved; missing place is restored.
    expect(shelf.places['gnt'], 'JHN.1.3');
    expect(shelf.places['other'], '1.2');

    // Re-importing the same backup is idempotent.
    final repeat = await shelf.importMarksBackup(parsed);
    expect(repeat, (added: 0, updated: 0, places: 0, readings: 0));

    // Malformed backups are rejected clearly.
    expect(() => marksFromJson('not json'), throwsFormatException);
    expect(() => marksFromJson('[]'), throwsFormatException);
    expect(() => marksFromJson('{"version":99}'), throwsFormatException);
    expect(() => marksFromJson('{"marks":[{"text":"a"}]}'), throwsFormatException);
    expect(() => marksFromJson('{"places":{"a":123}}'), throwsFormatException);
    expect(() => marksFromJson('{"choices":{"a":[["1","b"]]}}'), throwsFormatException);
  });

  test('marks and the reading place follow passages that get another number', () async {
    ImportResult edition(Map<String, String> verses) => importMacula([
      head,
      for (final MapEntry(:key, :value) in verses.entries)
        'JHN $key!1\t$value\t.\t$value\t\tN-NSM\tword',
    ], info('gnt', 'grc', 'bible'));

    final storage = MemoryStorage();
    final shelf = await shelfWith([
      edition({'1:1': 'ἀρχή', '1:2': 'λόγος', '1:3': 'φῶς', '1:4': 'ζωή', '1:5': 'ζωή'}),
    ], storage: storage);
    final before = await shelf.open('gnt');
    for (var i = 0; i < 4; i++) {
      await shelf.setMark(Mark.at(before, i, 'Note $i'));
    }
    shelf.places['gnt'] = 'JHN.1.3';

    // A chapter begins before the third verse, and a passage is no longer to be told apart.
    await shelf.add(
      edition({
        '1:1': 'ἀρχή',
        '1:2': 'σκοτία',
        '1:3': 'λόγος',
        '2:1': 'φῶς',
        '2:2': 'ζωή',
        '2:3': 'ζωή',
      }).pack.build(),
    );
    List<String> marks(Shelf s) => [for (final m in s.marks) '${m.ref} ${m.note}'];
    const now = ['JHN.1.1 Note 0', 'JHN.1.3 Note 1', 'JHN.2.1 Note 2', 'JHN.1.4 Note 3'];
    expect(marks(shelf), now);
    expect(shelf.places['gnt'], 'JHN.2.1');

    // It is kept, and the same text again changes nothing.
    final again = await shelfWith([], storage: storage);
    expect(marks(again), now);
    expect(again.places['gnt'], 'JHN.2.1');
    await again.add(await again.open('gnt').then((_) => storage.read('gnt.folio')).then((b) => b!));
    expect(marks(again), now);

    // A backup of before finds its places, too.
    await again.importMarksBackup((
      marks: [Mark.at(before, 1, 'Earlier'), Mark.at(before, 2, 'Note 2')],
      places: const {},
      choices: const {},
    ));
    expect(marks(again), ['JHN.1.1 Note 0', 'JHN.1.3 Note 1\n\nEarlier', ...now.skip(2)]);
  });
}
