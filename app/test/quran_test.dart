import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import 'support.dart';

/// The chapters and verses of the Quran, one word for each verse.
ImportResult quran() {
  final builder = PackBuilder(info('quran', 'ar', 'plain'));
  for (final s in suras) {
    for (var v = 1; v <= s.verses; v++) {
      builder
        ..passage('${s.number}.$v')
        ..token('كلمة');
    }
  }
  return ImportResult(builder);
}

void main() {
  for (final size in [phone, desktop]) {
    testWidgets('the Quran by chapter, by revelation and by juz ($size)', (tester) async {
      await show(tester, await shelfWith([quran()]), size);
      await tester.tap(find.text('Title of quran'));
      await tester.pumpAndSettle();
      // Chapters have a title, although the text comes without.
      expect(find.text('1 Al-Faatiha · الفاتحة'), findsOneWidget);
      Future<void> places(String here) async {
        await tester.tap(find.text(here));
        await tester.pumpAndSettle();
      }

      await places('Al-Faatiha 1.1');
      expect(find.text('Al-Faatiha'), findsOneWidget);
      await tester.tap(find.text('Revelation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Al-Alaq (96)'));
      await tester.pumpAndSettle();
      expect(find.text('Al-Alaq 96.1'), findsOneWidget);

      await places('Al-Alaq 96.1');
      await tester.tap(find.text('Juz'));
      await tester.pumpAndSettle();
      final second = find.text('Begins at Al-Baqara 2.142');
      await tester.ensureVisible(second);
      await tester.tap(second);
      await tester.pumpAndSettle();
      expect(find.text('Al-Baqara 2.142'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
