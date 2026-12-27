import 'package:crispfolio/parts/arabic_filter.dart';
import 'package:folio_import/folio_import.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Arabic filter separates zero, unmeasured, range and reset', (tester) async {
    ArabicCoverageFilter? filter;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, update) =>
                ArabicFilterButton(filter, (v) => update(() => filter = v)),
          ),
        ),
      ),
    );
    Future<void> choose(String label) async {
      await tester.tap(find.byType(FilterChip));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await choose('Unvocalized');
    expect(filter!.matches('ar', 'hadith.bukhari.sahih'), isTrue);
    expect(filter!.matches('ar', 'missing'), isFalse);
    await choose('Not measured');
    expect(filter!.matches('ar', 'missing'), isTrue);
    expect(filter!.matches('ar', 'hadith.bukhari.sahih'), isFalse);
    await choose('Apply range');
    expect(filter!.matches('ar', 'hadith.bukhari.sahih'), isTrue);
    expect(filter!.matches('la', 'missing'), isFalse);
    await choose('Reset');
    expect(filter, isNull);
  });
}
