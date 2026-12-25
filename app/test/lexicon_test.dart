import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('lexicon collects dictionary forms across installed texts', (tester) async {
    final shelf = await shelfWith([greek()]);
    await show(tester, shelf, desktop);
    await tester.tap(find.byIcon(Icons.search_outlined).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lexicon'));
    await tester.pumpAndSettle();
    expect(find.text('Lexicon'), findsOneWidget);
    expect(find.text('λόγος'), findsWidgets);
  });
}
