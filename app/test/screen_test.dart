import 'dart:async';
import 'dart:io';

import 'package:crispfolio/pages/collections_page.dart';
import 'package:crispfolio/pages/export_page.dart';
import 'package:crispfolio/pages/screen_page.dart';
import 'package:crispfolio/pages/search_all_page.dart';
import 'package:crispfolio/pages/search_page.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Pack _latinDoc(String id, String title, List<(String ref, List<String> words)> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
      references: 'plain',
    ),
  );
  for (final (ref, words) in passages) {
    b.passage(ref);
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 == words.length ? '.' : ' ');
    }
  }
  return Pack.open(b.build());
}

void main() {
  testWidgets('ScreenPage inspects orthography issues, switches layers, and lists variants', (
    tester,
  ) async {
    final diplomatic = _latinDoc('ms-qa', 'Codex QA', const [
      ('f1r.1', ['ſcientia', 'quæſtio', 'ꝑfectio', 'caelum', 'coelum']),
      ('f1r.2', ['caelum', 'coelum', 'est']),
    ]);
    final expanded = expandDiplomatic(
      diplomatic,
      abbreviations: [AbbreviationRule(pattern: 'ꝑ', expansion: 'per', note: 'barred p')],
    );
    final shelf = await shelfWith([]);
    await shelf.add(expanded.bytes);

    await show(tester, shelf, desktop);
    await tester.tap(find.text('Codex QA'));
    await tester.pumpAndSettle();

    // Open ScreenPage from ReaderBar.
    await tester.tap(find.byTooltip('Check text'));
    await tester.pumpAndSettle();
    expect(find.byType(ScreenPage), findsOneWidget);
    expect(find.text('ſcientia'), findsOneWidget);
    expect(find.text('quæſtio'), findsAtLeastNWidgets(1));
    expect(find.text('ꝑfectio'), findsOneWidget);

    // Filter to Abbreviation marks only.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Abbreviation marks (1)'));
    await tester.pumpAndSettle();
    expect(find.text('ꝑfectio'), findsOneWidget);
    expect(find.text('ſcientia'), findsNothing);

    // Switch to Edition text layer — all mechanical issues are resolved.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Edition text'));
    await tester.pumpAndSettle();
    expect(find.text('No mechanical orthography issues found.'), findsOneWidget);

    // Spelling variants tab shows caelum (2) and coelum (2), tapping opens SearchPage.
    await tester.tap(find.text('Spelling variants (1)'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ActionChip, 'caelum (2)'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'coelum (2)'), findsOneWidget);

    await tester.tap(find.widgetWithText(ActionChip, 'coelum (2)'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ExportPage shows Edition text toggle only for packs with an edition layer', (
    tester,
  ) async {
    final diplomatic = _latinDoc('ms-ed', 'Codex Ed', const [
      ('1', ['ſcientia']),
    ]);
    final expanded = expandDiplomatic(diplomatic);
    final shelf = await shelfWith([greek()]);
    await shelf.add(expanded.bytes);

    await show(tester, shelf, desktop);
    final nav = tester.state<NavigatorState>(find.byType(Navigator));

    nav.push(MaterialPageRoute<void>(builder: (_) => ExportPage(shelf.packs[1])));
    await tester.pumpAndSettle();
    expect(find.text('Edition text'), findsOneWidget);

    nav.pop();
    await tester.pumpAndSettle();

    nav.push(MaterialPageRoute<void>(builder: (_) => ExportPage(shelf.packs[0])));
    await tester.pumpAndSettle();
    expect(find.text('Edition text'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QuotePage converts Latin-typed Arabic before checking quotation', (tester) async {
    final list = File('../packages/folio_tools/lib/arabic_words.xz').readAsBytesSync();
    final reader = LatinToArabic.read(list);
    final arabic = importPlain('ذهب الولد إلى المدرسة', info('ar-q', 'ar', 'plain'));
    final shelf = await shelfWith([arabic], arabicReader: () async => reader);

    await show(tester, shelf, phone);
    await tester.tap(find.text('Quotations'));
    await tester.pumpAndSettle();
    await tester.showKeyboard(find.byType(TextField));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(text: 'kitab', selection: TextSelection.collapsed(offset: 5)),
    );
    await tester.pump();
    expect(find.widgetWithText(ActionChip, 'كتاب'), findsOneWidget);

    await tester.tap(find.text('Check the quotation'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'كتاب');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ScreenPage lists HTR doubt annotations and jumps to the doubtful line', (
    tester,
  ) async {
    final page = ManuscriptPage(
      folio: '1r',
      image: '1r.jpg',
      width: 1000,
      height: 1400,
      regions: [
        ManuscriptRegion(
          id: 'r1',
          type: 'MainZone',
          lines: [
            ManuscriptLine(id: 'l1', text: 'In principio erat uerbum', confidence: 0.96),
            ManuscriptLine(id: 'l2', text: 'et uerbum erat apud dnm', confidence: 0.58),
          ],
        ),
      ],
    );
    final imported = importManuscriptPages([page], info('ms-doubt', 'la', 'plain'));
    final shelf = await shelfWith([imported]);

    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of ms-doubt'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Check text'));
    await tester.pumpAndSettle();
    expect(find.byType(ScreenPage), findsOneWidget);
    expect(find.text('Doubts (1)'), findsOneWidget);

    await tester.tap(find.text('Doubts (1)'));
    await tester.pumpAndSettle();
    expect(find.text('et uerbum erat apud dnm'), findsOneWidget);
    expect(find.textContaining('58 %'), findsOneWidget);

    // Tapping the doubtful line closes ScreenPage and returns to the reader.
    await tester.tap(find.text('et uerbum erat apud dnm'));
    await tester.pumpAndSettle();
    expect(find.byType(ScreenPage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ScreenPage opens at once for a long text and says what it finds in German', (
    tester,
  ) async {
    addTearDown(() => appLanguage = 'en');
    final long = _latinDoc('long', 'Codex longus', [
      ('1', ['ſcientia', for (var i = 0; i < 50000; i++) 'est']),
    ]);
    final shelf = await shelfWith([])
      ..language = 'de'
      ..speak();
    await show(tester, shelf, phone);
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(MaterialPageRoute<void>(builder: (_) => ScreenPage(pack: long))),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('langes s (ſ)'), findsOneWidget);
  });

  testWidgets('ScreenPage expands diplomatic text into an edition layer in-app', (tester) async {
    final shelf = await shelfWith([
      importPlain('ſcientia quæſtio ꝑfectio.', info('ms-raw', 'la', 'plain')),
    ]);

    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of ms-raw'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Check text'));
    await tester.pumpAndSettle();
    expect(find.text('Edition text'), findsNothing);
    expect(find.text('ſcientia'), findsOneWidget);

    await tester.tap(find.text('Expand edition'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Abbreviations (TSV)'),
      'ꝑ\tper\tliteral\tbarred p',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Expand'));
    await tester.pumpAndSettle();

    // Now switched to Edition text layer with all 3 issues resolved.
    expect(find.text('Edition text'), findsOneWidget);
    expect(find.text('No mechanical orthography issues found.'), findsOneWidget);
    final updated = await shelf.open('ms-raw');
    expect(updated.layerNames, contains(editionLayer));
    expect(updated.layer(editionLayer)!.value(0), 'scientia');
    expect(updated.layer(editionLayer)!.value(2), 'perfectio');
    expect(updated.layer('text')!.value(0), 'ſcientia');
    expect(tester.takeException(), isNull);
  });

  testWidgets('LibraryPage filters by localised language name and ScreenPage translates doubts', (
    tester,
  ) async {
    addTearDown(() => appLanguage = 'en');
    final page = ManuscriptPage(
      folio: '1r',
      image: '1r.jpg',
      width: 1000,
      height: 1400,
      regions: [
        ManuscriptRegion(
          id: 'r1',
          type: 'MainZone',
          lines: [ManuscriptLine(id: 'l1', text: 'et uerbum', confidence: 0.52)],
        ),
      ],
    );
    final shelf =
        await shelfWith([
            greek(),
            importManuscriptPages([page], info('ms-de', 'la', 'plain')),
          ])
          ..language = 'de'
          ..speak();

    await show(tester, shelf, desktop);
    await tester.enterText(find.byType(TextField), 'Altgriechisch');
    await tester.pump();
    expect(find.text('Title of gnt'), findsOneWidget);
    expect(find.text('Title of ms-de'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Latein');
    await tester.pump();
    expect(find.text('Title of ms-de'), findsOneWidget);

    await tester.tap(find.text('Title of ms-de'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Text prüfen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unsicher (1)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('geringe Erkennungssicherheit'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LibraryPage quick-search filters texts and jumps to full-text search', (
    tester,
  ) async {
    final shelf = await shelfWith([
      importPlain('In principio erat verbum.', info('vul', 'la', 'plain')),
      importPlain('Ἐν ἀρχῇ ἦν ὁ λόγος.', info('gnt', 'grc', 'plain')),
    ]);
    await show(tester, shelf, desktop);
    expect(find.text('Title of vul'), findsOneWidget);
    expect(find.text('Title of gnt'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'verbum');
    await tester.pumpAndSettle();
    expect(find.text('Search inside all texts for "verbum"'), findsOneWidget);
    expect(find.text('Search collections for "verbum"'), findsOneWidget);

    await tester.tap(find.text('Search inside all texts for "verbum"'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchAllPage), findsOneWidget);
    expect(find.textContaining('verbum', findRichText: true), findsWidgets);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search collections for "verbum"'));
    await tester.pumpAndSettle();
    expect(find.byType(CollectionsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
