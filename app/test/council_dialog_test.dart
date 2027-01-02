import 'package:crispfolio/pages/council_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('place and date filters retain the original targets', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    var index = 0;
    final result = showCouncilGuide(tester.element(find.byType(Scaffold)), (_) => index++);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nicaea'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(2));
    await tester.ensureVisible(find.text('700–799'));
    await tester.tap(find.text('700–799'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    await tester.ensureVisible(find.text('787 · Nicaea II'));
    await tester.tap(find.text('787 · Nicaea II'));
    await tester.pumpAndSettle();
    expect(await result, 6);
  });

  testWidgets('councils follow chronology and return the resolved passage', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final refs = <String>[];
    final result = showCouncilGuide(tester.element(find.byType(Scaffold)), (ref) {
      refs.add(ref);
      return ref == 'xvi.xii-p3' ? 42 : null;
    });
    await tester.pumpAndSettle();
    expect(refs, [
      'vii.iii-p7',
      'ix.iii-p6',
      'x.xi-p3',
      'xi.xiii-p3',
      'xii.vi-p3',
      'xiii.x-p3',
      'xvi.xii-p3',
    ]);
    expect(find.text('325 · Nicaea I'), findsNothing);
    await tester.tap(find.text('787 · Nicaea II'));
    await tester.pumpAndSettle();
    expect(await result, 42);
  });

  testWidgets('missing references allow dismissal without navigation', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final result = showCouncilGuide(tester.element(find.byType(Scaffold)), (_) => null);
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });
}
