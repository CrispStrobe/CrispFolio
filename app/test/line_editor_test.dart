import 'dart:async';
import 'dart:typed_data';

import 'package:crispfolio/data/local_scans.dart';
import 'package:crispfolio/data/scan_proof.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/proofread_page.dart';
import 'package:crispfolio/parts/folio_scan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _page() => importManuscriptPages([
  ManuscriptPage(
    folio: '1',
    image: 'one.png',
    width: 400,
    height: 300,
    regions: [
      ManuscriptRegion(
        id: 'r',
        type: 'MainZone',
        lines: [
          for (final (i, text) in ['alpha beta', 'gamma delta', 'epsilon'].indexed)
            ManuscriptLine(
              id: 'l$i',
              text: text,
              box: (x: 100, y: 40 + 60 * i, width: 200, height: 40),
              baseline: [(x: 100, y: 70 + 60 * i), (x: 300, y: 70 + 60 * i)],
              confidence: .95,
            ),
        ],
      ),
    ],
  ),
], info('lines', 'la', 'plain'));

void main() {
  late List<PageLine>? result;

  Future<Rect> open(WidgetTester tester) async {
    final pack = Pack.open(_page().pack.build());
    result = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await Navigator.of(context).push(
              MaterialPageRoute<List<PageLine>>(
                builder: (_) => LineEditorPage(
                  pack: pack,
                  page: folioPagesOf(pack).single,
                  image: const ColoredBox(key: Key('image'), color: Colors.white),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return tester.getRect(find.byKey(const Key('image')));
  }

  /// Where the point ([x], [y]) of the page is on the screen.
  Offset on(Rect image, double x, double y) =>
      image.topLeft + Offset(x * image.width / 400, y * image.height / 300);

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(LineEditorPage), findsNothing);
  }

  testWidgets('a baseline point can be dragged, and undone', (tester) async {
    final image = await open(tester);
    await tester.tapAt(on(image, 200, 60));
    await tester.pumpAndSettle();
    expect(find.text('1 · alpha beta'), findsOneWidget);
    await tester.timedDrag(
      find.byKey(const ValueKey('point-1')),
      Offset(0, 20 * image.height / 300),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();
    await save(tester);
    final shape = result!.first.shape;
    expect(shape.baseline.first, (x: 100.0, y: 70.0));
    expect(shape.baseline.last.y, inInclusiveRange(80, 91));
    // The outline follows at its right end only.
    expect(shape.polygon.where((p) => p.x == 100).map((p) => p.y), unorderedEquals([40, 80]));
    expect(shape.polygon.where((p) => p.x > 290).every((p) => p.y > 45), isTrue);
  });

  testWidgets('lines are divided, joined, sorted and deleted', (tester) async {
    final image = await open(tester);
    await tester.tap(find.byTooltip('Divide a line'));
    await tester.pumpAndSettle();
    await tester.tapAt(on(image, 200, 60));
    await tester.pumpAndSettle();
    expect(find.text('1 · alpha'), findsOneWidget);
    await tester.tap(find.byTooltip('Read later'));
    await tester.pumpAndSettle();
    await tester.tapAt(on(image, 200, 180));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete the line'));
    await tester.pumpAndSettle();
    await tester.tapAt(on(image, 150, 60));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Join with the next line'));
    await tester.pumpAndSettle();
    expect(find.text('2 · alpha gamma delta'), findsOneWidget);
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    await save(tester);
    expect(result!.map((l) => l.text), ['beta', 'alpha', null]);
    expect(result!.map((l) => l.passages), [
      <int>[],
      [0],
      [1],
    ]);
  });

  testWidgets('the reading order follows the taps', (tester) async {
    final image = await open(tester);
    await tester.tap(find.byTooltip('Set the order'));
    await tester.pumpAndSettle();
    for (final y in [180.0, 60.0, 120.0]) {
      await tester.tapAt(on(image, 200, y));
      await tester.pumpAndSettle();
    }
    await save(tester);
    expect(result!.map((l) => l.passages.single), [2, 0, 1]);
  });

  testWidgets('a line can be drawn, and leaving asks first', (tester) async {
    final image = await open(tester);
    await tester.tap(find.byTooltip('Add a line'));
    await tester.pumpAndSettle();
    await tester.timedDragFrom(
      on(image, 60, 270),
      Offset(280 * image.width / 400, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Heading').last);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard the changes to the lines?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await save(tester);
    expect(result, hasLength(4));
    final line = result!.last;
    expect((line.text, line.region), ('', 'heading'));
    expect(line.passages, isEmpty);
    expect(line.shape.bounds!.left, closeTo(60, 1));
    expect(line.shape.bounds!.right, closeTo(340, 3));
    expect(line.shape.bounds!.bottom - line.shape.bounds!.top, closeTo(40, 2));
  });

  testWidgets('proofreading saves the edited lines with their texts', (tester) async {
    final shelf = await shelfWith([_page()]);
    final pack = await shelf.open('lines');
    await show(tester, shelf, const Size(1400, 1000));
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(
            MaterialPageRoute<void>(builder: (_) => ProofreadPage(pack: pack, initialPassage: 1)),
          ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Scan controls'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit lines'));
    await tester.pumpAndSettle();
    expect(find.text('2 · gamma delta'), findsOneWidget);
    await tester.tap(find.byTooltip('Read earlier'));
    await tester.pumpAndSettle();
    await save(tester);
    final saved = await shelf.open('lines');
    expect(
      [for (var p = 0; p < 3; p++) saved.passageText(p).trim()],
      ['gamma delta', 'alpha beta', 'epsilon'],
    );
    // The line that was open stays open.
    expect(find.widgetWithText(TextField, 'gamma delta'), findsOneWidget);
  });

  test('the index of a scanned book follows its lines', () async {
    final store = LocalScans(MemoryStorage());
    HistoricalOcrRecord record(HistoricalOcrScan scan, List<List<String>> blocks) =>
        HistoricalOcrRecord(
          scan: scan,
          result: HistoricalOcrResult(
            page: HistoricalOcrPage(
              printedPage: scan.printedPage,
              blocks: [for (final b in blocks) HistoricalOcrBlock(type: 'paragraph', lines: b)],
            ),
            review: const HistoricalOcrReview(confidence: 'high', changes: [], notes: []),
            ocrModel: 'a',
            reviewModel: 'b',
            passesUsed: 1,
          ),
        );
    final scans = historicalOcrScans(['a.png', 'b.png'], firstPage: 1, pageOrder: true);
    final packs = await store.create(
      id: 'scan-7',
      title: 't',
      language: 'de',
      author: '',
      source: '',
      licence: 'CC0-1.0',
      scans: scans,
      records: [
        record(scans[0], [
          ['Eins.', 'Zwei.'],
          ['Drei.', 'Vier.'],
        ]),
        record(scans[1], [
          ['Fünf.', 'Sechs.'],
        ]),
      ],
      render: (i) async => Uint8List.fromList([i]),
      progress: (_) {},
    );
    var pack = Pack.open(packs.first);
    String pages(ScanProof index) =>
        [for (var p = 0; p < pack.passageCount; p++) index.at(false, p).first.page].join();
    expect(pages((await store.index(pack))!), '111122');

    // The first page loses a line, the second one begins with a new one.
    for (final (first, last, edit) in <(int, int, List<PageLine> Function(List<PageLine>))>[
      (0, 3, (l) => [l[0], l[2], l[3]]),
      (3, 4, (l) => [const PageLine(text: 'Neu.', shape: LineShape()), ...l]),
    ]) {
      final (:bytes, :moved) = editPageLines(
        pack,
        first,
        last,
        edit(pageLinesOf(pack, first, last)),
      );
      final next = Pack.open(bytes);
      await store.moveLines(pack, moved, next.passageCount);
      pack = next;
    }
    final index = (await store.index(pack))!;
    expect(pages(index), '111222');
    expect(index.at(false, 1).first.paragraph, isNot(index.at(false, 0).first.paragraph));
    expect(await store.index(Pack.open(packs.last)), isNotNull);
  });
}
