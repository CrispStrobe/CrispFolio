import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:crispfolio/theme.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _manuscriptPack() {
  final b = PackBuilder(
    PackInfo(
      id: 'ms-latin-test',
      title: 'Codex Latinus Q',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test Diplomatic Transcription',
      source: 'test',
      references: 'plain',
    ),
  );
  b.passage('1');
  final t0 = b.tokenCount;
  b.token('In', after: ' ');
  final t1 = b.tokenCount;
  b.token('pncipio', after: ' ');
  final t2 = b.tokenCount;
  b.token('causa', after: ' ');
  final t3 = b.tokenCount;
  b.token('prima', after: ' ');
  final t4 = b.tokenCount;
  b.token('est', after: '.');

  b.annotations.addAll([
    Annotation('page', t0, t0, {'folio': '14v', 'column': 'b'}),
    Annotation('alternative', t1, t2, {'kind': 'expan', 'text': 'principio'}),
    // Transposition spanning [t2, t4) ("causa prima" -> "prima causa")
    Annotation('reading', t2, t4, {'wit': '#A', 'text': 'prima causa'}),
    // Overlapping uncertain substitution on [t3, t4) ("prima" -> "summa", cert=low)
    Annotation('reading', t3, t4, {'wit': '#B', 'text': 'summa', 'cert': 'low'}),
    // Non-overlapping omission on [t4, t4 + 1) ("est" -> "")
    Annotation('reading', t4, t4 + 1, {'wit': '#C', 'text': ''}),
  ]);
  return ImportResult(b);
}

void main() {
  testWidgets(
    'ManuscriptApparatusPanel filters by VariantKind (including transposition), toggles uncertain and overlapping readings, and expands abbreviations non-destructively',
    (tester) async {
      final shelf = await shelfWith([_manuscriptPack()]);
      final pack = await shelf.openTransient('ms-latin-test');

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            theme: folioTheme(Brightness.light),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ManuscriptApparatusPanel(pack: pack, passage: 0),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Shows count 4/4, folio anchor, transposition, overlapping span, and uncertain badge.
      expect(find.text('Manuscript apparatus (4/4)'), findsOneWidget);
      expect(find.text('fol. 14v, col. b'), findsWidgets);
      expect(find.text('causa prima → prima causa'), findsOneWidget);
      expect(find.text('prima → summa'), findsOneWidget);
      expect(find.text('est. → ∅'), findsOneWidget);
      expect(find.text('Uncertain'), findsOneWidget);
      expect(find.text('Overlapping span'), findsNWidgets(2));

      // Filter by Transposition only.
      await tester.tap(find.widgetWithText(FilterChip, 'Transposition'));
      await tester.pumpAndSettle();
      expect(find.text('Manuscript apparatus (1/4)'), findsOneWidget);
      expect(find.text('causa prima → prima causa'), findsOneWidget);
      expect(find.text('prima → summa'), findsNothing);
      expect(find.text('est. → ∅'), findsNothing);

      // Reset to All, then hide uncertain readings.
      await tester.tap(find.widgetWithText(FilterChip, 'All'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'Include uncertain'));
      await tester.pumpAndSettle();
      expect(find.text('Manuscript apparatus (3/4)'), findsOneWidget);
      expect(find.text('prima → summa'), findsNothing);
      expect(find.text('causa prima → prima causa'), findsOneWidget);

      // Combine Overlapping only + exclude uncertain -> leaves only the attested transposition.
      await tester.tap(find.widgetWithText(FilterChip, 'Overlapping only'));
      await tester.pumpAndSettle();
      expect(find.text('Manuscript apparatus (1/4)'), findsOneWidget);
      expect(find.text('causa prima → prima causa'), findsOneWidget);
      expect(find.text('est. → ∅'), findsNothing);

      // Re-include uncertain while Overlapping only is active -> shows both overlapping entries.
      await tester.tap(find.widgetWithText(FilterChip, 'Include uncertain'));
      await tester.pumpAndSettle();
      expect(find.text('Manuscript apparatus (2/4)'), findsOneWidget);
      expect(find.text('causa prima → prima causa'), findsOneWidget);
      expect(find.text('prima → summa'), findsOneWidget);

      // Non-destructive abbreviation expansion preview never mutates underlying Pack tokens.
      await tester.tap(find.widgetWithText(FilterChip, 'Show expanded abbreviations'));
      await tester.pumpAndSettle();
      expect(find.text('In principio causa prima est.'), findsOneWidget);
      expect(pack.passageText(0), 'In pncipio causa prima est.');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ManuscriptApparatusPanel renders cleanly in German and French on a narrow phone', (
    tester,
  ) async {
    final shelf = await shelfWith([_manuscriptPack()]);
    final pack = await shelf.openTransient('ms-latin-test');
    addTearDown(() => appLanguage = 'en');
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final (lang, heading, transLabel, overlapLabel) in const [
      ('de', 'Handschriftenapparat (4/4)', 'Umstellung', 'Nur überlappende'),
      ('fr', 'Apparat manuscrit (4/4)', 'Transposition', 'Chevauchements seuls'),
    ]) {
      appLanguage = lang;
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            key: ValueKey(lang),
            theme: folioTheme(Brightness.light),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: ManuscriptApparatusPanel(pack: pack, passage: 0),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(heading), findsOneWidget);
      expect(find.widgetWithText(FilterChip, transLabel), findsOneWidget);
      expect(find.widgetWithText(FilterChip, overlapLabel), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
