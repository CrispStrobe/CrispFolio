import 'dart:convert';

import 'package:crispfolio/parts/details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  final neg = {'lex': 'لَمْ', 'diac': 'وَلَمْ', 'pos': 'part_neg', 'root': 'NTWS'};
  test('a conjunction needs a compatible host and part of speech', () {
    expect(arabicParticle(neg)?.prefix, 'وَ');
    expect(arabicParticle({...neg, 'diac': 'فَلَمْ'})?.prefix, 'فَ');
    expect(arabicParticle({...neg, 'diac': 'لَمْ'})?.prefix, isNull);
    expect(arabicParticle({...neg, 'diac': 'وَلَمٌ', 'pos': 'noun'}), isNull);
    expect(arabicParticle({...neg, 'lex': 'لَنْ'}), isNull);
  });
  testWidgets('Munqidh negation excludes homographic root articles and training text labels', (
    tester,
  ) async {
    final book = PackBuilder(info('example', 'ar', 'plain'))
      ..passage('1.5')
      ..token(
        'ولم',
        after: ' ',
        layers: {
          'camelCandidates': jsonEncode([
            neg,
            {'diac': 'وَلَمٌ', 'pos': 'noun', 'root': 'و.ل.م', 'lex': 'وَلَم'},
          ]),
        },
      )
      ..token('أزل', after: '.')
      ..layer(markedLayer, ['وَلَمْ', ''])
      ..layer(marksLayer, ['100', '']);
    final chain = importArabicChainBank(
      'PAR_LEMMA_AR,PAR_POS,ROOT,LEMMA_Ar,POS,GLOSS\nو.ل.م,root,w.l.m,وَلَم,noun,cinch\n',
      info('arabic-chainbank', 'ar', 'lexicon'),
    );
    final lisan = importLisanOpenIti([
      r'### $ ولم: الولم: حزام',
    ], info('lisan-ar', 'ar', 'lexicon'));
    final s = await shelfWith([ImportResult(book), chain, lisan]);
    final pack = await s.open('example');
    final command = commands.singleWhere((c) => c.name == 'word');
    final result = await command(s, {'text': 'example', 'ref': '1.5', 'readings': 'classical'});
    final segments = (result['words'] as List).first['segments'] as List;
    expect(segments.first['gloss'], 'and');
    expect(segments.last['governs'], 'jussive');
    await show(tester, s, desktop);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: DetailView(detail: Detail.word(pack, 0), onSearch: (_) {}),
            ),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('and · conjunction'), findsOneWidget);
    expect(find.text('did not · negative particle · governs the jussive'), findsOneWidget);
    expect(find.textContaining('حزام', findRichText: true), findsNothing);
    expect(find.textContaining('cinch', findRichText: true), findsNothing);
    expect(find.textContaining('Root ·'), findsNothing);
    expect(find.textContaining('Vowel marks via'), findsNothing);
    expect(tester.takeException(), isNull);
    // The identical consonants in a noun still have dictionary entries.
    final noun = PackBuilder(info('noun', 'ar', 'plain'))
      ..passage('1')
      ..token(
        'ولم',
        after: '.',
        layers: {
          'camelCandidates': jsonEncode([
            {'diac': 'وَلَمٌ', 'pos': 'noun', 'root': 'و.ل.م', 'lex': 'وَلَم'},
          ]),
        },
      );
    final nounPack = Pack.open(noun.build());
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: DetailView(detail: Detail.word(nounPack, 0), onSearch: (_) {}),
            ),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('and · conjunction'), findsNothing);
    final articles = find.text('Dictionary articles');
    expect(
      tester.getTopLeft(find.text('Word analysis')).dy,
      lessThan(tester.getTopLeft(articles).dy),
    );
    final chainTile = find.byKey(const ValueKey('arabic-chainbank'));
    expect(chainTile, findsOneWidget);
    final toggle = find.descendant(of: chainTile, matching: find.byIcon(Icons.expand_more)).first;
    final body = find.textContaining('cinch', findRichText: true);
    if (body.evaluate().isEmpty) await tapVisible(tester, toggle);
    expect(body, findsWidgets);
    await tapVisible(tester, toggle);
    expect(body, findsNothing);
    await tapVisible(tester, articles);
    expect(chainTile, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
