import 'package:crispfolio/parts/details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('a narrow passage header shares its row and keeps overflow actions accessible', (
    tester,
  ) async {
    final shelf = await shelfWith([greek()]);
    shelf.studyLayouts['passage'] = {'related': 'hidden'};
    await show(tester, shelf, const Size(320, 900));
    final pack = await shelf.open('gnt');
    var copied = false;
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: DetailView(
                detail: Detail.passage(pack, 0),
                onSearch: (_) {},
                onCopyLink: (_) => copied = true,
              ),
            ),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    final filter = find.byKey(const ValueKey('study-filter'));
    for (final label in [
      'Go to study section',
      'Show hidden sections (1)',
      'Customize study pane',
    ]) {
      expect(tester.getCenter(find.byTooltip(label)).dy, closeTo(tester.getCenter(filter).dy, 1));
    }
    await tapVisible(tester, find.byTooltip('Passage actions'));
    await tapVisible(tester, find.text('Copy link'));
    expect(copied, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('translation tools stay by the heading and show Latin readings offline', (
    tester,
  ) async {
    final shelf = await shelfWith([
      greek(),
      importVerseLines('Deus creavit.', 'JHN 1:1', info('vulgata', 'la', 'bible')),
    ]);
    await show(tester, shelf, desktop, route: '/read/gnt/JHN.1.1');
    await tapVisible(tester, find.byTooltip('Study current passage'));
    await selectStudyTask(tester, 'Compare');
    await tester.pumpAndSettle();
    final inspect = find.byTooltip('Inspect words in Title of vulgata');
    expect(find.text('Inspect words in Title of vulgata'), findsNothing);
    expect(
      tester.getCenter(inspect).dy,
      closeTo(tester.getCenter(find.byTooltip('Search in Title of vulgata')).dy, 1),
    );
    await tapVisible(tester, inspect);
    expect(find.textContaining('creo · verb · perfect, indicative, active'), findsOneWidget);
    expect(find.text('Found by a program, not checked'), findsNothing);
    const note = 'Suggested analyses for this form · Found by a program, not checked';
    await tapVisible(tester, find.byTooltip(note).last);
    expect(
      find.descendant(of: find.byType(AlertDialog), matching: find.text(note)),
      findsOneWidget,
    );
    expect(shelf.installedModels, isEmpty);
    expect((await shelf.open('vulgata')).passageText(0), 'Deus creavit.');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a supplied Latin lemma is never replaced by a conflicting suggestion', (
    tester,
  ) async {
    final text = PackBuilder(info('book', 'la', 'bible'))
      ..passage('GEN.1.1')
      ..token('creavit', layers: {'lemma': 'editorial-lemma'});
    final shelf = await shelfWith([ImportResult(text)]);
    await show(tester, shelf, desktop, route: '/read/book/GEN.1.1');
    await tapVisible(tester, find.byTooltip('Study current passage'));
    await selectStudyTask(tester, 'Words');
    await tester.pumpAndSettle();
    expect(find.text('editorial-lemma'), findsOneWidget);
    expect(find.textContaining('creo · verb'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
