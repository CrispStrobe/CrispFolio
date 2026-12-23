import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crispfolio/data/build.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/data/storage.dart';
import 'package:crispfolio/main.dart';
import 'package:crispfolio/pages/about_page.dart';
import 'package:crispfolio/parts/hits.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter/semantics.dart';
import 'package:crispfolio/pages/meaning_page.dart';
import 'package:crispfolio/pages/search_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_translate/folio_translate.dart';
import 'package:material_ui/material_ui.dart';

PackInfo info(String id, String language, String references) => PackInfo(
  id: id,
  title: 'Title of $id',
  language: language,
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'Credit of $id',
  source: 'none',
  references: references,
);

const _head = 'ref\ttext\tafter\tlemma\tstrong\tmorph\tgloss';

ImportResult greek() => importMacula([
  _head,
  'JHN 1:1!1\tἘν\t \tἐν\t1722\tPREP\tIn',
  'JHN 1:1!2\tἀρχῇ\t \tἀρχή\t746\tN-DSF\tbeginning',
  for (var v = 2; v < 80; v++) 'JHN 1:$v!1\tλόγος\t.\tλόγος\t3056\tN-NSM\tword',
  'JHN 2:1!1\tγάμος\t.\tγάμος\t1062\tN-NSM\twedding',
], info('gnt', 'grc', 'bible'));

ImportResult latin() => importMacula([
  _head,
  'JHN 1:1!1\tprincipio\t.\tprincipium\t\t\t',
], info('vulgate', 'la', 'bible'));

ImportResult lexicon() => importStepLexicon(
  'G0746\tG0746 =\tG0746\tἀρχή\tarchē\tG:N-F\tbeginning\torigin, first cause',
  info('lex', 'grc', 'lexicon'),
);

Future<Shelf> shelfWith(List<ImportResult> texts, {Storage? storage}) async {
  final shelf = Shelf(
    storage ?? MemoryStorage(),
    // The clock of a widget test does not reach into an isolate.
    openModels: (_) => FakeModels(),
    addTo: (job) async => addNow(job),
    downloader: (id, onBytes) async => (
      bytes: importForms(catalogue.firstWhere((e) => e.info().id == id).info(), const [
        '1\tverba\tverbum\tNOUN\t_',
      ]).pack.build(),
      warnings: const <String, int>{},
    ),
    linker: (job, onProgress) async {
      final links = startLinking(job)..run().forEach(onProgress);
      return links.pack;
    },
  );
  await shelf.load();
  for (final t in texts) {
    await shelf.add(t.pack.build());
  }
  return shelf;
}

/// A model that says "Wort" for every word.
class FakeModels implements ModelStore, Translator, Encoder {
  final _here = <String>{};

  @override
  bool canHold(LocalModel model) => model.native == null;

  @override
  Future<Set<String>> installed() async => {..._here};

  @override
  Future<void> get(LocalModel model, void Function(double done) onProgress) async {
    onProgress(0.5);
    _here.add(model.id);
  }

  @override
  Future<void> remove(String id) async => _here.remove(id);

  @override
  Future<Translator> open(String id) async => this;

  @override
  Future<Encoder> openEncoder(String id) async => this;

  @override
  Future<Uint8List> analyse(
    Uint8List text,
    AnalysisModel model,
    void Function(double done) onProgress,
  ) async {
    onProgress(0.5);
    final work = TextAnalysis(text, model.credit), count = work.text.tokenCount;
    return work.build([
      {
        'lemma': List.filled(count, 'arma'),
        'pos': List.filled(count, 'noun'),
        'morph': List.filled(count, 'Case=Nom|Number=Plur'),
        'head': ['', for (var i = 1; i < count; i++) '0'],
        'relation': List.filled(count, 'nsubj'),
      },
    ]);
  }

