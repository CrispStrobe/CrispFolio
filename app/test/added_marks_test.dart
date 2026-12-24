import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _bare() => importMacula([
  head,
  'JHN 1:1!1\tεν\t \t\t\t\t',
  'JHN 1:1!2\tαρχη\t \t\t\t\t',
  'JHN 1:1!3\tαγνωστος\t \t\t\t\t',
  'JHN 1:1!4\tλογος\t.\t\t\t\t',
], info('bare', 'grc', 'bible'));

void main() {
  test('a model reads what the texts leave in doubt', () async {
    final shelf = await shelfWith([
      importVerseLines('وَلَدٌ', 'JHN 1:1', info('source', 'ar', 'bible')),
      importVerseLines('ولد كتب', 'JHN 1:1', info('bare', 'ar', 'bible')),
    ]);
    await shelf.addMarks('bare');
    var pack = await shelf.open('bare');
    expect(pack.withAddedMarks.passageText(0), 'وَلَدٌ كتب');
    expect(isMarkedWithout(pack.info, markModels.first), isTrue);

    await shelf.getModel(markModels.firstWhere((m) => m.language == 'ar'));
    await shelf.addMarks('bare');
    pack = await shelf.open('bare');
    expect(pack.withAddedMarks.passageText(0), endsWith('كَتَبَ'));
    expect(howMarked(pack, 1)!.readings.first.share, 0.95);
    expect(howMarked(pack.withoutAddedEndings, 1)!.readings.first.share, 0.95);
    expect(isMarkedWithout(pack.info, markModels.first), isFalse);
    expect(shelf.adding, isEmpty);
  });

  testWidgets('the vowels at the ends of Arabic words can be hidden', (tester) async {
    final shelf = await shelfWith([
      importVerseLines('كِتَابُ وَلَدٍ', 'JHN 1:1', info('source', 'ar', 'bible')),
      importVerseLines('ولد كتاب', 'JHN 1:1', info('bare', 'ar', 'bible')),
    ]);
    await shelf.addMarks('bare');
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of bare').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('وَلَدٍ كِتَابُ', findRichText: true), findsWidgets);
    await tester.tap(find.widgetWithText(FilterChip, 'Vowels at the ends of words'));
    await tester.pumpAndSettle();
    expect(find.textContaining('وَلَد كِتَاب', findRichText: true), findsWidgets);
    // Without added marks there is nothing to hide.
    await tester.tap(find.widgetWithText(FilterChip, 'Added marks'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilterChip, 'Vowels at the ends of words'), findsNothing);
  });

  testWidgets('doubtful words are underlined', (tester) async {
    final shelf = await shelfWith([
      greek(),
      importMacula([
        head,
        'JHN 1:1!1\tτις\t \t\t\t\t',
        'JHN 1:1!2\tτίς\t \t\t\t\t',
        'JHN 1:1!3\tτὶς\t \t\t\t\t',
      ], info('who', 'grc', 'bible')),
      importMacula([
        head,
        'JHN 1:1!1\tτις\t \t\t\t\t',
        'JHN 1:1!2\tλογος\t.\t\t\t\t',
      ], info('bare', 'grc', 'bible')),
    ]);
    await shelf.addMarks('bare');
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of bare').first);
    await tester.pumpAndSettle();
    final text = find.descendant(of: find.byType(PassageText), matching: find.byType(RichText));
    final underlined = [
      for (final s in (tester.widget<RichText>(text.first).text as TextSpan).children!)
        if (s.style?.decoration == TextDecoration.underline) s.toPlainText(),
    ];
    expect(underlined, hasLength(1));
    expect(withoutMarks(underlined.single, 'grc'), 'τις');
  });

  for (final size in [phone, desktop]) {
    testWidgets('marks are shown on demand, with where they come from ($size)', (tester) async {
      final shelf = await shelfWith([greek(), _bare()]);
      await shelf.addMarks('bare');
      final pack = await shelf.open('bare');
      expect(pack.text(0, 4), 'εν αρχη αγνωστος λογος.');
      expect(lacksMarks(pack), isTrue, reason: 'the printed words are as they were');

      await show(tester, shelf, size);
      await tester.tap(find.text('Title of bare').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('ἐν ἀρχῇ αγνωστος λόγος.', findRichText: true), findsWidgets);

      // A word is found by a tap although it is longer than the printed one.
      final line = find.textContaining('ἐν ἀρχῇ', findRichText: true).first;
      await tester.tapOnText(find.textRange.ofSubstring('λόγος', descendentOf: line));
      await tester.pumpAndSettle();
      expect(find.textContaining('Marks chosen by a program'), findsOneWidget);
      if (size == phone) {
        await tester.tapAt(const Offset(200, 20));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('What is shown'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.widgetWithText(FilterChip, 'Added marks'));
      await tester.pumpAndSettle();
      expect(shelf.showMarks, isFalse);
      expect(find.textContaining('εν αρχη αγνωστος λογος.', findRichText: true), findsWidgets);
    });
  }
}
