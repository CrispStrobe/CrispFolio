import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('word-following moves the other pane before drag end in both directions', (
    tester,
  ) async {
    final a = PackBuilder(info('leftscroll', 'ar', 'plain'))..passage('1');
    final b = PackBuilder(info('rightscroll', 'en', 'plain'))..passage('1');
    // Deliberately unequal wrapping, RTL on the source, and one long passage
    // so a passage-only synchronize operation cannot pass this test.
    for (var i = 0; i < 500; i++) {
      a.token('عِلْم');
      b.token('translationword', layers: {linkLayer('leftscroll'): '${i + 1}'});
    }
    final shelf = await shelfWith([ImportResult(a), ImportResult(b)]);
    final source = await shelf.openTransient('leftscroll');
    final target = await shelf.openTransient('rightscroll');
    tester.view
      ..physicalSize = const Size(1200, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: ParallelPanesPage(
            source: source,
            target: target,
            sourcePassage: 0,
            targetPassage: 0,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final left = find.byType(CustomScrollView).first;
    final right = find.byType(CustomScrollView).last;
    double pixels(Finder pane) => tester.widget<CustomScrollView>(pane).controller!.offset;

    // Unlocked dragging has no effect on the other edition.
    final initialRight = pixels(right);
    await tester.drag(left, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(pixels(left), greaterThan(0));
    expect(pixels(right), initialRight);

    await tester.tap(find.text('Synchronize after scrolling'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Scroll options'));
    await tester.pumpAndSettle();
    const follow = 'Follow visible words while scrolling';
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<String>, follow));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SwitchListTile, follow), findsOneWidget);
    final before = pixels(right);
    final drag = await tester.startGesture(tester.getCenter(left));
    // Cross touch slop before measuring a real scroll update. The first
    // pointer move alone only lets the scrollable win the gesture arena.
    final driverStart = pixels(left);
    await drag.moveBy(const Offset(0, -30));
    await tester.pump();
    await drag.moveBy(const Offset(0, -180));
    expect(pixels(left), greaterThan(driverStart));
    // The throttle runs while the pointer is still down.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(pixels(right), greaterThan(before + 1));
    expect(
      find.text('Synchronized by stored word link. Not independently verified.'),
      findsOneWidget,
    );
    await drag.up();
    await tester.pumpAndSettle();
    final beforeLeft = pixels(left);
    final reverse = await tester.startGesture(tester.getCenter(right));
    final reverseStart = pixels(right);
    await reverse.moveBy(const Offset(0, 30));
    await tester.pump();
    await reverse.moveBy(const Offset(0, 240));
    expect(pixels(right), lessThan(reverseStart));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(pixels(left), lessThan(beforeLeft));
    await reverse.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
