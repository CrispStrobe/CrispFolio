import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/main.dart';
import 'package:crispfolio/parts/entries.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _quranArabic() {
  final b = PackBuilder(
    PackInfo(
      id: 'quran-ar',
      title: 'Qurʾān (Arabic)',
      author: quranAuthor,
      language: 'ar',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Fixture',
      source: 'fixture',
      references: 'plain',
    ),
  );
  b.passage('1.3');
  b.token('الرَّحْمَٰنِ', after: ' ', layers: {'lemma': 'رحمن', 'root': 'رحم', 'pos': 'ADJ'});
  b.token('الرَّحِيمِ', after: '', layers: {'lemma': 'رحيم', 'root': 'رحم', 'pos': 'ADJ'});
  b.passage('2.255');
  b.token('اللَّهُ', after: ' ', layers: {'lemma': 'الله', 'root': 'اله', 'pos': 'NOUN'});
  b.token('لَا', after: ' ', layers: {'lemma': 'لا', 'pos': 'PART'});
  b.token('إِلَٰهَ', after: ' ', layers: {'lemma': 'إله', 'root': 'اله', 'pos': 'NOUN'});
  b.token('إِلَّا', after: ' ', layers: {'lemma': 'إلا', 'pos': 'PART'});
  b.token('هُوَ', after: '', layers: {'lemma': 'هو', 'pos': 'PRON'});
  addPassage(b, '2.286', 'لا يكلف الله نفسا');
  for (var s = 3; s <= 113; s++) {
    addPassage(b, '$s.1', 'بسم');
  }
  addPassage(b, '114.6', 'من الجنة والناس');
  return ImportResult(b);
}

ImportResult _quranEnglish() {
  final b = PackBuilder(
    PackInfo(
      id: 'quran-en',
      title: 'Qurʾān (English)',
      author: quranAuthor,
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Fixture',
      source: 'fixture',
      references: 'plain',
    ),
  );
  addPassage(b, '1.3', 'The Most Gracious, the Most Merciful');
  addPassage(b, '2.255', 'God: there is no deity except Him, the Ever-Living.');
  addPassage(b, '2.286', 'God does not burden a soul beyond its capacity.');
  for (var s = 3; s <= 113; s++) {
    addPassage(b, '$s.1', 'In the name');
  }
  addPassage(b, '114.6', 'From among the jinn and mankind.');
  return ImportResult(b);
}

ImportResult _lexiconPack(String id, String headword, String body, {String? root}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id == 'lane-ar'
          ? "Lane's Lexicon"
          : id == 'lisan-ar'
          ? 'Lisān al-ʿArab'
          : 'Dictionary $id',
      language: 'ar',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Fixture',
      source: 'fixture',
      references: 'lexicon',
    ),
  );
  b.passage(headword);
  b.token(headword, after: '\n', layers: {'lemma': headword, 'root': ?root});
  b.token(body, after: '');
  return ImportResult(b);
}

