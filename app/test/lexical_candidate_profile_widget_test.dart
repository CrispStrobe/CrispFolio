import 'dart:convert';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/research_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart' show Json, researchCommand;
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('Reader imports portable profile and saves it in a replayable research step', (
    tester,
  ) async {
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
    final profile = LexicalCandidateProfile(
      language: 'en',
      operation: 'features',
      layer: 'surface',
      documentUnit: 'passage',
      excludeTerms: ['the', 'and'],
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'Clipboard.getData') return {'text': jsonEncode(profile.toJson())};
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: ResearchPage(pack: pack)),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.byKey(const ValueKey('Layer-pos')));
    await tap(find.text('surface').last);
    await tap(find.text('Paste lexical profile JSON'));
    expect(find.textContaining('Version 1 lexical candidate profile loaded'), findsOneWidget);
    await tap(find.text('Add step'));
    final editor = find.byKey(const ValueKey('research-editor'));
    final recipe = jsonDecode(tester.widget<TextField>(editor).controller!.text) as Json;
    final step = (recipe['steps'] as List).last as Json;
    expect(step['lexical_profile'], profile.toJson());
    final result = await tester.runAsync(
      () => researchCommand(shelf, {'recipe': jsonEncode(recipe)}),
    );
    final rows = ((result!['tables'] as Json)['features'] as List).cast<Json>();
    expect(rows.map((r) => r['value']), unorderedEquals(['light', 'truth']));
  });
}
