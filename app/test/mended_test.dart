import 'package:crispfolio/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('a mended passage shows on demand what stood there', (tester) async {
    final text = ImportResult(
      PackBuilder(
        PackInfo(
          id: 'mended',
          title: 'Mended',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'x',
          source: 'x',
          references: 'numbers',
        ),
      ),
    );
    const page = 'Item dixit illis quia surrexit Dominus vere';
    addPassage(text.pack, '1', page);
    addDamage(text, [
      (
        version: '17',
        text: page,
        changes:
            'word\tbefore\tWikisource\tmended\n0\t\tVoce\tItem\n4\tdixit illis quia\t\tsurrexit\n',
      ),
    ], witness: 'Wikisource');
    final shelf = await shelfWith([text]);
    tester.view
      ..physicalSize = const Size(1280, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/mended/1'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Details of 1').first);
    await tester.pumpAndSettle();
    expect(find.text('2 places mended'), findsOneWidget);
    expect(find.text('Voce'), findsNothing);
    await tester.ensureVisible(find.text('2 places mended'));
    await tester.tap(find.text('2 places mended'));
    await tester.pumpAndSettle();
    expect(find.text('Mended damage · on "Item" · Wikisource'), findsOneWidget);
    expect(find.text('Voce'), findsOneWidget);
    expect(find.text('left out'), findsOneWidget);
  });
}
