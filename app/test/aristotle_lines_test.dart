import 'package:crispfolio/parts/passage_text.dart';
import 'package:crispfolio/parts/goto.dart';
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

  testWidgets('chapter markers are line anchors and projected positions stay approximate', (
    tester,
  ) async {
    final b = PackBuilder(
      PackInfo(
        id: 'tlg0086.tlg010.reader-eng',
        title: 'Nicomachean Ethics',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'test',
        source: 'https://aristotle.johnhboyer.com/',
      ),
    )..passage('1094a');
    for (final w in ['a', 'b', 'c', 'd']) {
      b.token(w, after: ' ');
    }
    b.annotations.add(
      Annotation('milestone', 0, 0, {'unit': 'line', 'n': '1094a1', 'placement': 'printed'}),
    );
    final pack = Pack.open(b.build());
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PassageText(
            pack: pack,
            from: 0,
            to: 4,
            style: const TextStyle(fontSize: 16),
            places: true,
            suggestedLines: const [
              (
                ref: '1094a18',
                sourceToken: 1,
                targetToken: 2,
                beforeLinks: 2,
                afterLinks: 1,
                crossingWeight: 0,
              ),
            ],
          ),
        ),
      ),
    );
    final text = tester
        .widget<RichText>(
          find.descendant(of: find.byType(PassageText), matching: find.byType(RichText)),
        )
        .text
        .toPlainText();
    expect(text, contains('Ch. 1.1 · 1094a1'));
    expect(text, isNot(contains('≈Ch. 1.1')));
    expect(text, contains('≈Ch. 1.2 · 1094a18'));
  });

  testWidgets('chapter chooser distinguishes books and disables missing columns', (tester) async {
    final b = PackBuilder(
      PackInfo(
        id: 'tlg0086.tlg010.reader-grc',
        title: 'Nicomachean Ethics',
        language: 'grc',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'test',
        source: 'https://aristotle.johnhboyer.com/',
      ),
    );
    for (final ref in ['1094a', '1103a']) {
      b.passage(ref);
      b.token('word');
      b.token('marked');
      if (ref == '1103a') {
        b.annotations.add(
          Annotation('milestone', b.tokenCount - 1, b.tokenCount - 1, {
            'unit': 'line',
            'n': '1103a14',
            'placement': 'source',
          }),
        );
      }
    }
    final pack = Pack.open(b.build());
    GoToTarget? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showGoToTarget(context, pack, 1);
              },
              child: const Text('Navigate'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Navigate'));
    await tester.pumpAndSettle();
    expect(find.text('Book 2'), findsOneWidget);
    expect(
      tester.widget<ActionChip>(find.widgetWithText(ActionChip, 'Chapter 2.2 · 1103b26')).onPressed,
      isNull,
    );
    await tester.tap(find.text('Chapter 2.1 · 1103a14'));
    await tester.pumpAndSettle();
    expect(result, (start: 1, end: 1, token: 3));
  });
}
