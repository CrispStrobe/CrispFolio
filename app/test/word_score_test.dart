import 'package:crispfolio/parts/word_score.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('word evidence appears on hover and long press, then disappears', (tester) async {
    const score = WordScore(.82, .03, true);
    expect(score.label, contains('MT 82.0%'));
    expect(score.label, contains('AL?'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: ScoreHints(
              ranges: const [(0, 4, score)],
              child: RichText(
                text: const TextSpan(text: 'Word', style: TextStyle(fontSize: 24)),
              ),
            ),
          ),
        ),
      ),
    );
    final word = find.byType(ScoreHints);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(word));
    await tester.pumpAndSettle();
    expect(find.text(score.hint), findsOneWidget);
    await mouse.moveTo(Offset.zero);
    await mouse.removePointer();
    await tester.pumpAndSettle();
    expect(find.text(score.hint), findsNothing);
    await tester.longPress(word);
    await tester.pumpAndSettle();
    expect(find.text(score.hint), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text(score.hint), findsNothing);
  });
}
