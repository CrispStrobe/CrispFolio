import 'package:crispfolio/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

String _app(String first, String second, {String? arrow}) =>
    '<app><rdg n="a" wit="$first">unus</rdg><rdg n="b" wit="$second">duo</rdg>'
    '${arrow == null ? '' : '<note><graph><arc from="a" to="b"/></graph></note>'}</app>';

ImportResult _text({required bool arrows}) {
  final arrow = arrows ? 'a' : null;
  return importTei(
    '<TEI><teiHeader><listWit>${[for (final w in 'ABCDEF'.split('')) '<witness n="$w"/>'].join()}</listWit>'
    '</teiHeader><text><body><p n="1">${[for (var i = 0; i < 6; i++) _app('A B C', 'D E', arrow: arrow), _app('A C D E', 'B', arrow: arrow)].join(' ')}</p><p n="2">${_app('A B D', 'C E', arrow: arrow)}</p></body></text></TEI>',
    info('fam', 'la', 'numbers'),
  );
}

Future<void> _openFamily(WidgetTester tester, {required bool arrows, Size? size}) async {
  final shelf = await shelfWith([_text(arrows: arrows)]);
  tester.view
    ..physicalSize = size ?? const Size(1280, 1100)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/fam/1'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Show another text beside this one'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Manuscripts, hands and stages…'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('How they are related…'));
  await tester.pumpAndSettle();
}

Finder _row(String start) => find.byWidgetPredicate(
  (w) => w is Text && (w.textSpan?.toPlainText() ?? w.data ?? '').startsWith(start),
);

void main() {
  testWidgets('the tree leads to each witness, and a repeated change to its passage', (
    tester,
  ) async {
    await _openFamily(tester, arrows: true);
    expect(find.text('8 places are compared.'), findsOneWidget);
    expect(find.text('Too little is known of: F'), findsOneWidget);
    expect(_row('B   1 change'), findsOneWidget);
    expect(_row('D   6 changes'), findsOneWidget);
    // D stands further in than A.
    expect(tester.getTopLeft(_row('D   ')).dx, greaterThan(tester.getTopLeft(_row('A')).dx));

    await tester.tap(_row('E   '));
    await tester.pumpAndSettle();
    expect(find.textContaining('with 1 change'), findsOneWidget);
    expect(find.text('the same at 7 of 8 places · older at 1, younger at 0'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'A'));
    await tester.pumpAndSettle();
    expect(find.text('No other text is older on the whole.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Repeated changes'));
    await tester.pumpAndSettle();
    expect(find.text('2 times: C, E'), findsOneWidget);
    await tester.tap(find.text('unus → duo'));
    await tester.pumpAndSettle();
    expect(find.text('Family of the witnesses'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the reader judges which reading arose from which', (tester) async {
    await _openFamily(tester, arrows: false);
    await tester.tap(find.text('Order of the readings…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('unus · duo').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('the oldest, or unknown').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('arose from duo').last);
    await tester.pumpAndSettle();
    // The other one cannot arise from this one too.
    await tester.tap(find.text('the oldest, or unknown'));
    await tester.pumpAndSettle();
    expect(find.text('arose from unus'), findsNothing);
    await tester.tap(find.text('the oldest, or unknown').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('duo → unus'), findsOneWidget);
    expect(find.textContaining('your judgement'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Tree'), findsOneWidget);

    await tester.tap(find.text('Order of the readings…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('duo → unus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('As in the edition'));
    await tester.pumpAndSettle();
    expect(find.text('duo → unus'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without the order of the readings nobody stands above another', (tester) async {
    await _openFamily(tester, arrows: false, size: const Size(360, 700));
    expect(find.textContaining('does not say which reading arose from which'), findsOneWidget);
    expect(find.text('nearest to D, 87.5 % the same'), findsOneWidget);
    await tester.tap(find.text('Take the text of the edition as the oldest'));
    await tester.pumpAndSettle();
    expect(find.text('Tree'), findsOneWidget);
    expect(_row('D   6 changes'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
