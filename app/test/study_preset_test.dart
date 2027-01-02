import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/data/study_preset.dart';
import 'package:crispfolio/parts/study_sections.dart';
import 'package:crispfolio/words/words.dart' show appLanguage;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('word preferences reorder dictionaries and translation languages on save', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([], storage: storage);
    shelf.readers = ['de', 'en'];
    final sources = [info('wikt-la', 'la', 'lexicon'), info('lewis-short', 'la', 'lexicon')];
    final book = info('vulgata', 'la', 'bible');
    final sorted = shelf.orderedDictionaries(book, sources);
    expect(sorted.first.id, 'lewis-short');
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(
            body: StudySections(
              'word',
              [
                StudySection('articles', 'Articles', [const Text('lemma')]),
              ],
              sourceLanguage: 'la',
              dictionaries: sorted,
            ),
          ),
        ),
      ),
    );
    await tapVisible(tester, find.byTooltip('Customize study pane'));
    for (final section in ['Dictionary order', 'Translation languages']) {
      await tapVisible(tester, find.text(section));
      await tapVisible(tester, find.byKey(ValueKey((section, 1, -1))));
    }
    await tapVisible(tester, find.text('Save'));
    expect(shelf.readers, ['en', 'de']);
    final loaded = await shelfWith([], storage: storage);
    expect(loaded.readers, ['en', 'de']);
    expect(loaded.orderedDictionaries(book, sources).first.id, 'wikt-la');
    expect(loaded.dictionaryOrders['grc'], isNull);
    expect(tester.takeException(), isNull);
  });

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

  for (final preset in StudyPreset.values.where((p) => p != StudyPreset.automatic)) {
    testWidgets('$preset keeps study sources reachable with large text', (tester) async {
      tester.view
        ..physicalSize = const Size(320, 740)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final shelf = await shelfWith([]);
      addTearDown(shelf.dispose);
      shelf.studyPreset = preset;

      Future<void> pane(String scope, List<StudySection> sections) async {
        await tester.pumpWidget(
          ShelfScope(
            shelf: shelf,
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: StudySections(scope, sections, key: ValueKey(scope)),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> jump(String title) async {
        await tapVisible(tester, find.byTooltip('Go to study section'));
        await tapVisible(
          tester,
          find.ancestor(
            of: find.text(title),
            matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
          ),
        );
      }

      await pane('word', const [
        StudySection('word', 'Word study', [Text('Manual correction')]),
        StudySection('guesses', 'Suggested analyses', [Text('Prediction')], collapsed: true),
      ]);
      expect(find.bySemanticsLabel('Word study'), findsWidgets);
      expect(find.bySemanticsLabel('Manual correction'), findsWidgets);
      expect(find.text('Prediction'), findsNothing);
      await jump('Suggested analyses');
      expect(find.text('Prediction').hitTestable(), findsOneWidget);

      await pane('passage', const [
        StudySection('readings', 'Readings', [Text('Editorial variant')]),
        StudySection('related', 'Related passages', [Text('Source citation')]),
      ]);
      await jump('Readings');
      expect(find.text('Editorial variant').hitTestable(), findsOneWidget);
      await jump('Related passages');
      expect(find.text('Source citation').hitTestable(), findsOneWidget);

      await pane('aids', const [
        StudySection('commentary', 'Commentary', [Text('Chapter notes')]),
        StudySection('machine', 'Machine translation', [Text('Model options')]),
      ]);
      await jump('Commentary');
      expect(find.text('Chapter notes').hitTestable(), findsOneWidget);
      expect(find.text('Model options'), findsNothing);
      expect(shelf.studyLayouts, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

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
    expect(
      find.ancestor(
        of: find.text('Notes'),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Semantics && w.properties.liveRegion == true && w.properties.value == '2 of 2',
        ),
      ),
      findsOneWidget,
    );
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

  testWidgets('jump menu visits visible sections in saved order without changing defaults', (
    tester,
  ) async {
    final shelf = await shelfWith([]);
    addTearDown(shelf.dispose);
    final layout = {'articles': 'open', 'sources': 'hidden', 'guesses': 'closed'};
    shelf.studyLayouts['word'] = {...layout};
    var builds = 0;
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StudySections('word', [
                StudySection.lazy(
                  'guesses',
                  'Suggested analyses',
                  available: true,
                  builder: () {
                    builds++;
                    return const [Text('Possible root')];
                  },
                ),
                const StudySection('sources', 'More dictionaries', [Text('External source')]),
                const StudySection('sentence', 'Translation', []),
                const StudySection('articles', 'Dictionary articles', [
                  SizedBox(height: 1100, child: Text('Lane')),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
    final menu = find.byTooltip('Go to study section');
    await tapVisible(tester, menu);
    final items = find.byWidgetPredicate((w) => w is PopupMenuItem);
    expect(items, findsNWidgets(2));
    expect(
      find.descendant(of: items.first, matching: find.text('Dictionary articles')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: items.last, matching: find.text('Suggested analyses')),
      findsOneWidget,
    );
    expect(builds, 0);
    Focus.of(tester.element(find.text('Suggested analyses').last)).requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Possible root').hitTestable(), findsOneWidget);
    expect(FocusManager.instance.primaryFocus?.context, isNotNull);
    expect(
      find.ancestor(
        of: find.text('Possible root'),
        matching: find.byElementPredicate((e) => e == FocusManager.instance.primaryFocus?.context),
      ),
      findsOneWidget,
    );
    expect(shelf.studyLayouts['word'], layout);
    expect(find.text('External source'), findsNothing);
    await tapVisible(tester, find.text('Suggested analyses'));
    expect(find.text('Possible root'), findsNothing);
    await tapVisible(tester, menu);
    await tapVisible(tester, items.first);
    expect(find.text('Lane'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('single and fully hidden sections retain an accessible customize control', (
    tester,
  ) async {
    final shelf = await shelfWith([]);
    addTearDown(shelf.dispose);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(
          home: Scaffold(
            body: StudySections('word', [
              StudySection('articles', 'Dictionary articles', [Text('Lane')]),
            ]),
          ),
        ),
      ),
    );
    expect(find.byTooltip('Go to study section'), findsNothing);
    shelf.studyLayouts['word'] = {'articles': 'hidden'};
    await shelf.saveSettings();
    await tester.pumpAndSettle();
    expect(find.text('Lane'), findsNothing);
    await tapVisible(tester, find.byTooltip('Customize study pane'));
    await tapVisible(tester, find.text('Reset'));
    expect(find.text('Lane'), findsOneWidget);
  });

  testWidgets('restore one hidden section in place without resetting other preferences', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([], storage: storage);
    addTearDown(shelf.dispose);
    shelf.studyPreset = StudyPreset.manuscript;
    const key = 'manuscript/word';
    shelf.studyLayouts[key] = {'guesses': 'hidden', 'absent': 'closed', 'articles': 'hidden'};
    shelf.studyLayouts['word'] = {'articles': 'hidden'};
    var builds = 0;
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StudySections('word', [
                const StudySection('articles', 'Dictionary articles', [Text('Lane')]),
                StudySection.lazy(
                  'guesses',
                  'Suggested analyses',
                  available: true,
                  builder: () {
                    builds++;
                    return const [Text('Prediction')];
                  },
                ),
              ]),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Show hidden sections (2)'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Show hidden sections (2)'));
    await tapVisible(tester, find.text('Dictionary articles'));
    expect(find.text('Lane').hitTestable(), findsOneWidget);
    expect(find.byTooltip('Show hidden sections (1)'), findsOneWidget);
    expect(builds, 0);
    final again = await shelfWith([], storage: storage);
    addTearDown(again.dispose);
    expect(again.studyLayouts[key]!.keys.toList(), ['guesses', 'absent', 'articles']);
    expect(again.studyLayouts[key], {'guesses': 'hidden', 'absent': 'closed', 'articles': 'open'});
    expect(again.studyLayouts['word'], {'articles': 'hidden'});
    expect(tester.takeException(), isNull);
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
