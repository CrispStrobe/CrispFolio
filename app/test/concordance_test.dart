import 'package:crispfolio/parts/details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('a translation leads to a Greek parse, concordance and return', (tester) async {
    final shelf = await shelfWith([latin(), greek()]);
    await show(tester, shelf, phone);
    final pack = await shelf.open('vulgate');
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: DetailView(detail: Detail.passage(pack, 0), onSearch: (_) {}),
            ),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final button = find.text(label).last;
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    expect(find.text('Export passage study (Markdown)'), findsOneWidget);
    await tap('Inspect words in Title of gnt');
    expect(find.textContaining('G0746'), findsOneWidget);
    await tap('ἀρχῇ');
    await tap('Word study');
    await tap('Full concordance');
    expect(find.text('1 of 1 occurrences'), findsOneWidget);
    await tap('Rank by parsing and form');
    expect(find.textContaining('John 1:1 · #2'), findsOneWidget);
    await tester.tap(find.textContaining('John 1:1 · #2'));
    await tester.pumpAndSettle();
    expect(find.text('Word study'), findsOneWidget);
  });
}
