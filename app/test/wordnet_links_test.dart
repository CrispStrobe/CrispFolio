import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/entries.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('wordnet equivalents are selectable with the exact bridge behind info', (
    tester,
  ) async {
    final shelf = await shelfWith([latin()]);
    final entry = <String, Object?>{
      'dictionary': 'vulgate',
      'headword': 'شيء',
      'text': 'Princeton WordNet 3.0 synset: 00001740-n',
      'pwn30': '00001740-n',
      'ili': 'i35545',
      'ciliCredit': 'Francis Bond · CC BY 4.0',
      'ciliSource': 'https://github.com/globalwordnet/cili',
      'wordnetLinks': [
        {
          'language': 'de',
          'dictionary': 'odenet',
          'licence': 'CC-BY-SA-4.0',
          'attribution': 'OdeNet',
          'source': 'https://github.com/hdaSprachtechnologie/odenet',
          'synset': 'odenet-123-n',
          'lemmas': ['Entität', 'Wesen'],
        },
      ],
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ShelfScope(
            shelf: shelf,
            child: SizedBox(width: 240, child: Entries([entry])),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('DE · Entität, Wesen'), findsOneWidget);
    expect(find.textContaining('00001740-n'), findsNothing);
    await tester.tap(find.byTooltip('WordNet sense'));
    await tester.pumpAndSettle();
    expect(find.textContaining('00001740-n → ILI i35545'), findsOneWidget);
    expect(find.textContaining('odenet-123-n'), findsOneWidget);
    expect(find.textContaining('Francis Bond'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
