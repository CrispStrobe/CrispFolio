import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/data/study_preset.dart';
import 'package:crispfolio/parts/study_sections.dart';
import 'package:crispfolio/words/words.dart' show appLanguage;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  test('historical and classical presets group primary links with their apparatus', () {
    for (final preset in [StudyPreset.historical, StudyPreset.classical]) {
      final order = preset.priority('passage');
      for (final id in ['neoplatonic-links', 'vn-primary', 'ethics-lemmas']) {
        expect(order, contains(id));
        expect(order.indexOf(id), lessThan(order.indexOf('vn-commentaries')));
      }
      expect(order.indexOf('vn-commentaries'), lessThan(order.indexOf('notes')));
    }
    expect(StudyPreset.classical.priority('passage').first, 'words');
    expect(StudyPreset.historical.priority('passage').first, 'wroot-index-source');
  });

  testWidgets('a narrow RTL pane keeps edits through preset changes and can reset', (tester) async {
    tester.view.physicalSize = const Size(340, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final shelf = await shelfWith([]);
    addTearDown(shelf.dispose);
    shelf.studyLayouts['passage'] = {'notes': 'open', 'absent': 'hidden', 'compare': 'closed'};
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: StudySections('passage', [
                  StudySection('compare', 'Compare', [Text('Translation body')]),
                  StudySection('notes', 'Notes', [Text('Note body')]),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
    await tapVisible(tester, find.byTooltip('Customize study pane'));
    await tapVisible(tester, find.byTooltip('Move down').first);
    await tapVisible(tester, find.text('Follow the text'));
    await tapVisible(tester, find.text('Biblical studies').last);
    await tapVisible(tester, find.text('Biblical studies'));
    await tapVisible(tester, find.text('Follow the text').last);
    await tapVisible(tester, find.text('Save'));
    expect(shelf.studyLayouts['passage']!.keys.toList(), ['compare', 'absent', 'notes']);
    expect(shelf.studyLayouts['passage']!['absent'], 'hidden');
    await tapVisible(tester, find.byTooltip('Customize study pane'));
    await tapVisible(tester, find.text('Reset'));
    expect(shelf.studyLayouts.containsKey('passage'), isFalse);
    expect(find.text('Translation body'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('large German labels and reorder controls fit on a narrow phone', (tester) async {
    tester.view
      ..physicalSize = const Size(340, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shelf = await shelfWith([]);
    addTearDown(shelf.dispose);
    final previous = appLanguage;
    appLanguage = 'de';
    addTearDown(() => appLanguage = previous);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.7)),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: StudySections('word', [
                StudySection('articles', 'Wörterbuchartikel', [Text('Eintrag')]),
                StudySection('roots', 'Mögliche Wortwurzel', [Text('Vermutung')]),
              ]),
            ),
          ),
        ),
      ),
    );
    await tapVisible(tester, find.byTooltip('Studienbereich anpassen'));
    final display = find.byType(DropdownButton<String>).first;
    final down = find.byTooltip('Nach unten').first;
    expect(tester.getSize(display).width, greaterThan(200));
    expect(tester.getTopLeft(down).dy, greaterThanOrEqualTo(tester.getBottomLeft(display).dy));
    await tapVisible(tester, display);
    await tapVisible(tester, find.text('Ausgeblendet').last);
    await tapVisible(tester, down);
    await tapVisible(tester, find.text('Speichern'));
    expect(shelf.studyLayouts['word']!.keys.toList(), ['roots', 'articles']);
    expect(find.text('Eintrag'), findsNothing);
    expect(tester.takeException(), isNull);
  });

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

  testWidgets('lazy sections defer building while hidden or collapsed until expanded', (
    tester,
  ) async {
    final shelf = await shelfWith([]);
    addTearDown(shelf.dispose);
    shelf.studyLayouts['passage'] = {'notes': 'hidden', 'compare': 'closed'};
    var hiddenBuilds = 0;
    var collapsedBuilds = 0;
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StudySections('passage', [
                StudySection.lazy(
                  'compare',
                  'Compare',
                  available: true,
                  builder: () {
                    collapsedBuilds++;
                    return const [Text('Lazy comparison body')];
                  },
                ),
                StudySection.lazy(
                  'notes',
                  'Notes',
                  available: true,
                  builder: () {
                    hiddenBuilds++;
                    return const [Text('Lazy notes body')];
                  },
                ),
              ]),
            ),
          ),
        ),
      ),
    );
    expect(hiddenBuilds, 0);
    expect(collapsedBuilds, 0);
    expect(find.text('Lazy comparison body'), findsNothing);
    expect(find.text('Lazy notes body'), findsNothing);

    await tapVisible(tester, find.text('Compare'));
    expect(collapsedBuilds, greaterThan(0));
    expect(hiddenBuilds, 0);
    expect(find.text('Lazy comparison body'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
