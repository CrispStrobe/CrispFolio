import 'package:crispfolio/parts/arabic_root_summary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('DMG preserves weak, repeated and hamzated radicals', () {
    expect(arabicRootDmg('ح.و.ل'), 'ḥ-w-l');
    expect(arabicRootDmg('يقن'), 'y-q-n');
    expect(arabicRootDmg('ضلل'), 'ḍ-l-l');
    expect(arabicRootDmg('ن.ب.أ'), 'n-b-ʾ');
    expect(arabicRootDmg('دحرج'), 'd-ḥ-r-ǧ');
    expect(arabicRootDmg('NTWS'), isEmpty);
  });

  test('a family gloss is tied to an exact, attested dictionary member', () {
    CompactLexicalJson entry(String root, String lemma, String gloss) => {
      'root': root,
      'pos': 'verb',
      'lemma': lemma,
      'reference': 'chainbank_v1.3.csv:42',
      'definitions': [
        {'language': 'en', 'text': gloss},
      ],
    };
    final entries = [
      entry('كتم', 'كَتَمَ', 'hide'),
      entry('كتب', 'كَتَبَ', ''),
      entry('كتب', 'كَاتَبَ', 'correspond'),
      entry('كتب', 'كَتَبَ', 'write'),
    ];
    expect(chainBankRootExample('كتف', entries), isNull);
    expect(chainBankRootExample('كتب', entries.take(2)), isNull);
    final hit = chainBankRootExample('كتب', entries)!;
    expect(hit.word, 'كَتَبَ');
    expect(hit.gloss, 'write');
    expect(hit.source, contains('chainbank_v1.3.csv:42'));
  });

  testWidgets('ḥīla and ḥāla have separate senses and selectable DMG', (tester) async {
    Future<void> show(String lemma) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 260,
            child: ArabicRootSummary(root: 'حول', lemma: lemma),
          ),
        ),
      ),
    );
    Finder selectable(String text) =>
        find.byWidgetPredicate((w) => w is SelectableText && w.data == text);
    await show('حِيلَة');
    expect(selectable('ḥ-w-l'), findsOneWidget);
    expect(selectable('ḥāla'), findsOneWidget);
    expect(selectable('ḥīla'), findsOneWidget);
    expect(selectable('to change, to shift'), findsOneWidget);
    expect(selectable('stratagem, expedient'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Source evidence'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lane, Arabic–English Lexicon', findRichText: true), findsWidgets);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await show('حَال');
    expect(selectable('ḥ-w-l'), findsOneWidget);
    expect(selectable('stratagem, expedient'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
