import 'package:crispfolio/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _text(String id, String words) => importTei(
  '<TEI><text><body><p n="1">$words</p></body></text></TEI>',
  info(id, 'la', 'numbers'),
);

Finder _field(String label) =>
    find.byWidgetPredicate((w) => w is TextField && w.decoration?.labelText == label);

void main() {
  testWidgets('readings are written down at a word, changed and taken out', (tester) async {
    final shelf = await shelfWith([_text('aen', 'Arma virumque cano Troiae')]);
    tester.view
      ..physicalSize = const Size(1280, 1100)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/aen/1'));
    await tester.pumpAndSettle();
    Future<String> of(String state) async {
      final pack = await shelf.open('aen');
      return markedStateText(TextStates.of(pack).textOf(pack, 0, state));
    }

    await tapWord(tester, 'virumque');
    await tapVisible(tester, find.byTooltip('Editing tools'));
    await tapVisible(tester, find.text('Add a reading of a witness…'));
    // Nothing can be saved yet.
    expect(tester.widget<FilledButton>(find.byType(FilledButton).last).onPressed, isNull);
    await tester.tap(find.byTooltip('One word more'));
    await tester.enterText(_field('Witnesses'), 'M, P66');
    await tester.enterText(_field('What they have'), 'viros canto');
    await tester.enterText(_field('Note'), 'fol. 1r');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(await of('M'), 'Arma viros canto Troiae');

    // Another one stands behind a word.
    await tapWord(tester, 'Troiae');
    await tapVisible(tester, find.byTooltip('Editing tools'));
    await tapVisible(tester, find.text('Add a reading of a witness…'));
    await tester.tap(find.text('After'));
    await tester.tap(find.widgetWithText(ActionChip, 'P66'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('What they have'), 'qui');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(await of('P66'), 'Arma viros canto Troiae qui');

    // Its text stands beside the edition, and follows what is changed.
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manuscripts, hands and stages…'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'M'));
    await tester.pumpAndSettle();
    expect(find.textContaining('viros canto', findRichText: true), findsWidgets);

    // The passage shows them, and there they can be changed.
    await tester.tap(find.textContaining('1', findRichText: true).first);
    await tester.pumpAndSettle();
    expect(find.text('Reading in the text'), findsNothing);
    expect(find.textContaining('fol. 1r'), findsOneWidget);
    await tapVisible(tester, find.text('Change this reading').first);
    await tester.enterText(_field('Witnesses'), 'M');
    await tester.tap(find.text('Lost or illegible'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(await of('M'), 'Arma ⟨…⟩ Troiae');
    expect(await of('P66'), 'Arma virumque cano Troiae qui');

    await tapVisible(tester, find.text('Change this reading').first);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect((await shelf.open('aen')).annotations.where((a) => a.start < 3), isEmpty);
    expect(shelf.beside, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a transcript becomes a witness of the text', (tester) async {
    final shelf = await shelfWith([
      _text('aen', 'Arma virumque cano Troiae qui primus ab oris'),
      _text('codex', 'Arma viros cano Troiae qui ab oris'),
    ]);
    tester.view
      ..physicalSize = const Size(1280, 1100)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/aen/1'));
    await tester.pumpAndSettle();
    await chooseInMenu(tester, 'Collate with witness');
    await tapVisible(tester, find.text('Take over as a witness…'));
    await tester.enterText(_field('Sign'), 'M 1');
    await tester.pumpAndSettle();
    expect(find.text('A sign can have letters and numbers, such as M or P66'), findsOneWidget);
    await tester.enterText(_field('Sign'), 'M');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take over'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('with 2 readings'), findsWidgets);
    final pack = await shelf.open('aen');
    expect(pack.states.single.name, 'Title of codex');
    expect(
      markedStateText(TextStates.of(pack).textOf(pack, 0, 'M')),
      'Arma viros cano Troiae qui ab oris',
    );
  });
}
