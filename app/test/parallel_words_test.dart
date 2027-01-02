import 'package:crispfolio/parts/details.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Pack _pack(String id, String text) {
  final info = PackInfo(
    id: id,
    title: id,
    language: 'la',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'test',
    source: 'test',
  );
  final builder = PackBuilder(info);
  builder.passage('1');
  for (final word in text.split(' ')) {
    builder.token(word);
  }
  return Pack.open(builder.build());
}

void main() {
  testWidgets('pairs work in both directions and clear on a second tap', (tester) async {
    final a = _pack('a', 'arma cano arma');
    final b = _pack('b', 'cano arma arma');
    const Parallel hit = (
      start: 0,
      end: 3,
      otherStart: 0,
      otherEnd: 3,
      shared: [0, 1, 2],
      otherShared: [0, 1, 2],
      score: 20.0,
    );
    final words = ParallelWords(
      source: a,
      place: (pack: b, parallel: hit),
      mode: ParallelMode.spelling,
      size: 18,
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: words)));
    PassageText side(int i) => tester.widget<PassageText>(find.byType(PassageText).at(i));

    side(0).onWord!(1);
    await tester.pump();
    expect(side(0).selected, (1, 2));
    expect(side(1).selected, (0, 1));
    expect(find.textContaining('cano ↔ cano'), findsOneWidget);

    side(1).onWord!(2);
    await tester.pump();
    expect(side(0).selected, (2, 3));
    expect(side(1).selected, (2, 3));
    side(0).onWord!(2);
    await tester.pump();
    expect(side(0).selected, isNull);
    expect(side(1).selected, isNull);
  });

  testWidgets('Latin ending matches are labelled as suggestions', (tester) async {
    final a = _pack('a', 'speluncam latronum');
    final b = _pack('b', 'spelunca latronum');
    const Parallel hit = (
      start: 0,
      end: 2,
      otherStart: 0,
      otherEnd: 2,
      shared: [0, 1],
      otherShared: [0, 1],
      score: 20.0,
    );
    final words = ParallelWords(
      source: a,
      place: (pack: b, parallel: hit),
      mode: ParallelMode.auto,
      size: 18,
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: words)));
    tester.widget<PassageText>(find.byType(PassageText).last).onWord!(0);
    await tester.pump();
    expect(find.textContaining('Possible Latin inflection'), findsOneWidget);
    expect(find.textContaining('speluncam ↔ spelunca'), findsOneWidget);
  });

  testWidgets('word usage scores collocations and filters installed counts by collection', (
    tester,
  ) async {
    final plato = collections.firstWhere((c) => c.id == 'plato');
    final aristotle = collections.firstWhere((c) => c.id == 'aristotle');
    PackInfo sourced(String id, String source) => PackInfo(
      id: id,
      title: 'Title of $id',
      language: 'grc',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: source,
    );
    final plato1 = importPlain(
      [
        for (var i = 0; i < 4; i++) 'δῶρα καί',
        for (var i = 0; i < 3; i++) 'δῶρα ἱερόν',
        for (var i = 0; i < 20; i++) 'καί ἄλλος καί',
      ].join('\n\n'),
      sourced('plato-1', plato.source),
    );
    final aristotle1 = importPlain('δῶρα δῶρα', sourced('aristotle-1', aristotle.source));
    final shelf = await shelfWith([plato1, aristotle1]);
    await show(tester, shelf, desktop);
    await tester.tap(find.text('Title of plato-1'));
    await tester.pumpAndSettle();

    await tapWord(tester, 'δῶρα');
    expect(find.text('Most frequent after'), findsNothing);
    await tester.tap(find.byTooltip('Usage in this edition'));
    await tester.pumpAndSettle();

    // Default neighbour mode is Frequency; switching to Distinctiveness surfaces ἱερόν.
    expect(find.text('Most frequent after'), findsOneWidget);
    await tester.tap(find.text('Distinctiveness'));
    await tester.pumpAndSettle();
    expect(find.text('Most distinctive after'), findsOneWidget);
    expect(find.textContaining('ἱερόν × 3'), findsOneWidget);

    // Filter installed-text counts to Plato only (7 occurrences in 1 text vs 9 in 2 texts).
    await tester.tap(find.text(plato.title));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Count in installed texts'));
    await tester.pumpAndSettle();
    expect(find.textContaining('δῶρα × 7 · ${plato.title} 1/1'), findsOneWidget);

    // Switching back to All counts both Plato and Aristotle (9 occurrences in 2 texts).
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Count in installed texts'));
    await tester.pumpAndSettle();
    expect(find.textContaining('δῶρα × 9 · Texts counted 2/2'), findsOneWidget);
    await tester.tap(find.byTooltip('Usage in this edition'));
    await tester.pumpAndSettle();
    expect(find.text('Most distinctive after'), findsNothing);
    await tester.tap(find.byTooltip('Usage in this edition'));
    await tester.pumpAndSettle();
    expect(find.text('Most distinctive after'), findsOneWidget);
    expect(find.textContaining('Texts counted 2/2'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
