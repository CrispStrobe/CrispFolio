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
  testWidgets('a supplied lemma excludes other dictionary headwords', (tester) async {
    final text = PackBuilder(info('vulgata', 'la', 'bible'))
      ..passage('GEN.1.1')
      ..token('aliquod', layers: {'lemma': 'aliquis'});
    final shelf = await shelfWith([ImportResult(text)]);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    await tapWord(tester, 'aliquod');
    expect(find.textContaining(RegExp(r'from aliquis$')), findsWidgets);
    final more = find.text('More readings');
    if (more.evaluate().isNotEmpty) await tapVisible(tester, more.first);
    expect(find.textContaining(RegExp(r'from aliqui$')), findsNothing);
  });

  testWidgets('word study exposes a different headword only on request', (tester) async {
    final text = PackBuilder(info('vulgata', 'la', 'bible'))
      ..passage('GEN.1.1')
      ..token('aliquod');
    final shelf = await shelfWith([ImportResult(text)]);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    await tapWord(tester, 'aliquod');
    final other = find.textContaining(RegExp(r'from aliqui$'));
    expect(other, findsNothing);
    await tapVisible(tester, find.text('More readings').first);
    expect(other, findsWidgets);
    expect((await shelf.open('vulgata')).passageText(0), 'aliquod');
  });

  testWidgets('word study groups possible pronoun genders under more readings', (tester) async {
    final text = PackBuilder(info('vulgata', 'la', 'bible'))
      ..passage('GEN.1.1')
      ..token('eius');
    final shelf = await shelfWith([ImportResult(text)]);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    await tapWord(tester, 'eius');
    final genders = find.textContaining('feminine or masculine or neuter');
    expect(genders, findsNothing);
    await tapVisible(tester, find.text('More readings').first);
    expect(genders, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a supplied lemma retains the parse above one row of word tools', (tester) async {
    final text = PackBuilder(info('vulgata', 'la', 'bible'))
      ..passage('GEN.1.1')
      ..token('creavit', after: ' ', layers: {'lemma': 'creo'})
      ..token('creavi', layers: {'lemma': 'creo'});
    final shelf = await shelfWith([ImportResult(text)]);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    await tapWord(tester, 'creavit');
    const parse = 'verb, perfect, indicative, active, 3rd person, singular';
    expect(find.text(parse).hitTestable(), findsOneWidget);
    expect(find.text('Lemma guessed, not analysed'), findsNothing);
    double y(String action) => tester.getCenter(find.byTooltip(action)).dy;
    expect(y('Learn this word'), closeTo(y('Customize study pane'), 1));
    for (final action in [
      'Usage in this edition',
      'Build word search',
      'Find all forms in this text',
      'Add a reading of a witness…',
    ]) {
      expect(y(action), closeTo(y('Word study'), 1));
    }
    await tapVisible(tester, find.byTooltip('Word study'));
    expect(find.text('Word study: creo'), findsOneWidget);
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text(parse)), findsWidgets);
    expect(find.text('creavi (1)'), findsOneWidget);
    expect(find.textContaining('1st person, singular'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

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
    await tapVisible(tester, find.byTooltip('Word study'));
    expect(find.text('Possible forms'), findsOneWidget);
    expect(find.text('Word study: creo'), findsOneWidget);
    await tapVisible(tester, find.text('Full concordance'));
    expect(find.text('1 of 1 occurrences'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Close'));
    expect(shelf.installedModels, isEmpty);
    final pack = await shelf.open('vulgata');
    expect(pack.passageText(0), 'In principio creavit Deus.');
    expect(pack.layer('morph')?.value(2) ?? '', isEmpty);
    await tapWord(tester, 'Deus');
    expect(find.text('creāvit · from creo'), findsNothing);
  });

  testWidgets('word study keeps ambiguous forms separate through concordance', (tester) async {
    final shelf = await shelfWith([
      importVerseLines('Creavit creatura creaturæ.', 'GEN 1:1', info('vulgata', 'la', 'bible')),
    ]);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    await tapWord(tester, 'Creavit');
    await tapVisible(tester, find.byTooltip('Word study'));
    expect(find.text('One lemma (1)'), findsOneWidget);
    expect(find.text('Creavit (1)'), findsOneWidget);
    expect(find.text('creatura (1)'), findsNothing);
    await tapVisible(tester, find.text('Several possible lemmas (2)'));
    expect(find.text('Creavit (1)'), findsNothing);
    expect(find.text('creatura (1)'), findsOneWidget);
    await tapVisible(tester, find.text('Full concordance'));
    expect(find.text('2 of 2 occurrences'), findsOneWidget);
    expect(find.text('Several possible lemmas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switch lemmas on an ambiguous word without leaving study', (tester) async {
    final shelf = await shelfWith([
      ImportResult(
        PackBuilder(info('vulgata', 'la', 'bible'))
          ..passage('GEN.1.1')
          ..token('creatura', after: ' ', layers: {'lemma': 'creo', 'guess': 'yes'})
          ..token('creavit'),
      ),
    ]);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    await tapWord(tester, 'creatura');
    await tapVisible(tester, find.byTooltip('Word study'));
    final next = find.text('Word study: creo').evaluate().isEmpty ? 'creo' : 'creatura';
    await tapVisible(tester, find.byType(DropdownButton<String>));
    await tapVisible(tester, find.text(next).last);
    expect(find.text('Word study: $next'), findsOneWidget);
    expect(find.text('creatura (1)'), findsOneWidget);
    expect(find.text('creavit (1)'), findsNothing);
    expect(tester.takeException(), isNull);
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
    expect(find.textContaining('1. crēdit   verb   root'), findsNothing);
    expect(find.textContaining('2. crēdit   verb   joined to it'), findsOneWidget);
  });
}
