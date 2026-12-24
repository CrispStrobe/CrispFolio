import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult verses(String id, List<String> verses) => importMacula([
  head,
  for (final (v, text) in verses.indexed)
    for (final (i, w) in text.split(' ').indexed)
      'JHN 1:${v + 1}!${i + 1}\t$w\t${v == 0 && i == 0 ? ', ' : ' '}\t\t\t\t',
], info(id, 'grc', 'bible'));

void main() {
  for (final size in [phone, desktop]) {
    testWidgets('accents are added in the reader, explained and hidden ($size)', (tester) async {
      final shelf = await shelfWith([
        verses('edition', [
          'λόγος ἦν ἐκεῖ',
          'λόγος ἦν ἐκεῖ',
          'τίς λέγει',
          'τίς λέγει',
          'λέγει τις λόγος',
        ]),
        verses('bare', ['λογος ην τις εκει', 'ζωη ην']),
      ]);
      await show(tester, shelf, size);
      await tester.tap(find.text('Title of bare'));
      await tester.pumpAndSettle();
      if (size == phone) {
        await tester.tap(find.byTooltip('More places and facts'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dictionaries and other aids'));
        await tester.pumpAndSettle();
      }
      const offer = 'Add the accents and breathings that this text leaves out';
      await tester.tap(
        find.descendant(
          of: find.ancestor(of: find.text(offer), matching: find.byType(Row)).first,
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Points and accents were added to this text by a program'), findsOneWidget);
      if (size == phone) {
        await tester.tapAt(const Offset(200, 20));
        await tester.pumpAndSettle();
      }

      // The first verse, with what stands between the words, and the second.
      expect(_shown(tester), [compose('λόγος, ἦν τίς ἐκεῖ'), compose('ζωη ἦν')]);
      final pack = await shelf.open('bare');
      expect(pack.text(0, 4).trim(), 'λογος, ην τις εκει');
      expect(hasAddedMarks(pack.info), isTrue);

      // What is doubtful is grey, here and word for word.
      final grey = Theme.of(tester.element(find.byType(PassageText).first)).colorScheme;
      expect(_styled(tester, find.byType(PassageText).first, grey.onSurfaceVariant), [
        compose('λόγος'),
        compose('ἦν'),
        compose('τίς'),
        compose('ἐκεῖ'),
      ]);

      // A tap finds the word although the letters before it have changed.
      Future<void> tap(String word) async {
        await tester.tapOnText(
          find.textRange.ofSubstring(
            word,
            descendentOf: find.descendant(
              of: find.byType(PassageText).first,
              matching: find.byType(RichText),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await tap(compose('τίς'));
      expect(find.textContaining('added by a program, doubtful'), findsOneWidget);
      expect(find.textContaining(compose('τις')), findsOneWidget);
      if (size == phone) {
        await tester.tapAt(const Offset(200, 20));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('What is shown'));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Added points and accents'));
      await tester.pumpAndSettle();
      expect(_shown(tester), ['λογος, ην τις εκει', 'ζωη ην']);
      expect(shelf.showPoints, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a text with accents is not offered any', (tester) async {
    await show(tester, await shelfWith([greek()]), desktop);
    await tester.tap(find.text('Title of gnt'));
    await tester.pumpAndSettle();
    expect(find.textContaining('that this text leaves out'), findsNothing);
  });
}

/// The words in [color].
List<String> _styled(WidgetTester tester, Finder text, Color color) {
  final words = <String>[];
  tester
      .widget<RichText>(find.descendant(of: text, matching: find.byType(RichText)))
      .text
      .visitChildren((span) {
        if (span is TextSpan && span.text != null && span.style?.color == color) {
          words.add(compose(span.text!));
        }
        return true;
      });
  return words;
}

List<String> _shown(WidgetTester tester) => [
  for (final w in tester.widgetList<RichText>(
    find.descendant(of: find.byType(PassageText), matching: find.byType(RichText)),
  ))
    compose(w.text.toPlainText()),
];
