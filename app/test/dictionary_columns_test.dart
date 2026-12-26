import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/entries.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('dictionary columns respond to width and enlarged text', (tester) async {
    final shelf = await shelfWith([
      greek(),
      latin(),
      importPlain('דָּבָר', info('wlc', 'hbo', 'plain')),
    ]);
    tester.view
      ..physicalSize = const Size(1366, 1024)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Json entry(String id, String word) => {
      'dictionary': id,
      'headword': word,
      'text': 'A definition',
      'attribution': 'Source',
    };

    final entries = [entry('gnt', 'λόγος'), entry('vulgate', 'verbum')];
    Future<void> check(double width, double scale, bool paired, {bool hebrew = false}) async {
      final word = hebrew ? 'דָּבָר' : 'verbum';
      entries[1] = entry(hebrew ? 'wlc' : 'vulgate', word);
      final child = ShelfScope(shelf: shelf, child: Entries(entries));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: SizedBox(width: width, child: child),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final a = tester.getTopLeft(find.text('λόγος'));
      final b = tester.getTopLeft(find.text(word));
      expect(b.dx > a.dx, paired);
      expect(b.dy > a.dy, !paired);
      expect(tester.takeException(), isNull);
    }

    await check(659, 1, false);
    await check(660, 1, true);
    await check(768, 2, false);
    await check(1024, 1.5, true);
    await check(1366, 2, true);
    await check(744, 1.5, false, hebrew: true);
    await check(1024, 1.5, true, hebrew: true);
    await check(1299, 2, false, hebrew: true);
    await check(1300, 2, true, hebrew: true);
  });
}
