import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/offers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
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
  });
}
