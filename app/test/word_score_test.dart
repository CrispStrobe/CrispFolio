import 'package:crispfolio/parts/word_score.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  test('scores follow the selected text and yield to manual corrections', () {
    final b = PackBuilder(info('translation', 'en', 'plain'))
      ..passage('1')
      ..token('one', after: ' ')
      ..token('two', after: ' ')
      ..token('three', after: '')
      ..layer('mt-score', ['0.71', 'NaN', '1.1'])
      ..layer(linkLayer('source'), ['1?', '2', '3?'])
      ..layer('alignment-score:source', ['0.03', '-1', '0.42'])
      ..layer(correctedLinkLayer('source'), ['2', '', '']);
    final pack = Pack.open(b.build());
    final corrected = WordScore.read(pack, 0, 'source')!;
    expect(corrected.translation, .71);
    expect(corrected.alignment, isNull);
    expect(corrected.doubtful, isFalse);
    expect(WordScore.read(pack, 1, 'source'), isNull);
    expect(WordScore.read(pack, 2, 'other'), isNull);
    expect(WordScore.read(pack, 2, null), isNull);
    final automatic = WordScore.read(pack, 2, 'source')!;
    expect(automatic.translation, isNull);
    expect(automatic.alignment, .42);
    expect(automatic.doubtful, isTrue);
  });
  test('review thresholds apply independently and preserve doubtful flags', () {
    const limits = (mt: .7, al: .2);
    expect(const WordScore(.7, .2, false).needsReview(limits), isFalse);
    expect(const WordScore(.6, null, false).needsReview(limits), isTrue);
    expect(const WordScore(null, .1, false).needsReview(limits), isTrue);
    expect(const WordScore(null, null, false).needsReview(limits), isFalse);
    expect(const WordScore(.9, .9, true).needsReview(limits), isTrue);
    const colors = ColorScheme.light();
    expect(
      const WordScore(.8, null, false).color(colors, limits),
      isNot(const WordScore(.9, null, false).color(colors, limits)),
    );
  });

  test('navigation wraps, ignores missing evidence and respects cancellation', () async {
    final b = PackBuilder(
      PackInfo(
        id: 'sample',
        title: 'sample',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        source: 'test',
        attribution: 'test',
      ),
    );
    for (final (i, score) in ['.2', '', '.7', '.1'].indexed) {
      b
        ..passage('p$i')
        ..token('word', layers: {'mt-score': score});
    }
    final p = Pack.open(b.build());
    const limits = (mt: .5, al: .5);
    expect(await nextReviewPassage(p, [], 0, limits, () => true), 3);
    expect(await nextReviewPassage(p, [], 3, limits, () => true), 0);
    expect(await nextReviewPassage(p, [], 0, limits, () => false), isNull);
  });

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