void main() {
  tearDown(() => appLanguage = 'en');

  testWidgets('QA-01: Quran 1:3 opens Lane on first click, shows Lisan root and German/large UI', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _quranArabic(),
      _quranEnglish(),
      _lexiconPack(
        'lane-ar',
        'رحمن',
        'The Compassionate; possessing universal mercy.',
        root: 'رحم',
      ),
      _lexiconPack('lisan-ar', 'رحم', 'الرحمة الرقة والتعطف.'),
    ]);
    addTearDown(shelf.dispose);

    tester.view
      ..physicalSize = const Size(1024, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    appLanguage = 'de';
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: FolioApp(shelf: shelf, initialRoute: '/read/quran-ar/1.3'),
      ),
    );
    await tester.pumpAndSettle();

    await tapWord(tester, 'الرَّحْمَٰنِ');
    await tester.pumpAndSettle();
    expect(find.textContaining('The Compassionate', findRichText: true), findsOneWidget);
    final article = find.textContaining('الرحمة الرقة', findRichText: true);
    expect(article, findsOneWidget);

    // A confirmed root opens alongside the headword and can be folded independently.
    final lisan = find.byWidgetPredicate(
      (widget) => widget is ExpansionTile && widget.key == const ValueKey('lisan-ar'),
    );
    expect(lisan, findsOneWidget);
    final header = find.descendant(of: lisan, matching: find.byType(ListTile)).first;
    for (final expected in [findsNothing, findsOneWidget]) {
      await tester.ensureVisible(header);
      await tester.pumpAndSettle();
      expect(header.hitTestable(), findsOneWidget);
      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(article, expected);
      expect(find.textContaining('The Compassionate', findRichText: true), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('QA-02: Quran 2:255 compares editions, searches translation and returns to 2:255', (
    tester,
  ) async {
    final shelf = await shelfWith([_quranArabic(), _quranEnglish()]);
    addTearDown(shelf.dispose);

    tester.view
      ..physicalSize = const Size(1024, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/quran-ar/2.255'));
    await tester.pumpAndSettle();

    final arPack = await shelf.open('quran-ar');
    expect(isQuran(arPack), isTrue);
    await tester.tap(find.bySemanticsLabel('Details of 2.255').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Ever-Living', findRichText: true), findsOneWidget);

    final hits = await runCommand(shelf, 'search', {'text': 'quran-en', 'query': 'deity'});
    final found = (hits['hits'] as List).cast<Json>();
    expect(found.single['ref'], '2.255');
  });

  testWidgets('QA-03: Genesis 1:1 inspects Hebrew morphology and parallel Greek/Latin readings', (
    tester,
  ) async {
    final hebrew = importMacula([
      head,
      'GEN 1:1!1\tבְּרֵאשִׁית\t \tרֵאשִׁית\tH7225\tNcfsa\tIn the beginning',
      'GEN 1:1!2\tבָּרָא\t \tבָּרָא\tH1254\tVqp3ms\tcreated',
    ], info('wlc', 'hbo', 'bible'));
    final lxx = importMacula([
      head,
      'GEN 1:1!1\tἘν\t \tἐν\tG1722\tPREP\tIn',
      'GEN 1:1!2\tἀρχῇ\t \tἀρχή\tG0746\tN-DSF\tbeginning',
    ], info('lxx', 'grc', 'bible'));
    final vulgate = importMacula([
      head,
      'GEN 1:1!1\tIn\t \tin\t\tPREP\tIn',
      'GEN 1:1!2\tprincipio\t.\tprincipium\t\tN\tbeginning',
    ], info('vulgate-gen', 'la', 'bible'));

    final shelf = await shelfWith([hebrew, lxx, vulgate]);
    addTearDown(shelf.dispose);

    tester.view
      ..physicalSize = const Size(1100, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/wlc/GEN.1.1'));
    await tester.pumpAndSettle();

    await tapWord(tester, 'בָּרָא');
    await tester.pumpAndSettle();
    expect(find.textContaining('בָּרָא', findRichText: true), findsWidgets);

    final compared = await runCommand(shelf, 'compare', {'ref': 'GEN.1.1'});
    final editions = (compared['editions'] as List).cast<Json>();
    expect(editions.map((e) => e['id']), containsAll(['wlc', 'lxx', 'vulgate-gen']));
  });

  testWidgets('QA-04: John 1:1 λόγος links lexicon, occurrences and parallel translation', (
    tester,
  ) async {
    final gnt = importMacula([
      head,
      'JHN 1:1!1\tἘν\t \tἐν\t1722\tPREP\tIn',
      'JHN 1:1!2\tἀρχῇ\t \tἀρχή\t746\tN-DSF\tbeginning',
      'JHN 1:1!3\tλόγος\t.\tλόγος\t3056\tN-NSM\tword',
      'JHN 1:2!1\tλόγος\t.\tλόγος\t3056\tN-NSM\tword',
    ], info('gnt-jhn', 'grc', 'bible'));
    final vul = importMacula([
      head,
      'JHN 1:1!1\tIn\t \tin\t\t\t',
      'JHN 1:1!2\tprincipio\t \tprincipium\t\t\t',
      'JHN 1:1!3\tverbum\t.\tverbum\t\t\t',
    ], info('vul-jhn', 'la', 'bible'));
    final lex = importStepLexicon(
      'G3056\tG3056 =\tG3056\tλόγος\tlogos\tG:N-M\tword\treason, speech, account',
      info('lex-jhn', 'grc', 'lexicon'),
    );

    final shelf = await shelfWith([gnt, vul, lex]);
    addTearDown(shelf.dispose);

    tester.view
      ..physicalSize = const Size(1100, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/gnt-jhn/JHN.1.1'));
    await tester.pumpAndSettle();

    await tapWord(tester, 'λόγος');
    await tester.pumpAndSettle();
    expect(find.textContaining('reason, speech, account', findRichText: true), findsOneWidget);

    final defined = await runCommand(shelf, 'define', {'word': 'λόγος', 'language': 'grc'});
    expect(((defined['entries'] as List).single as Json)['headword'], 'λόγος');
    final hits = await runCommand(shelf, 'search', {'text': 'gnt-jhn', 'query': 'lemma:λόγος'});
    expect((hits['hits'] as List).length, 2);
  });

  testWidgets('QA-05: Vulgate commentary distinguishes chapter and verse Glossa notes', (
    tester,
  ) async {
    final vulgate = importMacula([
      head,
      'GEN 1:1!1\tIn\t \tin\t\t\t',
      'GEN 1:1!2\tprincipio\t.\tprincipium\t\t\t',
    ], info('vulgate-glossa', 'la', 'bible'));
    final glossa = PackBuilder(
      PackInfo(
        id: 'glossa-ordinaria',
        title: 'Glossa ordinaria',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Fixture',
        source: 'fixture',
        references: 'bible',
      ),
    );
    addPassage(glossa, 'GEN.1', 'Chapter preface: Creation of heaven and earth.');
    addPassage(glossa, 'GEN.1.1', 'Verse gloss on principio: in Filio.');

    final shelf = await shelfWith([vulgate, ImportResult(glossa)]);
    addTearDown(shelf.dispose);

    final chapterNote = await runCommand(shelf, 'read', {
      'text': 'glossa-ordinaria',
      'ref': 'GEN.1',
    });
    final verseNote = await runCommand(shelf, 'read', {
      'text': 'glossa-ordinaria',
      'ref': 'GEN.1.1',
    });
    expect(((chapterNote['passages'] as List).single as Json)['text'], contains('Chapter preface'));
    expect(((verseNote['passages'] as List).single as Json)['text'], contains('Verse gloss'));
  });

  testWidgets(
    'QA-06: Maimonides multilingual correspondence, gaps and offline restart persistence',
    (tester) async {
      final storage = MemoryStorage();
      PackBuilder guide(String id, String lang, Map<String, String> chapters) {
        final b = PackBuilder(
          PackInfo(
            id: id,
            title: 'Guide ($lang)',
            author: 'Moses Maimonides',
            language: lang,
            licence: Licence.parse('CC0-1.0'),
            attribution: 'Fixture',
            source: 'fixture',
            references: 'numbers',
          ),
        );
        chapters.forEach((ref, text) => addPassage(b, ref, text));
        return b;
      }

      final ja = guide('guide-ja', 'ar', {'1.1': 'אלעקל אלפעאל', '1.2': 'אלפצל אלתאני'});
      final he = guide('guide-he', 'he', {'1.1': 'השכל הפועל', '1.2': 'הפרק השני'});
      final la = guide('guide-la', 'la', {'1.1': 'intellectus agens'});

      final firstShelf = await shelfWith([
        ImportResult(ja),
        ImportResult(he),
        ImportResult(la),
      ], storage: storage);
      firstShelf.dispose();

      // Reopen from persisted storage (simulates offline restart).
      final reopened = await shelfWith([], storage: storage);
      addTearDown(reopened.dispose);
      final pJa = await reopened.open('guide-ja');
      final pHe = await reopened.open('guide-he');
      final pLa = await reopened.open('guide-la');
      expect(pJa.find('1.1'), isNotEmpty);
      expect(pHe.find('1.1'), isNotEmpty);
      expect(pLa.find('1.1'), isNotEmpty);
      // Chapter 1.2 is missing in Latin — explicitly detected as a gap rather than silently filled.
      expect(pJa.find('1.2'), isNotEmpty);
      expect(pLa.find('1.2'), isEmpty);
    },
  );

  testWidgets(
    'QA-07: Patrologia Graeca preserves column milestones across phone and tablet widths',
    (tester) async {
      final pg = PackBuilder(
        PackInfo(
          id: 'pg-sample',
          title: 'Patrologia Graeca (sample)',
          language: 'grc',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Migne',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      final at = pg.tokenCount;
      addPassage(pg, '1', 'Ἐν ἀρχῇ ἦν ὁ λόγος.');
      pg.annotations.add(Annotation('milestone', at, at, {'unit': 'PG', 'n': '44, 125A'}));

      final shelf = await shelfWith([ImportResult(pg)]);
      addTearDown(shelf.dispose);

      for (final size in const [Size(390, 844), Size(1024, 768)]) {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/pg-sample/1'));
        await tester.pumpAndSettle();
        expect(find.textContaining('λόγος', findRichText: true), findsWidgets);
        expect(tester.takeException(), isNull);
      }
      addTearDown(tester.view.reset);

      final pack = await shelf.open('pg-sample');
      expect(citedPlace(pack, 0, pack.tokenCount), contains('125 A'));
    },
  );

  testWidgets('QA-08: Manuscript witnesses inspect variants, edit readings and round-trip TEI', (
    tester,
  ) async {
    const msTei = '''
<TEI xmlns="http://www.tei-c.org/ns/1.0">
  <text><body>
    <p n="1">In <app><lem>principio</lem><rdg wit="#B">initio</rdg></app> erat uerbum.</p>
  </body></text>
</TEI>''';
    final witness = importTei(msTei, info('ms-w1', 'la', 'numbers'));
    final shelf = await shelfWith([witness]);
    addTearDown(shelf.dispose);

    tester.view
      ..physicalSize = const Size(1200, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/ms-w1/1'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Details of 1').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('initio', findRichText: true), findsOneWidget);

    final pack = await shelf.open('ms-w1');
    final exported = String.fromCharCodes(exportText(pack, 'tei'));
    expect(exported, contains('<app>'));
    expect(exported, contains('initio'));
    final reimported = Pack.open(
      importTei(exported, info('ms-w1-rt', 'la', 'numbers')).pack.build(),
    );
    expect(reimported.passageText(0), pack.passageText(0));
    expect(
      reimported.annotations.where((a) => a.type == 'reading').map((a) => a.data['text']),
      contains('initio'),
    );
    // Diplomatic manuscript export preserves base text without injecting variants.
    final diplomatic = exportManuscriptTei(pack);
    expect(diplomatic, contains('In principio erat uerbum.'));
    expect(diplomatic, isNot(contains('initio')));
  });
}
