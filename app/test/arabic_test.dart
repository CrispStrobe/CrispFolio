import 'dart:io';

import 'package:crispfolio/data/arabic_letters.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/pages/search_page.dart';
import 'package:crispfolio/parts/arabic_dictionary.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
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

  testWidgets('filtering by compact dictionary opens the matching library section', (tester) async {
    await show(tester, await shelf([]), desktop);
    await tester.enterText(find.byType(TextField).first, 'ChainBank');
    await tester.pumpAndSettle();
    expect(find.text('Dictionaries and notes'), findsOneWidget);
    expect(find.textContaining('Arabic ChainBank 1.3'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'unrelatedterm');
    await tester.pumpAndSettle();
    expect(find.byType(ArabicDictionaryDownloads), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Lane refreshes while the selected word stays open', (tester) async {
    final s = await shelf([importPlain('الرحمن', info('mercy', 'ar', 'plain'))]);
    final pack = await s.open('mercy');
    await show(tester, s, desktop);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: DetailView(detail: Detail.word(pack, 0), onSearch: (_) {}),
            ),
          ),
        );
    await tester.pumpAndSettle();
    for (final version in ['first', 'revised']) {
      final lane = await importLane(
        Stream.value(
          '<div2 type="root"><head><foreign>رحم</foreign></head>'
          '<entryFree><form><orth>الرَّحْمٰنُ</orth></form>[thus generally written] $version</entryFree></div2>',
        ),
        info('lane-ar', 'ar', 'lexicon'),
      );
      await s.add(lane.pack.build());
      await tester.pumpAndSettle();
      final article = find.textContaining('[thus generally written] $version', findRichText: true);
      expect(article, findsOneWidget);
      expect(
        find.textContaining('\u2069 [thus generally written] $version', findRichText: true),
        findsOneWidget,
      );
    }
    expect(find.textContaining('[thus generally written] first', findRichText: true), findsNothing);
    // Offline concordance should not start a library scan on the first tap.
    expect(find.byType(ArabicDictionary), findsNothing);
    await tapVisible(tester, find.text('Arabic dictionaries and examples'));
    expect(find.byType(ArabicDictionary), findsOneWidget);
    expect(find.text('Manage Arabic downloads'), findsOneWidget);
    await tapVisible(tester, find.text('Arabic dictionaries and examples'));
    expect(find.byType(ArabicDictionary), findsNothing);
    expect(find.text('Possible root'), findsNothing);
    expect(find.text('Translate'), findsNothing);
    await tapVisible(tester, find.byTooltip('Customize study pane'));
    await tapVisible(tester, find.byTooltip('Move down').first);
    await tapVisible(tester, find.byType(DropdownButton<String>).at(1));
    await tapVisible(tester, find.text('Hidden').last);
    await tapVisible(tester, find.text('Save'));
    expect(s.studyLayouts['word']!.keys.first, 'word');
    expect(s.studyLayouts['word']!['arabic-dictionaries'], 'closed');
    expect(s.studyLayouts['word']!['articles'], 'hidden');
    expect(find.textContaining('[thus generally written]', findRichText: true), findsNothing);
    await tapVisible(tester, find.byTooltip('Customize study pane'));
    await tapVisible(tester, find.text('Reset'));
    expect(find.textContaining('[thus generally written]', findRichText: true), findsOneWidget);
  });

  testWidgets('Arabic Word Study shows dictionary relations and parallel concordance', (
    tester,
  ) async {
    final original = ImportResult(
      PackBuilder(info('prophecy', 'ar', 'plain'))
        ..passage('1.1')
        ..token('النبوة', after: ' ', layers: {'lemma': 'النب', 'guess': 'yes'})
        ..token('حق', after: '.')
        ..passage('2.1')
        ..token('النب', after: '.', layers: {'lemma': 'النب'}),
    );
    final parallel = ImportResult(
      PackBuilder(info('prophecy-en', 'en', 'plain'))
        ..passage('1.1')
        ..token('Prophethood', after: ' ', layers: {linkLayer('prophecy'): '1?'})
        ..token('is', after: ' ')
        ..token('true', after: '.'),
    );
    final chainbank = importArabicChainBank(
      'PAR_LEMMA_AR,PAR_POS,ROOT,LEMMA_Ar,POS,GLOSS\n'
      'ن.ب.و,root,n.b.w,نُبُوَّة,noun,prophethood\n'
      'نُبُوَّة,noun,n.b.w,نَبِيّ,noun,prophet\n',
      info('arabic-chainbank', 'ar', 'lexicon'),
    );
    final lisan = importLisanOpenIti([
      '### \$ نبأ: النبأ: الخبر',
    ], info('lisan-ar', 'ar', 'lexicon'));
    final s = await shelf([original, parallel, chainbank, lisan]);
    final pack = await s.open('prophecy'), other = await s.open('prophecy-en');
    await show(tester, s, desktop);
    String? search;
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: DetailView(
                detail: Detail.word(pack, 0),
                beside: (_) => other,
                onSearch: (q) => search = q,
              ),
            ),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    final study = find.byTooltip('Word study');
    await tapVisible(tester, study);
    final dialog = find.byType(AlertDialog);
    Finder inDialog(Finder finder) => find.descendant(of: dialog, matching: finder);
    expect(inDialog(find.text('1 occurrence in this text')), findsOneWidget);
    expect(inDialog(find.text('Prophethood is true.')), findsOneWidget);
    expect(inDialog(find.text('Aligned words · Prophethood ?')), findsOneWidget);
    expect(inDialog(find.text('ن ب أ')), findsOneWidget);
    expect(inDialog(find.text('ن ب و')), findsOneWidget);
    final entries = inDialog(find.text('Dictionary articles'));
    await tapVisible(tester, entries);
    expect(inDialog(find.textContaining('النبأ: الخبر', findRichText: true)), findsOneWidget);
    final relative = inDialog(find.widgetWithText(ActionChip, 'نَبِيّ'));
    await tapVisible(tester, relative);
    expect(search, '"نَبِيّ"');
  });

  testWidgets('a guessed root cannot promote a Lisān article to a direct match', (tester) async {
    final text = ImportResult(
      PackBuilder(info('hypothesis', 'ar', 'plain'))
        ..passage('1.1')
        ..token('ززززم', after: '.', layers: {'root': 'جهل', 'guess': 'yes'}),
    );
    final lisan = importLisanOpenIti([
      r'### $ جهل: الجهل نقيض العلم',
    ], info('lisan-ar', 'ar', 'lexicon'));
    final s = await shelf([text, lisan]);
    final pack = await s.open('hypothesis');
    await show(tester, s, desktop);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: DetailView(detail: Detail.word(pack, 0), onSearch: (_) {}),
            ),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    final body = find.textContaining('نقيض العلم', findRichText: true);
    expect(body, findsNothing);
    expect(find.text('ج ه ل'), findsNothing);
    await tapVisible(tester, find.text('Possible dictionary matches'));
    expect(body, findsOneWidget);
    expect(find.textContaining('Possible match ·'), findsOneWidget);
    expect(s.studyLayouts, isEmpty);
  });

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
