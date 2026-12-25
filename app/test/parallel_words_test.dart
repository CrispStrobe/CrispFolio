import 'package:crispfolio/parts/details.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';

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
}
