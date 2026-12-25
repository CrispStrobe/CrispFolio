import 'dart:io';

import 'package:crispfolio/data/arabic_letters.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/search_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _verse = 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ';

ImportResult _arabic() =>
    importPlain('ذهب الولد إلى المدرسة\n\n$_verse', info('ar', 'ar', 'plain'));

void main() {
  final list = File('../packages/folio_tools/lib/arabic_words.xz').readAsBytesSync();
  final reader = LatinToArabic.read(list);

  Future<Shelf> shelf(List<ImportResult> texts, {Storage? storage}) =>
      shelfWith(texts, storage: storage, arabicReader: () async => reader);

  Future<void> type(WidgetTester tester, String text) async {
    for (var i = 1; i <= text.length; i++) {
      final field = tester.widget<TextField>(find.byType(TextField)).controller!;
      final value = '${field.text}${text[i - 1]}';
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: value,
          selection: TextSelection.collapsed(offset: value.length),
        ),
      );
      await tester.pump();
    }
  }

  String written(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  testWidgets('Arabic is typed in Latin letters when an Arabic text is searched', (tester) async {
    final s = await shelf([_arabic()]);
    await show(tester, s, phone);
    final pack = await s.open('ar');
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => SearchPage(pack: pack)))
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text('Arabic in Latin letters'), findsNothing);
    await tester.showKeyboard(find.byType(TextField));

    await type(tester, 'kitab');
    expect(find.widgetWithText(ActionChip, 'كتاب'), findsOneWidget);
    await type(tester, ' ');
    expect(written(tester), 'كتاب ');
    // What was typed can be had back, and changed once more.
    await tester.tap(find.widgetWithText(ActionChip, 'kitab'));
    await tester.pump();
    expect(written(tester), 'kitab ');
    await tester.tap(find.widgetWithText(ActionChip, 'كتاب'));
    await tester.pump();
    expect(written(tester), 'كتاب ');

    // The article joins the word.
    await type(tester, 'el walad ');
    expect(written(tester), 'كتاب الولد ');

    // Operators stay, and the last word needs no space.
    await type(tester, 'OR madrasa');
    expect(written(tester), 'كتاب الولد OR madrasa');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(written(tester), 'كتاب الولد OR مدرسة');
    expect(tester.takeException(), isNull);
  });

  testWidgets('among texts in several languages the reader decides', (tester) async {
    final storage = MemoryStorage();
    final s = await shelf([_arabic(), greek()], storage: storage);
    await show(tester, s, phone);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byType(TextField));
    await type(tester, 'kitab ');
    expect(written(tester), 'kitab ');
    // The switch is in the menu of the screen keyboard, not in a row of its own.
    expect(find.text('Arabic in Latin letters'), findsNothing);
    await tester.tap(find.byTooltip('Screen keyboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Choose a keyboard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arabic in Latin letters'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.keyboard), findsOneWidget);
    await tester.showKeyboard(find.byType(TextField));
    await type(tester, 'kitab ');
    expect(written(tester), 'kitab كتاب ');
    expect((await shelf(const [], storage: storage)).typesArabic, isTrue);
  });

  testWidgets('without Arabic texts nothing is offered', (tester) async {
    await show(tester, await shelf([greek()]), phone);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Arabic in Latin letters'), findsNothing);
  });

  testWidgets('Arabic can be read with vowel signs or metre from the font', (tester) async {
    final storage = MemoryStorage();
    final s = await shelf([_arabic()], storage: storage);
    await show(tester, s, desktop);
    await tester.tap(find.text('Title of ar'));
    await tester.pumpAndSettle();
    Set<String?> families([String words = 'الولد']) => {
      for (final text in tester.widgetList<RichText>(find.byType(RichText)))
        if (text.text.toPlainText().contains(words)) text.text.style?.fontFamily,
    };
    expect(families(), {'Scheherazade New'});

    Future<void> toggleOption(String label) async {
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await tester.runAsync(ArabicLetters.vowels.load);
    await toggleOption('Vowel signs by the font');
    expect(families(), {'Tashkeel Kitab'});
    await toggleOption('Case endings');
    expect(s.showCaseEndings, isFalse);
    await toggleOption('Case endings');

    await tester.runAsync(ArabicLetters.metre.load);
    await toggleOption('Metre');
    // Prose is no broken verse.
    expect(families(), {'Scheherazade New'});
    expect(families(_verse), {'Poetry Kitab'});
    expect((await shelf(const [], storage: storage)).arabicLetters, ArabicLetters.metre);
    await toggleOption('Metre');
    expect(families(_verse), {'Scheherazade New'});
    expect(tester.takeException(), isNull);
  });

  testWidgets('Greek is not offered Arabic letters', (tester) async {
    await show(tester, await shelf([greek()]), desktop);
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    expect(find.text('Vowel signs by the font'), findsNothing);
  });

  testWidgets('clearing search field after typing Latin Arabic does not throw', (tester) async {
    final s = await shelf([_arabic()]);
    await show(tester, s, phone);
    final pack = await s.open('ar');
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => SearchPage(pack: pack)))
        .ignore();
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byType(TextField));

    await type(tester, 'kitab mar7aba');
    expect(find.widgetWithText(ActionChip, 'مرحبا'), findsOneWidget);

    // Select all and delete — previously threw RangeError in startsWith(last.text, last.start).
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(text: '', selection: TextSelection.collapsed(offset: 0)),
    );
    await tester.pump();
    expect(written(tester), '');
    expect(find.widgetWithText(ActionChip, 'مرحبا'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Poetry Kitab keeps case endings even when Case endings is off', (tester) async {
    final s = await shelf([_arabic()]);
    await show(tester, s, desktop);
    await tester.tap(find.text('Title of ar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Case endings').last);
    await tester.pumpAndSettle();
    expect(s.showCaseEndings, isFalse);

    await tester.runAsync(ArabicLetters.metre.load);
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Metre').last);
    await tester.pumpAndSettle();
    // Vocalised verse keeps its final case vowels so Poetry Kitab scans the metre.
    expect(find.textContaining(_verse, findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
