import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/entries.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('wordnet equivalents are selectable with the exact bridge behind info', (
    tester,
  ) async {
    final shelf = await shelfWith([latin()]);
    final entry = <String, Object?>{
      'dictionary': 'vulgate',
      'headword': 'شيء',
      'text': 'Princeton WordNet 3.0 synset: 00001740-n',
      'pwn30': '00001740-n',
      'ili': 'i35545',
      'ciliCredit': 'Francis Bond · CC BY 4.0',
      'ciliSource': 'https://github.com/globalwordnet/cili',
      'wordnetLinks': [
        {
          'language': 'de',
          'dictionary': 'odenet',
          'licence': 'CC-BY-SA-4.0',
          'attribution': 'OdeNet',
          'source': 'https://github.com/hdaSprachtechnologie/odenet',
          'synset': 'odenet-123-n',
          'lemmas': ['Entität', 'Wesen'],
        },
      ],
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ShelfScope(
            shelf: shelf,
            child: SizedBox(width: 240, child: Entries([entry])),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('DE · Entität, Wesen'), findsOneWidget);
    expect(find.textContaining('00001740-n'), findsNothing);
    await tester.tap(find.byTooltip('WordNet sense'));
    await tester.pumpAndSettle();
    expect(find.textContaining('00001740-n → ILI i35545'), findsOneWidget);
    expect(find.textContaining('odenet-123-n'), findsOneWidget);
    expect(find.textContaining('Francis Bond'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'bidirectional WN-LMF links open info dialog safely and RTL Persian/Hebrew bodies align RTL',
    (tester) async {
      final dehkhoda =
          PackBuilder(
              PackInfo(
                id: 'dehkhoda-fa',
                title: 'Dehkhoda',
                language: 'fa',
                licence: Licence.parse('CC0-1.0'),
                attribution: 'DehkhodaProject',
                source: 'https://example.org/dehkhoda',
                references: 'lexicon',
              ),
            )
            ..passage('dehkhoda-1')
            ..token('حکمت', after: '\n', layers: const {'lemma': 'حکمت'})
            ..token('دانش و خرد و فلسفه', after: '\n');
      final shelf = await shelfWith([latin(), ImportResult(dehkhoda)]);

      final wnEntry = <String, Object?>{
        'dictionary': 'vulgate',
        'headword': 'entity',
        'text': 'that which is perceived',
        'wordnetLinks': [
          {
            'language': 'ar',
            'dictionary': 'arabic-wordnet',
            'licence': 'CC-BY-SA-3.0',
            'attribution': 'Arabic WordNet',
            'source': 'https://example.org/awn',
            'synset': '00001740-n',
            'ili': 'i35545',
            'lemmas': ['شيء'],
          },
        ],
      };
      final faEntry = <String, Object?>{
        'dictionary': 'dehkhoda-fa',
        'ref': 'dehkhoda-1',
        'headword': 'حکمت',
        'text': 'دانش و خرد و فلسفه',
        'reviewStatus': 'needs_review',
        'lexical': {
          'id': 'dehkhoda-1',
          'headword': 'حکمت',
          'language': 'fa',
          'structure': 'explicit',
          'provisional': true,
          'senses': [
            {
              'id': 'dehkhoda-1.s1',
              'order': 1,
              'definition': 'دانش و خرد و فلسفه',
              'labels': ['needs_review'],
            },
          ],
        },
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ShelfScope(
              shelf: shelf,
              child: SingleChildScrollView(
                child: SizedBox(width: 360, child: Entries([wnEntry, faEntry])),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // WN-LMF link info dialog works without pwn30/ciliCredit fields.
      await tester.tap(find.byTooltip('WordNet sense'));
      await tester.pumpAndSettle();
      expect(find.textContaining('arabic-wordnet · 00001740-n · i35545'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Dehkhoda Persian body renders RTL and suppresses redundant per-sense needs_review chip.
      final persianSense = tester.widget<SelectableText>(
        find.widgetWithText(SelectableText, 'دانش و خرد و فلسفه'),
      );
      expect(persianSense.textDirection, TextDirection.rtl);
      expect(find.text('needs_review'), findsNothing);
      expect(find.byKey(const ValueKey('ocr-review-badge-dehkhoda-fa')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
