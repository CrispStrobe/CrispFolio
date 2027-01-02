import 'package:crispfolio/data/mark.dart';
import 'package:crispfolio/pages/quran_home_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'quran_test.dart' show quran;
import 'support.dart';

void main() {
  testWidgets('the full Quran index and Medina pages work before any installation', (tester) async {
    final shelf = await shelfWith([]);
    await show(tester, shelf, phone);
    await tapVisible(tester, find.text('Quran by sura'));
    final field = find.descendant(of: find.byType(QuranHomePage), matching: find.byType(TextField));
    for (final query in ['الناس', 'Naas', '١١٤']) {
      await tester.enterText(field, query);
      await tester.pumpAndSettle();
      expect(find.text('An-Naas'), findsOneWidget);
      expect(find.text('Al-Faatiha'), findsNothing);
    }
    await tapVisible(tester, find.text('Medina page'));
    await tester.enterText(field, '٦٠٤');
    await tester.pumpAndSettle();
    expect(find.text('Begins at Al-Ikhlaas 112.1'), findsOneWidget);
    expect(shelf.downloads, isEmpty);
    expect(shelf.packs, isEmpty);
  });

  testWidgets('Quran home resumes the saved ayah and respects a single-text choice', (
    tester,
  ) async {
    final shelf = await shelfWith([quran(), quran(translation: true)]);
    shelf.places['quran'] = '2.255';
    await shelf.setMark(Mark.at(await shelf.open('quran'), 1, 'My private reading'));
    await show(tester, shelf, desktop);
    await tapVisible(tester, find.text('Quran by sura'));
    expect(find.textContaining('Title of quran-en'), findsOneWidget);
    expect(find.text('Juz 3 · Hizb 5 · Medina page 42'), findsOneWidget);
    expect(find.byTooltip('Reading plan'), findsOneWidget);
    await tapVisible(tester, find.text('Bookmarks and notes (1)'));
    expect(find.text('My private reading'), findsOneWidget);
    await tapVisible(tester, find.text('Translation'));
    await tapVisible(tester, find.text('Only this text'));
    expect(shelf.quranParallel, '');
    await tapVisible(tester, find.text('Continue at Al-Baqara 2:255'));
    expect(find.text('Al-Baqara 2.255'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
