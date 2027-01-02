import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/export_page.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult verses(String id, List<String> verses) => importMacula([
  head,
  for (final (v, text) in verses.indexed)
    for (final (i, w) in text.split(' ').indexed)
      'JHN 1:${v + 1}!${i + 1}\t$w\t${v == 0 && i == 0 ? ', ' : ' '}\t\t\t\t',
], info(id, 'grc', 'bible'));

Future<void> checkDetails(WidgetTester tester, Finder details) async {
  expect(details, findsNothing);
  final row = find
      .ancestor(of: find.textContaining('Vowel marks via ').first, matching: find.byType(Row))
      .first;
  await tapVisible(
    tester,
    find.descendant(of: row, matching: find.byTooltip('Technical metadata')),
  );
  expect(details, findsOneWidget);
  await tester.tap(find.text('Close'));
  await tester.pumpAndSettle();
}

void main() {
  for (final size in [phone, desktop]) {
    testWidgets('accents are added in the reader, explained and hidden ($size)', (tester) async {
      final shelf = await shelfWith([
        verses('edition', [
          'λόγος ἦν ἐκεῖ',
          'λόγος ἦν ἐκεῖ',
          'τίς λέγει',
          'τίς λέγει',
          'λέγει τις λόγος',
        ]),
        verses('bare', ['λογος ην τις εκει', 'ζωη ην']),
      ]);
      await show(tester, shelf, size);
      await tester.tap(find.text('Title of bare'));
      await tester.pumpAndSettle();
      if (size == phone) {
        await chooseInMenu(tester, 'Reading aids & models…');
      }
      const offer = 'Add the accents and breathings that this text leaves out';
      await tapVisible(
        tester,
        find.descendant(
          of: find.ancestor(of: find.text(offer), matching: find.byType(Row)).first,
          matching: find.byType(FilledButton),
        ),
      );
      expect(find.textContaining('Vowel marks via '), findsOneWidget);
      if (size == phone) {
        await tester.tapAt(const Offset(200, 20));
        await tester.pumpAndSettle();
      }

      // The first verse, with what stands between the words, and the second.
      expect(_shown(tester), [compose('λόγος, ἦν τίς ἐκεῖ'), compose('ζωη ἦν')]);
      final pack = await shelf.open('bare');
      expect(pack.text(0, 4).trim(), 'λογος, ην τις εκει');
      expect(hasAddedMarks(pack.info), isTrue);

      // What is doubtful is grey, here and word for word.
      final grey = Theme.of(tester.element(find.byType(PassageText).first)).colorScheme;
      expect(_styled(tester, find.byType(PassageText).first, grey.onSurfaceVariant), [
        compose('λόγος'),
        compose('ἦν'),
        compose('τίς'),
        compose('ἐκεῖ'),
      ]);

      // A tap finds the word although the letters before it have changed.
      Future<void> tap(String word) async {
        await tester.tapOnText(
          find.textRange.ofSubstring(
            word,
            descendentOf: find.descendant(
              of: find.byType(PassageText).first,
              matching: find.byType(RichText),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await tap(compose('τίς'));
      await checkDetails(tester, find.textContaining('added by a program, doubtful'));
      expect(find.textContaining(compose('τις')), findsOneWidget);
      if (size == phone) {
        await tester.tapAt(const Offset(200, 20));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Added points and accents').last);
      await tester.pumpAndSettle();
      expect(_shown(tester), ['λογος, ην τις εκει', 'ζωη ην']);
      expect(shelf.showPoints, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a text with accents is not offered any', (tester) async {
    await show(tester, await shelfWith([greek()]), desktop);
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    expect(find.textContaining('that this text leaves out'), findsNothing);
    expect(find.text('Case endings'), findsNothing);
  });

  for (final size in [phone, desktop]) {
    testWidgets('Arabic case endings can be hidden in text and word views ($size)', (tester) async {
      final storage = MemoryStorage();
      final arabic = importMacula([
        head,
        'JHN 1:1!1\tكِتَابٌ\t \tكِتَاب\t\t\tbook',
        'JHN 1:1!2\tكَبِيرٌ\t \tكَبِير\t\t\tgreat',
      ], info('ar-vocal', 'ar', 'bible'));
      final shelf = await shelfWith([arabic], storage: storage);
      await show(tester, shelf, size);
      await tester.tap(find.text('Title of ar-vocal'));
      await tester.pumpAndSettle();

      expect(_shown(tester), ['كِتَابٌ كَبِيرٌ']);
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      expect(find.text('Case endings'), findsOneWidget);
      await tester.tap(find.text('Case endings').last);
      await tester.pumpAndSettle();

      expect(shelf.showCaseEndings, isFalse);
      expect(_shown(tester), ['كِتَاب كَبِير']);

      // Word-by-word view strips case endings from both Arabic and transliteration.
      await tester.tap(find.byTooltip('Reading view'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Word by word').last);
      await tester.pumpAndSettle();
      expect(interlinearRects(tester, 'كِتَاب'), hasLength(1));
      expect(interlinearRects(tester, 'kitāb'), hasLength(1));
      expect(interlinearRects(tester, 'كِتَابٌ'), isEmpty);

      // Re-enabling restores them.
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Case endings').last);
      await tester.pumpAndSettle();
      expect(shelf.showCaseEndings, isTrue);
      expect(interlinearRects(tester, 'كِتَابٌ'), hasLength(1));
      expect(interlinearRects(tester, 'kitābun'), hasLength(1));

      // Setting persists across reload.
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Case endings').last);
      await tester.pumpAndSettle();
      final reloaded = await shelfWith(const [], storage: storage);
      expect(reloaded.showCaseEndings, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('export page shows Case endings only for Arabic texts', (tester) async {
    final arabic = importMacula([
      head,
      'JHN 1:1!1\tكِتَابٌ\t \tكِتَاب\t\t\tbook',
    ], info('ar-vocal', 'ar', 'bible'));
    final persian = importMacula([
      head,
      'JHN 1:1!1\tکِتابِ\t \tکِتاب\t\t\tbook',
    ], info('fa-vocal', 'fa', 'bible'));
    final shelf = await shelfWith([arabic, persian, greek()]);
    await show(tester, shelf, desktop);

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(builder: (_) => ExportPage(shelf.packs[0])));
    await tester.pumpAndSettle();
    expect(find.text('Case endings'), findsOneWidget);

    nav.pop();
    await tester.pumpAndSettle();

    nav.push(MaterialPageRoute<void>(builder: (_) => ExportPage(shelf.packs[1])));
    await tester.pumpAndSettle();
    expect(find.text('Case endings'), findsNothing);

    nav.pop();
    await tester.pumpAndSettle();

    nav.push(MaterialPageRoute<void>(builder: (_) => ExportPage(shelf.packs[2])));
    await tester.pumpAndSettle();
    expect(find.text('Case endings'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing vowel data leaves the word pane uncluttered', (tester) async {
    final text = PackBuilder(info('unmarked', 'ar', 'plain'))
      ..passage('1.5')
      ..token('كتاب')
      ..layer(markedLayer, ['كتاب'])
      ..layer(marksLayer, ['?']);
    await show(tester, await shelfWith([ImportResult(text)]), desktop, route: '/read/unmarked/1.5');
    await tapWord(tester, 'كتاب');
    expect(find.byTooltip('Copy word'), findsOneWidget);
    expect(find.textContaining('never seen with points'), findsNothing);
    expect(find.textContaining('Vowel marks via'), findsNothing);
    expect(find.textContaining('Review next vocalization'), findsNothing);
  });

  testWidgets('one choice serves all doubtful places with the word', (tester) async {
    final b =
        PackBuilder(
            PackInfo(
              id: 'he-many',
              title: 'Title of he-many',
              language: 'he',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'test',
              source: 'test',
              references: 'bible',
              notes: const ['A program added the vowel points or accents: test'],
            ),
          )
          ..passage('JHN 1:1')
          ..token('דבר')
          ..passage('JHN 1:2')
          ..token('דבר')
          ..passage('JHN 1:3')
          ..token('דבר');
    final noun = compose('דָּבָר'), other = compose('דֶּבֶר');
    b
      ..layer(markedLayer, [noun, noun, noun])
      ..layer(marksLayer, ['55 $other:40', '60 $other:35', '70 $other:0']);
    final shelf = await shelfWith([ImportResult(b)]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of he-many'));
    await tester.pumpAndSettle();
    await tester.tapOnText(
      find.textRange.ofSubstring(
        noun,
        descendentOf: find.descendant(
          of: find.byType(PassageText).first,
          matching: find.byType(RichText),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Read it like this'), findsNothing);
    await tester.tap(find.text(other));
    await tester.pumpAndSettle();
    expect(_shown(tester), [other, noun, noun]);

    // Review is only exposed when explicitly editing.
    expect(find.textContaining('Review next vocalization'), findsNothing);
    await tapVisible(tester, find.byTooltip('Editing tools'));
    await tapVisible(tester, find.byTooltip(RegExp('automatic vowel or accent score below 90%')));
    expect(find.textContaining('Next match · '), findsOneWidget);
    expect(_shown(tester), [other, noun, noun]);
    await tapVisible(tester, find.text('Close'));
    await tester.tap(find.text('Review next vocalization (2)'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await checkDetails(tester, find.textContaining('doubtful (60 %)'));
    await tapVisible(tester, find.byTooltip('Editing tools'));
    await tester.tap(find.text('Review next vocalization (1)'));
    await tester.pumpAndSettle();
    await checkDetails(tester, find.textContaining('doubtful (70 %)'));
    await tapVisible(tester, find.byTooltip('Editing tools'));
    await tester.tap(find.text('Review next vocalization (1)'));
    await tester.pumpAndSettle();
    await checkDetails(tester, find.textContaining('doubtful (60 %)'));
    await tester.tapOnText(
      find.textRange.ofSubstring(
        other,
        descendentOf: find.descendant(
          of: find.byType(PassageText).first,
          matching: find.byType(RichText),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Read it like this at 2 more doubtful places'));
    await tester.pumpAndSettle();
    expect(_shown(tester), [other, other, other]);
    expect(find.textContaining('Read it like this'), findsNothing);

    await tapVisible(tester, find.byTooltip('Editing tools'));
    expect(find.textContaining('Review next vocalization'), findsNothing);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();

    // The way back.
    await tapVisible(tester, find.text(noun));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read it like this at the 2 other places that you changed'));
    await tester.pumpAndSettle();
    expect(_shown(tester), [noun, noun, noun]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hiding Arabic case endings merges case-only readings and clears doubt', (
    tester,
  ) async {
    final b =
        PackBuilder(
            PackInfo(
              id: 'ar-doubt',
              title: 'Title of ar-doubt',
              language: 'ar',
              licence: Licence.parse('CC0-1.0'),
              attribution: 'test',
              source: 'test',
              references: 'bible',
              notes: const ['A program added the vowel points or accents: test'],
            ),
          )
          ..passage('JHN 1:1')
          ..token('كتاب');
    b
      ..layer(markedLayer, [compose('كِتَابٌ')])
      ..layer(marksLayer, [
        '55 ${compose('كِتَابٍ')}:40 ${compose('كُتُبٌ')}:5 ${compose('كَتَّابٌ')}:0',
      ]);
    final shelf = await shelfWith([ImportResult(b)]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of ar-doubt'));
    await tester.pumpAndSettle();

    final grey = Theme.of(tester.element(find.byType(PassageText).first)).colorScheme;
    // With case endings on, the word is doubtful (55 %) and grey.
    expect(_styled(tester, find.byType(PassageText).first, grey.onSurfaceVariant), [
      compose('كِتَابٌ'),
    ]);

    await tester.tapOnText(
      find.textRange.ofSubstring(
        compose('كِتَابٌ'),
        descendentOf: find.descendant(
          of: find.byType(PassageText).first,
          matching: find.byType(RichText),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await checkDetails(tester, find.text('Points and accents added by a program, doubtful (55 %)'));
    expect(find.text(compose('كِتَابٍ')), findsOneWidget);
    expect(find.text(compose('كُتُبٌ')), findsOneWidget);
    expect(find.text(compose('كَتَّابٌ')), findsOneWidget);
    expect(find.text('by the model'), findsOneWidget);

    // Another reading is a tap away, and so is the way back.
    await tester.tap(find.text(compose('كَتَّابٌ')));
    await tester.pumpAndSettle();
    expect(find.text('You chose this reading'), findsOneWidget);
    expect(_shown(tester), [compose('كَتَّابٌ')]);
    expect(_styled(tester, find.byType(PassageText).first, grey.onSurfaceVariant), isEmpty);
    expect(AddedMarks.of(await shelf.open('ar-doubt'), 0)!.chosen, isTrue);
    await tester.tap(find.text(compose('كِتَابٌ')));
    await tester.pumpAndSettle();
    expect(_shown(tester), [compose('كِتَابٌ')]);
    await shelf.add(b.build());
    await tester.pumpAndSettle();

    // Hide case endings: كِتَابٌ (55 %) + كِتَابٍ (40 %) merge to 95 %, no longer doubtful.
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Case endings'));
    await tester.pumpAndSettle();
    expect(_styled(tester, find.byType(PassageText).first, grey.onSurfaceVariant), isEmpty);
    await checkDetails(tester, find.text('Points and accents added by a program (95 %)'));
    expect(find.text(compose('كِتَابٍ')), findsNothing);
    expect(find.text(compose('كُتُب')), findsOneWidget);
    expect(find.text('5 %'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// The words in [color].
List<String> _styled(WidgetTester tester, Finder text, Color color) {
  final words = <String>[];
  tester
      .widget<RichText>(find.descendant(of: text, matching: find.byType(RichText)))
      .text
      .visitChildren((span) {
        if (span is TextSpan && span.text != null && span.style?.color == color) {
          words.add(compose(span.text!));
        }
        return true;
      });
  return words;
}

List<String> _shown(WidgetTester tester) => [
  for (final w in tester.widgetList<RichText>(
    find.descendant(of: find.byType(PassageText), matching: find.byType(RichText)),
  ))
    compose(w.text.toPlainText()),
];
