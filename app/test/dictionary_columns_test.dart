import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/entries.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('a structured article previews senses once and expands to its source', (
    tester,
  ) async {
    final shelf = await shelfWith([latin()]);
    final entry = <String, Object?>{
      'dictionary': 'vulgate',
      'headword': 'caput',
      'text': 'Original article',
      'senses': [
        for (var i = 1; i <= 6; i++) {'id': '$i', 'gloss': 'Summary $i'},
      ],
      'lexical': {
        'headword': 'caput',
        'structure': 'explicit',
        'senses': [
          for (var i = 1; i <= 6; i++)
            {'id': 'caput-$i', 'order': i, 'definition': 'Definition $i', 'provisional': true},
        ],
        'forms': [
          for (var i = 1; i <= 7; i++) {'form': 'variant $i', 'source': 'table'},
        ],
      },
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ShelfScope(shelf: shelf, child: Entries([entry])),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Definition 1'), findsOneWidget);
    expect(find.text('Definition 5'), findsNothing);
    expect(find.text('2 more'), findsOneWidget);
    expect(find.text('1. Summary 1'), findsNothing);
    expect(find.text('variant 6'), findsNothing);
    expect(find.text('Unreviewed AI-assisted definition'), findsNothing);
    await tester.tap(find.text('Show the whole article'));
    await tester.pumpAndSettle();
    expect(find.text('Definition 6'), findsOneWidget);
    expect(find.text('variant 7'), findsOneWidget);
    expect(find.textContaining('Original article', findRichText: true), findsWidgets);
  });

  testWidgets('highlighted sense auto-expands, suppresses duplicate numbers, and renders notes', (
    tester,
  ) async {
    final shelf = await shelfWith([latin()]);
    final entry = <String, Object?>{
      'dictionary': 'vulgate',
      'headword': 'caput',
      'text': '1) head\n2) leader\n3) source\n4) chapter\n5) summit',
      'lexical': {
        'headword': 'caput',
        'structure': 'explicit',
        'notes': ['Etymology: PIE *kaput-'],
        'senses': [
          {'id': 'caput.s1', 'order': 1, 'definition': '1) head'},
          {'id': 'caput.s2', 'order': 2, 'definition': '2) leader'},
          {'id': 'caput.s3', 'order': 3, 'definition': '3) source'},
          {'id': 'caput.s4', 'order': 4, 'definition': '4) chapter'},
          {'id': 'caput.s5', 'order': 5, 'definition': '5) summit'},
        ],
      },
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ShelfScope(
              shelf: shelf,
              child: Entries([entry], highlightSenseId: 'caput.s5'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('highlighted-sense-caput.s5')), findsOneWidget);
    expect(find.text('5) summit'), findsOneWidget);
    expect(find.text('1.'), findsNothing);
    expect(find.text('Etymology: PIE *kaput-'), findsOneWidget);
  });

  testWidgets('short non-lexical entry with >4 senses shows overflow and expands cleanly', (
    tester,
  ) async {
    final shelf = await shelfWith([latin()]);
    final entry = <String, Object?>{
      'dictionary': 'vulgate',
      'headword': 'res',
      'text': 'Short raw article text',
      'senses': [
        for (var i = 1; i <= 6; i++) {'id': '$i', 'gloss': 'Meaning $i'},
      ],
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ShelfScope(shelf: shelf, child: Entries([entry])),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 more'), findsOneWidget);
    expect(find.text('5. Meaning 5'), findsNothing);
    await tester.tap(find.text('Show the whole article'));
    await tester.pumpAndSettle();
    expect(find.text('5. Meaning 5'), findsOneWidget);
    expect(find.text('6. Meaning 6'), findsOneWidget);
  });

  testWidgets('dictionary columns respond to width and enlarged text', (tester) async {
    final shelf = await shelfWith([
      greek(),
      latin(),
      importPlain('דָּבָר', info('wlc', 'hbo', 'plain')),
    ]);
    tester.view
      ..physicalSize = const Size(1366, 1024)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Json entry(String id, String word) => {
      'dictionary': id,
      'headword': word,
      'text': 'A definition',
      'attribution': 'Source',
    };

    final entries = [entry('gnt', 'λόγος'), entry('vulgate', 'verbum')];
    Future<void> check(double width, double scale, bool paired, {bool hebrew = false}) async {
      final word = hebrew ? 'דָּבָר' : 'verbum';
      entries[1] = entry(hebrew ? 'wlc' : 'vulgate', word);
      final child = ShelfScope(shelf: shelf, child: Entries(entries));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: SizedBox(width: width, child: child),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final a = tester.getTopLeft(find.text('λόγος'));
      final b = tester.getTopLeft(find.text(word));
      expect(b.dx > a.dx, paired);
      expect(b.dy > a.dy, !paired);
      expect(tester.takeException(), isNull);
    }

    await check(659, 1, false);
    await check(660, 1, true);
    await check(768, 2, false);
    await check(1024, 1.5, true);
    await check(1366, 2, true);
    await check(744, 1.5, false, hebrew: true);
    await check(1024, 1.5, true, hebrew: true);
    await check(1299, 2, false, hebrew: true);
    await check(1300, 2, true, hebrew: true);
  });
}
