import 'package:crispfolio/data/arabic_letters.dart';
import 'package:crispfolio/data/bible_editions.dart';
import 'package:crispfolio/data/mark.dart';
import 'package:crispfolio/pages/import_page.dart';
import 'package:crispfolio/pages/meaning_page.dart';
import 'package:crispfolio/pages/search_page.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:crispfolio/parts/quran_audio.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

/// The chapters and verses of the Quran, one word for each verse.
ImportResult quran({bool translation = false, bool analyzed = false}) {
  final builder = PackBuilder(
    translation ? info('quran-en', 'en', 'plain') : info('quran', 'ar', 'plain'),
  );
  for (final s in suras) {
    for (var v = 1; v <= s.verses; v++) {
      builder
        ..passage('${s.number}.$v')
        ..token(
          translation ? 'translation-${s.number}-$v' : 'كلمة',
          layers: analyzed && v == 1 && s.number <= 2
              ? {'root': 'كلم', 'lemma': s.number == 1 ? 'كَلِمَة' : 'كَلَّمَ'}
              : const {},
        );
    }
  }
  return ImportResult(builder);
}

void main() {
  testWidgets('Arabic Quran keeps edition marks despite prose preferences', (tester) async {
    final shelf = await shelfWith([quran()]);
    shelf.arabicLetters = ArabicLetters.vowels;
    shelf.showCaseEndings = false;
    await show(tester, shelf, desktop, route: '/read/quran/2.255');
    final passage = tester.widget<PassageText>(find.byType(PassageText).first);
    expect(passage.style.fontFamily, ArabicLetters.plain.family);
    expect(passage.caseEndings, isTrue);
    expect(shelf.arabicLetters, ArabicLetters.vowels);
  });

  test('recitation follows the exact ayah and stops at sura boundaries', () {
    final pack = Pack.open(quran().pack.build());
    expect(Reciter.husary.audio('2.255').path, '/data/Husary_128kbps/002255.mp3');
    expect(() => Reciter.alafasy.audio('2.287'), throwsArgumentError);
    expect(nextRecitation(pack, 5, repeat: false), 6);
    expect(nextRecitation(pack, 6, repeat: false), isNull);
    expect(nextRecitation(pack, 6, repeat: true), 6);
    expect(nextRecitation(pack, pack.passageCount - 1, repeat: false), isNull);
  });

  testWidgets('range study searches the full selection by meaning', (tester) async {
    final shelf = await shelfWith([greek()]);
    await show(tester, shelf, desktop, route: '/read/gnt/JHN.1.1-JHN.1.3');
    await selectStudyTask(tester, 'Related passages');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search by meaning'));
    await tester.pumpAndSettle();
    final selected = tester.widget<PassageText>(
      find.descendant(of: find.byType(MeaningPage), matching: find.byType(PassageText)).first,
    );
    expect(selected.from, selected.pack.start(0));
    expect(selected.to, selected.pack.end(2));
    expect(tester.takeException(), isNull);
  });

  test('private Quran editions stay out of store offers', () async {
    final shelf = await shelfWith([], forStore: true);
    final offers = availableQuranEditions(shelf, info('quran', 'ar', 'plain'));
    expect(offers.map((e) => e.info().id), contains('pickthall'));
    expect(offers.where((e) => localQuranSource(e.info().id) != null), isEmpty);
  });

  testWidgets('column and verse menus search all other Quran editions offline', (tester) async {
    final shelf = await shelfWith([quran()]);
    await show(tester, shelf, desktop, route: '/read/quran/2.255');
    Future<void> checkSearch() async {
      await tapVisible(tester, find.text('Find editions (${quranEditions.length - 1})'));
      final dialog = find.byType(AlertDialog);
      await tester.enterText(
        find.descendant(of: dialog, matching: find.byType(TextField)),
        'palmer',
      );
      await tester.pumpAndSettle();
      expect(find.descendant(of: dialog, matching: find.text('The Koran')), findsOneWidget);
      await tester.enterText(
        find.descendant(of: dialog, matching: find.byType(TextField)),
        'saeed sato',
      );
      await tester.pumpAndSettle();
      expect(find.descendant(of: dialog, matching: find.text('クルアーン')), findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.byIcon(Icons.file_open_outlined)),
        findsOneWidget,
      );
      expect(shelf.has('quran-ja-saeedsato'), isFalse);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(shelf.has('quran-en-palmer'), isFalse);
    }

    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await checkSearch();
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    await checkSearch();
  });

  testWidgets('translation study inspects supplied Arabic and offers predictions separately', (
    tester,
  ) async {
    final shelf = await shelfWith([quran(translation: true), quran(analyzed: true)]);
    await show(tester, shelf, desktop, route: '/read/quran-en/2.1');
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    await selectStudyTask(tester, 'Words');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inspect words in another edition'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Inspect words in Title of quran'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Root · كلم'), findsOneWidget);
    expect(shelf.installedModels, isEmpty);
    await tester.tap(find.textContaining('Download CrispNLP v3'));
    await tester.pumpAndSettle();
    expect(find.textContaining('nlp-ar-v3'), findsNothing);
    final details = find.byTooltip('Syntax');
    await tester.ensureVisible(details);
    await tester.tap(details);
    await tester.pumpAndSettle();
    expect(find.textContaining('nlp-ar-v3'), findsOneWidget);
    expect(find.textContaining('UTF-8'), findsOneWidget);
    await tester.tap(find.text('Close').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Root · كلم'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Words offers morphology for the current ayah without selecting a word', (
    tester,
  ) async {
    final shelf = await shelfWith([quran(translation: true)]);
    await show(tester, shelf, desktop, route: '/read/quran-en/2.255');
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    await selectStudyTask(tester, 'Words');
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Import Quran morphology'));
    final page = tester.widget<ImportPage>(find.byType(ImportPage));
    expect(page.ayah, '2.255');
    expect(page.parallel, 'quran-en');
  });

  testWidgets('translation offers local morphology for the current ayah on a phone', (
    tester,
  ) async {
    final shelf = await shelfWith([quran(translation: true)]);
    await show(tester, shelf, phone, route: '/read/quran-en/2.255');
    await tapWord(tester, 'translation-2-255');
    final button = find.text('Import Quran morphology');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    final page = tester.widget<ImportPage>(find.byType(ImportPage));
    expect(page.ayah, '2.255');
    expect(page.parallel, 'quran-en');
    expect(page.format, 'qac');
    expect(tester.takeException(), isNull);
  });

  testWidgets('range study resumes the inspected verse and keeps personal notes private', (
    tester,
  ) async {
    final shelf = await shelfWith([greek()]);
    final pack = await shelf.open('gnt');
    await shelf.setMark(Mark.at(pack, 1, 'My private reading'));
    await shelf.setMark(Mark.at(pack, 4, 'Outside the range'));
    await show(tester, shelf, desktop, route: '/read/gnt/JHN.1.1-JHN.1.3');
    await selectStudyTask(tester, 'Notes');
    await tester.pumpAndSettle();
    expect(find.text('My private reading'), findsOneWidget);
    expect(find.text('Outside the range'), findsNothing);
    final detail = tester.widget<DetailView>(find.byType(DetailView)).detail;
    final document = studyMarkdown(
      detail: detail,
      packs: shelf.packs,
      heading: 'John',
      quotation: pack.passageText(0),
      editions: [],
      notes: [],
      links: [],
    );
    expect(document, isNot(contains('My private reading')));
    expect(document, isNot(contains('N-DSF')));
    final table = studyMarkdown(
      detail: detail,
      packs: shelf.packs,
      heading: 'John',
      quotation: pack.passageText(0),
      editions: [],
      notes: [],
      links: [],
      includeWords: true,
    );
    expect(table, contains('N-DSF'));
    expect(table, contains('JHN.1.3 · 1'));
    expect(table, isNot(contains('JHN.1.4')));
    expect(table, isNot(contains('My private reading')));
    await selectStudyTask(tester, 'Words');
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(DetailView), matching: find.byTooltip('Next passage')),
    );
    await tester.pumpAndSettle();
    final second = find.widgetWithText(ListTile, 'λόγος');
    await tester.tap(second);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to passage'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Study current passage · Words'), findsOneWidget);
    expect(second, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('build word search combines exact lemma and parsing in the current book', (
    tester,
  ) async {
    final shelf = await shelfWith([greek()]);
    await show(tester, shelf, desktop, route: '/read/gnt/JHN.1.1');
    await tapWord(tester, 'ἀρχῇ');
    final build = find.byTooltip('Build word search');
    await tester.ensureVisible(build);
    await tester.pumpAndSettle();
    await tester.tap(build);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Parsing ·'));
    await tester.pumpAndSettle();
    expect(find.text('lemma=ἀρχή&morph:N-DSF'), findsOneWidget);
    await tester.tap(find.text('Match on one token'));
    await tester.pumpAndSettle();
    expect(find.text('lemma=ἀρχή morph:N-DSF'), findsOneWidget);
    await tester.tap(find.text('Match on one token'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    expect(find.textContaining('Found in 1 passage'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('word search restricts a supplied root to the current sura', (tester) async {
    final shelf = await shelfWith([quran(analyzed: true)]);
    await show(tester, shelf, desktop, route: '/read/quran/1.1');
    await tapWord(tester, 'كلمة');
    final build = find.byTooltip('Build word search');
    await tester.ensureVisible(build);
    await tester.pumpAndSettle();
    await tester.tap(build);
    await tester.pumpAndSettle();
    for (final label in ['Root · كلم', 'Lemma · كَلِمَة', 'Only in 1 Al-Faatiha', 'Search']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('Found in 1 passage'), findsOneWidget);
    await choose(tester, 'Parts of the text', 'The whole text');
    expect(find.textContaining('Found in 2 passages'), findsOneWidget);
  });

  testWidgets('tafsir chapter search and source preferences work without a verse selection', (
    tester,
  ) async {
    ImportResult commentary(String id, String language, String text) => importTafsir(
      '[{"ref":"1:1-3","text":"$text"},{"ref":"2:1","text":"Second sura"}]',
      info(id, language, 'plain'),
    );
    final shelf = await shelfWith([
      quran(),
      commentary('first', 'ar', 'Opening note'),
      commentary('second', 'en', 'Other note'),
    ]);
    await show(tester, shelf, desktop, route: '/read/quran/1.2');
    await tester.ensureVisible(find.text('Browse chapter notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse chapter notes'));
    await tester.pumpAndSettle();
    expect(find.text('Opening note'), findsOneWidget);
    expect(find.text('Second sura'), findsNothing);
    await tester.enterText(find.byType(TextField).first, '1:4');
    await tester.pumpAndSettle();
    expect(find.text('No matching notes.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '1:2');
    await tester.pumpAndSettle();
    expect(find.text('Opening note'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'other');
    await tester.pumpAndSettle();
    expect(find.text('Opening note'), findsNothing);
    expect(find.text('Other note'), findsOneWidget);
    await tester.tap(find.byTooltip('Prefer in study pane'));
    await tester.pumpAndSettle();
    expect(shelf.preferredSources, {'second'});
    await tester.enterText(find.byType(TextField).first, '');
    await tester.tap(find.byTooltip('Next chapter'));
    await tester.pumpAndSettle();
    expect(find.text('Second sura'), findsNWidgets(2));
    await tester.tap(find.text('All sources'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title of first').last);
    await tester.pumpAndSettle();
    expect(find.text('Second sura'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous chapter'));
    await tester.pumpAndSettle();
    expect(find.text('Opening note'), findsOneWidget);
    expect(find.text('Other note'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    await selectStudyTask(tester, 'Notes');
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Title of second')).dy,
      lessThan(tester.getTopLeft(find.text('Title of first')).dy),
    );
    await tester.tap(find.text('Title of second'));
    await tester.pumpAndSettle();
    expect(find.text('Other note'), findsOneWidget);
    expect(find.text('Opening note'), findsNothing);
    expect(find.text('Export passage study (Markdown)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shared tafsir links restrict the study to the selected source', (tester) async {
    final shelf = await shelfWith([
      quran(),
      for (final id in ['named', 'other'])
        importTafsir('[{"ref":"1:1-3","text":"$id note"}]', info(id, 'en', 'plain')),
    ]);
    await show(tester, shelf, desktop, route: '/read/quran,named/1.2');
    await tester.pumpAndSettle();
    expect(find.text('named note'), findsOneWidget);
    expect(find.text('other note'), findsNothing);
    expect(find.text('Title of other'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('study refreshes after an edition is added and removed', (tester) async {
    final shelf = await shelfWith([greek()]);
    await show(tester, shelf, desktop, route: '/read/gnt/JHN.1.1');
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    await selectStudyTask(tester, 'Compare');
    await tester.pumpAndSettle();
    expect(find.text('No other installed edition covers this passage.'), findsOneWidget);
    await tester.tap(find.text('Find editions'));
    await tester.pumpAndSettle();
    expect(find.text('Bible'), findsOneWidget);
    await shelf.add(latin().pack.build());
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Inspect words in Title of vulgate'), findsOneWidget);
    final beside = find.descendant(
      of: find.byType(DetailView),
      matching: find.byTooltip('Side by side'),
    );
    await tester.ensureVisible(beside);
    await tester.pumpAndSettle();
    await tester.tap(beside);
    await tester.pumpAndSettle();
    expect(find.textContaining('principio', findRichText: true), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await shelf.remove('vulgate');
    await tester.pumpAndSettle();
    expect(find.text('No other installed edition covers this passage.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic root and lemma links retain separate evidence and scope', (tester) async {
    final shelf = await shelfWith([quran(analyzed: true)]);
    await show(tester, shelf, desktop, route: '/read/quran/1.1');
    await tapWord(tester, 'كلمة');
    Future<void> tap(String label) async {
      final button = find.text(label);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await tap('Root concordance · كلم');
    expect(find.text('2 of 2 occurrences'), findsOneWidget);
    await choose(tester, 'Occurrences by section', '2 Al-Baqara · 1');
    expect(find.textContaining('2.1 · #1'), findsOneWidget);
    expect(find.textContaining('1.1 · #1'), findsNothing);
    await tap('Al-Faatiha');
    expect(find.text('1 of 2 occurrences'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap('Lemma concordance · كَلِمَة');
    expect(find.text('1 of 1 occurrences'), findsOneWidget);
    expect(find.textContaining('1.1 · #1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('study compares the current ayah without selecting it', (tester) async {
    final shelf = await shelfWith([quran(), quran(translation: true)]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of quran'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    expect(find.text('translation-1-1'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Words'), findsNothing);
    await selectStudyTask(tester, 'Compare');
    await tester.pumpAndSettle();
    expect(find.byTooltip('Search in Title of quran-en'), findsOneWidget);
    int passage() => tester.widget<DetailView>(find.byType(DetailView)).detail.passage;
    Future<void> scroll() async {
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -420));
      await tester.pumpAndSettle();
    }

    await scroll();
    final selected = passage();
    expect(selected, greaterThan(0));
    expect(find.byTooltip('Study current passage · Compare'), findsOneWidget);
    await tester.tap(find.text('Pin passage'));
    await tester.pumpAndSettle();
    await scroll();
    expect(passage(), selected);
    await tester.tap(find.text('Follow reading'));
    await tester.pumpAndSettle();
    expect(passage(), greaterThan(selected));
    expect(find.byTooltip('Study current passage · Compare'), findsOneWidget);
    await tester.tap(find.byTooltip('Search in Title of quran-en'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(shelf.recentTexts, ['quran']);
  });

  testWidgets('phone study switches from notes to word analysis', (tester) async {
    await show(tester, await shelfWith([greek()]), phone, route: '/read/gnt/JHN.1.1');
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    await selectStudyTask(tester, 'Notes');
    await tester.pumpAndSettle();
    expect(find.text('No notes for this passage.'), findsOneWidget);
    await selectStudyTask(tester, 'Words');
    await tester.pumpAndSettle();
    expect(find.textContaining('N-DSF'), findsWidgets);
    final word = find.widgetWithText(ListTile, 'ἀρχῇ');
    await tester.ensureVisible(word);
    await tester.pumpAndSettle();
    await tester.tap(word);
    await tester.pumpAndSettle();
    final back = find.text('Back to passage');
    await tester.ensureVisible(back);
    await tester.pumpAndSettle();
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Study current passage · Words'), findsOneWidget);
    expect(find.text('No notes for this passage.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final size in [phone, desktop]) {
    testWidgets('the Quran by chapter, by revelation and by juz ($size)', (tester) async {
      await show(tester, await shelfWith([quran()]), size);
      await tester.tap(find.text('Title of quran'));
      await tester.pumpAndSettle();
      // Chapters have a title, although the text comes without.
      expect(find.text('1 Al-Faatiha · الفاتحة'), findsOneWidget);
      Future<void> places(String here) async {
        await tester.tap(find.text(here));
        await tester.pumpAndSettle();
      }

      await places('Al-Faatiha 1.1');
      expect(find.text('Al-Faatiha'), findsOneWidget);
      await tester.tap(find.text('Revelation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Al-Alaq (96)'));
      await tester.pumpAndSettle();
      expect(find.text('Al-Alaq 96.1'), findsOneWidget);

      await places('Al-Alaq 96.1');
      await tester.tap(find.text('Juz'));
      await tester.pumpAndSettle();
      final second = find.text('Begins at Al-Baqara 2.142');
      await tester.ensureVisible(second);
      await tester.tap(second);
      await tester.pumpAndSettle();
      expect(find.text('Al-Baqara 2.142'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.format_list_numbered).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '٢');
      await tester.pumpAndSettle();
      expect(find.text('Al-Faatiha'), findsNothing);
      await tester.tap(find.byTooltip('Choose an ayah'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, '4'));
      await tester.pumpAndSettle();
      expect(find.text('Al-Baqara 2.4'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
