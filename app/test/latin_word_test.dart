import 'dart:convert';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/crisp_nlp.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';

import 'package:material_ui/material_ui.dart';

import 'support.dart';

class _LatinModels extends FakeModels {
  @override
  Future<Json> predictPassage(CrispNlpModel model, String text, CancellationToken cancel) async {
    final words = text.split(' ');
    var offset = 0;
    final tokens = <Json>[];
    for (final (i, word) in words.indexed) {
      final end = offset + utf8.encode(word).length;
      tokens.add({
        'text': word,
        'start': offset,
        'end': end,
        'pos': 'VERB',
        'dep': i == 0 ? 'root' : 'conj',
        'head': 0,
        'segments': <String>[],
      });
      offset = end + 1;
    }
    return parseCrispNlp(text, jsonEncode({'text': text, 'tokens': tokens}));
  }
}

void main() {
  testWidgets('word tap gives an offline reading without changing Genesis', (tester) async {
    final shelf = await shelfWith([
      importMacula([
        head,
        'GEN 1:1!1\tIn\t \t\t\t\t',
        'GEN 1:1!2\tprincipio\t \t\t\t\t',
        'GEN 1:1!3\tcreavit\t \t\t\t\t',
        'GEN 1:1!4\tDeus\t.\t\t\t\t',
      ], info('vulgata', 'la', 'bible')),
    ]);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    await tapWord(tester, 'creavit');
    expect(find.text('creāvit · from creo'), findsOneWidget);
    expect(find.text('verb, perfect, indicative, active, 3rd person, singular'), findsOneWidget);
    expect(shelf.installedModels, isEmpty);
    final pack = await shelf.open('vulgata');
    expect(pack.passageText(0), 'In principio creavit Deus.');
    expect(pack.layer('morph')?.value(2) ?? '', isEmpty);
    await tapWord(tester, 'Deus');
    expect(find.text('creāvit · from creo'), findsNothing);
  });

  testWidgets('word study separates the present and perfect spellings', (tester) async {
    final shelf = await shelfWith([
      importVerseLines('Nos legimus.', 'GEN 1:1', info('vulgata', 'la', 'bible')),
    ]);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    await tapWord(tester, 'legimus');
    await tapVisible(tester, find.text('More readings').first);
    expect(find.text('legimus · from lego'), findsOneWidget);
    expect(find.text('lēgimus · from lego'), findsOneWidget);
    expect((await shelf.open('vulgata')).passageText(0), 'Nos legimus.');
  });

  testWidgets('CrispNLP respects repeated tokens and UTF-8 byte ranges', (tester) async {
    final builder = PackBuilder(info('book', 'la', 'bible'))
      ..passage('GEN.1.1')
      ..token('crēdit', after: ' ')
      ..token('crēdit', after: '');
    final shelf = await shelfWith([ImportResult(builder)], models: _LatinModels());
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(body: PassageNlp(await shelf.open('book'), 0, selectedToken: 1)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final pack = await shelf.open('book');
    expect(pack.passageText(0), 'crēdit crēdit');
    expect(find.byType(PassageNlp), findsOneWidget);
    await tapVisible(tester, find.textContaining('Download CrispNLP v3'));
    expect(find.textContaining('1. crēdit   VERB   root'), findsNothing);
    expect(find.textContaining('2. crēdit   VERB   conj'), findsOneWidget);
  });
}
