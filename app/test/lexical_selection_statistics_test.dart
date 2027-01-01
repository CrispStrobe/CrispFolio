import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/statistics_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart' show commands;
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('standalone statistics applies and clears lexical exclusions', (tester) async {
    tester.view
      ..physicalSize = const Size(1200, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final b = PackBuilder(
      PackInfo(
        id: 'target',
        title: 'Target',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test',
      ),
    )..passage('1');
    for (final w in ['the', 'the', 'light', 'and', 'truth']) {
      b.token(w);
    }
    final shelf = await shelfWith([ImportResult(b)]);
    final pack = await shelf.open('target');
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: StatisticsPage(pack: pack)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('the'), findsOneWidget);
    await tester.tap(find.byTooltip('Lexical exclusions'));
    await tester.pumpAndSettle();
    final input = find.byKey(const ValueKey('stats-lexical-exclusions'));
    await tester.enterText(input, 'the, and');
    await tester.tap(find.text('Apply exclusions'));
    await tester.pumpAndSettle();
    expect(find.text('the'), findsNothing);
    expect(find.text('light'), findsOneWidget);
    expect(find.text('truth'), findsOneWidget);
    expect(find.textContaining('Excluded candidates: and, the'), findsOneWidget);
    final matrix = await tester.runAsync(
      () => commands.singleWhere((c) => c.name == 'matrix').call(shelf, {
        'text': 'target',
        'unit': 'word',
        'exclude_terms': 'the, and',
        'format': 'csv',
      }),
    );
    expect(matrix!['features'], ['light', 'truth']);
    expect((matrix['output'] as String).contains('target,5,1,1'), isTrue);
    await tester.tap(find.byTooltip('Lexical exclusions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear exclusions'));
    await tester.pumpAndSettle();
    expect(find.text('the'), findsOneWidget);
  });
}
