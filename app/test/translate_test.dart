import 'dart:typed_data';

import 'package:crispfolio/data/reading_view.dart';
import 'package:crispfolio/pages/meaning_page.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'quran_test.dart' show quran;
import 'support.dart';

class _RecordingService extends TranslationService {
  _RecordingService() : super(ServiceKind.chat, address: 'https://example.invalid', model: 'test');
  final requests = <(String, String, String)>[];

  @override
  Stream<MachinePassage> translate(
    Pack pack,
    List<int> passages,
    String target, {
    Guide guide = const Guide(),
  }) async* {
    requests.add((pack.passageText(passages.single), pack.info.language, target));
    yield (passage: passages.single, text: 'Translated gloss', links: const []);
  }
}

void main() {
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
    shelf
      ..linkAlone = false
      ..beside['gr'] = 'de';
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of gr'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reading view'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Word by word').last);
    await tester.pumpAndSettle();
    expect(interlinearRects(tester, 'ektisen'), hasLength(2));
    await tapVisible(tester, find.byTooltip('Choose word aligner'));
    expect(find.text('awesome-align-co (mBERT)'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Matching method'));
    await tapVisible(tester, find.text('SimAlign · itermax').last);
    expect(find.text('Mutual best matches with a second pass'), findsOneWidget);
    await tapVisible(tester, find.text('Cancel'));

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Link the words').last);
    await tester.pumpAndSettle();
    expect(interlinearRects(tester, 'schuf'), hasLength(2));

    await tapInterlinear(tester, 'ektisen');
    final beside = tester.widget<PassageText>(find.byType(PassageText).first);
    expect(beside.pack.text(beside.counterparts.single, beside.counterparts.single + 1), 'schuf');

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transliteration').last);
    await tester.pumpAndSettle();
    expect(interlinearRects(tester, 'ektisen'), isEmpty);
  });

  for (final (name, size) in [('a phone', const Size(360, 640)), ('a desktop', desktop)]) {
    testWidgets('a wrong link is corrected by hand on $name', (tester) async {
      ImportResult verses(String id, String language, List<String> text) => importVerseLines(
        text.join('\n'),
        [for (var i = 1; i <= text.length; i++) 'JHN 1:$i'].join('\n'),
        info(id, language, 'bible'),
      );
      final shelf = await shelfWith([
        verses('gr', 'grc', ['θεὸς ἔκτισεν', 'θεὸς εἶπεν', 'ἄνθρωπος εἶπεν', 'ἄνθρωπος ἔκτισεν']),
        verses('de', 'de', ['Gott schuf', 'Gott sprach', 'Mensch sprach', 'Mensch schuf']),
      ]);
      shelf
        ..linkAlone = false
        ..beside['gr'] = 'de'
        ..views['gr'] = ReadingView.words;
      await shelf.linkWords('gr', 'de');
      await show(tester, shelf, size);
      await tester.tap(find.text('Title of gr'));
      await tester.pumpAndSettle();
      Future<Set<int>> links() async =>
          linkedTo(await shelf.open('gr'), 1, 2, await shelf.open('de'));
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      expect(await links(), {1});
      await tapInterlinear(tester, 'ektisen');
      await tap(find.text('Correct the link'));
      expect(tester.getSize(find.widgetWithText(FilterChip, 'Gott')).height, greaterThan(40));
      await tap(find.widgetWithText(FilterChip, 'Gott'));
      await tap(find.widgetWithText(FilterChip, 'schuf'));
      await tap(find.text('Save'));
      expect(await links(), {0});
      expect(find.text('Correct the link'), findsOneWidget);

      await tap(find.text('Back to the link of the program'));
      expect(await links(), {1});
      expect(find.text('Back to the link of the program'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a model links the words better', (tester) async {
    ImportResult verse(String id, String language, String text) =>
        importVerseLines(text, 'JHN 1:1', info(id, language, 'bible'));
    final shelf = await shelfWith([
      verse('gr', 'grc', 'θεὸς μέγας ἔκτισεν'),
      verse('en', 'en', 'God truly made'),
    ]);
    shelf
      ..linkAlone = false
      ..beside['gr'] = 'en';
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of gr'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Reading view'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Word by word').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Link the words better'), findsNothing);
    await tester.tap(find.text('Link the words').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Link the words better').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Allow at least 1 min'), findsOneWidget);
    expect(find.textContaining('116 MB'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, isEmpty);

    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Link the words better').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Link'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, {'links'});
    final links = (await shelf.open('en')).layer(linkLayer('gr'))!;
    expect((links.value(0), links.value(2)), ('1', '3'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('words are linked without asking, by the model that is here', (tester) async {
    ImportResult verse(String id, String language, String text) =>
        importVerseLines(text, 'JHN 1:1', info(id, language, 'bible'));
    final texts = [
      verse('gr', 'grc', 'θεὸς μέγας ἔκτισεν'),
      verse('en', 'en', 'God truly made'),
      verse('de', 'de', 'Gott wirklich schuf'),
    ];
    final shelf = await shelfWith(texts);
    await shelf.getModel(linkModels.first);
    shelf.beside['gr'] = 'en';
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of gr'));
    await tester.pumpAndSettle();
    expect(find.text('Link the words'), findsNothing);
    final en = await shelf.open('en');
    expect(isLinkedBy(linkModels.first, (await shelf.open('gr')).info, en.info), isTrue);
    expect(en.layer(linkLayer('gr'))!.value(2), '3');

    // No model that is here knows German: the texts teach what they can.
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Only this text').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title of de').last);
    await tester.pumpAndSettle();
    expect((await shelf.open('de')).layerNames, contains(linkLayer('gr')));

    // Who does not want that is asked, and the choice is kept.
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Link words automatically').last);
    await tester.pumpAndSettle();
    expect(shelf.linkAlone, isFalse);
    await shelf.add(texts.last.pack.build());
    await tester.tap(find.byTooltip('Back').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title of gr'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Link the words'), findsOneWidget);
    expect((await shelf.open('de')).layerNames, isNot(contains(linkLayer('gr'))));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bible model for secular Greek requires explicit selection', (tester) async {
    final shelf = await shelfWith([importPlain('τίς οὗτος;', info('dialogue', 'grc', 'plain'))])
      ..readers = ['de'];
    await show(tester, shelf, desktop, route: '/read/dialogue/1');
    await tapVisible(tester, find.byTooltip('Show another text beside this one'));
    await tapVisible(tester, find.text('Translate by machine…'));
    expect(find.text('Download the model'), findsNothing);
    expect(find.textContaining('Modern Greek (el)'), findsOneWidget);
    expect(find.byTooltip('Set up a service'), findsOneWidget);
    expect(shelf.oneOffServices.map((s) => s.kind), [ServiceKind.lingva, ServiceKind.myMemory]);
    await tapVisible(tester, find.text('Try the Bible model'));
    expect(find.textContaining('OPUS-MT tc-bible-big'), findsWidgets);
    expect(find.text('Download the model'), findsOneWidget);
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
    expect(find.textContaining('can be wrong in any place'), findsNothing);
    await tapVisible(tester, find.byTooltip('Machine translation'));
    expect(find.textContaining('can be wrong in any place'), findsOneWidget);
    await tapVisible(tester, find.text('Close'));
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.text('Download the model'));
    expect(shelf.installedModels, {'many-languages'});
    await tapVisible(tester, find.text('Translate on this device'));
    // Back in the text, with the translation of chapter 1 beside it.
    final id = machineId('gnt', 'de');
    final made = await shelf.open(id);
    expect(made.passageCount, 79);
    expect(made.passageText(0), 'Wort Wort');
    expect(made.info.edition, contains('not checked'));
    expect(find.textContaining('Wort', findRichText: true), findsWidgets);
    expect(find.textContaining('Translated by a machine'), findsNothing);
    await tapVisible(tester, find.byTooltip('Machine translation'));
    expect(find.textContaining('Translated by a machine'), findsOneWidget);
    await tapVisible(tester, find.text('Close'));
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

  testWidgets('translates the notes too, and shows them with the original', (tester) async {
    final shelf =
        await shelfWith([
            importBlocks([
              Block('λόγος ἦν', notes: [(5, 'ὅρα τὸν νόμον')]),
              Block('θεὸς ἦν'),
            ], info('gnt', 'grc', 'bible')),
          ])
          ..readers = ['de'];
    await shelf.getModel(models.firstWhere((m) => m.id == 'many-languages'));
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Translate by machine…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Everything from here on'));
    await tester.ensureVisible(find.text('Also the notes'));
    await tester.tap(find.text('Also the notes'));
    await tester.pumpAndSettle();
    expect(find.text('Everything that is not translated yet (2)'), findsOneWidget);
    await tester.ensureVisible(find.text('Translate on this device'));
    await tester.tap(find.text('Translate on this device'));
    await tester.pumpAndSettle();
    final made = await shelf.open(machineId('gnt', 'de'));
    expect(made.passageCount, 2);
    expect(made.annotations.where((a) => a.type == 'note').single.data['text'], contains('Wort'));
    await tester.tap(find.bySemanticsLabel(RegExp('^Details of')).first);
    await tester.pumpAndSettle();
    expect(find.text('ὅρα τὸν νόμον'), findsNothing);
    await tapVisible(tester, find.text('Included with this edition'));
    expect(find.text('ὅρα τὸν νόμον'), findsOneWidget);
    expect(find.text('Translated by a machine'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the pane offers what fits, and translates a passage', (tester) async {
    final shelf = await shelfWith([greek()]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    expect(find.text('Dictionaries'), findsWidgets);
    // The New Testament lexicons precede general Greek in the four-item preview.
    await tapVisible(tester, find.byKey(const ValueKey(AidKind.dictionary)));
    expect(find.text('Wiktionary: Ancient Greek, with English definitions'), findsOneWidget);
    expect(find.textContaining('Wiktionary: Latin'), findsNothing);

    await tester.tapOnText(find.textRange.ofSubstring('λόγος').first);
    await tester.pumpAndSettle();
    final toggle = find.text('Translate John 1:2 → English');
    await tapVisible(tester, toggle);
    expect(find.text('Set up a service'), findsOneWidget);
    expect(find.text('Translate with lingva.ml'), findsOneWidget);
    expect(find.text('Translate with api.mymemory.translated.net'), findsOneWidget);
    await tapVisible(tester, find.text('Set up a service'));
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('LibreTranslate'), findsOneWidget);
    expect(find.text('OpenAI'), findsOneWidget);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await shelf.getModel(models.firstWhere((m) => m.id == 'many-languages'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.textContaining('Translate with OPUS-MT'));
    final result = find.text('Machine translation');
    expect(find.textContaining('Machine translation, not checked.'), findsNothing);
    await tapVisible(tester, result);
    expect(find.textContaining('Machine translation, not checked.'), findsOneWidget);
    await tapVisible(tester, find.text('Close'));
    expect(result, findsOneWidget);
    await tapVisible(tester, toggle);
    expect(result, findsNothing);
    await tapVisible(tester, toggle);
    expect(result, findsOneWidget);

    // Repeating the request with another provider replaces the saved verse.
    final service = _RecordingService();
    await shelf.setService(service);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Translate with example.invalid'));
    expect(service.requests, [('λόγος.', 'grc', 'en')]);
    final saved = await shelf.open(machineId('gnt', 'en'));
    expect(saved.passageText(saved.find('JHN.1.2').single), 'Translated gloss');
    expect(saved.info.attribution, contains('example.invalid'));
    expect(find.text('Translated gloss'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tafsir translates only the selected source passage on request', (tester) async {
    final commentary = importTafsir(
      '[{"ref":"١.١-٣","text":"تفسير"},{"ref":"۱.۴","text":"آخر"}]',
      PackInfo.fromJson({
        ...info('local-note', 'ar', 'plain').toJson(),
        'licence': 'LicenseRef-Unknown',
      }),
    );
    final service = _RecordingService();
    final shelf = await shelfWith([quran(), commentary]);
    await shelf.setService(service);
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Title of quran'));
    await tapVisible(tester, find.byTooltip('Menu'));
    await tapVisible(tester, find.text('Compare tafsīr'));
    await tapVisible(tester, find.text('Title of local-note'));
    await tapVisible(tester, find.text('Translate this note → English'));
    expect(service.requests, isEmpty);
    await tapVisible(tester, find.text('Translate with example.invalid'));
    expect(service.requests, [('تفسير', 'ar', 'en')]);
    expect(find.text('Translated gloss'), findsOneWidget);
    expect(shelf.has(machineId('local-note', 'en')), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a Glossa request translates only this note in the chosen language', (tester) async {
    final text = importPlain('In principio creavit', info('vulgata', 'la', 'plain'));
    text.pack.annotations.add(Annotation('note', 0, 1, {'text': 'Non dicit'}));
    final service = _RecordingService();
    final shelf = await shelfWith([text]);
    await shelf.setService(service);
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Title of vulgata'));
    await tapVisible(tester, find.bySemanticsLabel(RegExp('^Details of 1')));
    await tapVisible(tester, find.text('Included with this edition'));
    await tapVisible(tester, find.text('Translate this note → English'));
    await tapVisible(tester, find.text('Into English'));
    await tester.tap(find.text('Into German'));
    await tester.pumpAndSettle();
    expect(service.requests, isEmpty);
    await tapVisible(tester, find.text('Translate with example.invalid'));
    expect(service.requests, [('Non dicit', 'la', 'de')]);
    expect(find.text('Translated gloss'), findsOneWidget);
    expect(shelf.has(machineId('vulgata', 'de')), isFalse);
    await tapVisible(tester, find.text('Into German'));
    await tester.tap(find.text('Into English'));
    await tester.pumpAndSettle();
    expect(find.text('Translated gloss'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a program analyses the words of a text', (tester) async {
    final shelf = await shelfWith([importPlain('Arma virumque cano.', info('aen', 'la', 'plain'))]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of aen'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Analyse'));
    expect(shelf.installedModels, {'words-la'});
    expect(find.textContaining('LatinCy la_core_web_sm'), findsOneWidget);
    await tapWord(tester, 'cano');
    await tester.pumpAndSettle();
    expect(find.text('noun, nominative, plural'), findsOneWidget);
    expect(find.text('subject → Arma'), findsOneWidget);
    expect(find.textContaining('Depends on: Arma'), findsNothing);
    expect(find.text('Found by a program, not checked'), findsNothing);
  });

  testWidgets('programs of several sizes stand in one menu', (tester) async {
    final shelf = await shelfWith([importPlain('Arma virumque cano.', info('aen', 'la', 'plain'))]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of aen'));
    await tester.pumpAndSettle();
    expect(find.text('Analyse'), findsOneWidget);
    await choose(tester, 'Model', 'LatinCy la_core_web_md (Latin, vectors) · 70 MB');
    await tapVisible(tester, find.text('Analyse'));
    expect(shelf.installedModels, {'words-la-md'});
    expect(find.textContaining('LatinCy la_core_web_md'), findsOneWidget);
    // Another one can still do it again.
    await choose(tester, 'Model', 'LatinCy la_core_web_sm (Latin) · 19 MB');
    expect(find.text('Analyse'), findsOneWidget);
  });

  testWidgets('one model finds the names with everything else', (tester) async {
    final shelf = await shelfWith([importPlain('Arma virumque cano.', info('aen', 'la', 'plain'))]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of aen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('LatinCy la_core_web_sm'), findsOneWidget);
    const names = 'Find the names of persons, places and peoples';
    expect(find.text(names), findsNothing);
    await tapVisible(tester, find.text('Analyse'));
    // This one found none, as those did that were used before.
    expect(find.text(names), findsOneWidget);
    await tester.ensureVisible(find.text('Find').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find').last);
    await tester.pumpAndSettle();
    expect(find.text('The names in this text are marked'), findsOneWidget);
    expect(find.textContaining('LatinCy la_core_web_sm'), findsOneWidget);
    expect(shelf.installedModels, {'words-la'});
  });

  testWidgets('a program finds the names in a text', (tester) async {
    final shelf = await shelfWith([
      importPlain('Παῦλος δὲ ἦλθεν εἰς Ἀθήνας.', info('acts', 'grc', 'plain')),
    ]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of acts'));
    await tester.pumpAndSettle();
    // Above it stands the search for dictionary forms.
    expect(find.text('Find the names of persons, places and peoples'), findsOneWidget);
    final action = find.text('Find').last;
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(shelf.installedModels, {'names-grc'});
    // It is no analysis of the words.
    expect(find.textContaining('Analysed by a program'), findsNothing);

    await tester.ensureVisible(find.text('Show'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('Name of a person'), findsOneWidget);
    await choose(tester, 'Kinds of names', 'Places');
    expect(find.text('Παῦλος'), findsNothing);
    await tester.tap(find.text('Ἀθήνας'));
    await tester.pumpAndSettle();
    expect(find.text('Ἀθήνας&name:place'), findsOneWidget);
    expect(find.text('Found in 1 passage, 1 times in all'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapWord(tester, 'Παῦλος');
    await tester.pumpAndSettle();
    expect(find.text('Name of a person'), findsOneWidget);
    expect(find.text('Find all names of this kind'), findsOneWidget);
    expect(tester.takeException(), isNull);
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
    await tester.tap(find.text('Compare the meaning too'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Match the sentences'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, {'meaning'});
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
  testWidgets('a Bible is offered for the search by meaning without a model', (tester) async {
    final shelf = await shelfWith([
      importPlain('Es werde Licht im Haus.', info('luther', 'de', 'plain')),
      importPlain('Fiat lux et facta est.', info('la', 'la', 'plain')),
    ]);
    await show(tester, shelf, desktop);
    Navigator.of(tester.element(find.byType(Scaffold).first))
        .push(MaterialPageRoute<void>(builder: (_) => const MeaningPage()))
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text('Can be downloaded, 12 MB'), findsOneWidget);
    expect(find.text('For other texts and words of your own'), findsOneWidget);
    expect(find.text('Prepare'), findsOneWidget);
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
    // A text whose directions are lost is not said to be ready.
    final kept = (await shelf.readDirections('la', 'meaning'))!;
    await shelf.writeDirections('la', 'meaning', Uint8List(0));
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(find.text('Ready'), findsNothing);
    expect(find.text('Prepare'), findsNWidgets(2));
    await shelf.writeDirections('la', 'meaning', kept);
    await tester.tap(find.text('Prepare').first);
    await tester.pumpAndSettle();
    // Removing a text also removes what was prepared.
    expect(shelf.prepared.keys, ['la']);
    await shelf.remove('la');
    expect(shelf.prepared, isEmpty);
    expect(await shelf.readDirections('la', 'meaning'), isNull);
  });

  testWidgets('TranslatePage backend picker switches between local model and service', (
    tester,
  ) async {
    final shelf = await shelfWith([greek()])
      ..readers = ['de'];
    await shelf.setService(
      TranslationService(
        ServiceKind.chat,
        address: 'https://example.invalid',
        key: 'k',
        model: 'm',
      ),
    );
    await show(tester, shelf, const Size(1000, 900));
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();

    await chooseInMenu(tester, 'Machine translation');

    // Configured service is ready first; glossary/wishes are visible for chat services.
    expect(find.text('Backend'), findsOneWidget);
    expect(find.text('Translate with example.invalid'), findsOneWidget);
    expect(find.text('Glossary and wishes'), findsOneWidget);

    // Switch Backend dropdown to the downloadable on-device model.
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('OPUS-MT tc-bible-big').last);
    await tester.pumpAndSettle();

    expect(find.text('Download the model'), findsOneWidget);
    expect(find.text('Glossary and wishes'), findsNothing);

    // Technical metadata dialog opens from the (i) button beside the model selector.
    await tester.tap(find.byTooltip('Technical metadata').first);
    await tester.pumpAndSettle();
    expect(find.text('many-languages'), findsOneWidget);
    expect(find.text('Apache-2.0'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Downloading turns the same selection into a ready on-device translator.
    await tester.ensureVisible(find.text('Download the model'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Download the model'));
    await tester.pumpAndSettle();
    expect(find.text('Translate on this device'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
