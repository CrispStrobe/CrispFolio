import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';

import 'quran_test.dart' show quran;
import 'support.dart';

void main() {
  testWidgets('a downloaded commentary is available in chapter notes before a verse tap', (
    tester,
  ) async {
    final commentary = importHadith('"1.1-3","تفسير"\n', info('tafsir.test', 'ar', 'plain'));
    await show(tester, await shelfWith([quran(), commentary]), desktop, route: '/read/quran/1.2');
    await tester.ensureVisible(find.text('Browse chapter notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse chapter notes'));
    await tester.pumpAndSettle();
    expect(find.text('تفسير'), findsOneWidget);
  });

  testWidgets('compare a grouped commentary at the current verse', (tester) async {
    final commentary = importHadith('"1.1-3","تفسير"\n', info('tafsir.test', 'ar', 'plain'));
    await show(tester, await shelfWith([quran(), commentary]), desktop);
    await tester.tap(find.text('Title of quran'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare tafsīr'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title of tafsir.test'));
    await tester.pumpAndSettle();
    expect(find.text('1.1-3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
