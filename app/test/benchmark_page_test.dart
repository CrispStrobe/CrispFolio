import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/benchmark_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('STUDY-01: BenchmarkPage runs shared suite, shows disclosure, parity, and exports', (
    tester,
  ) async {
    final shelf = await shelfWith(const []);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(home: BenchmarkPage(includeTimings: true)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('bench-disclosure-banner')), findsOneWidget);
    expect(find.textContaining('syntheticRegression'), findsOneWidget);
    expect(find.byKey(const ValueKey('bench-summary-chip')), findsOneWidget);
    expect(find.textContaining('0 failed'), findsOneWidget);
    expect(find.byKey(const ValueKey('bench-copy-failures')), findsOneWidget);
    expect(find.byKey(const ValueKey('bench-copy-csv')), findsOneWidget);
    expect(find.byKey(const ValueKey('bench-copy-md')), findsOneWidget);
    expect(find.text('Expected vs. Observed Parity'), findsOneWidget);
    expect(find.textContaining('cqp_case_agreement'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
