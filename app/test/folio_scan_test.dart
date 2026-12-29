import 'package:crispfolio/pages/collation_page.dart';
import 'package:crispfolio/parts/folio_scan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _manuscript({String id = 'cod4135', String lastWord = 'principio'}) {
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
    width: 1800,
    height: 900,
    regions: [
      ManuscriptRegion(
        id: 'r2',
        type: 'MainZone',
        box: (x: 100, y: 140, width: 700, height: 200),
        lines: [
          ManuscriptLine(
            id: 'l3',
            text: 'hoc erat in $lastWord',
            box: (x: 100, y: 140, width: 700, height: 80),
            confidence: 0.93,
          ),
        ],
      ),
    ],
  );
  return importManuscriptPages([page1, page2], info(id, 'la', 'plain'));
}

Finder _inScan(int index, Finder target) =>
    find.descendant(of: find.byType(FolioScanView).at(index), matching: target);

TransformationController _transform(WidgetTester tester, int index) => tester
    .widget<InteractiveViewer>(find.byType(InteractiveViewer).at(index))
    .transformationController!;

Offset _relativePan(WidgetTester tester, int index) {
  final viewport = tester.getSize(find.byType(InteractiveViewer).at(index));
  final image = tester.getSize(_inScan(index, find.byType(RotatedBox)));
  final center = viewport.center(Offset.zero);
  final pan = _transform(tester, index).toScene(center) - center;
  return Offset(pan.dx / image.width, pan.dy / image.height);
}

Future<void> _scanControl(WidgetTester tester, int index, String label) async {
  await tester.tap(_inScan(index, find.byTooltip('Scan controls')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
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

  testWidgets(
    'comparison links zoom and pan across folio sizes and keeps folio navigation independent',
    (tester) async {
      final shelf = await shelfWith([_manuscript()]);
      await show(tester, shelf, desktop);
      await tester.tap(find.text('Title of cod4135'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Compare folio scans'));
      await tester.pumpAndSettle();

      expect(_inScan(0, find.text('Folio 12r')), findsOneWidget);
      expect(_inScan(1, find.text('Folio 12v')), findsOneWidget);
      expect(
        tester.getCenter(find.byType(FolioScanView).first).dx,
        lessThan(tester.getCenter(find.byType(FolioScanView).last).dx),
      );
      await _scanControl(tester, 0, 'Zoom in');
      expect(_transform(tester, 0).value.getMaxScaleOnAxis(), 1.5);
      expect(_transform(tester, 1).value.getMaxScaleOnAxis(), 1.5);
      await tester.drag(find.byType(InteractiveViewer).last, const Offset(40, -30));
      await tester.pumpAndSettle();
      final pan = _relativePan(tester, 1);
      expect(pan.distance, greaterThan(0.01));
      expect((_relativePan(tester, 0) - pan).distance, lessThan(0.001));

      await tester.tap(_inScan(0, find.byTooltip('Next folio')));
      await tester.pumpAndSettle();
      expect(_inScan(0, find.text('Folio 12v')), findsOneWidget);
      await tester.tap(_inScan(1, find.byTooltip('Previous folio')));
      await tester.pumpAndSettle();
      expect(_inScan(0, find.text('Folio 12v')), findsOneWidget);
      expect(_inScan(1, find.text('Folio 12r')), findsOneWidget);

      await tester.tap(find.byTooltip('Link zoom and pan'));
      await tester.pumpAndSettle();
      await _scanControl(tester, 1, 'Fit page');
      expect(_transform(tester, 0).value.getMaxScaleOnAxis(), 1.5);
      expect(_transform(tester, 1).value.getMaxScaleOnAxis(), 1);
      await _scanControl(tester, 1, 'Rotate clockwise');
      expect(tester.widget<RotatedBox>(_inScan(1, find.byType(RotatedBox))).quarterTurns, 1);
      final rotated = tester.getRect(_inScan(1, find.byType(RotatedBox)));
      await tester.tapAt(
        Offset(rotated.left + rotated.width * .8, rotated.top + rotated.height * .45),
      );
      await tester.pumpAndSettle();
      expect(_inScan(1, find.text('12r.2')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('edition display preserves a selected scan line on a phone', (tester) async {
    final pack = Pack.open(_manuscript().pack.build());
    final builder = PackBuilder.from(pack)
      ..layer(editionLayer, [
        for (var t = 0; t < pack.tokenCount; t++)
          pack.layer('text')!.value(t) == 'dnm' ? 'dominum' : '',
      ]);
    final shelf = await shelfWith([ImportResult(builder)]);
    await show(tester, shelf, phone);
    await tester.tap(find.text('Title of cod4135'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Folio scan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Compare folio scans'));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.byType(FolioScanView).first).dy,
      lessThan(tester.getCenter(find.byType(FolioScanView).last).dy),
    );

    final image = tester.getRect(_inScan(0, find.byType(RotatedBox)));
    await tester.tapAt(Offset(image.left + image.width * .45, image.top + image.height * .2));
    await tester.pumpAndSettle();
    expect(_inScan(0, find.text('12r.2')), findsOneWidget);
    expect(_inScan(0, find.textContaining('dominum')), findsOneWidget);
    await tester.tap(_inScan(0, find.byTooltip('Diplomatic text')));
    await tester.pumpAndSettle();
    expect(_inScan(0, find.text('12r.2')), findsOneWidget);
    expect(_inScan(0, find.textContaining('dnm')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('variant opens both scan regions and back returns to the variant', (tester) async {
    final shelf = await shelfWith([
      _manuscript(),
      _manuscript(id: 'cod4135-witness', lastWord: 'initio'),
    ]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of cod4135'));
    await tester.pumpAndSettle();
    await chooseInMenu(tester, 'Collate with witness');
    expect(find.byType(CollationPage), findsOneWidget);
    expect(find.textContaining('principio → initio'), findsOneWidget);
    await tester.tap(find.byTooltip('Compare folio scans'));
    await tester.pumpAndSettle();
    expect(_inScan(0, find.text('12v.1')), findsOneWidget);
    expect(_inScan(1, find.text('12v.1')), findsOneWidget);
    expect(_inScan(1, find.textContaining('initio')), findsOneWidget);
    expect(_transform(tester, 0).value.getMaxScaleOnAxis(), greaterThan(1));
    expect(_transform(tester, 1).value.getMaxScaleOnAxis(), greaterThan(1));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('principio → initio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('1:1 active-line magnifier toggles cleanly for the selected line', (tester) async {
    final shelf = await shelfWith([_manuscript()]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of cod4135'));
    await tester.pumpAndSettle();

    expect(find.byType(FolioScanView), findsOneWidget);
    expect(find.byKey(const ValueKey('folio-line-magnifier')), findsNothing);
    await tester.tap(find.byTooltip('Line magnifier'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('folio-line-magnifier')), findsOneWidget);
    expect(find.text('1:1 · 12r.1'), findsOneWidget);

    await tester.tap(find.byTooltip('Line magnifier'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('folio-line-magnifier')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
