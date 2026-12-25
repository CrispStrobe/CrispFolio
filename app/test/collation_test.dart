import 'package:crispfolio/pages/collation_page.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _latinPack(String id, String title, List<(String ref, List<String> words)> passages) {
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
  return ImportResult(b);
}

List<String> _shownText(WidgetTester tester) => [
  for (final w in tester.widgetList<RichText>(
    find.descendant(of: find.byType(PassageText), matching: find.byType(RichText)),
  ))
    w.text.toPlainText(),
];

void main() {
  testWidgets('reader toggles between edition layer and diplomatic text and shows counterpart', (
    tester,
  ) async {
    final diplomatic = Pack.open(
      _latinPack('ms-a', 'Codex A', const [
        ('f1r.1', ['ſcientia', 'quæſtio', 'ꝑfectio', 'est']),
      ]).pack.build(),
    );
    final expanded = expandDiplomatic(
      diplomatic,
      abbreviations: [AbbreviationRule(pattern: 'ꝑ', expansion: 'per', note: 'barred p')],
    );
    final shelf = await shelfWith([]);
    await shelf.add(expanded.bytes);

    await show(tester, shelf, desktop);
    await tester.tap(find.text('Codex A'));
    await tester.pumpAndSettle();

    // Edition text is shown by default when an edition layer exists.
    expect(_shownText(tester), ['scientia quaestio perfectio est.']);

    // WordDetails shows the diplomatic counterpart beneath the edition word.
    await tester.tapOnText(
      find.textRange.ofSubstring(
        'scientia',
        descendentOf: find.descendant(
          of: find.byType(PassageText).first,
          matching: find.byType(RichText),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Diplomatic text: ſcientia'), findsOneWidget);

    // Toggling Edition text off via Display dropdown reveals the diplomatic transcription.
    await tester.tap(find.byTooltip('Options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edition text').last);
    await tester.pumpAndSettle();
    expect(_shownText(tester), ['ſcientia quæſtio ꝑfectio est.']);
    expect(find.text('Edition text: scientia'), findsOneWidget);

    // Self-collation (Diplomatic → Edition) is available directly from ReaderBar.
    await tester.tap(find.text('Collate'));
    await tester.pumpAndSettle();
    expect(find.byType(CollationPage), findsOneWidget);
    expect(find.text('Diplomatic → Edition'), findsOneWidget);
    expect(find.textContaining('ꝑfectio → perfectio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CollationPage compares two witnesses, filters flags, and opens witness', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _latinPack('wit-a', 'Witness A', const [
        ('1.1', ['in', 'principio', 'erat', 'verbum', 'bonum']),
        ('1.2', ['et', 'deus', 'erat', 'verbum']),
      ]),
      _latinPack('wit-b', 'Witness B', const [
        ('1.1', ['in', 'principio', 'fuit', 'verbum']),
        ('1.2', ['et', 'deus', 'semper', 'erat', 'verbum']),
      ]),
    ]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Witness A'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Collate'));
    await tester.pumpAndSettle();
    expect(find.byType(CollationPage), findsOneWidget);
    expect(find.textContaining('erat → fuit'), findsOneWidget);
    expect(find.textContaining('− bonum'), findsOneWidget);
    expect(find.textContaining('+ semper'), findsOneWidget);

    // Filter to Omission only.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Omission (1)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('− bonum'), findsOneWidget);
    expect(find.textContaining('+ semper'), findsNothing);

    // Open witness from flag tile.
    await tester.tap(find.byTooltip('Open witness').first);
    await tester.pumpAndSettle();
    expect(find.text('Witness B'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('only texts in the same language are witnesses', () async {
    ImportResult named(String id, String language, {String references = 'plain'}) {
      final b = PackBuilder(
        PackInfo(
          id: id,
          title: id,
          language: language,
          licence: Licence.parse('CC0-1.0'),
          attribution: 'test',
          source: 'test',
          references: references,
        ),
      );
      b
        ..passage('1')
        ..token('verbum');
      return ImportResult(b);
    }

    final shelf = await shelfWith([
      named('latin', 'la'),
      named('english', 'en'),
      named('notes', 'en', references: 'commentary'),
    ]);
    expect(canCollate(shelf, await shelf.open('latin')), isFalse);
    expect(canCollate(shelf, await shelf.open('english')), isFalse);
    await shelf.add(named('vulgar', 'la-VA').pack.build());
    expect(canCollate(shelf, await shelf.open('latin')), isTrue);
  });
}
