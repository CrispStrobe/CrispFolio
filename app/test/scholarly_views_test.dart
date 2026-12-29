import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/main.dart';
import 'package:crispfolio/pages/terminology_page.dart';
import 'package:crispfolio/parts/entries.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _packText(String id, String title, String lang, String ref, String text) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: lang,
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Editorial fixture ($id)',
      source: 'fixture',
      references: 'numbers',
    ),
  );
  addPassage(b, ref, text);
  return ImportResult(b);
}

void main() {
  tearDown(() => appLanguage = 'en');

  testWidgets(
    'SCH-03: TerminologyPage and folio terms browse Active Intellect, distinguish reviewed vs automatic and open exact passage',
    (tester) async {
      final shelf = await shelfWith([
        _packText('farabi-ar', 'Al-Fārābī', 'ar', '1.4', 'وهو العقل الفعال الذي يخرج المعقولات'),
        _packText('guide-ja', 'Guide (Judaeo-Arabic)', 'ar', '2.4', 'פי אלעקל אלפעאל ואלנבוה'),
        _packText(
          'aquinas-la',
          'De unitate intellectus',
          'la',
          '1.2',
          'Et hic est intellectus agens',
        ),
      ]);
      addTearDown(shelf.dispose);

      // CLI command `terms` returns structured concept and real attributed attestations.
      final cli = await runCommand(shelf, 'terms', {'query': 'אלעקל אלפעאל'});
      final concepts = (cli['concepts'] as List).cast<Map<String, Object?>>();
      expect(concepts.single['id'], 'active-intellect');
      final cliAtts = (concepts.single['attestations'] as List).cast<Map<String, Object?>>();
      expect(
        cliAtts.map((a) => a['editionId']),
        containsAll(['farabi-ar', 'guide-ja', 'aquinas-la']),
      );

      // Seed one reviewed attestation alongside automatic candidates.
      final concordance = TerminologyConcordance(
        attestations: const [
          TermAttestation(
            conceptId: 'active-intellect',
            language: 'la',
            matchedForm: 'intellectus agens',
            editionId: 'aquinas-la',
            editionTitle: 'De unitate intellectus',
            ref: '1.2',
            passageExcerpt: 'Et hic est intellectus agens',
            attribution: 'Leonine review',
            licence: 'CC-BY-4.0',
            confidence: 1.0,
            status: TermReviewStatus.reviewed,
          ),
        ],
      );

      tester.view
        ..physicalSize = const Size(1100, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: TerminologyPage(concordance: concordance)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Active Intellect'), findsWidgets);
      expect(find.textContaining('العقل الفعّال'), findsOneWidget);
      expect(find.textContaining('השכל הפועל'), findsOneWidget);
      expect(find.textContaining('νοῦς ποιητικός'), findsOneWidget);
      expect(find.textContaining('intellectus agens'), findsWidgets);
      expect(find.textContaining('Reviewed equivalent'), findsOneWidget);
      expect(find.textContaining('Automatic suggestion'), findsWidgets);

      // Tapping an attestation navigates directly to that exact passage in ReaderPage.
      await tapVisible(tester, find.text('De unitate intellectus · 1.2'));
      await tester.pumpAndSettle();
      expect(find.textContaining('intellectus agens', findRichText: true), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('SCH-09: PassageDetails filters manuscript apparatus by variant type', (
    tester,
  ) async {
    final b = PackBuilder(
      PackInfo(
        id: 'ms-filter',
        title: 'Codex F',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Fixture',
        source: 'fixture',
        references: 'numbers',
      ),
    );
    b.passage('1');
    b.token('verbum', after: ' ');
    b.token('erat', after: ' ');
    b.token('apud', after: ' ');
    b.token('Deum', after: '.');
    b.annotations.addAll([
      Annotation('reading', 0, 2, {'wit': '#A', 'text': 'erat verbum'}), // transposition
      Annotation('reading', 3, 4, {'wit': '#B', 'text': 'Dominum'}), // substitution
      Annotation('unclear', 1, 2, {'reason': 'faded'}), // uncertain
    ]);

    final shelf = await shelfWith([ImportResult(b)]);
    addTearDown(shelf.dispose);

    tester.view
      ..physicalSize = const Size(1200, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/ms-filter/1'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Details of 1').first);
    await tester.pumpAndSettle();

    // All three variants are visible initially, plus filter chips.
    expect(find.text('All variants'), findsOneWidget);
    expect(find.text('Transposition'), findsOneWidget);
    expect(find.text('Substitution'), findsOneWidget);
    expect(find.text('Uncertain'), findsOneWidget);
    expect(find.textContaining('erat verbum'), findsOneWidget);
    expect(find.textContaining('Dominum'), findsOneWidget);

    // Filter to Transposition only.
    await tapVisible(tester, find.text('Transposition'));
    await tester.pumpAndSettle();
    expect(find.textContaining('erat verbum'), findsOneWidget);
    expect(find.textContaining('Dominum'), findsNothing);

    // Reset to All variants.
    await tapVisible(tester, find.text('All variants'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dominum'), findsOneWidget);
  });
}
