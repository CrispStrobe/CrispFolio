import 'package:crispfolio/data/build.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/offers.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('letter scores appear only in the vowel source dialog', (tester) async {
    final shelf = await shelfWith([]);
    final b = PackBuilder(info('marked', 'ar', 'plain'))
      ..passage('1')
      ..token('كتب');
    await shelf.add(
      addMarks(
        Pack.open(b.build()),
        [],
        model: readingsFromJson(
          readingsToJson((
            readBy: 'test',
            surer: false,
            rules: false,
            overrules: false,
            passages: [
              [
                Reading('كَتَبَ', .7, letterScores: [.99, .65, .86]),
              ],
            ],
          )),
        ),
      ),
    );
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of marked'));
    await tester.pumpAndSettle();
    tester.widget<PassageText>(find.byType(PassageText).first).onWord!(0);
    await tester.pumpAndSettle();
    final score = find.text('0.650');
    expect(score, findsNothing);
    final row = find
        .ancestor(of: find.textContaining('Vowel marks via ').first, matching: find.byType(Row))
        .first;
    await tapVisible(
      tester,
      find.descendant(of: row, matching: find.byTooltip('Technical metadata')),
    );
    expect(score, findsOneWidget);
    expect(find.text('تَ'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(score, findsNothing);
  });

  testWidgets('Arabic aids allow an explicit pilot run alongside Ichkil', (tester) async {
    final shelf = await shelfWith([
      importVerseLines('كتب', 'JHN 1:1', info('arabic', 'ar', 'bible')),
    ]);
    addTearDown(shelf.dispose);
    final book = await shelf.open('arabic');
    for (final model in markModelsFor('ar')) {
      await shelf.getModel(model);
    }
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: ReadingAids(book, kinds: const {AidKind.points})),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final action = find.text('Use this experimental model');
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    final result = await shelf.open('arabic');
    expect(isUncalibratedMark(result.info, AddedMarks.of(result, 0)!), isTrue);
    expect(shelf.has('vandyck'), isFalse);
    expect(markModelFor(shelf, 'ar')?.id, 'marks-arabic');
    final pilot = markModels.singleWhere((m) => m.id == 'marks-tashkeel');
    final source = VowelProvenance(result.info, shelf);
    expect(source.label, 'Vowel marks via CrispTashkeel');
    expect(find.text(pilot.address), findsNothing);
    source.show(tester.element(action), title: source.label);
    await tester.pumpAndSettle();
    expect(find.text(pilot.address), findsOneWidget);
    expect(find.text('SHA-256 · ${pilot.sha256}'), findsOneWidget);
    expect(find.textContaining(pilot.licence), findsOneWidget);
    expect(find.textContaining('In a test,'), findsNothing);
  });
}
