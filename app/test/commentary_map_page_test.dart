import 'dart:convert';

import 'package:crispfolio/pages/commentary_map_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

CommentaryMapDocument _sampleAristotleAverroesMap() => parseCommentaryMapJson(
  jsonEncode({
    'version': 1,
    'id': 'aristotle-metaphysics-commentaries',
    'title': 'Aristotle — Metaphysics & Commentaries',
    'base_key': 'aristotle',
    'base_work_id': 'work:aristotle/metaphysics',
    'basis': 'Bekker-section candidate mapping across Greek, Arabic, and Latin commentaries.',
    'editions': [
      {
        'key': 'aristotle',
        'pack_id': 'grc.aristotle.metaphysics',
        'author': 'Aristotle',
        'title': 'Metaphysics',
        'language': 'grc',
        'role': 'base',
      },
      {
        'key': 'alexander',
        'pack_id': 'grc.alexander.in-metaphysica',
        'author': 'Alexander of Aphrodisias',
        'title': 'In Aristotelis Metaphysica',
        'language': 'grc',
        'role': 'commentary',
      },
      {
        'key': 'averroes',
        'pack_id': 'ar.averroes.tafsir-ma-bad-al-tabia',
        'author': 'Ibn Rushd (Averroes)',
        'title': 'Tafsīr mā baʿd al-ṭabīʿa',
        'language': 'ar',
        'role': 'commentary',
      },
    ],
    'units': [
      {
        'id': 'Book 1.1',
        'group': 'Book 1',
        'number': 1,
        'label': 'Alpha 1 (980a)',
        'aliases': ['980a'],
        'refs': {'aristotle': '980a', 'alexander': '1.1'},
        'notes': {'averroes': 'Tafsīr extant from Alpha elatton / Beta in this export.'},
      },
      {
        'id': 'Book 2.1',
        'group': 'Book 2',
        'number': 1,
        'label': 'Alpha elatton 1 (993a)',
        'aliases': ['993a'],
        'refs': {'aristotle': '993a', 'alexander': '137.1', 'averroes': '2.1'},
      },
    ],
  }),
);

void main() {
  testWidgets('CommentaryMapPage works universally for any declarative commentary map', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final doc = _sampleAristotleAverroesMap();
    await tester.pumpWidget(MaterialApp(home: CommentaryMapPage(document: doc)));
    await tester.pumpAndSettle();

    // Disclosure banner & aggregate counts.
    expect(find.byKey(const ValueKey('cmap-disclosure-banner')), findsOneWidget);
    expect(find.textContaining('2 units'), findsOneWidget);
    expect(find.textContaining('3 candidates'), findsOneWidget);
    expect(find.textContaining('1 export gaps'), findsOneWidget);

    // Book 1.1 shows Averroes gap & unreviewed candidate labels.
    expect(find.byKey(const ValueKey('cmap-link-averroes')), findsOneWidget);
    expect(find.text('Export gap (unreviewed)'), findsWidgets);
    expect(find.text('Unreviewed candidate'), findsWidgets);

    // Switch direction to Averroes -> shows source gap banner on Book 1.1 and Aristotle target.
    await tester.tap(find.byKey(const ValueKey('cmap-from-averroes')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cmap-source-gap-banner')), findsOneWidget);
    expect(find.byKey(const ValueKey('cmap-link-aristotle')), findsOneWidget);

    // Switch unit to 993a -> no source gap.
    await tester.enterText(find.byKey(const ValueKey('cmap-ref-input')), '993a');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cmap-source-gap-banner')), findsNothing);

    // Export buttons render cleanly.
    expect(find.byKey(const ValueKey('cmap-copy-tsv')), findsOneWidget);
    expect(find.byKey(const ValueKey('cmap-copy-markdown')), findsOneWidget);
    expect(find.byKey(const ValueKey('cmap-copy-json')), findsOneWidget);
  });

  testWidgets('CommentaryMapPage fits narrow phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(home: CommentaryMapPage(document: _sampleAristotleAverroesMap())),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('cmap-disclosure-banner')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
