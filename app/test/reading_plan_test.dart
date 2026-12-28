import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/thematic_dossier_page.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/reading_plan_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets(
    'a topic offers a missing edition, allows cancellation and checks the exact passage',
    (tester) async {
      final shelf = await shelfWith([]);
      addTearDown(shelf.dispose);
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: ThematicDossierPage()),
        ),
      );
      await tester.tap(find.text('Creation'));
      await tester.pumpAndSettle();
      final reference = find.text('Hebrew Bible · GEN.1.1');
      expect(reference, findsOneWidget);
      expect(find.text('New Testament · JHN.1.3'), findsOneWidget);
      expect(find.text('Quran · 21.30'), findsOneWidget);
      await tester.tap(reference);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Download Biblia Hebraica'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(shelf.has('wlc'), isFalse);
      await tester.tap(reference);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Download Biblia Hebraica'));
      await tester.pumpAndSettle();
      expect(shelf.has('wlc'), isTrue);
      // The test downloader supplies a different passage. Do not silently open it.
      expect(find.text('Reference not present in the installed edition'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('reading plan persists explicit completion and returns an edition-local place', (
    tester,
  ) async {
    final pack = Pack.open(
      (PackBuilder(
              PackInfo(
                id: 'plan-fixture',
                title: 'Reading fixture',
                language: 'en',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'Fixture',
                source: 'fixture',
                references: 'bible',
              ),
            )
            ..passage('GEN.1.1')
            ..token('word')
            ..passage('GEN.2.3')
            ..token('word'))
          .build(),
    );
    final storage = MemoryStorage();
    final shelf = await shelfWith([], storage: storage);
    addTearDown(shelf.dispose);
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => selected = await showReadingPlan(context, shelf, pack),
              child: const Text('Open plan'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start reading plan'));
    await tester.pumpAndSettle();
    expect(find.text('0 of 2 reading days completed'), findsOneWidget);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 reading days completed'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open plan'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 reading days completed'), findsOneWidget);
    await tester.tap(find.text('Continue reading'));
    await tester.pumpAndSettle();
    expect(selected, 'GEN.2.3');
    expect(tester.takeException(), isNull);
  });
}
