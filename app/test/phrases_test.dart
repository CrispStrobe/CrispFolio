import 'package:crispfolio/data/diacritics_fonts.dart';
import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/phrases_page.dart';
import 'package:crispfolio/pages/search_page.dart';
import 'package:crispfolio/parts/script_keys.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  ImportResult text(String id, List<String> parts) =>
      importPlain(parts.join('\n\n'), info(id, 'grc', 'plain'));

  testWidgets('phrases are found, and compared with another text', (tester) async {
    final shelf = await shelfWith([
      text('here', [for (var i = 0; i < 12; i++) 'ἐν ἀρχῇ ἦν ὁ λόγος', 'ὁ λόγος', 'ἐν ἀρχῇ']),
      text('there', ['ἦν ὁ λόγος', for (var i = 0; i < 12; i++) 'καὶ ὁ θεὸς εἶπεν']),
    ]);
    await show(tester, shelf, phone);
    final pack = await shelf.open('here');
    Navigator.of(tester.element(find.byType(Scaffold).first))
        .push(MaterialPageRoute<void>(builder: (_) => PhrasesPage(pack: pack)))
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text('ἐν ἀρχῇ ἦν ὁ λόγος'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'ο λο');
    await tester.pumpAndSettle();
    expect(find.text('ὁ λόγος'), findsOneWidget);
    expect(find.text('ἐν ἀρχῇ'), findsNothing);

    await tester.tap(find.byType(DropdownMenu<String?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title of there').last);
    await tester.pumpAndSettle();
    expect(find.text('1 in the other'), findsWidgets);
    await tester.tap(find.text('ὁ λόγος'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a breathing can be typed before or after the accent', (tester) async {
    final field = TextEditingController();
    addTearDown(field.dispose);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ScriptKeysButton.forLanguages(field, ['grc']))),
    );
    await tester.tap(find.byType(ScriptKeysButton));
    await tester.pumpAndSettle();
    Future<void> press(List<String> keys) async {
      for (final k in keys) {
        await tester.tap(k.length > 1 ? find.bySemanticsLabel(k) : find.text(k));
        await tester.pump();
      }
    }

    await press(['α', 'Acute', 'Smooth breathing', 'ν', 'Space']);
    await press(['ω', 'Iota subscript', 'Circumflex', 'Rough breathing']);
    expect(field.text, 'ἄν ᾧ');
    await press(['Smooth breathing', 'Acute']);
    expect(field.text, 'ἄν ᾤ');
  });

  testWidgets('the screen keyboard has the scripts of the texts', (tester) async {
    final field = TextEditingController();
    addTearDown(field.dispose);
    tester.view
      ..physicalSize = phone
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const languages = ['la', 'hbo', 'arc', 'ar', 'fa', 'ur', 'ota', 'syc', 'cop', 'grc'];
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ScriptKeysButton.forLanguages(field, languages))),
    );
    await tester.tap(find.byType(ScriptKeysButton));
    await tester.pumpAndSettle();
    // The space bar names the keyboard; the others are in a menu.
    expect(find.text('Hebrew'), findsOneWidget);
    expect(find.text('Arabic'), findsNothing);
    for (final (script, word) in [
      ('Hebrew', 'שלום'),
      ('Arabic', 'سلام'),
      ('Persian', 'گچ'),
      ('Urdu', 'ٹھ'),
      ('Ottoman Turkish', 'ڭ'),
      ('Syriac', 'ܫܠܡܐ'),
      ('Coptic', 'ⲛⲟⲩⲧⲉ'),
      ('Greek', 'λογος'),
    ]) {
      field.clear();
      await choose(tester, 'Choose a keyboard', script);
      expect(find.text(script), findsOneWidget);
      for (final letter in word.split('')) {
        await tester.tap(find.text(letter));
      }
      expect(field.text, word);
      expect(tester.takeException(), isNull, reason: script);
    }
    expect(ScriptKeysButton.forLanguages(field, ['la', 'de']), isNull);

    await choose(tester, 'Choose a keyboard', 'Greek, Beta Code');
    await tester.enterText(find.byType(TextField), 'lo/gos');
    await tester.pump();
    field.clear();
    await tester.tap(find.byTooltip('Insert'));
    expect(field.text, 'λόγος');
  });

  testWidgets('one script needs no menu', (tester) async {
    final field = TextEditingController();
    addTearDown(field.dispose);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ScriptKeysButton.forLanguages(field, ['syc']))),
    );
    await tester.tap(find.byType(ScriptKeysButton));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Choose a keyboard'), findsNothing);
    await tester.tap(find.text('ܫ'));
    await tester.tap(find.bySemanticsLabel('Space'));
    expect(field.text, 'ܫ ');
    await tester.tap(find.byTooltip('Delete'));
    expect(field.text, 'ܫ');
  });

  testWidgets('leaving PhrasesPage before counting finishes leaves no pending timer', (
    tester,
  ) async {
    final shelf = await shelfWith([
      text('here', ['ἐν ἀρχῇ ἦν ὁ λόγος', 'ἐν ἀρχῇ ἦν ὁ λόγος']),
    ]);
    await show(tester, shelf, phone);
    final pack = await shelf.open('here');
    final nav = Navigator.of(tester.element(find.byType(Scaffold).first));
    nav.push(MaterialPageRoute<void>(builder: (_) => PhrasesPage(pack: pack))).ignore();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    nav.pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Beta Code inserts converted Greek when submitted with Enter', (tester) async {
    final field = TextEditingController();
    addTearDown(field.dispose);
    final shelf = await shelfWith(const []);
    addTearDown(shelf.dispose);
    shelf.greekLetters = GreekLetters.polytonic;
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: Scaffold(body: ScriptKeysButton.forLanguages(field, ['grc']))),
      ),
    );
    await tester.tap(find.byType(ScriptKeysButton));
    await tester.pumpAndSettle();
    await choose(tester, 'Choose a keyboard', 'Greek, Beta Code');
    await tester.enterText(find.byType(TextField), 'a)/nqrwpos');
    await tester.pump();
    final preview = tester.widget<Text>(find.text('ἄνθρωπος'));
    expect(preview.style?.fontFamily, 'Gentium Plus');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(field.text, 'ἄνθρωπος');
  });

  testWidgets('Judaeo-Arabic texts offer the Hebrew screen keyboard', (tester) async {
    final field = TextEditingController();
    addTearDown(field.dispose);
    final button = ScriptKeysButton.forLanguages(field, ['jrb']);
    expect(button, isNotNull);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: button)));
    await tester.tap(find.byType(ScriptKeysButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('א'));
    expect(field.text, 'א');
  });
}
