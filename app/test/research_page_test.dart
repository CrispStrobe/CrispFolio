import 'dart:convert';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/statistics_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart' show Json, researchCommand;
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _text(String id) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test',
    ),
  )..passage('1');
  for (final word in 'in principio creavit deus caelum et terram'.split(' ')) {
    b.token(word, layers: {'pos': word == 'creavit' ? 'VERB' : 'NOUN'});
  }
  return ImportResult(b);
}

void main() {
  testWidgets('statistics recipes are editable, reviewable and replayable by the CLI', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1200, 1700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shelf = await shelfWith([_text('later'), _text('earlier')]);
    final pack = await shelf.open('later');
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: StatisticsPage(pack: pack)),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip('Research recipes'));
    final editor = find.byKey(const ValueKey('research-editor'));
    String recipe() => tester.widget<TextField>(editor).controller!.text;
    await tap(find.text('Add step'));
    expect(recipe(), contains('"features"'));
    await tap(find.text('Run recipe'));
    expect(find.text('VERB'), findsOneWidget);
    expect(find.text('Save full CSV'), findsOneWidget);

    await tap(find.text('Add row check'));
    await tester.enterText(find.byKey(const ValueKey('expected-rows')), '99');
    await tester.pumpAndSettle();
    await tap(find.text('Add check'));
    expect(recipe(), contains('"rows": 99'));
    await tap(find.text('Run recipe'));
    expect(find.text('Research checks passed · 0/1'), findsOneWidget);
    await tap(find.text('Failed · features_rows'));
    expect(find.text('VERB'), findsOneWidget);
    await tap(find.text('View checks'));
    expect(find.textContaining('Observed 2'), findsOneWidget);

    await tester.enterText(
      editor,
      jsonEncode({
        'version': 1,
        'text': 'later',
        'reference': 'earlier',
        'steps': [
          {'op': 'reuse', 'mode': 'verbatim', 'marking': 'unknown'},
        ],
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Save full CSV'), findsNothing);
    await tap(find.text('Run recipe'));
    expect(find.textContaining('Possible source · earlier'), findsOneWidget);
    await tap(find.text('shared source'));
    final saved = recipe();
    // The command yields to the event loop between steps. Run this independent
    // replay on a real clock, outside the widget test's simulated timers.
    final result = await tester.runAsync(() => researchCommand(shelf, {'recipe': saved}));
    final rows = (result!['tables'] as Map<String, List<Json>>)['reuse']!;
    expect(rows.single['status'], 'shared_source');
    expect(rows.single['target_id'], 'later');
    expect(rows.single['source_id'], 'earlier');
    expect(tester.takeException(), isNull);
  });
}
