import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

Pack _pack(String language) {
  final b = PackBuilder(
    PackInfo(
      id: 'test-$language',
      title: 'Test',
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'https://aristotle.johnhboyer.com/',
    ),
  )..passage('1094a');
  for (final w in ['a', 'b', 'c', 'd']) {
    b.token(w, after: ' ');
  }
  b.annotations.add(
    Annotation('milestone', 1, 1, {'unit': 'line', 'n': '1094a5', 'placement': 'source'}),
  );
  return Pack.open(b.build());
}

void main() {
  testWidgets('Aristotle prose keeps citation anchors inline and suggestions uncertain', (
    tester,
  ) async {
    const suggestions = [
      (
        ref: '1094a5',
        sourceToken: 1,
        targetToken: 2,
        beforeLinks: 1,
        afterLinks: 1,
        crossingWeight: 0,
      ),
      (
        ref: '1094a10',
        sourceToken: 2,
        targetToken: 3,
        beforeLinks: 2,
        afterLinks: 1,
        crossingWeight: 0,
      ),
    ];
    Future<String> show(bool places) async {
      final pack = _pack('en');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PassageText(
              pack: pack,
              from: 0,
              to: 4,
              style: const TextStyle(fontSize: 16),
              places: places,
              suggestedLines: suggestions,
            ),
          ),
        ),
      );
      return tester
          .widget<RichText>(
            find.descendant(of: find.byType(PassageText), matching: find.byType(RichText)),
          )
          .text
          .toPlainText();
    }

    final text = await show(true);
    expect(text, contains('1094a5'));
    expect(text, isNot(contains('≈1094a5')));
    expect(text, contains('≈1094a10'));
    expect(text, isNot(contains('\n')));
    expect(await show(false), isNot(contains('1094a')));
  });
}
