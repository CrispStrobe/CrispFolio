import 'package:crispfolio/data/routes.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  test('independent links preserve both literal references and never change shared ranges', () {
    final path = readerRouteName('one', compared: ['two'], ref: '1-a', parallelRef: 'fol. 4–5 & 7');
    final route = parseFolioRoute(path) as ReadRoute;
    expect(route.ref, '1-a');
    expect(route.parallelRef, 'fol. 4–5 & 7');
    expect(route.endRef, isNull);
    expect((parseFolioRoute('/read/one/1?parallel=2') as ReadRoute).parallelRef, isNull);
    final range = readerRouteName(
      'one',
      compared: ['two'],
      ref: '1',
      endRef: '4',
      parallelRef: '2',
    );
    expect(range, '/read/one,two/1-4');
  });

  testWidgets('save unequal panes after scrolling, reopen in reverse and update in place', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([greek(), latin()], storage: storage);
    addTearDown(shelf.dispose);
    await show(tester, shelf, desktop, route: '/read/gnt,vulgate/JHN.1.3?parallel=JHN.1.1');
    ParallelPanesPage page() => tester.widget<ParallelPanesPage>(find.byType(ParallelPanesPage));
    expect(page().sourcePassage, 2);
    expect(page().targetPassage, 0);
    final lists = find.descendant(
      of: find.byType(ParallelPanesPage),
      matching: find.byType(CustomScrollView),
    );
    Future<void> move(Finder list) async {
      await tester.drag(list, const Offset(0, -340));
      await tester.pumpAndSettle();
    }

    Future<void> action(String name) async {
      await tapVisible(tester, find.byTooltip('Save or share both panes'));
      await tapVisible(tester, find.text(name));
    }

    await move(lists.first);
    await action('Save session');
    await tapVisible(tester, find.text('Save'));
    final saved = shelf.sessions.sessions.single;
    expect(saved.ref, saved.paneRefs['gnt']);
    final passage = page().source.find(saved.ref!).single;
    expect(passage, greaterThan(2));
    expect(saved.parallelRef, 'JHN.1.1');

    await tester.pumpWidget(const SizedBox.shrink());
    final restored = await shelfWith([], storage: storage);
    addTearDown(restored.dispose);
    await restored.sessions.setPrimaryAsset(saved.id, 'vulgate');
    final swapped = restored.sessions.sessions.single;
    expect(swapped.ref, 'JHN.1.1');
    expect(swapped.parallelRef, saved.ref);
    await show(tester, restored, desktop, route: '/sessions');
    await tapVisible(tester, find.text('Open'));
    expect(page().source.info.id, 'vulgate');
    expect(page().sourcePassage, 0);
    expect(page().targetPassage, passage);
    await move(lists.last);
    await action('Update active session');
    final updated = restored.sessions.sessions.single;
    expect(updated.id, saved.id);
    expect(updated.ref, 'JHN.1.1');
    expect(updated.parallelRef, isNot(saved.ref));
    await restored.sessions.removeAssetFromSession(saved.id, 'vulgate');
    final single = restored.sessions.sessions.single;
    expect(single.ref, updated.parallelRef);
    expect(single.paneRefs, {'gnt': single.ref});
    expect(single.parallelRef, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stale pane reference cannot silently jump to the beginning', (tester) async {
    final shelf = await shelfWith([greek(), latin()]);
    addTearDown(shelf.dispose);
    await show(tester, shelf, phone, route: '/read/gnt,vulgate/JHN.1.2?parallel=JHN.9.9');
    expect(find.text('The saved passage no longer matches this edition.'), findsOneWidget);
    expect(find.byType(ParallelPanesPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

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
