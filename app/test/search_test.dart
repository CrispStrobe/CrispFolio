import 'package:crispfolio/pages/search_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('all texts are searched at once, other spellings on request', (tester) async {
    await show(tester, await shelfWith([greek(), latin(), lexicon()]), phone);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    Future<void> search(String query) async {
      await tester.enterText(find.byType(TextField), query);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    await search('λογος');
    expect(find.text('Title of gnt'), findsOneWidget);
    expect(find.text('Nothing in Title of vulgate'), findsOneWidget);
    await tester.tap(find.text('All 78 passages'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Found in 78 passages'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await search('prinzipio');
    expect(find.text('Nothing found'), findsOneWidget);
    await search('principyo');
    expect(find.text('Nothing found'), findsOneWidget);
    await tester.tap(find.text('Include other spellings'));
    await tester.pumpAndSettle();
    expect(find.text('Title of vulgate'), findsOneWidget);
    await search('"offen');
    expect(find.textContaining('Unclosed'), findsOneWidget);
  });
  testWidgets('a field runs the way its words are written', (tester) async {
    await show(tester, await shelfWith([greek()]), phone);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    for (final (words, direction) in [
      ('', TextDirection.ltr),
      ('«نور» lux', TextDirection.rtl),
      ('1 אור', TextDirection.rtl),
      ('lux نور', TextDirection.ltr),
      ('λόγος', TextDirection.ltr),
    ]) {
      await tester.enterText(find.byType(TextField), words);
      await tester.pump();
      expect(tester.widget<TextField>(find.byType(TextField)).textDirection, direction);
      expect(find.text(words), findsWidgets);
    }
  });
  testWidgets('dictionary forms are found', (tester) async {
    final shelf = await shelfWith([importPlain('verba verbo', info('la', 'la', 'plain')), greek()]);
    await show(tester, shelf, desktop);
    // Its words have been analysed already.
    await tester.tap(find.byTooltip('More about Title of gnt'));
    await tester.pumpAndSettle();
    expect(find.text('Find dictionary forms'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More about Title of la'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find dictionary forms'));
    await tester.pumpAndSettle();
    expect(shelf.has('latin-forms'), isTrue);
    expect((await shelf.open('la')).layer('lemma')!.value(0), 'verbum');
    expect(shelf.items.firstWhere((i) => i.info.id == 'la').lemmas, isTrue);
  });
  testWidgets('misread words of a scan are corrected in a copy', (tester) async {
    PackInfo of(String id, String attribution) =>
        PackInfo.fromJson({...info(id, 'de', 'plain').toJson(), 'attribution': attribution});
    const said = 'daß er sprach weiß muß ';
    final shelf = await shelfWith([
      importPlain(said * 21000, of('clean', 'Someone')),
      importPlain('${said}dafs er spracli weifs mufs ' * 60, of('scan', 'OCR from somewhere')),
    ]);
    await show(tester, shelf, desktop);
    await tester.tap(find.byTooltip('More about Title of clean'));
    await tester.pumpAndSettle();
    expect(find.text('Correct misread words'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More about Title of scan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Correct misread words'));
    await tester.pumpAndSettle();
    expect(find.textContaining('240 words corrected'), findsWidgets);
    final made = await shelf.open('scan-corrected');
    expect(made.passageText(0), contains('daß er sprach weiß muß daß er sprach'));
    expect(shelf.canCorrect(shelf.items.last), isFalse);
    expect((await shelf.open('scan')).passageText(0), contains('spracli'));
  });
  testWidgets('abbreviations of an old print are written out', (tester) async {
    PackInfo of(String id) => info(id, 'la', 'plain');
    const said = 'nam universum est contractum maximum et non reperitur alibi ';
    final shelf = await shelfWith([
      importPlain(said * 12000, of('clean')),
      importPlain('vniuersũ est cõtractũ et non reperitur alibi quia est in deo. ' * 30, of('old')),
    ]);
    await show(tester, shelf, desktop);
    await tester.tap(find.byTooltip('More about Title of clean'));
    await tester.pumpAndSettle();
    expect(find.text('Write out abbreviations'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More about Title of old'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Write out abbreviations'));
    await tester.pumpAndSettle();
    expect(find.textContaining('60 words written out'), findsWidgets);
    final made = await shelf.open('old');
    expect(made.passageText(0), startsWith('vniuersũ est cõtractũ'));
    expect(made.layer(editionLayer)!.value(2), 'contractum');
    expect(shelf.items.any(shelf.canWriteOut), isFalse);
  });
  testWidgets('a catena says whose words it has, and is searched for one Father', (tester) async {
    final catena = importCatena(
      '<TEI><text><body><div n="1" subtype="chapter" type="textpart">'
      '<p>Ὠριγένους. Θεὸς φῶς.</p><p>Τοῦ Χρυσοστόμου. Θεὸς ἀγάπη.</p>'
      '<p>Τοῦ αὐτοῦ. Ἀγάπη πάλιν.</p><p>Θεὸς ἀνώνυμος.</p></div></body></text></TEI>',
      info('catena', 'grc', 'plain'),
    );
    await show(tester, await shelfWith([catena]), desktop, route: '/read/catena/1.p1');
    await tester.tap(find.text('p1'));
    await tester.pumpAndSettle();
    expect(find.text('Words of Origen, as the edition says'), findsOneWidget);
    await tester.tap(find.text('Words of Origen, as the edition says'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Found in 1 passage'), findsOneWidget);
    // Whoever is chosen instead comes into the same query.
    await tester.enterText(find.byType(TextField), 'θεος speaker:Origen');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await choose(tester, 'Whose words', 'John Chrysostom (2)');
    expect(find.text('θεος speaker:"John Chrysostom"'), findsOneWidget);
    expect(find.textContaining('Found in 1 passage'), findsOneWidget);
    await choose(tester, 'Whose words', 'Words of anybody');
    expect(find.textContaining('Found in 3 passages'), findsOneWidget);
  });
  testWidgets('words are counted', (tester) async {
    final text = [
      for (var i = 0; i < 30; i++) 'pax et lux',
      for (var i = 0; i < 5; i++) 'mare magnum est',
    ].join('\n\n');
    final shelf = await shelfWith([importPlain(text, info('la', 'la', 'plain'))]);
    await show(tester, shelf, desktop);
    final pack = await shelf.open('la');
    final context = tester.element(find.byType(Scaffold).first);
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => SearchPage(pack: pack, query: 'mare'),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Most telling first'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Words that often stand near'), findsOneWidget);
    expect(find.text('magnum'), findsOneWidget);
    // Not more frequent near the word than elsewhere.
    expect(find.text('pax'), findsNothing);
    await tester.tap(find.text('magnum'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Found in 5 passages'), findsOneWidget);
  });
}
