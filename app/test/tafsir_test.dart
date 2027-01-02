import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/eiw_witness_page.dart';
import 'package:crispfolio/pages/import_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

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

  testWidgets(
    'compare a grouped commentary at the current verse with rasm, authorities, and loci',
    (tester) async {
      final commentary = importHadith(
        '"1.1-3","حدثنا عن ابن عباس في ﴿بسم الله﴾ قال الشاعر"\n"5.32","تفسير الآية"\n',
        PackInfo(
          id: 'tafsir.test',
          title: 'Title of tafsir.test',
          author: 'al-Ṭabarī',
          edition: '10th c. · Tradition · Tafsir Center',
          language: 'ar',
          licence: Licence.parse('CC-BY-4.0'),
          attribution: 'Tafsir Center',
          source: 'https://tafsir.net',
          references: 'tafsir',
        ),
      );
      await show(tester, await shelfWith([quran(), commentary]), desktop);
      await tester.tap(find.text('Title of quran'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Compare tafsīr'));
      await tester.pumpAndSettle();

      // Rasm toggle & canonical qiraat readers panel
      await tester.tap(find.text('Show rasm'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Rasm:'), findsOneWidget);
      expect(find.textContaining('Canonical qirāʾāt readers'), findsOneWidget);

      await tester.tap(find.text('al-Ṭabarī · Title of tafsir.test'));
      await tester.pumpAndSettle();
      expect(find.text('1.1-3'), findsOneWidget);
      expect(find.text('Ibn ʿAbbās'), findsOneWidget);
      expect(find.text('Šāhid (poetry)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('EiwWitnessPage shows landmark IIIF codices respecting tier filter', (tester) async {
    final shelf = await shelfWith([quran()]);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: const EiwWitnessPage(reference: '1:1')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Landmark digitized codices (IIIF)'), findsOneWidget);
    await tester.tap(find.textContaining('Landmark digitized codices (IIIF)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('BnF Arabe 328a'), findsOneWidget);
    expect(find.textContaining('British Library Or. 2165'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ImportPage lists Quranic local-import presets', (tester) async {
    final shelf = await shelfWith(const []);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(home: ImportPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('File formats'));
    await tester.pumpAndSettle();
    expect(find.text('Quranic local-import presets'), findsOneWidget);
    expect(find.textContaining('Tanzil Quran Text'), findsNWidgets(2));
    expect(find.textContaining('QUL Word-by-Word'), findsOneWidget);
    expect(find.textContaining('Corpus Coranicum — Texte aus der Umwelt'), findsOneWidget);
    expect(find.textContaining('Digital Syriac Corpus'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tafsir view renders Cross-tradition reception graph and Semitic cognates', (
    tester,
  ) async {
    final q112 = PackBuilder(info('quran-112', 'ar', 'plain'));
    for (final s in suras) {
      for (var v = 1; v <= s.verses; v++) {
        if (s.number == 112 && v == 1) {
          addPassage(q112, '112.1', 'قُلْ هُوَ اللَّهُ أَحَدٌ الصَّلَاةُ وَالْفُرْقَانُ');
        } else {
          q112
            ..passage('${s.number}.$v')
            ..token('كلمة');
        }
      }
    }
    final shelf = await shelfWith([ImportResult(q112)]);
    await show(tester, shelf, desktop, route: '/read/quran-112/112.1');
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare tafsīr'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Cross-tradition reception graph'), findsOneWidget);
    await tester.tap(find.textContaining('Cross-tradition reception graph'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Niceno-Constantinopolitan Creed'), findsAtLeastNWidgets(1));
    expect(find.text('Polemical reworking'), findsOneWidget);

    expect(find.textContaining('Semitic cognates & loanwords'), findsOneWidget);
    await tester.tap(find.textContaining('Semitic cognates & loanwords'));
    await tester.pumpAndSettle();
    expect(find.textContaining('p-r-q'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
