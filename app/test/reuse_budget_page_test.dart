import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/reuse_budget_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets(
    'STUDY-13: ReuseBudgetPage renders channels, HNSW vs exact cosine, side-by-side misses, and copies Markdown',
    (tester) async {
      tester.view
        ..physicalSize = const Size(1000, 1400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<String, Object?>)['text'] as String;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

      final shelf = await shelfWith(const []);
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: ReuseBudgetPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('rb-policy-banner')), findsOneWidget);
      expect(find.textContaining('human scholarly decision'), findsOneWidget);
      expect(find.byKey(const ValueKey('rb-channels-card')), findsOneWidget);
      expect(find.textContaining('Hybrid (Lexical + Semantic RRF)'), findsOneWidget);
      expect(find.textContaining('External (Passim-format v0.3-ref)'), findsOneWidget);
      expect(find.byKey(const ValueKey('rb-ann-card')), findsOneWidget);
      expect(find.textContaining('Top-1 agreement: 100.0%'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('rb-copy-misses')));
      await tester.pumpAndSettle();
      expect(copied, contains('Side-by-Side Misses & Competing Sources'));
      expect(copied, contains('competing_shared_source'));

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('rb-misses-card')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rb-misses-card')), findsOneWidget);
      expect(find.textContaining('cross_lingual_lexical_gap'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('STUDY-13: ReuseBudgetPage renders cleanly on narrow 320x640 phone', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final shelf = await shelfWith(const []);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(home: ReuseBudgetPage(initialBudget: 5)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rb-policy-banner')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