  /// Light and its opposite, in two languages.
  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final t in texts) {
      final light = RegExp('lux|lumen|Licht').hasMatch(t);
      yield Float32List.fromList([light ? 0.8 : 0, light ? 0 : 0.8, 0.6, 0]);
    }
  }

  @override
  Stream<Rendering> translate(List<String> sentences, {String? target}) async* {
    for (final s in sentences) {
      final count = s.split(' ').length;
      yield (
        text: List.filled(count, 'Wort').join(' '),
        links: [for (var i = 0; i < count; i++) (source: i, weight: 0.9)],
      );
    }
  }
}

Future<void> show(WidgetTester tester, Shelf shelf, Size size) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(FolioApp(shelf: shelf));
  await tester.pumpAndSettle();
}

/// Taps [word] where it is drawn.
Future<void> tapWord(WidgetTester tester, String word) async {
  final text = find.byWidgetPredicate(
    (w) => w is PassageText && w.pack.text(w.from, w.to).contains(word),
  );
  final paragraph = find.descendant(of: text.first, matching: find.byType(RichText)).first;
  await tester.tapOnText(find.textRange.ofSubstring(word, descendentOf: paragraph));
  await tester.pumpAndSettle();
}

const phone = Size(390, 844), desktop = Size(1280, 850);

