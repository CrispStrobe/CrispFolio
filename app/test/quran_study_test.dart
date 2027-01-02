import 'package:crispfolio/pages/reader_page.dart';
import 'package:crispfolio/pages/search_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'quran_test.dart' show quran;
import 'support.dart';

void main() {
  testWidgets('Quran study keeps the selected verse and opens an indexed root or thematic range', (
    tester,
  ) async {
    final shelf = await shelfWith([quran(analyzed: true)]);
    await show(tester, shelf, desktop, route: '/read/quran/1.1');
    await chooseInMenu(tester, 'Roots, themes and parallel ayahs');
    expect(find.byTooltip('Compare tafsīr'), findsOneWidget);
    await tapVisible(tester, find.text('Root concordance · كلم'));
    expect(tester.widget<SearchPage>(find.byType(SearchPage)).query, 'root:كلم');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Themes'));
    await tester.enterText(find.byType(TextField), 'annunciation to mary');
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Annunciation to Mary (Maryam)'));
    final reader = tester.widget<ReaderPage>(find.byType(ReaderPage));
    expect(reader.ref, '19.16');
    expect(reader.endRef, '19.21');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a translation can use the installed Arabic text for roots and parallels', (
    tester,
  ) async {
    final shelf = await shelfWith([quran(translation: true), quran(analyzed: true)]);
    await show(tester, shelf, desktop, route: '/read/quran-en/1.1');
    await chooseInMenu(tester, 'Roots, themes and parallel ayahs');
    await tapVisible(tester, find.text('Quran roots'));
    expect(find.text('Root concordance · كلم'), findsOneWidget);
    await tapVisible(tester, find.text('Parallel ayahs'));
    await tapVisible(tester, find.text('كلمة').first);
    final reader = tester.widget<ReaderPage>(find.byType(ReaderPage));
    expect(reader.id, 'quran-en');
    expect(reader.ref, isNot('1.1'));
    expect(reader.compared, ['quran']);
  });

  testWidgets('a translation cannot silently supply Arabic roots or internal wording', (
    tester,
  ) async {
    final shelf = await shelfWith([quran(translation: true)]);
    await show(tester, shelf, phone, route: '/read/quran-en/1.1');
    await chooseInMenu(tester, 'Roots, themes and parallel ayahs');
    await tapVisible(tester, find.text('Quran roots'));
    expect(find.text('Import Quran morphology'), findsOneWidget);
    await tapVisible(tester, find.text('Parallel ayahs'));
    expect(find.text('Open an Arabic Quran edition to compare wording.'), findsOneWidget);
    expect(shelf.downloads, isEmpty);
  });

  testWidgets('Quran study connects directly to cross-language related passages and reception', (
    tester,
  ) async {
    final shelf = await shelfWith([quran(analyzed: true)]);
    await show(tester, shelf, desktop, route: '/read/quran/1.1');
    await chooseInMenu(tester, 'Roots, themes and parallel ayahs');
    expect(find.byTooltip('Across languages'), findsOneWidget);
    expect(find.byTooltip('Reception workbench'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Across languages'));
    expect(find.textContaining('Across languages · 1.1'), findsOneWidget);
    final relatedChip = tester.widget<ChoiceChip>(
      find.ancestor(of: find.text('Related passages'), matching: find.byType(ChoiceChip)),
    );
    expect(relatedChip.selected, isTrue);
    expect(tester.takeException(), isNull);
  });
}
