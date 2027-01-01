import 'package:crispfolio/pages/lookup_page.dart';
import 'package:crispfolio/pages/reader_page.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _dictionary() =>
    (PerseusLexicon(info('lsj', 'grc', 'lexicon'))..add('''
<entryFree key="mh=nis"><orth lang="greek">mh=nis</orth>, <sense n="A" level="1"><tr>wrath</tr>,
<bibl n="urn:cts:greekLit:tlg0012.tlg001:1:1">Il. 1.1</bibl>,
<bibl n="urn:cts:greekLit:tlg0012.tlg001:9:9">9.9</bibl>;
<bibl n="urn:cts:greekLit:tlg0016.tlg001:7:134">Hdt. 7.134</bibl>;
<bibl n="urn:cts:greekLit:tlg4083.tlg001:1:2">Eust. 1.2</bibl></sense></entryFree>'''))
        .finish();

ImportResult _text(String line, PackInfo info) => ImportResult(
  PackBuilder(info)
    ..passage('1.1')
    ..token(line),
);

/// Shows what there is to say about the first passage of [pack].
Future<void> _details(WidgetTester tester, Pack pack, {bool word = false}) async {
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .push(
        MaterialPageRoute<void>(
          builder: (_) => Material(
            child: DetailView(
              detail: word ? Detail.word(pack, 0) : Detail.passage(pack, 0),
              onSearch: (_) {},
            ),
          ),
        ),
      )
      .ignore();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('word links open passage citations only on demand', (tester) async {
    final shelf = await shelfWith([
      _dictionary(),
      _text('μῆνιν ἄειδε θεά', info('tlg0012.tlg001.perseus-grc2', 'grc', 'plain')),
    ]);
    await show(tester, shelf, phone);
    final pack = await shelf.open('tlg0012.tlg001.perseus-grc2');
    await _details(tester, pack, word: true);
    expect(find.text('Cited in dictionaries'), findsNothing);
    await tapVisible(tester, find.text('Related passages'));
    expect(find.text('Cited in dictionaries'), findsOneWidget);
    await tapVisible(tester, find.text('Cite passage'));
    expect(find.byKey(const ValueKey('copy-chicago-note')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a passage names the articles that cite it', (tester) async {
    final shelf = await shelfWith([
      _dictionary(),
      _text('μῆνιν ἄειδε θεά', info('tlg0012.tlg001.perseus-grc2', 'grc', 'plain')),
    ]);
    await show(tester, shelf, phone);
    final pack = await shelf.open('tlg0012.tlg001.perseus-grc2');
    await _details(tester, pack);
    expect(find.text('Cited in dictionaries'), findsOneWidget);
    expect(find.textContaining('wrath, Il. 1.1'), findsOneWidget);
    await tester.ensureVisible(find.text('μῆνις'));
    await tester.tap(find.text('μῆνις'));
    await tester.pumpAndSettle();
    expect(find.byType(LookupPage), findsOneWidget);
    expect(find.textContaining('Hdt. 7.134'), findsWidgets);
  });

  testWidgets('a long article opens where it cites the passage', (tester) async {
    final filler = List.filled(900, 'goddess').join(' ');
    final long =
        (PerseusLexicon(info('lsj', 'grc', 'lexicon'))..add(
              '<entryFree key="qea/"><orth lang="greek">qea/</orth>, '
              '<sense n="A" level="1"><tr>$filler</tr></sense>'
              '<sense n="II" level="2"><tr>a Muse</tr>, '
              '<bibl n="urn:cts:greekLit:tlg0012.tlg001:1:1">Il. 1.1</bibl></sense>'
              '<sense n="B" level="1"><tr>$filler</tr></sense></entryFree>',
            ))
            .finish();
    final shelf = await shelfWith([
      long,
      _text('μῆνιν ἄειδε θεά', info('tlg0012.tlg001.perseus-grc2', 'grc', 'plain')),
    ]);
    await show(tester, shelf, phone);
    final pack = await shelf.open('tlg0012.tlg001.perseus-grc2');
    await _details(tester, pack);
    await tester.ensureVisible(find.text('θεά'));
    await tester.tap(find.text('θεά'));
    await tester.pumpAndSettle();
    final field = tester
        .stateList<EditableTextState>(find.byType(EditableText))
        .firstWhere((e) => e.textEditingValue.text.contains('Il. 1.1'));
    final at = field.textEditingValue.text.indexOf('Il. 1.1');
    final shown = field.renderEditable.localToGlobal(
      field.renderEditable.getLocalRectForCaret(TextPosition(offset: at)).center,
    );
    expect((Offset.zero & phone).contains(shown), isTrue, reason: '$shown');
    // Something before it is in view, too.
    expect(shown.dy, greaterThan(100));
  });

  for (final size in [phone, desktop]) {
    testWidgets('a place in a dictionary opens the text ($size)', (tester) async {
      final shelf = await shelfWith([
        _dictionary(),
        _text('μῆνιν ἄειδε θεά', info('tlg0012.tlg001.perseus-grc2', 'grc', 'plain')),
        _text('Sing, goddess, the wrath', info('tlg0012.tlg001.x-eng1', 'en', 'plain')),
      ]);
      await show(tester, shelf, size);
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(MaterialPageRoute<void>(builder: (_) => const LookupPage()))
          .ignore();
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(of: find.byType(LookupPage), matching: find.byType(TextField)),
        'μηνις',
      );
      await tester.tap(find.byTooltip('Look up'));
      await tester.pumpAndSettle();

      Future<void> tapPlace(String printed) async {
        // The article can be selected, so it is drawn like a field.
        final article = tester
            .stateList<EditableTextState>(find.byType(EditableText))
            .firstWhere((e) => e.textEditingValue.text.contains(printed));
        final at = article.textEditingValue.text.indexOf(printed);
        final editable = article.renderEditable;
        final position = TextPosition(offset: at + 1);
        // Later citations can be below the scroll viewport on a narrow phone.
        // Scroll the actual linked span into view before calculating the tap.
        editable.showOnScreen(rect: editable.getLocalRectForCaret(position).inflate(8));
        await tester.pumpAndSettle();
        final caret = editable.getLocalRectForCaret(position);
        final next = editable.getLocalRectForCaret(TextPosition(offset: at + 2));
        final point = editable.localToGlobal((caret.center + next.center) / 2);
        expect((Offset.zero & size).contains(point), isTrue);
        await tester.tapAt(point);
        await tester.pumpAndSettle();
        expect(find.text(printed), findsOneWidget);
      }

      Future<void> close() async {
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      }

      await tapPlace('Il. 1.1');
      expect(find.text('μῆνιν ἄειδε θεά'), findsOneWidget);
      expect(find.text('Sing, goddess, the wrath'), findsOneWidget);
      await close();

      await tapPlace('9.9');
      expect(find.text('The editions in your library do not have this place.'), findsOneWidget);
      await close();

      // What the library lacks can be had at once.
      await tapPlace('Hdt. 7.134');
      expect(find.text('This work is not in your library yet.'), findsOneWidget);
      expect(find.byIcon(Icons.download), findsWidgets);
      await close();

      await tapPlace('Eust. 1.2');
      expect(find.text('This work is not among the texts that CrispFolio offers.'), findsOneWidget);
      await close();

      await tapPlace('Il. 1.1');
      await tester.tap(find.text('Read on').first);
      await tester.pumpAndSettle();
      expect(find.byType(ReaderPage), findsOneWidget);
    });
  }
}
