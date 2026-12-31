import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart' show parallelMapName;

import 'support.dart';

void main() {
  test('a reopened shelf reuses both directions and keeps explicit links independent', () async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([
      importPlain('Lux.\n\nSol.', info('original', 'la', 'plain')),
      importPlain('Light.\n\nSun.', info('translation', 'en', 'plain')),
    ], storage: storage);
    final a = await shelf.openTransient('original');
    final b = await shelf.openTransient('translation');
    await shelf.comparePassages(a, 0, b);
    await shelf.comparePassages(b, 0, a);
    await shelf.refineParallel(a, 0, b);
    expect(storage.files, contains('${parallelMapName('original', 'translation')}.refined'));
    shelf.parallelHistory.setSaved(a, 0, b, 1, true);
    await shelf.saveSettings(quiet: true);
    final forward = parallelMapName('original', 'translation');
    final backward = parallelMapName('translation', 'original');
    final bytes = storage.files[forward]!;
    expect(storage.files, contains(backward));
    final next = await shelfWith([], storage: storage);
    final left = await next.openTransient('original');
    final right = await next.openTransient('translation');
    await next.comparePassages(left, 1, right);
    expect(storage.files[forward], same(bytes));
    await next.forgetComparison('translation', 'original');
    expect(storage.files, isNot(contains(forward)));
    expect(storage.files, isNot(contains(backward)));
    expect(next.parallelHistory.saved(left, 0, right), {1});
    expect(storage.files, isNot(contains('$forward.refined')));
    next.parallelHistory.remember('original', 'translation');
    await next.comparePassages(left, 0, right);
    await next.remove('translation');
    expect(storage.files, isNot(contains(forward)));
    expect(next.parallelHistory.saved(left, 0, right), isEmpty);
  });

  testWidgets('compare installed texts without a reviewed link or model', (tester) async {
    final shelf = await shelfWith([
      importPlain('Die Sonne scheint.', info('original', 'de', 'plain')),
      importPlain('Le soleil brille.', info('translation', 'fr', 'plain')),
    ]);
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Title of original').first);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Compare with an installed text'));
    await tapVisible(tester, find.text('Title of translation').last);
    expect(
      find.text('Unverified suggestions by relative position in the whole text.'),
      findsOneWidget,
    );
    expect(find.text('Rank previews by meaning'), findsNothing);
    await tapVisible(tester, find.byTooltip('Save passage link'));
    expect(find.byTooltip('Remove saved passage link'), findsOneWidget);
    expect(shelf.parallelHistory.partners('translation'), ['original']);
    await tapVisible(tester, find.text('Le soleil brille.'));
    expect(find.byTooltip('Menu'), findsOneWidget);
    final targetText = tester
        .widgetList<PassageText>(find.byType(PassageText))
        .firstWhere((w) => w.pack.info.id == 'translation' && w.reveal != null);
    final token = targetText.reveal!.token;
    expect(targetText.marked, contains((start: token, end: token + 1)));
    expect(tester.takeException(), isNull);
  });
  testWidgets('independent panes expose synchronization and honest empty concordance', (
    tester,
  ) async {
    final shelf = await shelfWith([
      importPlain('Lux.\n\nSol.', info('original', 'la', 'plain')),
      importPlain('Light.\n\nSun.', info('translation', 'en', 'plain')),
    ]);
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Title of original').first);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Compare with an installed text'));
    await tapVisible(tester, find.text('Title of translation').last);
    await tapVisible(tester, find.text('Independent parallel panes'));
    expect(find.byType(ParallelPanesPage), findsOneWidget);
    expect(find.text('Each pane can scroll independently.'), findsOneWidget);
    await tapVisible(tester, find.text('Synchronize after scrolling'));
    expect(find.text('Synchronize after scrolling'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Bilingual concordance'));
    expect(find.text('No stored word links for these editions.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
