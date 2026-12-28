import 'package:crispfolio/data/reading_view.dart';
import 'package:crispfolio/data/reading_workspace.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/data/study_preset.dart';
import 'package:crispfolio/pages/reader/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('restore by reference with the chosen edition, view, range and study preset', () async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([greek(), latin()], storage: storage);
    addTearDown(shelf.dispose);
    final reader = ReaderController(pack: await shelf.open('gnt'), shelf: shelf);
    addTearDown(reader.dispose);
    await reader.compareWith(['vulgate'], roomy: true);
    await reader.setView(ReadingView.words);
    shelf.studyPreset = StudyPreset.classical;
    shelf.bySentence = false;
    reader.jump(2);
    reader.setCitedRange(2, 4);
    await shelf.saveWorkspace(reader.snapshot('  Parallel  ', roomy: true));
    final ref = reader.pack.refs[2];
    reader.jump(7);
    await shelf.saveSettings();
    final again = await shelfWith([], storage: storage);
    addTearDown(again.dispose);
    final layout = again.workspaces.single;
    expect(layout.name, 'Parallel');
    expect(layout.ref, ref);
    again.studyPreset = StudyPreset.automatic;
    again.bySentence = true;
    final reopened = ReaderController(pack: await again.open('gnt'), shelf: again);
    addTearDown(reopened.dispose);
    final result = await reopened.restoreWorkspace(layout, roomy: false);
    expect(result!.opened.single.info.id, 'vulgate');
    expect(reopened.current.value, 2);
    expect(reopened.citedRange, (start: 2, end: 4));
    expect(reopened.viewFor(roomy: false), ReadingView.words);
    expect(again.studyPreset, StudyPreset.classical);
    expect(again.bySentence, isFalse);
    final stale = ReadingWorkspace.parse({...layout.toJson(), 'ref': 'MISSING'})!;
    expect(await reopened.restoreWorkspace(stale, roomy: true), isNull);
    expect(reopened.beside!.info.id, 'vulgate');
    await again.remove('vulgate');
    final missing = await reopened.restoreWorkspace(layout, roomy: true);
    expect(missing!.missing, ['vulgate']);
    expect(reopened.compared, isEmpty);
    expect(again.beside['gnt'], isNull);
    expect(again.workspaces.single.editions, ['vulgate']);
    await again.deleteWorkspace(layout);
    expect(again.workspaces, isEmpty);
    expect(again.has('gnt'), isTrue);
  });

  testWidgets('a saved reading can be reopened and removed from the reader', (tester) async {
    final shelf = await shelfWith([greek()]);
    await show(tester, shelf, desktop, route: '/read/gnt/JHN.1.1');
    Future<void> menu() async {
      await tapVisible(tester, find.byTooltip('Menu'));
      await tapVisible(tester, find.text('Reading workspaces'));
    }

    await menu();
    await tester.enterText(
      find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)),
      'John',
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Save'));
    expect(shelf.workspaces.single.ref, 'JHN.1.1');
    await menu();
    await tapVisible(tester, find.text('John'));
    expect(find.byType(AlertDialog), findsNothing);
    await menu();
    await tapVisible(tester, find.byTooltip('Remove workspace'));
    await tapVisible(tester, find.text('Remove'));
    expect(shelf.workspaces, isEmpty);
    expect(shelf.has('gnt'), isTrue);
    await tapVisible(tester, find.text('Cancel'));
    expect(tester.takeException(), isNull);
  });

  test('invalid workspace records do not prevent opening the shelf', () {
    expect(ReadingWorkspace.parse(null), isNull);
    expect(ReadingWorkspace.parse({'name': 12}), isNull);
  });
}
