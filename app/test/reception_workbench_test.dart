import 'package:crispfolio/pages/reception_workbench_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'ReceptionWorkbenchPage filters by relation, aligns Semitic cognates, and merges TUK/Sefaria links',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(home: ReceptionWorkbenchPage(initialQuranRef: '112:1')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cross-Tradition Reception Workbench'), findsOneWidget);
      expect(find.textContaining('Niceno-Constantinopolitan Creed'), findsAtLeastNWidgets(1));

      // Filter by Polemical reworking chip
      await tester.tap(find.text('Polemical reworking').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Niceno-Constantinopolitan Creed'), findsAtLeastNWidgets(1));

      // Expand Layer 2 Semitic Cognate Aligner and check curated matches
      final cogTile = find.text('Layer 2: Comparative Semitic Cognate Aligner');
      await tester.ensureVisible(cogTile);
      await tester.pumpAndSettle();
      await tester.tap(cogTile);
      await tester.pumpAndSettle();
      expect(find.textContaining('PRQN'), findsOneWidget);

      // Expand Import local TUK/Sefaria/BIBLINDEX panel and merge a Sefaria CSV row
      final importTile = find.text('Import local TUK TEI / Sefaria / BIBLINDEX links');
      await tester.ensureVisible(importTile);
      await tester.pumpAndSettle();
      await tester.tap(importTile);
      await tester.pumpAndSettle();
      final sefariaChip = find.text('Sefaria CSV / JSON');
      await tester.ensureVisible(sefariaChip);
      await tester.pumpAndSettle();
      await tester.tap(sefariaChip);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).last,
        'Citation 1,Citation 2,Conection Type\nGenesis 1:1,Mishnah Hagigah 2:1,midrash',
      );
      final mergeBtn = find.text('Merge into live graph');
      await tester.ensureVisible(mergeBtn);
      await tester.pumpAndSettle();
      expect(find.text('Open TUK / Sefaria / BIBLINDEX files…'), findsOneWidget);
      await tester.tap(mergeBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('Merged 2 nodes & 1 edges (sefaria)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
