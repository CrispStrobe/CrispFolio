import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/data/study_preset.dart';
import 'package:crispfolio/parts/study_sections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('a preset previews, cancels and saves independently of manual choices', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([], storage: storage);
    shelf.studyLayouts['passage'] = {'notes': 'hidden', 'compare': 'open'};
    addTearDown(shelf.dispose);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StudySections('passage', [
                StudySection('compare', 'Compare', [Text('Translation body')]),
                StudySection('readings', 'Readings', [Text('Variant body')]),
                StudySection('notes', 'Notes', [Text('Note body')]),
              ]),
            ),
          ),
        ),
      ),
    );
    Future<void> choose() async {
      await tapVisible(tester, find.byTooltip('Customize study pane'));
      await tapVisible(tester, find.text('Follow the text'));
      await tapVisible(tester, find.text('Manuscript research').last);
    }

    expect(find.text('Note body'), findsNothing);
    await choose();
    await tapVisible(tester, find.text('Cancel'));
    expect(shelf.studyPreset, StudyPreset.automatic);
    await choose();
    await tapVisible(tester, find.text('Save'));
    expect(find.text('Note body'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Variant body')).dy,
      lessThan(tester.getTopLeft(find.text('Translation body')).dy),
    );
    final again = await shelfWith([], storage: storage);
    addTearDown(again.dispose);
    expect(again.studyPreset, StudyPreset.manuscript);
    expect(again.studyLayouts['passage']!['notes'], 'hidden');
    expect(again.studyLayouts['manuscript/passage'], isNull);
  });
}
