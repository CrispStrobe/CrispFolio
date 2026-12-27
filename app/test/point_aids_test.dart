import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/offers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _add = 'Add the vowel points that this text leaves out';
const _added = 'Vowel marks via ';

void main() {
  Future<void> pump(WidgetTester tester, Shelf shelf) async {
    final pack = await shelf.open('bare');
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ReadingAids(pack, key: UniqueKey(), kinds: const {AidKind.points}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('what makes points better can be downloaded, and is used afterwards', (tester) async {
    final shelf = await shelfWith([
      importVerseLines('אָמַר', 'JHN 1:1', info('mishnah', 'he', 'plain')),
      importVerseLines('אמר לו', 'JHN 1:1', info('bare', 'he', 'plain')),
    ]);
    final more = moreMarksFor((await shelf.open('bare')).info).first.info();
    final model = markModelsFor('he').first;
    await pump(tester, shelf);
    expect(find.text(_add), findsOneWidget);
    // A further text; the rules and the model.
    final buttons = find.byTooltip('Technical metadata');
    final results = <String>[];
    for (var i = 0; i < buttons.evaluate().length; i++) {
      await tapVisible(tester, buttons.at(i));
      final scores = find.textContaining('In a test,');
      if (scores.evaluate().isNotEmpty) results.add(tester.widget<Text>(scores).data!);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    }
    for (final (right, times) in [(76, 1), (80, 1), (81, 1)]) {
      final gain = 'In a test, $right of 100 words were right with it, 69 without';
      expect(find.text(gain), findsNothing);
      expect(results.where((s) => s == gain).length, times);
    }
    // Nothing of this is here yet.
    expect(find.byIcon(Icons.check), findsNothing);
    expect(find.byTooltip('Download ${more.title}'), findsOneWidget);
    expect(find.byTooltip('Download ${model.title}'), findsOneWidget);

    await shelf.addPoints('bare');
    await pump(tester, shelf);
    expect(find.textContaining(_added), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byTooltip('Download ${more.title}'), findsOneWidget);

    // Once the text is here, the points can be added again with it.
    await shelf.add(
      importVerseLines(
        'לוֹ',
        'JHN 1:1',
        PackInfo.fromJson({...info(more.id, 'he', 'plain').toJson(), 'title': more.title}),
      ).pack.build(),
    );
    await pump(tester, shelf);
    expect(find.text(_add), findsOneWidget);
    expect(find.byTooltip('Download ${more.title}'), findsNothing);
    await shelf.addPoints('bare');
    await pump(tester, shelf);
    expect(find.textContaining(_added), findsOneWidget);
    expect(markedText(await shelf.open('bare'), 0, 2), 'אָמַר לוֹ');

    // The same for a model.
    await shelf.getModel(model);
    await pump(tester, shelf);
    expect(find.byTooltip('Download ${model.title}'), findsNothing);
    expect(find.text(_add), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
