import 'dart:io';
import 'dart:typed_data';

import 'package:crispfolio/pages/import_page.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:crispfolio/words/words.dart' show ShownInfo;
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

// Supply the original catalogue files as simple.json and en-pickthall.json
// plus Genesis from the Latin USFM archive as genesis.usfm and the built
// bsb.folio.gz via --dart-define=STUDY_FIXTURES=/path/to/files.
// Optionally supply the unmodified morphology v0.4 file as morph.txt.
void main() {
  const folder = String.fromEnvironment('STUDY_FIXTURES');
  if (folder.isEmpty) {
    test('live study packs', () {}, skip: 'Set STUDY_FIXTURES to the local source folder');
    return;
  }
  final morphology = File('$folder/morph.txt');
  testWidgets(
    'local Quran morphology opens all ayahs, with original word addresses',
    (tester) async {
      final shelf = await shelfWith([
        importQuran(
          File('$folder/simple.json').readAsStringSync(),
          catalogue.firstWhere((e) => e.info().id == 'quran').info(),
        ),
      ]);
      final work = CorpusImport(ImportSnapshot(shelf), prefix: 'own-');
      final result = (await tester.runAsync(
        () => compute(work.add, (name: 'reading.txt', bytes: morphology.readAsBytesSync())),
      ))!;
      expect(result.problem, isNull);
      await shelf.add(result.packs.single);
      final pack = await shelf.open('own-reading');
      expect(pack.info.notes.join(), contains('Kais Dukes'));
      expect(pack.info.licence.storeSafe, isFalse);
      expect(authorGroupOf(pack.info), quranAuthor);
      expect(isQuran(pack), isTrue);
      expect(pack.passageCount, 6236);
      expect(pack.tokenCount, 128219);
      final mercy = pack.start(pack.find('1.3').single);
      expect(pack.token(mercy)['location'], '1:3:1:1');
      expect(pack.token(mercy + 1)['location'], '1:3:1:2');
      expect(pack.token(mercy + 1)['root'], 'رحم');
      expect(pack.writtenWord(mercy + 1), (mercy, mercy + 2));
      final t = pack.start(pack.find('112.1').single);
      expect(pack.token(t)['root'], 'قول');
      expect(pack.token(t)['location'], '112:1:1:1');
      expect(pack.token(t)['morph'], contains('Mood=Imp'));
      final found = Query.parse('root:قول&morph:Mood=Imp').run(pack);
      expect(found.any((h) => h.passage == pack.find('112.1').single), isTrue);
      final hits = await tester.runAsync(() => ArabicKey.root.occurrences(pack, t));
      final context = studyContext(pack, hits!.firstWhere((h) => h.token == t));
      expect(context['location'], '112:1:1:1');
      expect(context['root'], 'قول');
      final study = studyMarkdown(
        detail: Detail.passage(pack, pack.passageOf(t)),
        packs: shelf.packs,
        heading: '112.1',
        quotation: pack.passageText(pack.passageOf(t)),
        editions: [],
        notes: [],
        links: [],
        includeWords: true,
      );
      expect(study, contains('112:1:1:1'));
      expect(study, contains(r'STEM\|POS:V'));
      expect(study, contains('CHANGING IT IS NOT ALLOWED'));
      final silent = Query.parse('location:2:54:5:3').run(pack).single.spans.single.start;
      expect(pack.token(silent)['text'], '');
      expect(pack.writtenWord(silent), (silent - 2, silent + 1));
      await show(tester, shelf, desktop, route: '/read/quran/112.1');
      final simple = await shelf.open('quran');
      final first = simple.find('112.1').single;
      final say = [
        for (var i = simple.start(first); i < simple.end(first); i++)
          if (normalizeArabic(simple.layer('text')!.value(i)) == 'قل')
            simple.layer('text')!.value(i),
      ].single;
      await tapWord(tester, say);
      final annotated = find.textContaining('Study this ayah ·');
      await tester.ensureVisible(annotated);
      await tester.pumpAndSettle();
      await tester.tap(annotated);
      await tester.pumpAndSettle();
      final reader = tester.widget<ReaderPage>(find.byType(ReaderPage));
      expect(reader.id, 'own-reading');
      expect(reader.ref, '112.1');
      expect(reader.compared, ['quran']);
      await tapWord(tester, pack.layer('text')!.value(t));
      expect(find.text('Segments in reading order'), findsOneWidget);
      expect(find.text('Root concordance · قول'), findsOneWidget);
      expect(find.textContaining('Possible root matches'), findsNothing);
      expect(tester.takeException(), isNull);
    },
    skip: !morphology.existsSync(),
    timeout: const Timeout(Duration(minutes: 4)),
  );

  testWidgets('Latin chapter and verse notes share the same edition source', (tester) async {
    final text = importUsfm(
      [File('$folder/genesis.usfm').readAsStringSync()],
      catalogue.firstWhere((e) => e.info().id == 'vulgata').info(),
      strongs: false,
    );
    final shelf = await shelfWith([text]);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    final pack = await shelf.open('vulgata');
    final document = studyMarkdown(
      detail: Detail.passage(pack, pack.find('GEN.1.1').single),
      packs: shelf.packs,
      heading: 'Genesis',
      quotation: pack.passageText(0),
      editions: [],
      notes: [],
      links: [],
    );
    expect(document, contains('Glossa ordinaria'));
    expect(document, contains('Non dicit: In principio'));
    final source = find.textContaining('Glossa ordinaria');
    expect(source, findsOneWidget);
    final excerpt = find.textContaining('Non dicit: In principio');
    expect(excerpt, findsNothing);
    final chapter = find.textContaining('Chapter notes ·');
    await tester.ensureVisible(chapter);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Commentaries and apparatus')).dy,
      lessThan(tester.getTopLeft(chapter).dy),
    );
    await tester.tap(chapter);
    await tester.pumpAndSettle();
    expect(excerpt, findsWidgets);
    await tester.tap(chapter);
    await tester.pumpAndSettle();
    final browse = find.text('Browse chapter notes');
    await tester.ensureVisible(browse);
    await tester.pumpAndSettle();
    await tester.tap(browse);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Non dicit');
    await tester.pumpAndSettle();
    expect(excerpt, findsWidgets);
    expect(source, findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    await selectStudyTask(tester, 'Notes');
    await tester.pumpAndSettle();
    expect(excerpt, findsNothing);
    expect(source, findsOneWidget);
    await tester.tap(find.text('Included with this edition'));
    await tester.pumpAndSettle();
    expect(excerpt, findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('full Quran editions agree throughout and compare in the reader', (tester) async {
    ImportResult load(String id, String file) => importQuran(
      File('$folder/$file.json').readAsStringSync(),
      catalogue.firstWhere((e) => e.info().id == id).info(),
    );
    final shelf = await shelfWith([load('quran', 'simple'), load('pickthall', 'en-pickthall')]);
    final arabic = await shelf.open('quran'), translation = await shelf.open('pickthall');
    expect(arabic.passageCount, 6236);
    // The opening formula is part of verse 1 in this edition.
    final verse = arabic.find('112.1').single;
    final first = [
      for (var t = arabic.start(verse); t < arabic.end(verse); t++)
        if (normalizeArabic(arabic.layer('text')!.value(t)) == 'قل') t,
    ].single;
    expect(ArabicKey.possibleRoot.at(arabic, first), 'قول');
    final hits = await tester.runAsync(() => ArabicKey.possibleRoot.occurrences(arabic, first));
    expect(
      hits!.where((hit) => normalizeArabic(hit.form) == 'قل').map((hit) => hit.ref),
      containsAll(['112.1', '113.1', '114.1']),
    );
    expect(ArabicKey.lemma.at(arabic, first), isNull);
    final refs = List.generate(arabic.passageCount, (i) => arabic.refs[i]);
    expect(matchingAyahs(translation, refs), List.generate(6236, (i) => i));
    await show(tester, shelf, desktop, route: '/read/quran/2.255');
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    await selectStudyTask(tester, 'Compare');
    await tester.pumpAndSettle();
    final translated = translation.passageText(translation.find('2.255').single);
    expect(find.text(translated), findsOneWidget);
    final detail = tester.widget<DetailView>(find.byType(DetailView)).detail;
    final document = studyMarkdown(
      detail: detail,
      packs: shelf.packs,
      heading: '2.255',
      quotation: arabic.passageText(detail.passage),
      editions: [
        {
          'id': translation.info.id,
          'text': translated,
          'refs': ['2.255'],
        },
      ],
      notes: [],
      links: [],
    );
    expect(document, contains(translated));
    expect(document, contains(translation.info.attribution));
    expect(document, contains(arabic.info.attribution));
    expect(find.byTooltip('Inspect words in ${translation.info.shownTitle}'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('full Bible pack opens at the requested verse and studies it', (tester) async {
    final shelf = await shelfWith([]);
    await shelf.add(
      Uint8List.fromList(gzip.decode(File('$folder/bsb.folio.gz').readAsBytesSync())),
    );
    await show(tester, shelf, desktop, route: '/read/bsb/JHN.3.16');
    await tester.tap(find.byTooltip('Study current passage'));
    await tester.pumpAndSettle();
    final detail = tester.widget<DetailView>(find.byType(DetailView)).detail;
    expect(detail.pack.refs[detail.passage], 'JHN.3.16');
    await selectStudyTask(tester, 'Words');
    await tester.pumpAndSettle();
    expect(find.text('Word by word'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
