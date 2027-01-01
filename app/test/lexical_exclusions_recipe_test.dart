import 'dart:convert';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/research_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart' show Json, researchCommand;
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('lexical recipe saves editable stoplist and replays unchanged rates', (tester) async {
    tester.view
      ..physicalSize = const Size(1200, 1700)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final b = PackBuilder(
      PackInfo(
        id: 'target',
        title: 'Target',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test',
      ),
    )..passage('1');
    for (final w in ['the', 'the', 'light', 'and', 'truth']) {
      b.token(w);
    }
    final shelf = await shelfWith([ImportResult(b)]);
    final pack = await shelf.open('target');
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: ResearchPage(pack: pack)),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byKey(const ValueKey('Layer-pos')));
    await tap(find.text('surface').last);
    await tap(find.text('Use common function words (editable)'));
    final input = find.byKey(const ValueKey('research-exclude-terms'));
    expect(tester.widget<TextField>(input).controller!.text, contains('the'));
    await tester.enterText(input, 'the, and');
    await tap(find.text('Add step'));
    final editor = find.byKey(const ValueKey('research-editor'));
    final recipe = jsonDecode(tester.widget<TextField>(editor).controller!.text) as Json;
    final step = (recipe['steps'] as List<Object?>).last as Json;
    expect(step['exclude_terms'], ['the', 'and']);
    expect(step['layer'], 'surface');
    final result = await tester.runAsync(
      () => researchCommand(shelf, {'recipe': jsonEncode(recipe)}),
    );
    final rows = ((result!['tables'] as Json)['features'] as List<Object?>).cast<Json>();
    expect(rows.map((r) => r['value']), unorderedEquals(['light', 'truth']));
    expect(rows.every((r) => r['observed'] == 5 && r['per_10k'] == 2000.0), isTrue);
  });
}
