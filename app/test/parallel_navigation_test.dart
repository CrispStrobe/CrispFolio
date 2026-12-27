import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';

import 'support.dart';

void main() {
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
}
