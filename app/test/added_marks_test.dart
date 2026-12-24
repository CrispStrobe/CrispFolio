import 'package:flutter_test/flutter_test.dart';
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