void main() {
  test('the shelf keeps texts, places and settings', () async {
    final storage = MemoryStorage();
    final shelf = await shelfWith([greek()], storage: storage);
    shelf
      ..textSize = 25
      ..places['gnt'] = 'JHN.2.1';
    await shelf.saveSettings();

    final again = Shelf(storage);
    await again.load();
    expect(again.items.single.incipit, 'Ἐν ἀρχῇ');
    expect([again.textSize, again.places['gnt']], [25, 'JHN.2.1']);
    expect((await again.open('gnt')).passageCount, 80);

    await again.remove('gnt');
    expect(storage.files.keys, isNot(contains('gnt.folio')));
    await expectLater(again.open('gnt'), throwsA(isA<UserError>()));
  });

  test('a failed download leaves nothing behind and can be repeated', () async {
    var tries = 0;
    final shelf = Shelf(
      MemoryStorage(),
      downloader: (id, onBytes) async {
        onBytes(10);
        if (tries++ == 0) throw UserError('offline');
        return (bytes: greek().pack.build(), warnings: const <String, int>{});
      },
    );
    await expectLater(shelf.install(catalogue.first), throwsA(isA<UserError>()));
    expect([shelf.items.length, shelf.downloads.length], [0, 0]);
    await shelf.install(catalogue.first);
    expect(shelf.items, hasLength(1));
  });

  for (final size in [phone, desktop]) {
    testWidgets('read, explain a word, find its forms ($size)', (tester) async {
      await show(tester, await shelfWith([greek(), lexicon()]), size);
      await tester.tap(find.text('Title of gnt'));
      await tester.pumpAndSettle();
      expect(find.text('John 1'), findsOneWidget);

      await tapWord(tester, 'ἀρχῇ');
      expect(find.text('noun, dative singular feminine (N-DSF)'), findsOneWidget);
      expect(find.textContaining('origin, first cause'), findsOneWidget);

      await tester.tap(find.text('Find all forms in this text'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Found in 1 passage,'), findsOneWidget);
    });
  }

  testWidgets('go to a place, and continue there next time', (tester) async {
    final shelf = await shelfWith([greek()]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('John 1:1'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Joh 9,9');
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(find.text('"Joh 9,9" is not in this text'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Joh 1,50');
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(find.text('John 1:50'), findsOneWidget);

    // Backwards from the place jumped to.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(shelf.places['gnt'], startsWith('JHN.1.4'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('Continue at John 1:4'), findsOneWidget);
  });

  for (final size in [phone, const Size(744, 1133), const Size(900, 700), desktop]) {
    testWidgets('the bar leads to the ends of a text and back ($size)', (tester) async {
      await show(tester, await shelfWith([greek()]), size);
      await tester.tap(find.text('Title of gnt'));
      await tester.pumpAndSettle();
      Future<void> choose(String what) async {
        if (size.width < 1000) {
          await tester.tap(find.byTooltip('More places and facts'));
          await tester.pumpAndSettle();
          await tester.tap(find.text(what));
        } else {
          await tester.tap(find.byTooltip(what));
        }
        await tester.pumpAndSettle();
      }

      await choose('To the end');
      expect(find.text('John 2:1'), findsOneWidget);
      await tester.tap(find.byTooltip('Back to where you were'));
      await tester.pumpAndSettle();
      expect(find.text('John 1:1'), findsOneWidget);
      await choose('Forward again');
      expect(find.text('John 2:1'), findsOneWidget);
    });
  }

  testWidgets('a message leaves the bar and can be read again', (tester) async {
    final shelf = await shelfWith([greek()]);
    await show(tester, shelf, desktop);
    shelf.notices.say('Hello');
    await tester.pump();
    expect(find.text('Hello'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Hello'), findsNothing);
    await tester.tap(find.byTooltip('Earlier messages'));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('work under way is shown until it ends', (tester) async {
    final shelf = await shelfWith([greek()]), work = Completer<void>();
    await show(tester, shelf, phone);
    final done = shelf.notices.during('Working hard', work.future, progress: () => 0.5);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('Working hard'), findsOneWidget);
    work.complete();
    await done;
    await tester.pumpAndSettle();
    expect(find.text('Working hard'), findsNothing);
  });

  testWidgets('the app names its provider', (tester) async {
    await show(tester, await shelfWith([]), phone);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('About CrispFolio and Impressum'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('About CrispFolio and Impressum'));
    await tester.pumpAndSettle();
    expect(find.textContaining('70190 Stuttgart'), findsOneWidget);
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $appVersion+'));
  });

  testWidgets('another edition stands beside the text', (tester) async {
    final shelf = await shelfWith([greek(), latin()]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    // Only this text, the other edition, and a machine translation.
    expect(find.byType(PopupMenuItem<String>), findsNWidgets(3));
    await tester.tap(
      find.byWidgetPredicate((w) => w is PopupMenuItem<String> && w.value == 'vulgate'),
    );
    await tester.pumpAndSettle();
    expect(find.text('principio.', findRichText: true), findsOneWidget);
    expect(shelf.beside, {'gnt': 'vulgate'});
  });

  testWidgets('a text without the same books is not put beside', (tester) async {
    final genesis = importMacula([
      _head,
      'GEN 1:1!1\tprincipio\t.\t\t\t\t',
    ], info('gen', 'la', 'bible'));
    final shelf = await shelfWith([greek(), genesis]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await tester.tap(find.byWidgetPredicate((w) => w is PopupMenuItem<String> && w.value == 'gen'));
    await tester.pumpAndSettle();
    expect(find.text('Title of gen contains none of these passages'), findsOneWidget);
    expect(shelf.beside, isEmpty);
  });

  testWidgets('a quotation is checked', (tester) async {
    await show(tester, await shelfWith([greek()]), phone);
    await tester.tap(find.text('Quotations'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'εν αρχη');
    await tester.tap(find.text('Check the quotation'));
    await tester.pumpAndSettle();
    expect(find.text('The same words, spelled differently'), findsOneWidget);
    expect(find.text('John 1:1, Title of gnt'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'εν τελει λογος λογος');
    await tester.tap(find.text('Check the quotation'));
    await tester.pumpAndSettle();
    expect(find.text('τελει'), findsOneWidget);
    expect(find.text('3 more words differ only in accents or spelling.'), findsOneWidget);
  });

  testWidgets('works with large text and screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await show(tester, await shelfWith([greek(), lexicon()]), phone);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    tester
        .getSemantics(find.bySemanticsLabel('Details of John 1:1').first)
        .owner!
        .performAction(
          tester.getSemantics(find.bySemanticsLabel('Details of John 1:1').first).id,
          SemanticsAction.tap,
        );
    await tester.pumpAndSettle();
    expect(find.text('Word by word'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('all texts are searched at once, other spellings on request', (tester) async {
    await show(tester, await shelfWith([greek(), latin(), lexicon()]), phone);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    Future<void> search(String query) async {
      await tester.enterText(find.byType(TextField), query);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    await search('λογος');
    expect(find.text('Title of gnt'), findsOneWidget);
    expect(find.text('Nothing in Title of vulgate'), findsOneWidget);
    await tester.tap(find.text('All 78 passages'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Found in 78 passages'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await search('prinzipio');
    expect(find.text('Nothing found'), findsOneWidget);
    await search('principyo');
    expect(find.text('Nothing found'), findsOneWidget);
    await tester.tap(find.text('Include other spellings'));
    await tester.pumpAndSettle();
    expect(find.text('Title of vulgate'), findsOneWidget);
    await search('"offen');
    expect(find.textContaining('Unclosed'), findsOneWidget);
  });

  test('other spellings are asked for word by word', () {
    expect(
      withOtherSpellings('"in principio" -caelum NEAR/5 λόγος'),
      '"in~ principio~" -caelum~ NEAR/5 λόγος~',
    );
    expect(withOtherSpellings('lemma:λόγος caelum~ a* ..2'), isNull);
  });

  test('words are linked in an isolate', () async {
    final texts = [
      for (final (id, language, text) in [('a', 'la', 'deus dixit'), ('b', 'de', 'Gott sprach')])
        importVerseLines(text, 'JHN 1:1', info(id, language, 'bible')).pack.build(),
    ];
    final bytes = await linkWords((source: texts[0], translation: texts[1], helpers: []), (_) {});
    expect(Pack.open(bytes).layerNames, contains('link:a'));
  });

  testWidgets('word by word, with a translation that gets linked', (tester) async {
    ImportResult verses(String id, String language, List<String> text) => importVerseLines(
      text.join('\n'),
      [for (var i = 1; i <= text.length; i++) 'JHN 1:$i'].join('\n'),
      info(id, language, 'bible'),
    );
    final shelf = await shelfWith([
      verses('gr', 'grc', ['θεὸς ἔκτισεν', 'θεὸς εἶπεν', 'ἄνθρωπος εἶπεν', 'ἄνθρωπος ἔκτισεν']),
      verses('de', 'de', ['Gott schuf', 'Gott sprach', 'Mensch sprach', 'Mensch schuf']),
    ]);
    shelf.beside['gr'] = 'de';
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of gr'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Word by word'));
    await tester.pumpAndSettle();
    expect(find.text('ektisen'), findsNWidgets(2));
    expect(find.textContaining('not linked to this text yet'), findsOneWidget);

    await tester.tap(find.text('Link the words'));
    await tester.pumpAndSettle();
    expect(find.text('Link the words'), findsNothing);
    expect(find.text('schuf', findRichText: true), findsNWidgets(2));

    await tester.tap(find.text('ektisen').first);
    await tester.pumpAndSettle();
    final beside = tester.widget<PassageText>(find.byType(PassageText).first);
    expect(beside.pack.text(beside.counterparts.single, beside.counterparts.single + 1), 'schuf');

    await tester.tap(find.text('Transliteration'));
    await tester.pumpAndSettle();
    expect(find.text('ektisen'), findsNothing);
  });

  testWidgets('a machine translates a section, and it stands beside the text', (tester) async {
    final shelf = await shelfWith([greek()])
      ..readers = ['de'];
    await show(tester, shelf, const Size(1000, 900));
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Translate by machine…'));
    await tester.pumpAndSettle();
    expect(find.textContaining('can be wrong in any place'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Download the model'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, {'many-languages'});
    await tester.tap(find.text('Translate on this device'));
    await tester.pumpAndSettle();
    // Back in the text, with the translation of chapter 1 beside it.
    final id = machineId('gnt', 'de');
    final made = await shelf.open(id);
    expect(made.passageCount, 79);
    expect(made.passageText(0), 'Wort Wort');
    expect(made.info.edition, contains('not checked'));
    expect(find.textContaining('Wort', findRichText: true), findsWidgets);
    expect(find.textContaining('Translated by a machine'), findsOneWidget);
    // More of the text joins what is there.
    await shelf.translateInto(
      'gnt',
      shelf.machinesFor((await shelf.open('gnt')).info, 'de').single,
      'de',
      [79],
    );
    expect((await shelf.open(id)).passageCount, 80);
    expect(shelf.translating, isEmpty);
  });

  testWidgets('the pane offers what fits, and translates a passage', (tester) async {
    final shelf = await shelfWith([greek()]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    expect(find.text('Dictionaries'), findsWidgets);
    expect(find.text('Wiktionary: Ancient Greek, with English definitions'), findsOneWidget);
    expect(find.textContaining('Wiktionary: Latin'), findsNothing);

    await tester.tapOnText(find.textRange.ofSubstring('λόγος').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Translate'));
    await tester.tap(find.text('Translate'));
    await tester.pumpAndSettle();
    expect(find.text('Set up a service'), findsOneWidget);
    await shelf.getModel(models.firstWhere((m) => m.id == 'many-languages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Translate'));
    await tester.tap(find.text('Translate'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Machine translation, not checked.'), findsOneWidget);
    await tester.ensureVisible(find.text('Hide the translation'));
    await tester.tap(find.text('Hide the translation'));
    await tester.pumpAndSettle();
    expect(find.text('Show the translation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a program analyses the words of a text', (tester) async {
    final shelf = await shelfWith([importPlain('Arma virumque cano.', info('aen', 'la', 'plain'))]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of aen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Analyse'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, {'words-la'});
    expect(find.textContaining('Analysed by a program: LatinCy'), findsOneWidget);
    await tapWord(tester, 'cano');
    await tester.pumpAndSettle();
    expect(find.text('noun, nominative, plural'), findsOneWidget);
    expect(find.text('Depends on: Arma (subject)'), findsOneWidget);
    expect(find.text('Found by a program, not checked'), findsOneWidget);
  });

  testWidgets('no service translates unless it is chosen', (tester) async {
    final shelf = await shelfWith([greek()]);
    expect(shelf.service, isNull);
    await shelf.setService(TranslationService(ServiceKind.chat, key: 'k'));
    // Without a model it cannot be used.
    expect(shelf.machinesFor(info('gnt', 'grc', 'bible'), 'de'), isEmpty);
    await shelf.setService(TranslationService(ServiceKind.myMemory));
    expect(
      shelf.machinesFor(info('gnt', 'grc', 'bible'), 'de').single.title,
      'api.mymemory.translated.net',
    );
    await shelf.load();
    expect(shelf.service!.kind, ServiceKind.myMemory);
  });

  testWidgets('a translation divided differently is matched', (tester) async {
    const words = ['unum', 'duo', 'tres', 'quattuor', 'quinque', 'sex'];
    const german = ['eins', 'zwei', 'drei', 'vier', 'fünf', 'sechs'];
    String line(List<String> from, int i) =>
        [for (var k = 0; k < 5; k++) from[(i * 7 + k * k + i ~/ 5) % 6]].join(' ');
    final shelf = await shelfWith([
      importPlain(
        [for (var i = 0; i < 60; i++) '${line(words, i)}.'].join('\n\n'),
        info('la', 'la', 'plain'),
      ),
      importPlain(
        [
          for (var i = 0; i < 60; i += 4)
            [for (var k = i; k < i + 4; k++) '${line(german, k)}.'].join(' '),
        ].join('\n\n'),
        info('de', 'de', 'plain'),
      ),
    ]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of la'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await tester.tap(find.byWidgetPredicate((w) => w is PopupMenuItem<String> && w.value == 'de'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Match the sentences'));
    await tester.pumpAndSettle();
    expect(shelf.beside, {'la': 'de-as-la'});
    final source = await shelf.open('la'), made = await shelf.open('de-as-la');
    expect(made.passageCount, 60);
    expect(made.passageText(9).trim(), '${line(german, 9)}.');
    expect(linked(source, made), isTrue);
  });

  testWidgets('similar passages are found when asked for', (tester) async {
    ImportResult text(String id, String last) => importPlain(
      [for (var i = 0; i < 300; i++) 'verbum$i alia$i', last].reversed.join('\n\n'),
      info(id, 'la', 'plain'),
    );
    await show(
      tester,
      await shelfWith([
        text('one', 'Lucerna pedibus meis verbum tuum'),
        text('two', 'quod lucerna verbum sit pedibus meis'),
      ]),
      desktop,
    );
    await tester.tap(find.text('Title of one'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Details of 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find similar passages'));
    await tester.pumpAndSettle();
    expect(find.text('1 · Title of two'), findsOneWidget);
  });

  testWidgets('dictionary forms are found', (tester) async {
    final shelf = await shelfWith([importPlain('verba verbo', info('la', 'la', 'plain')), greek()]);
    await show(tester, shelf, desktop);
    // Its words have been analysed already.
    await tester.tap(find.byTooltip('More about Title of gnt'));
    await tester.pumpAndSettle();
    expect(find.text('Find dictionary forms'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More about Title of la'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find dictionary forms'));
    await tester.pumpAndSettle();
    expect(shelf.has('latin-forms'), isTrue);
    expect((await shelf.open('la')).layer('lemma')!.value(0), 'verbum');
    expect(shelf.items.firstWhere((i) => i.info.id == 'la').lemmas, isTrue);
  });

  testWidgets('words are counted', (tester) async {
    final text = [
      for (var i = 0; i < 30; i++) 'pax et lux',
      for (var i = 0; i < 5; i++) 'mare magnum est',
    ].join('\n\n');
    final shelf = await shelfWith([importPlain(text, info('la', 'la', 'plain'))]);
    await show(tester, shelf, desktop);
    final pack = await shelf.open('la');
    final context = tester.element(find.byType(Scaffold).first);
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => SearchPage(pack: pack, query: 'mare'),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Most telling first'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Words that often stand near'), findsOneWidget);
    expect(find.text('magnum'), findsOneWidget);
    // Not more frequent near the word than elsewhere.
    expect(find.text('pax'), findsNothing);
    await tester.tap(find.text('magnum'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Found in 5 passages'), findsOneWidget);
  });

  testWidgets('passages are found by their meaning', (tester) async {
    final shelf = await shelfWith([
      importPlain('Nox erat in terra.\n\nFiat lux et facta est.', info('la', 'la', 'plain')),
      importPlain('Die Nacht war kalt.\n\nEs werde Licht im Haus.', info('de', 'de', 'plain')),
      importPlain('Es werde Licht.', info('la-de-machine', 'de', 'plain')),
    ]);
    await show(tester, shelf, desktop);
    Navigator.of(tester.element(find.byType(Scaffold).first))
        .push(MaterialPageRoute<void>(builder: (_) => const MeaningPage()))
        .ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download the model').first);
    await tester.pumpAndSettle();
    // Machine translations are not worth searching.
    expect(find.text('Prepare'), findsNWidgets(2));
    // What was asked before is searched for as soon as a text is ready.
    await tester.enterText(find.byType(TextField), 'Licht');
    await tester.tap(find.text('Prepare').first);
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsOneWidget);
    expect(find.textContaining('Fiat lux', findRichText: true), findsOneWidget);
    // Removing a text also removes what was prepared.
    expect(shelf.prepared.keys, ['la']);
    await shelf.remove('la');
    expect(shelf.prepared, isEmpty);
    expect(await shelf.readDirections('la', 'meaning'), isNull);
  });
}
