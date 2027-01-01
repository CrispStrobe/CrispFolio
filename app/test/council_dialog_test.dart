import 'package:crispfolio/pages/council_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
