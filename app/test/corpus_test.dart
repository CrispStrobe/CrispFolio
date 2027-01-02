import 'dart:async';

import 'package:crispfolio/data/corpus.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/authors_page.dart';
import 'package:crispfolio/pages/library_page.dart';
import 'package:crispfolio/pages/lookup_page.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:crispfolio/pages/settings_page.dart';
import 'package:crispfolio/parts/entries.dart';
import 'package:crispfolio/parts/offers.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _euthyphro = 'tlg0059.tlg001';

ImportResult _plato(String variant, String language, String text) => importPlain(
  text,
  PackInfo(
    id: '$_euthyphro.$variant',
    title: 'Euthyphro',
    author: 'Plato',
    edition: 'Edition $variant',
    language: language,
    licence: Licence.parse('CC-BY-4.0'),
    attribution: 'A long credit for $variant, with all that its licence asks for',
    source: 'none',
  ),
);

Finder _shown(String text) =>
    find.byWidgetPredicate((w) => w is PassageText && w.pack.text(w.from, w.to).startsWith(text));

void main() {
  test('a private dictionary does not request the remote editions of a book', () async {
    final text = _plato('plato-grc', 'grc', 'τί').pack.info;
    final dictionary = PackInfo.fromJson({...text.toJson(), 'references': 'lexicon'});
    expect(await workWith(await shelfWith([]), dictionary), isNull);
  });

  test('retry restores missing indexes in order, preserving successful and empty lists', () async {
    final sources = collectionsHere.take(3).toList();
    final calls = <Collection>[];
    final first = await SourceIndexes.load(
      sources,
      forStore: false,
      read: (source) async {
        calls.add(source);
        if (source == sources.first && calls.length == 1) throw StateError('offline');
        if (source == sources.last) return [];
        return [Work('${source.id}\tla\t1\tTest author\tTest work\t\t\tCC-BY-4.0')];
      },
    );
    expect(first.missing, [sources.first]);
    expect(first.available.single.$1, sources[1]);
    expect(first.partialCorpus.authors.any((a) => a.author == 'Test author'), isTrue);
    final second = await first.retry();
    expect(second.missing, isEmpty);
    expect(second.available.map((e) => e.$1), sources.take(2));
    expect(calls, [...sources, sources.first]);
    expect(first.missing, [sources.first]);
  });

  test('direct readings follow catalogue type and store restrictions', () async {
    final full = await shelfWith([], forStore: false);
    final store = await shelfWith([], forStore: true);
    expect(standaloneReading(full, 'munqidh')?.id, 'munqidh');
    expect(standaloneReading(store, 'munqidh'), isNull);
    expect(standaloneReading(full, 'quran'), isNull);
    expect(standaloneReading(full, 'missing-id'), isNull);
    final other = catalogue.firstWhere(
      (e) => !const {'plain', 'bible'}.contains(e.info().references),
    );
    expect(standaloneReading(full, other.info().id), isNull);
  });

  testWidgets('a direct Arabic link offers the book before looking up related editions', (
    tester,
  ) async {
    final shelf = await shelfWith([], forStore: false);
    await show(tester, shelf, desktop, route: '/read/munqidh,munqidh-en-machine/1.1');
    expect(find.text('Download and read'), findsOneWidget);
    expect(find.textContaining('opens at 1.1'), findsOneWidget);
    final more = find.widgetWithText(TextButton, 'Translations and other editions');
    expect(more, findsOneWidget);
    await tester.ensureVisible(more);
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(more, findsNothing);
    expect(find.text('Download and read'), findsOneWidget);
    expect(shelf.downloads, isEmpty);
  });

  testWidgets('a restricted Quran offer opens a local file prompt without a corpus download', (
    tester,
  ) async {
    final shelf = await shelfWith([], forStore: false);
    final entry = catalogue.singleWhere((e) => e.info().id == 'quran');
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: Scaffold(body: OfferTile(entry))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Download ${entry.info().shownTitle}'), findsNothing);
    await tester.tap(find.byTooltip('Open local file'));
    await tester.pumpAndSettle();
    expect(find.text('Choose file'), findsOneWidget);
    expect(find.text(localQuranSource('quran').toString()), findsOneWidget);
    expect(find.text('Import from source'), findsOneWidget);
    expect(shelf.downloads, isEmpty);
  });

  test('the catalogue is loaded once for each distribution', () async {
    final full = await shelfWith([], forStore: false);
    final store = await shelfWith([], forStore: true);
    final [first, again] = await Future.wait([corpusFor(full), corpusFor(full)]);
    expect(identical(first, again), isTrue);
    final safe = await corpusFor(store);
    expect(identical(first, safe), storeBuild);
    expect(identical(safe, await corpusFor(store)), isTrue);
    final variants = safe.authors.expand((a) => a.works).expand((w) => w.variants);
    expect(variants, isNotEmpty);
    expect(variants.every((v) => v.licence.storeSafe), isTrue);
    if (!storeBuild) {
      final all = first.authors.expand((a) => a.works).expand((w) => w.variants);
      final blocked = all.firstWhere((v) => !v.licence.storeSafe);
      expect((await knownText(store, blocked.id))?.$2, isNull);
      expect((await knownText(full, blocked.id))?.$2?.id, blocked.id);
    }
  });

  testWidgets('a replaced missing edition retains only the new citation', (tester) async {
    final shelf = await shelfWith([]);
    Future<void> open(String variant, String ref) async {
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: ReaderPage(id: '$_euthyphro.$variant', ref: ref),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open('plato-grc', '2a');
    expect(find.textContaining('opens at 2a'), findsOneWidget);
    await open('schleiermacher-deu', '4b');
    expect(find.textContaining('opens at 2a'), findsNothing);
    expect(find.textContaining('opens at 4b'), findsOneWidget);
    expect(
      tester.widgetList<OfferTile>(find.byType(OfferTile)).first.entry.info().id,
      '$_euthyphro.schleiermacher-deu',
    );
  });

  test('a work has the languages of all collections', () async {
    final work = await workWith(await shelfWith([]), _plato('plato-grc', 'grc', 'τί').pack.info);
    expect(work!.languages.map((l) => l.language), containsAll(['grc', 'de', 'en']));
    expect(
      {for (final t in work.variants) t.collection?.id}.length,
      greaterThan(3),
      reason: 'whatever number or name a collection gives it',
    );
  });

  for (final size in [phone, desktop]) {
    testWidgets('from the author to the work, its languages and texts ($size)', (tester) async {
      final shelf = await shelfWith([]);
      await show(tester, shelf, size);
      await tester.scrollUntilVisible(
        find.text('Browse by author and work'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Browse by author and work'));
      await tester.pumpAndSettle();
      expect(find.byType(AuthorTile), findsWidgets);
      expect(find.widgetWithText(AuthorTile, 'Bible'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Platon');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AuthorTile, 'Plato').first);
      await tester.pumpAndSettle();
      expect(find.byType(AuthorPage), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'euthyphro');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(WorkTile, 'Euthyphro'), findsOneWidget);
      expect(
        find.widgetWithText(OfferTile, 'Euthyphro'),
        findsNothing,
        reason: 'an author has works, not files; only a single text stands there itself',
      );
      // A filtered work is immediately reachable after the author search,
      // even with an on-screen keyboard on a narrow phone.
      final euthyphro = find.widgetWithText(WorkTile, 'Euthyphro');
      expect(euthyphro.hitTestable(), findsOneWidget);
      await tapVisible(tester, euthyphro);
      expect(find.byType(WorkPage), findsOneWidget);
      expect(find.text(trLanguage('grc')), findsOneWidget);
      // Schleiermacher's volume with nine other dialogues comes after the German Euthyphro.
      // Under each language its translators, and under these the sources.
      for (final language in [
        'German',
        'Friedrich Schleiermacher',
        'Holds other works, too',
        'English',
        'Benjamin Jowett',
      ]) {
        await tester.scrollUntilVisible(
          find.text(language),
          200,
          scrollable: find.byType(Scrollable).last,
        );
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('a link to a text that is not here offers it, and other languages ($size)', (
      tester,
    ) async {
      final shelf = await shelfWith([]);
      await show(tester, shelf, size, route: '/read/$_euthyphro.plato-grc/2a');
      expect(find.text('Euthyphro'), findsWidgets);
      expect(find.text('Download and read'), findsOneWidget);
      expect(find.textContaining('opens at 2a'), findsOneWidget);
      expect(find.text('Translations and other editions'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('English'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('other volumes of a series are no other editions of one', (tester) async {
    final shelf = await shelfWith([]);
    await show(tester, shelf, desktop, route: '/read/ogl.comicorumatticorum-2/vol._ii.5.p6');
    expect(find.text('Download and read'), findsOneWidget);
    expect(find.text('Translations and other editions'), findsNothing);
  });

  testWidgets('a volume opens where the work begins, or was left', (tester) async {
    const id = 'philosophy-translations.schleiermacher-1-2';
    final volume = PackBuilder(info(id, 'de', 'plain'));
    for (var i = 1; i < 600; i++) {
      volume
        ..passage('$i')
        ..token('Absatz', after: ' ')
        ..token('$i', after: '.');
    }
    final shelf = await shelfWith([ImportResult(volume)]);
    final corpus = await tester.runAsync(() => corpusFor(shelf));
    final work = corpus!.authors
        .expand((a) => a.works)
        .singleWhere((w) => w.key == 'cts:$_euthyphro');
    final begin = work.placeIn(id)!;
    await show(tester, shelf, desktop);
    unawaited(
      Navigator.of(tester.element(find.byType(Scaffold).first))
          .push(MaterialPageRoute<void>(builder: (_) => WorkPage(work))),
    );
    await tester.pumpAndSettle();
    Future<String?> read() async {
      final button = find.descendant(
        of: find.byKey(const ValueKey(id)),
        matching: find.byIcon(Icons.menu_book_outlined),
      );
      await tester.scrollUntilVisible(button, 200, scrollable: find.byType(Scrollable).last);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      final ref = tester.widget<ReaderPage>(find.byType(ReaderPage)).ref;
      Navigator.of(tester.element(find.byType(ReaderPage))).pop();
      await tester.pumpAndSettle();
      return ref;
    }

    expect(await read(), begin);
    final further = '${int.parse(begin) + 40}';
    shelf.places[id] = further;
    expect(await read(), further);
    // In the Charmides, which comes before it.
    shelf.places[id] = '30';
    expect(await read(), begin);
  });

  testWidgets('a work that only a volume has still says so, among several of the author', (
    tester,
  ) async {
    final shelf = await shelfWith([]);
    final corpus = await tester.runAsync(() => corpusFor(shelf));
    final fragments = corpus!.authors
        .singleWhere((a) => a.author == 'Aristophanes')
        .works
        .singleWhere((w) => w.title == 'Fragmenta');
    final only = fragments.variants.single.id;
    expect(only, 'ogl.comicorumatticorum-1');
    await show(tester, shelf, desktop);
    unawaited(
      Navigator.of(tester.element(find.byType(Scaffold).first)).push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(body: ListView(children: [WorkTile(fragments)])),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fragmenta'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkPage), findsOneWidget);
    expect(find.byKey(ValueKey(only)), findsOneWidget);
  });

  testWidgets('library finds the full Plato catalogue before the learning editions', (
    tester,
  ) async {
    final shelf = await shelfWith([]);
    await show(tester, shelf, desktop);
    await tester.enterText(find.byType(TextField).first, 'Plato');
    await tester.pumpAndSettle();
    final plato = tester.widget<AuthorTile>(find.byType(AuthorTile).first);
    expect(plato.author.author, 'Plato');
    expect(plato.author.works.length, greaterThanOrEqualTo(36));
    final summary = find.descendant(of: find.byType(AuthorTile).first, matching: find.byType(Text));
    expect(tester.widgetList<Text>(summary).map((t) => t.data).join(' '), contains('German'));
    expect(tester.widgetList<Text>(summary).map((t) => t.data).join(' '), contains('English'));
  });

  testWidgets('all editions filters downloadable Euthyphro translations by language', (
    tester,
  ) async {
    final shelf = await shelfWith([_plato('plato-grc', 'grc', 'τί νεώτερον')]);
    await show(tester, shelf, desktop, route: '/read/$_euthyphro.plato-grc');
    await tapVisible(tester, find.byTooltip('Show another text beside this one'));
    await tapVisible(tester, find.text('All translations and editions…'));
    Finder chip(String language) => find.byKey(ValueKey('edition-language-$language'));
    await tapVisible(tester, chip('de'));
    expect(find.text('Friedrich Schleiermacher'), findsOneWidget);
    expect(find.text('Benjamin Jowett'), findsNothing);
    await tapVisible(tester, chip('en'));
    expect(find.text('Benjamin Jowett'), findsOneWidget);
    expect(find.text('Friedrich Schleiermacher'), findsNothing);
  });

  testWidgets('the menu of translations offers what is not here, and shows it at once', (
    tester,
  ) async {
    final shelf = await shelfWith([_plato('plato-grc', 'grc', 'τί νεώτερον')]);
    shelf.readers = ['de', 'en'];
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Euthyphro'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    final german = tester.getTopLeft(find.text('German')), english = find.text('English');
    expect(german.dy, lessThan(tester.getTopLeft(english).dy), reason: 'the first language first');
    // Under the title of the edition stands who translated it.
    expect(find.textContaining(RegExp('^Friedrich Schleiermacher · ')), findsOneWidget);
    await tester.tap(find.textContaining('Platons Werke'));
    await tester.pumpAndSettle();
    expect(shelf.has('$_euthyphro.schleiermacher-deu'), isTrue);
  });

  testWidgets('line by line takes the translation that is here', (tester) async {
    final shelf = await shelfWith([
      _plato('plato-grc', 'grc', 'τί νεώτερον'),
      _plato('plato-eng', 'en', 'What strange thing'),
    ]);
    await show(tester, shelf, desktop);
    // The work stands once above its texts.
    expect(find.text('${trLanguage('grc')}, English'), findsOneWidget);
    await tester.tap(find.textContaining('Edition plato-grc'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reading view'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Line by line'));
    await tester.pumpAndSettle();
    expect(_shown('What strange'), findsOneWidget);
    expect(find.text('Which text shall stand beside it?'), findsNothing);
  });

  testWidgets('one bar with title, views, language and menu, if there is room', (tester) async {
    final shelf = await shelfWith([_plato('plato-grc', 'grc', 'τί νεώτερον')]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Euthyphro'));
    await tester.pumpAndSettle();
    final bar = find.byType(AppBar);
    Finder inBar(Finder what) => find.descendant(of: bar, matching: what);
    for (final name in [
      'Technical metadata',
      'Reading view',
      'Show another text beside this one',
      'Language of the app',
      'Menu',
    ]) {
      expect(inBar(find.byTooltip(name)), findsOneWidget, reason: name);
    }
    final title = tester.getRect(inBar(find.text('Euthyphro')));
    final about = tester.getRect(inBar(find.byTooltip('Technical metadata')));
    expect(about.left - title.right, lessThan(16));

    await tester.tap(find.byTooltip('Language of the app'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<String>, 'Deutsch'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Menü'), findsOneWidget);
    expect(shelf.language, 'de');
    shelf
      ..language = 'en'
      ..speak();
    await tester.pumpAndSettle();
    await chooseInMenu(tester, 'Settings');
    expect(find.byType(SettingsPage), findsOneWidget);

    tester.view.physicalSize = phone;
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(ReaderPage), findsOneWidget);
    expect(tester.takeException(), isNull);
    addTearDown(() => appLanguage = 'en');
  });

  for (final language in appLanguages.keys) {
    testWidgets('the bar has room for everything in every width ($language)', (tester) async {
      addTearDown(() => appLanguage = 'en');
      final shelf = await shelfWith([
        _plato('plato-grc', 'grc', 'τί νεώτερον'),
        _plato('plato-eng', 'en', 'What strange thing'),
      ]);
      shelf
        ..language = language
        ..beside['$_euthyphro.plato-grc'] = '$_euthyphro.plato-eng';
      await show(tester, shelf, desktop, route: '/read/$_euthyphro.plato-grc');
      expect(_shown('What strange'), findsOneWidget);
      for (final scale in [1.0, 1.6]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        for (final width in [320.0, 599.0, 600.0, 760.0, 999.0, 1000.0, 1100.0, 1600.0, 1700.0]) {
          tester.view.physicalSize = Size(width, 900);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$width at $scale');
        }
      }
    });
  }

  testWidgets('library opens a downloaded Bible dictionary with a scoped lookup', (tester) async {
    ImportResult dictionary(String id, String label) => importBibleDictionary(
      info(id, 'en', 'lexicon'),
      ['{"AARON":{"name":"Aaron","definitions":[{"source":"SMI","text":"$label"}]}}'],
      'SMI',
      1,
    );
    final shelf = await shelfWith([
      dictionary('bible-smith', 'Selected definition'),
      dictionary('other', 'Another definition'),
    ]);
    await show(tester, shelf, desktop);
    await tester.enterText(find.byType(TextField).first, 'bible-smith');
    await tester.pumpAndSettle();
    expect(find.text('Bible dictionaries · English'), findsOneWidget);
    await tester.tap(find.text('Title of bible-smith'));
    await tester.pumpAndSettle();
    expect(tester.widget<LookupPage>(find.byType(LookupPage)).dictionary, 'bible-smith');
    await tester.enterText(find.byType(TextField).last, 'Aaron');
    await tester.tap(find.byTooltip('Look up'));
    await tester.pumpAndSettle();
    final entries = tester.widget<Entries>(find.byType(Entries));
    expect(entries.entries.single['text'], 'Selected definition');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All dictionaries').last);
    await tester.pumpAndSettle();
    expect(tester.widget<Entries>(find.byType(Entries)).entries, hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Apocrypha browse filters to the requested edition', (tester) async {
    final shelf = await shelfWith([], forStore: false);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(home: ScriptureSources(type: 'ocp')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Adam Tischendorf');
    await tester.pumpAndSettle();
    expect(
      tester.widget<OfferTile>(find.byType(OfferTile)).entry.info().id,
      'ocp.adam-eve-tischendorf',
    );
  });

  testWidgets('Hadith variants respect the distribution and are separately searchable', (
    tester,
  ) async {
    final shelf = await shelfWith([], forStore: false);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(home: ScriptureSources(type: 'hadith')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'uyun-akhbar');
    await tester.pumpAndSettle();
    expect(find.text('Arabic · Partly vocalized'), findsOneWidget);
    expect(find.byType(OfferTile), findsNWidgets(2));
    await tester.enterText(find.byType(TextField), 'Bukhari');
    await tester.pumpAndSettle();
    expect(find.byType(OfferTile), findsNWidgets(storeBuild ? 1 : 2));
    expect(find.text('Arabic · Vocalized'), findsOneWidget);
    expect(find.text('Arabic · Unvocalized'), storeBuild ? findsNothing : findsOneWidget);
    await tester.enterText(find.byType(TextField), 'vocalized Bukhari');
    await tester.pumpAndSettle();
    expect(
      isVocalizedHadith(tester.widget<OfferTile>(find.byType(OfferTile)).entry.info().id),
      isTrue,
    );
  });

  testWidgets('Hadith search filters vocalized offers and keeps installed reports once', (
    tester,
  ) async {
    final report = hadithEditions.singleWhere(
      (e) => e.info().id.contains('tahdhib-al-ahkam-vol-5.'),
    );
    final other = hadithEditions.first;
    final shelf = await shelfWith([importPlain('حَدِيث', other.info())], forStore: true);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(home: ScriptureSources(type: 'hadith')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'tusi vol 5');
    await tester.pumpAndSettle();
    expect(tester.widget<OfferTile>(find.byType(OfferTile)).entry.info().id, report.info().id);
    await tester.enterText(find.byType(TextField), 'hadith');
    await tester.pumpAndSettle();
    for (final tile in tester.widgetList<OfferTile>(find.byType(OfferTile))) {
      expect(tile.entry.info().licence.storeSafe, isTrue);
      expect(tile.entry.info().id, isNot(other.info().id));
    }
    await tester.tap(find.text('Downloaded only'));
    await tester.pumpAndSettle();
    expect(find.byType(OfferTile), findsNothing);
    expect(find.text(other.info().shownTitle), findsOneWidget);
  });

  testWidgets('library groups scriptures before downloaded texts', (tester) async {
    await show(
      tester,
      await shelfWith([
        greek(),
        importPlain('מדרש', info('midrash.bereshit-rabbah', 'he', 'plain')),
      ]),
      desktop,
    );
    final browse = find.text('Religious scriptures and sources');
    expect(
      tester.getTopLeft(browse).dy,
      lessThan(tester.getTopLeft(find.text('Downloaded and recent')).dy),
    );
    await tester.tap(browse);
    await tester.pumpAndSettle();
    for (final label in ['Bible', "Qur'an", 'Hadith', 'Midrash']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Bible'));
    await tester.pumpAndSettle();
    expect(find.byType(OfferTile), findsWidgets);
    await tester.tap(find.text('Downloaded only'));
    await tester.pumpAndSettle();
    expect(find.byType(OfferTile), findsNothing);
    expect(find.text('Title of gnt'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Bible Greek');
    await tester.pumpAndSettle();
    expect(find.text('Title of gnt'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Midrash');
    await tester.pumpAndSettle();
    expect(find.text('Title of midrash.bereshit-rabbah'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'No such source');
    await tester.pumpAndSettle();
    expect(find.text('No matching sources.'), findsOneWidget);
  });

  testWidgets('chapter notes are available before selecting a verse', (tester) async {
    final builder = PackBuilder(info('vulgata', 'la', 'bible'))
      ..passage('GEN.1.1')
      ..token('principio')
      ..passage('GEN.1.2')
      ..token('terra');
    builder.annotations.add(Annotation('note', 1, 2, {'text': 'Glossa on the second verse'}));
    await show(tester, await shelfWith([ImportResult(builder)]), desktop);
    await tester.tap(find.text('Title of vulgata'));
    await tester.pumpAndSettle();
    final chapter = find.textContaining('Chapter notes ·');
    await tester.ensureVisible(chapter);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Commentaries and apparatus')).dy,
      lessThan(tester.getTopLeft(chapter).dy),
    );
    await tester.tap(chapter);
    await tester.pumpAndSettle();
    expect(find.text('Glossa on the second verse'), findsOneWidget);
  });

  testWidgets('the notes of the Vulgate say whose they are', (tester) async {
    final text = importPlain(
      'In principio creavit',
      PackInfo(
        id: 'vulgata',
        title: 'Biblia Sacra Vulgata',
        language: 'la',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'eBible.org',
        source: 'none',
      ),
    );
    text.pack.annotations.add(Annotation('note', 0, 1, {'text': 'Non dicit: ${'dixit ' * 200}'}));
    final shelf = await shelfWith([text]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Biblia Sacra Vulgata'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('^Details of 1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Glossa ordinaria, ed. J.-P. Migne (1880)'), findsOneWidget);
    expect(find.text('Show the whole note'), findsNothing);
    await tester.tap(find.text('Included with this edition'));
    await tester.pumpAndSettle();
    expect(find.text('Show the whole note'), findsOneWidget);
    final credit = find.byTooltip('Credit and licence').first;
    await tester.ensureVisible(credit);
    await tester.pumpAndSettle();
    await tester.tap(credit);
    await tester.pumpAndSettle();
    expect(find.text('Notes in the text'), findsOneWidget);
  });
}
