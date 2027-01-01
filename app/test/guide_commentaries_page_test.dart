import 'package:crispfolio/pages/guide_commentaries_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('SCH-01: GuideCommentariesPage shows disclosure, gaps, reverse direction & review', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: GuideCommentariesPage(initialRef: 'Part 2.1.1')),
    );
    await tester.pumpAndSettle();

    // Disclosure banner & aggregate counters.
    expect(find.byKey(const ValueKey('guide-disclosure-banner')), findsOneWidget);
    expect(find.textContaining('178 chapters'), findsOneWidget);
    expect(find.textContaining('726 candidates'), findsOneWidget);
    expect(find.textContaining('164 export gaps'), findsOneWidget);

    // Forward Part 2.1.1 shows Abarbanel gap & unreviewed candidate labels.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('guide-link-abarbanel')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('guide-link-abarbanel')), findsOneWidget);
    expect(find.text('Export gap (unreviewed)'), findsWidgets);
    expect(find.text('Unreviewed positional candidate'), findsWidgets);

    // Scroll back up and switch direction to Abarbanel -> source gap banner on Part 2.1.1.
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('guide-from-abarbanel')),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('guide-from-abarbanel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('guide-source-gap-banner')), findsOneWidget);
    expect(find.byKey(const ValueKey('guide-link-guide')), findsOneWidget);

    // Jump to Part 2.19.1 (Abarbanel's first Part II chapter) -> no source gap.
    await tester.enterText(find.byKey(const ValueKey('guide-ref-input')), 'Part 2.19.1');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('guide-source-gap-banner')), findsNothing);

    // Export actions render cleanly.
    expect(find.byKey(const ValueKey('guide-copy-tsv')), findsOneWidget);
    expect(find.byKey(const ValueKey('guide-copy-markdown')), findsOneWidget);
    expect(find.byKey(const ValueKey('guide-copy-json')), findsOneWidget);
  });

  testWidgets('SCH-01: GuideCommentariesPage fits narrow phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: GuideCommentariesPage(initialRef: 'Part 2.1.1')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('guide-disclosure-banner')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
