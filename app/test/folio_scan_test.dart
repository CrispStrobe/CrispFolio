import 'package:crispfolio/parts/folio_scan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _manuscript() {
  final page1 = ManuscriptPage(
    folio: '12r',
    image: 'cod4135_012r.jpg',
    width: 1000,
    height: 1500,
    regions: [
      ManuscriptRegion(
        id: 'r1',
        type: 'MainZone',
        box: (x: 100, y: 120, width: 700, height: 600),
        lines: [
          ManuscriptLine(
            id: 'l1',
            text: 'In principio erat uerbum',
            box: (x: 100, y: 120, width: 700, height: 80),
            polygon: const [(x: 100, y: 120), (x: 800, y: 120), (x: 800, y: 200), (x: 100, y: 200)],
            baseline: const [(x: 100, y: 185), (x: 800, y: 185)],
            confidence: 0.96,
          ),
          ManuscriptLine(
            id: 'l2',
            text: 'et uerbum erat apud dnm',
            box: (x: 100, y: 260, width: 700, height: 80),
            polygon: const [(x: 100, y: 260), (x: 800, y: 260), (x: 800, y: 340), (x: 100, y: 340)],
            baseline: const [(x: 100, y: 325), (x: 800, y: 325)],
            confidence: 0.62,
          ),
        ],
      ),
      ManuscriptRegion(
        id: 'm1',
        type: 'MarginTextZone',
        box: (x: 820, y: 130, width: 150, height: 120),
        lines: [
          ManuscriptLine(
            id: 'ml1',
            text: 'glossa marginalis',
            box: (x: 820, y: 130, width: 150, height: 50),
          ),
        ],
      ),
    ],
  );
  final page2 = ManuscriptPage(
    folio: '12v',
    image: 'cod4135_012v.jpg',
    width: 1000,
    height: 1500,
    regions: [
      ManuscriptRegion(
        id: 'r2',
        type: 'MainZone',
        box: (x: 100, y: 140, width: 700, height: 200),
        lines: [
          ManuscriptLine(
            id: 'l3',
            text: 'hoc erat in principio',
            box: (x: 100, y: 140, width: 700, height: 80),
            confidence: 0.93,
          ),
        ],
      ),
    ],
  );
  return importManuscriptPages([page1, page2], info('cod4135', 'la', 'plain'));
}

void main() {
  test('folioPagesOf parses geometry, doubts, margins and hit-testing', () {
    final pack = Pack.open(_manuscript().pack.build());
    final pages = folioPagesOf(pack);
    expect(pages, hasLength(2));
    expect(pages[0].folio, '12r');
    expect(pages[0].width, 1000);
    expect(pages[0].height, 1500);
    expect(pages[0].lines, hasLength(2));
    expect(pages[0].margins, hasLength(1));
    expect(pages[0].doubtCount, 1);
    expect(pages[0].lines[0].doubtful, isFalse);
    expect(pages[0].lines[1].doubtful, isTrue);
    expect(pages[0].lines[1].confidence, closeTo(0.62, 0.001));
    expect(pages[0].lines[0].contains(const Offset(400, 160)), isTrue);
    expect(pages[0].lines[0].contains(const Offset(400, 300)), isFalse);
    expect(pages[0].lines[1].contains(const Offset(400, 300)), isTrue);
    expect(folioIndexForPassage(pages, 0), 0);
    expect(folioIndexForPassage(pages, 2), 1);

    // Non-manuscript packs have no folio geometry.
    final regular = Pack.open(greek().pack.build());
    expect(hasFolioGeometry(regular), isFalse);
  });

  testWidgets('desktop reader shows folio scan beside diplomatic text with doubts and folio nav', (
    tester,
  ) async {
    final shelf = await shelfWith([_manuscript(), greek()]);
    await show(tester, shelf, desktop);

    await tester.tap(find.text('Title of cod4135'));
    await tester.pumpAndSettle();

    expect(find.byType(FolioScanView), findsOneWidget);
    expect(find.text('Folio 12r'), findsOneWidget);
    expect(find.text('Lines'), findsOneWidget);
    expect(find.text('Doubts (1)'), findsOneWidget);
    expect(find.text('Perhaps wrong: low recognition confidence, 62 %'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(FolioScanView), matching: find.text('12r.1')),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Full screen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pumpAndSettle();
    final controller = tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!;
    expect(controller.value.getMaxScaleOnAxis(), 1.5);
    await tester.tap(find.byTooltip('Fit page'));
    expect(controller.value.getMaxScaleOnAxis(), 1);
    await tester.tap(find.byTooltip('Exit full screen'));
    await tester.pumpAndSettle();

    // Step to next folio.
    await tester.tap(find.byTooltip('Next folio'));
    await tester.pumpAndSettle();
    expect(find.text('Folio 12v'), findsOneWidget);
    expect(find.text('Doubts (1)'), findsNothing);

    // Next doubt jumps across folio boundaries back to the doubtful line on 12r.
    await tester.tap(find.byTooltip('Next doubt'));
    await tester.pumpAndSettle();
    expect(find.text('Folio 12r'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(FolioScanView), matching: find.text('12r.2')),
      findsOneWidget,
    );

    // Toggle scan closed and open again via AppBar action.
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(FolioScanView), findsNothing);

    await tester.tap(find.byTooltip('Folio scan'));
    await tester.pumpAndSettle();
    expect(find.byType(FolioScanView), findsOneWidget);

    // Non-manuscript pack does not show the folio scan toggle.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Folio scan'), findsNothing);
    expect(find.byType(FolioScanView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone reader toggles folio scan in top split view', (tester) async {
    final shelf = await shelfWith([_manuscript()]);
    await show(tester, shelf, phone);

    await tester.tap(find.text('Title of cod4135'));
    await tester.pumpAndSettle();

    // Closed by default on phone to leave room for reading.
    expect(find.byType(FolioScanView), findsNothing);
    expect(find.byTooltip('Folio scan'), findsOneWidget);

    await tester.tap(find.byTooltip('Folio scan'));
    await tester.pumpAndSettle();
    expect(find.byType(FolioScanView), findsOneWidget);
    expect(find.text('Folio 12r'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
