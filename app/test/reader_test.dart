import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crispfolio/pages/about_page.dart';
import 'package:crispfolio/pages/settings_page.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart' show analysisFor;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('Arabic copy, declension and direct root concordance', (tester) async {
    final text = PackBuilder(info('munqidh', 'ar', 'plain'))
      ..passage('1.7')
      ..token('باختياري', after: ' ')
      ..token(
        'وحيلتي',
        after: '، ',
        layers: {
          'camelCandidates': jsonEncode([
            for (final cas in ['g', 'n', 'a'])
              {
                'lex': 'حِيلَة',
                'root': 'ح.و.ل',
                'pos': 'noun',
                'diac': 'وَحِيلَتِي',
                'gen': 'f',
                'num': 's',
                'cas': cas,
              },
          ]),
        },
      )
      ..token('وحتى', after: '.');
    final shelf = await shelfWith([ImportResult(text)]);
    await show(tester, shelf, desktop, route: '/read/munqidh/1.7');
    await tapWord(tester, 'وحيلتي');
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'Clipboard.setData') copied = call.arguments['text'] as String;
      return null;
    });
    await tapVisible(tester, find.byTooltip('Copy word'));
    expect(copied, 'وحيلتي');
    await tapVisible(tester, find.byTooltip('Copy phrase'));
    await tapVisible(tester, find.byTooltip('Extend').first);
    await tapVisible(tester, find.byTooltip('Extend').last);
    await tapVisible(tester, find.text('Copy'));
    expect(copied, 'باختياري وحيلتي، وحتى');
    expect(find.textContaining('genitive / nominative / accusative'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Declension'));
    expect(find.byType(DataTable), findsNWidgets(2));
    await tapVisible(tester, find.text('Close'));
    await tapVisible(tester, find.byTooltip('Root concordance · حول'));
    expect(find.text('Root concordance · حول'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Gegenstand shows one dependency and a collapsible spaCy analysis', (tester) async {
    final edition = info('weiss', 'de', 'plain');
    final model = analysisFor(edition).single;
    final text = PackBuilder(edition.withNotes(['A program analysed the words: ${model.credit}']))
      ..passage('1.intro.27')
      ..token('auf', after: ' ', layers: {'pos': 'ADP', 'relation': 'root'})
      ..token(
        'Gegenstand',
        layers: {
          'lemma': 'Gegenstand',
          'pos': 'NOUN',
          'morph': 'Case=Acc|Gender=Masc|Number=Sing',
          'head': '0',
          'relation': 'nk',
        },
      );
    final shelf = await shelfWith([ImportResult(text)]);
    await shelf.getModel(model);
    shelf.studyLayouts['word'] = {'word': 'closed'};
    await show(tester, shelf, desktop, route: '/read/weiss/1.intro.27');
    await tapWord(tester, 'Gegenstand');
    final heading = find.text('Word analysis · spaCy');
    final link = find.text('part of the noun phrase → auf');
    expect(link, findsNothing);
    await tapVisible(tester, heading);
    expect(link, findsOneWidget);
    expect(find.textContaining('accusative'), findsOneWidget);
    expect(find.textContaining('Depends on:'), findsNothing);
    expect(find.text('from Gegenstand', findRichText: true), findsNothing);
    expect(find.textContaining('Vocabulary status'), findsNothing);
    expect(find.text('Analysis model'), findsNothing);
    expect(find.text('Edit UD treebank'), findsNothing);
    expect(find.text('Add apparatus entry'), findsNothing);
    expect(find.byTooltip('The sentence as a tree'), findsOneWidget);
    final icon = tester.widget<Icon>(
      find.descendant(
        of: find.byTooltip('Learn this word'),
        matching: find.byIcon(Icons.school_outlined),
      ),
    );
    expect(icon.color, Colors.grey);
    await tapVisible(tester, find.byTooltip('Technical metadata').first);
    expect(find.text('words-de'), findsOneWidget);
    await tapVisible(tester, find.text('Remove'));
    await tapVisible(tester, find.text('Remove'));
    expect(shelf.installedModels, isEmpty);
    expect(link, findsOneWidget);
    await tapVisible(tester, heading);
    expect(link, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('word, passage and study retain class and features without a lemma', (tester) async {
    final text = PackBuilder(info('parse-fr', 'fr', 'bible'))
      ..passage('GEN.1.1')
      ..token(
        'lisons',
        layers: {'pos': 'VERB', 'morph': 'Tense=Pres|Mood=Ind|Person=1|Number=Plur'},
      );
    await show(
      tester,
      await shelfWith([ImportResult(text)]),
      desktop,
      route: '/read/parse-fr/GEN.1.1',
    );
    const parse = 'verb, present, indicative, 1st person, plural';
    await tapWord(tester, 'lisons');
    expect(find.text(parse), findsOneWidget);
    expect(find.text('Analysis model'), findsNothing);
    await tapVisible(tester, find.byTooltip('Word study'));
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text(parse)), findsWidgets);
    expect(find.text('lisons (1)'), findsOneWidget);
    await tapVisible(tester, find.text('Close'));
    await tapVisible(tester, find.text('Study current passage'));
    await selectStudyTask(tester, 'Words');
    await tester.pumpAndSettle();
    expect(find.textContaining(parse), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a plain modern edition offers analysis without installing a model', (tester) async {
    final text = PackBuilder(info('plain-de', 'de', 'plain'))
      ..passage('1.1')
      ..token('lesen');
    final shelf = await shelfWith([ImportResult(text)]);
    await show(tester, shelf, desktop, route: '/read/plain-de/1.1');
    await tapWord(tester, 'lesen');
    await tapVisible(tester, find.text('Analysis model'));
    expect(find.text('Analyse'), findsOneWidget);
    expect(shelf.installedModels, isEmpty);
    expect(tester.takeException(), isNull);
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

      await tapVisible(tester, find.byTooltip('Find all forms in this text'));
      expect(find.textContaining('Found in 1 passage,'), findsOneWidget);
    });
  }

  for (final size in [const Size(320, 640), phone, desktop]) {
    testWidgets('a word study shows the forms in tables ($size)', (tester) async {
      final builder = PackBuilder(info('forms', 'grc', 'bible'));
      for (final (i, (form, morph)) in const [
        ('ἐπίστευσεν', 'V-AAI-3S'),
        ('ἐπίστευσαν', 'V-AAI-3P'),
        ('πιστεύοντὰς', 'V-PAP-APM'),
      ].indexed) {
        builder
          ..passage('JHN.1.${i + 1}')
          ..token(
            form,
            after: ' ',
            layers: {'lemma': 'πιστεύω', 'strong': 'G4100', 'morph': morph},
          );
      }
      await show(tester, await shelfWith([ImportResult(builder)]), size);
      await tester.tap(find.text('Title of forms'));
      await tester.pumpAndSettle();
      await tapWord(tester, 'ἐπίστευσεν');
      await tester.ensureVisible(find.byTooltip('Word study'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Word study'));
      await tester.pumpAndSettle();
      expect(find.text('Word study: πιστεύω · G4100'), findsOneWidget);
      expect(find.text('aorist active indicative (2)'), findsOneWidget);
      expect(find.text('present active participle, masculine (1)'), findsOneWidget);
      expect(find.text('3rd person'), findsOneWidget);
      final form = find.textContaining('ἐπίστευσαν\u200E');
      await tester.ensureVisible(form);
      await tester.pumpAndSettle();
      await tester.tap(form);
      await tester.pumpAndSettle();
      expect(find.textContaining('Found in 1 passage,'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the end of a book leads to the next one', (tester) async {
    ImportResult book(String id, String title) => ImportResult(
      PackBuilder(
          PackInfo.fromJson({
            ...info(id, 'la', 'plain').toJson(),
            'author': 'Varro',
            'title': title,
          }),
        )
        ..passage('1')
        ..token('Verba'),
    );
    await show(
      tester,
      await shelfWith([
        book('latin-library.varro-ll9', 'Lingua Latina VIIII'),
        book('latin-library.varro-ll10', 'Lingua Latina X'),
      ]),
      desktop,
    );
    await tester.tap(find.text('Lingua Latina VIIII').first);
    await tester.pumpAndSettle();
    // A search takes both, if somebody wants that.
    await tester.tap(find.byTooltip('Search in Lingua Latina VIIII'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'verba');
    await tester.tap(find.text('Search in all books of De lingua Latina'));
    await tester.pumpAndSettle();
    expect(find.text('Lingua Latina VIIII'), findsOneWidget);
    expect(find.text('Lingua Latina X'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next: Lingua Latina X'));
    await tester.pumpAndSettle();
    // It is the last one.
    expect(find.text('Lingua Latina X'), findsWidgets);
    expect(find.text('Lingua Latina VIIII'), findsNothing);
    expect(find.textContaining('Next: '), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the menu opens manuscripts of the work', (tester) async {
    ImportResult text(String id, String author, String title) => ImportResult(
      PackBuilder(
          PackInfo.fromJson({
            ...info(id, 'la', 'plain').toJson(),
            'author': author,
            'title': title,
          }),
        )
        ..passage('1')
        ..token('Utrum'),
    );
    await show(
      tester,
      await shelfWith([
        // It has another title there, and other works of his have no facsimile.
        text('bonaventure.sent', 'Bonaventura', 'Commentaria in quatuor libros Sententiarum'),
        text('bonaventure.other', 'Bonaventura', 'Breviloquium'),
      ]),
      desktop,
    );
    await tester.tap(find.text('Breviloquium').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Open facsimile'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Commentaria in quatuor libros Sententiarum').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Open facsimile'), findsNWidgets(3));
    await tester.tap(find.textContaining('Open facsimile').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Menu'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Munqidh keeps the selected CAMeL verb and weak root in both views', (tester) async {
    final text = PackBuilder(info('munqidh', 'ar', 'plain'))
      ..passage('1.8')
      ..token(
        'يتسع',
        after: ' ',
        layers: {
          'camelCandidates': jsonEncode([
            {
              'lex': 'ٱِتَّسَع',
              'diac': 'يَتَّسِعُ',
              'root': 'و.س.ع',
              'pos': 'verb',
              'gen': 'm',
              'num': 's',
              'vox': 'a',
              'mod': 'i',
            },
            {
              'lex': 'ٱِتَّسَع',
              'diac': 'يُتَّسَعُ',
              'root': 'و.س.ع',
              'pos': 'verb',
              'gen': 'm',
              'num': 's',
              'vox': 'p',
              'mod': 'i',
            },
          ]),
        },
      )
      ..token(
        'قال',
        layers: {
          'camelCandidates': jsonEncode([
            {
              'lex': 'قَال',
              'diac': 'قَالَ',
              'root': 'ق.و.ل',
              'pos': 'verb',
              'gen': 'm',
              'num': 's',
              'vox': 'a',
              'mod': 'i',
            },
          ]),
        },
      );
    final shelf = await shelfWith([ImportResult(text)]);
    await show(tester, shelf, desktop, route: '/read/munqidh/1.8');
    await tapWord(tester, 'يتسع');
    const parse = 'verb · imperfective · indicative · 3rd person · active · masculine · singular';
    expect(find.text(parse), findsOneWidget);
    expect(find.text('و س ع'), findsOneWidget);
    expect(find.text('Suggested analyses'), findsNothing);
    expect(find.text('VERB'), findsNothing);
    await tapVisible(tester, find.byTooltip('Word study'));
    expect(
      find.descendant(of: find.byType(AlertDialog), matching: find.text(parse)),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Close'));
    await tapWord(tester, 'قال');
    expect(
      find.text('verb · perfective · 3rd person · active · masculine · singular'),
      findsOneWidget,
    );
    expect(find.textContaining('indicative'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic details use an attested headword over a stored guess', (tester) async {
    final pack = PackBuilder(info('prophecy', 'ar', 'plain'))
      ..passage('1.1')
      ..token(
        'النبوة',
        after: ' ',
        layers: {
          'lemma': 'النب',
          'guess': 'yes',
          'camelCandidates': jsonEncode([
            {'lex': 'نُبُوَّة', 'diac': 'النُّبُوَّةُ', 'root': 'ن.ب.و', 'pos': 'noun'},
            for (var i = 1; i < 6; i++) {'lex': 'Reading $i'},
            {'diac': 'النُّبُوَّةِ', 'cas': 'g', 'ca': true},
          ]),
        },
      )
      ..token('حق', after: '.')
      ..passage('2.1')
      ..token('النب', after: '.', layers: {'lemma': 'النب'})
      ..passage('3.1')
      ..token('النبي', after: ' ')
      ..token('وبالنبوءة', after: '.');
    await show(tester, await shelfWith([ImportResult(pack)]), desktop);
    await tester.tap(find.text('Title of prophecy'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.byTooltip('Options')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Reading view'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Word by word'));
    await tester.pumpAndSettle();
    await tapInterlinear(tester, 'النبوة');

    expect(find.text('نُبُوَّة'), findsOneWidget);
    expect(find.text('ن ب أ'), findsOneWidget);
    expect(find.textContaining('Prophecy or prophethood'), findsOneWidget);
    expect(find.text('from النب', findRichText: true), findsNothing);

    expect(find.text('النُّبُوَّةُ'), findsOneWidget);
    expect(find.text('an-nubuwwatu'), findsOneWidget);
    expect(find.text('ن ب و'), findsOneWidget);
    final more = find.byTooltip('Other readings');
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.textContaining('ن.ب.و'), findsOneWidget);
    expect(find.text('النُّبُوَّةِ'), findsOneWidget);
    expect(find.text('genitive'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Rank readings'));
    await tester.pumpAndSettle();
    final contextual = find.text('CAMeLBERT-CA suggestion (experimental)');
    await tester.ensureVisible(contextual);
    await tester.pumpAndSettle();
    await tester.tap(contextual);
    await tester.pumpAndSettle();
    expect(find.text('an-nubuwwati'), findsOneWidget);
    expect(find.text('an-nubuwwatu'), findsNothing);
    final study = find.byTooltip('Word study');
    await tester.ensureVisible(study);
    await tester.tap(study);
    await tester.pumpAndSettle();
    expect(find.text('1 occurrence in this text'), findsOneWidget);
    expect(find.textContaining('النبوة حق'), findsWidgets);
    for (final (label, count) in [
      ('Headword concordance · نُبُوَّة', 2),
      ('Related headwords in Lane · ن ب أ', 3),
    ]) {
      final link = find.text(label);
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.text('$count of $count occurrences'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('1 occurrence in this text'), findsOneWidget);
    }
  });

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
      // Fields for addresses can be scrolled, too.
      scrollable: find
          .descendant(of: find.byType(SettingsPage), matching: find.byType(Scrollable))
          .first,
    );
    await tester.ensureVisible(find.text('About CrispFolio and Impressum'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About CrispFolio and Impressum'));
    await tester.pumpAndSettle();
    expect(find.textContaining('70190 Stuttgart'), findsOneWidget);
    expect(find.textContaining('Version $appVersion+$appBuild (gh '), findsOneWidget);
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $appVersion+$appBuild'));
  });

  testWidgets('another edition stands beside the text', (tester) async {
    final shelf = await shelfWith([greek(), latin()]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    // Only this text, the other edition, suggested core Bibles, machine translation, and more.
    expect(find.byType(PopupMenuItem<String>), findsAtLeastNWidgets(4));
    // A Gospel is not in the Hebrew Bible or the Septuagint.
    expect(find.textContaining('Novum Testamentum Graece ('), findsOneWidget);
    expect(find.textContaining('Biblia Hebraica'), findsNothing);
    await tester.tap(
      find.byWidgetPredicate((w) => w is PopupMenuItem<String> && w.value == 'vulgate'),
    );
    await tester.pumpAndSettle();
    expect(find.text('principio.', findRichText: true), findsOneWidget);
    expect(shelf.beside, {'gnt': 'vulgate'});
  });

  testWidgets('a commentary on the Talmud stands beside the line and under it', (tester) async {
    ImportResult text(String id, String title, String? author, Map<String, String> passages) {
      final b = PackBuilder(
        PackInfo(
          id: id,
          title: title,
          author: author,
          language: 'he',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Sefaria',
          source: 'none',
        ),
      );
      passages.forEach(
        (ref, word) => b
          ..passage(ref)
          ..token(word),
      );
      return ImportResult(b);
    }

    final shelf = await shelfWith([
      text('sefaria.bavli.berakhot', 'Berakhot', null, {
        '2a.1': 'מאימתי',
        for (var i = 2; i < 9; i++) '2a.$i': 'תנא',
      }),
      text('talmud-commentaries.rashi.berakhot', 'Rashi on Berakhot', 'Rashi', {'2a.1': 'קורין'}),
    ]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Berakhot'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show another text beside this one'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is PopupMenuItem<String> && w.value == 'talmud-commentaries.rashi.berakhot',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('קורין', findRichText: true), findsOneWidget);
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    expect(find.text('Study notes'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(DetailView), matching: find.text('קורין')),
      findsOneWidget,
    );
  });

  testWidgets('a text without the same books is not put beside', (tester) async {
    final genesis = importMacula([
      head,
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
    await tapVisible(tester, find.text('Title of gnt'));
    tester
        .getSemantics(find.bySemanticsLabel('Details of John 1:1').first)
        .owner!
        .performAction(
          tester.getSemantics(find.bySemanticsLabel('Details of John 1:1').first).id,
          SemanticsAction.tap,
        );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Reading view'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('the readings of the manuscripts are asked for on demand', (tester) async {
    final mark = importMacula([
      head,
      'MRK 1:1!1\tἈρχὴ\t \tἀρχή\t746\tN-NSF\tBeginning',
    ], info('gnt', 'grc', 'bible'));
    final asked = <Uri>[];
    await http.runWithClient(
      () async {
        await show(tester, await shelfWith([mark]), desktop);
        await tester.tap(find.text('Title of gnt'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('1').last);
        await tester.pumpAndSettle();
        expect(asked, isEmpty);
        await tester.tap(find.text('Ask Münster for the readings of the manuscripts'));
        await tester.pumpAndSettle();
        expect(find.text('υιου θεου'), findsOneWidget);
        expect(find.text('left out'), findsOneWidget);
        expect(find.textContaining('1020'), findsNothing);
        await tapVisible(tester, find.text('8 more'));
        expect(find.textContaining('1020'), findsOneWidget);

        // The whole verse, and who has which text of it.
        await tapVisible(tester, find.text('2 texts of the whole passage'));
        expect(find.textContaining('αρχη υιου θεου', findRichText: true), findsWidgets);

        // Selecting witness 01 fetches its single-manuscript transcription beside the text.
        await choose(tester, 'Witness', '01');
      },
      () => MockClient((request) async {
        asked.add(request.url);
        if (request.url.path.contains('/transcript/get/')) {
          return http.Response.bytes(
            utf8.encode(
              '<TEI><text><body><ab n="B02K1V1">'
              '<w>αρχη</w><w>του</w><w>ευαγγελιου</w><w>ιυ</w><w>χυ</w>'
              '<app><rdg type="orig"></rdg><rdg type="corr" hand="C1"><w>υυ</w><w>θυ</w></rdg></app>'
              '</ab></body></text></TEI>',
            ),
            200,
          );
        }
        final many = [for (var i = 1; i <= 20; i++) '10$i'].join(' ');
        return http.Response.bytes(
          utf8.encode(
            '<segments baselineReading="αρχη"><segment wordsegs="3">'
            '<segmentReading label="a" reading="υιου θεου" witnesses="$many"/>'
            '<segmentReading label="b" reading="om." witnesses="01* 038"/>'
            '</segment></segments>',
          ),
          200,
        );
      }),
    );
    expect(asked, hasLength(2));
    expect(asked.first.queryParameters['indexContent'], 'Mark.1.1');
    expect(asked.last.queryParameters['docID'], '20001');
    expect(asked.last.queryParameters['format'], 'teiraw');
    expect(find.text('Manuscript 01'), findsOneWidget);
    expect(find.text('αρχη του ευαγγελιου ιυ χυ'), findsOneWidget);
    expect(find.text('Correction: left out → υυ θυ (C1)'), findsOneWidget);
  });

  testWidgets('keyboard shortcuts switch tabs, bookmark, jump history and close details', (
    tester,
  ) async {
    final shelf = await shelfWith([greek()]);
    await show(tester, shelf, desktop);

    Future<void> chord(LogicalKeyboardKey modifier, LogicalKeyboardKey key) async {
      await tester.sendKeyDownEvent(modifier);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(modifier);
      await tester.pumpAndSettle();
    }

    // Ctrl+K switches to Search tab; Alt+1 returns to Texts.
    await chord(LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyK);
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex, 1);
    await chord(LogicalKeyboardKey.altLeft, LogicalKeyboardKey.digit1);
    expect(tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex, 0);

    // Open reader on desktop.
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();

    // Ctrl+B toggles bookmark on current passage.
    await chord(LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyB);
    expect(shelf.marks.map((m) => m.ref).toList(), ['JHN.1.1']);
    await chord(LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyB);
    expect(shelf.marks, isEmpty);

    // Open detail pane for a passage, then close it with Escape.
    await tester.tap(find.bySemanticsLabel('Details of John 1:2').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Mark this place'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Mark this place'), findsNothing);

    // Ctrl+K opens Go-to dialog; jump to John 2:1, then Alt+Left / Alt+Right navigate history.
    await chord(LogicalKeyboardKey.controlLeft, LogicalKeyboardKey.keyK);
    await tester.enterText(find.byType(TextField).last, 'John 2:1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(shelf.places['gnt'], 'JHN.2.1');

    await chord(LogicalKeyboardKey.altLeft, LogicalKeyboardKey.arrowLeft);
    expect(shelf.places['gnt'], 'JHN.1.1');
    await chord(LogicalKeyboardKey.altLeft, LogicalKeyboardKey.arrowRight);
    expect(shelf.places['gnt'], 'JHN.2.1');
  });
}
