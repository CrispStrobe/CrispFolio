import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:crispfolio/pages/search_all_page.dart';
import 'package:crispfolio/pages/term_concordance_page.dart';
import 'package:crispfolio/theme.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _edition(
  String id,
  String language,
  String title,
  String attribution,
  Map<String, String> passages,
) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: attribution,
      source: 'test',
      references: 'plain',
    ),
  );
  for (final entry in passages.entries) {
    b.passage(entry.key);
    for (final word in entry.value.split(RegExp(r'\s+'))) {
      if (word.isNotEmpty) b.token(word);
    }
  }
  return ImportResult(b);
}

void main() {
  testWidgets(
    'SearchAllPage opens TerminologyConcordancePage, filters across scripts, distinguishes reviewed vs suggestions, and jumps to passage',
    (tester) async {
      final shelf = await shelfWith([
        _edition('ar-farabi', 'ar', 'Al-Farabi On the Intellect', 'Critical Arabic Witness', {
          '1.1': 'وفي هذا الموضع يذكر العقل الفعال بوضوح',
          '1.2': 'والعلة الأولى مبدأ كل موجود',
        }),
        _edition('jrb-guide', 'jrb', 'Maimonides Dalala (Judaeo-Arabic)', 'Cairo Geniza Edition', {
          '2.4': 'אלעקל אלפעאל הו אלדי יכרג אלעקל מן אלקוה',
        }),
        _edition('la-aquinas', 'la', 'Thomas Aquinas Sentencia De anima', 'Leonine Open Witness', {
          '3.5': 'Oportet ponere intellectus agens in anima humana',
        }),
      ]);

      final concordance = TerminologyConcordance(
        attestations: [
          const TermAttestation(
            conceptId: 'active-intellect',
            language: 'la',
            matchedForm: 'intellectus agens',
            editionId: 'la-aquinas',
            editionTitle: 'Thomas Aquinas Sentencia De anima',
            ref: '3.5',
            passageExcerpt: 'Oportet ponere intellectus agens in anima humana',
            attribution: 'Leonine Open Witness',
            licence: 'CC0-1.0',
            confidence: 1.0,
            status: TermReviewStatus.reviewed,
          ),
        ],
      );

      // 1. Entry point from SearchAllPage.
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(home: SearchAllPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Terminology concordance'), findsOneWidget);
      await tester.tap(find.text('Terminology concordance'));
      await tester.pumpAndSettle();
      expect(find.byType(TerminologyConcordancePage), findsOneWidget);

      // 2. Open with a pre-recorded reviewed attestation alongside live candidates.
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            key: const ValueKey('concordance-direct'),
            theme: folioTheme(Brightness.light),
            home: TerminologyConcordancePage(concordance: concordance),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final list = find
          .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
          .first;
      expect(find.text('Active Intellect'), findsWidgets);
      // Reviewed equivalent and automatic suggestion are distinctly labelled.
      await tester.scrollUntilVisible(find.text('Critical Arabic Witness'), 200, scrollable: list);
      expect(find.text('Al-Farabi On the Intellect · 1.1 · Arabic (ar)'), findsOneWidget);
      expect(find.text('Critical Arabic Witness'), findsOneWidget);
      expect(find.textContaining('Automatic suggestion'), findsWidgets);
      await tester.scrollUntilVisible(find.text('Cairo Geniza Edition'), 200, scrollable: list);
      expect(find.text('Cairo Geniza Edition'), findsOneWidget);

      // 3. Filter to Reviewed equivalent only — hides unreviewed suggestions.
      final reviewedChip = find.widgetWithText(FilterChip, 'Reviewed equivalent');
      await tester.scrollUntilVisible(reviewedChip, -200, scrollable: list);
      await tester.ensureVisible(reviewedChip);
      await tester.tap(reviewedChip);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Leonine Open Witness'), 200, scrollable: list);
      expect(find.text('Leonine Open Witness'), findsOneWidget);
      expect(find.text('Critical Arabic Witness'), findsNothing);

      // Reset to All and promote an automatic suggestion to Reviewed.
      final allChip = find.widgetWithText(FilterChip, 'All');
      await tester.scrollUntilVisible(allChip, -200, scrollable: list);
      await tester.ensureVisible(allChip);
      await tester.tap(allChip);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Mark reviewed'), 200, scrollable: list);
      await tester.ensureVisible(find.text('Mark reviewed').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark reviewed').first);
      await tester.pumpAndSettle();
      expect(find.text('Reset to suggestion'), findsOneWidget);

      // 4. Cross-script search (Judaeo-Arabic query finds Active Intellect).
      await tester.scrollUntilVisible(find.byType(TextField), -200, scrollable: list);
      await tester.ensureVisible(find.byType(TextField));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'אלעקל אלפעאל');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ChoiceChip, 'Active Intellect'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'First Cause'), findsNothing);

      // 5. Jump directly back to the exact passage in the reader.
      await tester.scrollUntilVisible(find.text('Open passage in reader'), 200, scrollable: list);
      await tester.ensureVisible(find.text('Open passage in reader').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open passage in reader').first);
      await tester.pumpAndSettle();
      expect(find.byType(ReaderPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('TerminologyConcordancePage renders cleanly in German and French on a narrow phone', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _edition('ar-farabi', 'ar', 'Al-Farabi On the Intellect', 'Critical Arabic Witness', {
        '1.1': 'وفي هذا الموضع يذكر العقل الفعال بوضوح',
      }),
    ]);
    addTearDown(() => appLanguage = 'en');
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final (lang, title, badge) in const [
      ('de', 'Terminologiekonkordanz', 'Automatischer Vorschlag'),
      ('fr', 'Concordance terminologique', 'Suggestion automatique'),
    ]) {
      appLanguage = lang;
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(home: TerminologyConcordancePage(key: ValueKey(lang))),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining(badge),
        200,
        scrollable: find
            .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
            .first,
      );
      expect(find.textContaining(badge), findsWidgets);
      expect(tester.takeException(), isNull);
    }
  });
}
