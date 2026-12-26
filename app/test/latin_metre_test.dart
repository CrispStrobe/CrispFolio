import 'package:crispfolio/parts/details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

Pack _line(String text, {String language = 'la'}) {
  final info = PackInfo(
    id: 'metre',
    title: 'Sample',
    language: language,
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

Widget _reader(Pack pack) {
  final panel = VerseMetre(pack: pack, passage: 0);
  return MaterialApp(home: Scaffold(body: panel));
}

void main() {
  testWidgets('epic Greek suggestions stay local', (tester) async {
    final pack = _line('μῆνιν ἄειδε θεὰ Πηληϊάδεω Ἀχιλῆος', language: 'grc');
    await tester.pumpWidget(_reader(pack));
    await tester.tap(find.text('Experimental Greek hexameter'));
    await tester.pump();
    expect(find.text('Suggested scansion'), findsOneWidget);
    expect(scansionOf(pack, 0), isNull);
  });

  testWidgets('a reader can screen Greek prose and return to the ordinary scan', (tester) async {
    final pack = _line('ἄνθρωπος τῷ ἀνθρώπῳ πρὸς αὐτοὺς εἶπεν', language: 'grc');
    await tester.pumpWidget(_reader(pack));
    await tester.tap(find.text('Experimental Greek hexameter'));
    await tester.pump();
    expect(find.text('Suggested scansion'), findsOneWidget);
    await tester.tap(find.text('Stricter prose filter'));
    await tester.pumpAndSettle();
    expect(find.text('No reliable scansion for this line'), findsOneWidget);
    await tester.tap(find.text('Stricter prose filter'));
    await tester.pumpAndSettle();
    expect(find.text('Suggested scansion'), findsOneWidget);
    expect(scansionOf(pack, 0), isNull);
  });

  testWidgets('replacing the edition clears both cached readings and the filter', (tester) async {
    final greek = _line('ἄνθρωπος τῷ ἀνθρώπῳ πρὸς αὐτοὺς εἶπεν', language: 'grc');
    await tester.pumpWidget(_reader(greek));
    await tester.tap(find.text('Experimental Greek hexameter'));
    await tester.pump();
    await tester.tap(find.text('Stricter prose filter'));
    await tester.pumpAndSettle();
    expect(find.text('No reliable scansion for this line'), findsOneWidget);

    await tester.pumpWidget(_reader(_line('Gallia est')));
    expect(find.text('Latin hexameter'), findsOneWidget);
    await tester.tap(find.text('Latin hexameter'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(find.byType(FilterChip)).selected, isFalse);
    expect(find.text('No reliable scansion for this line'), findsOneWidget);
    await tester.pumpWidget(_reader(greek));
    await tester.tap(find.text('Experimental Greek hexameter'));
    await tester.pumpAndSettle();
    expect(find.text('Suggested scansion'), findsOneWidget);
  });

  testWidgets('a stored reading takes precedence and can be hidden', (tester) async {
    final pack = _line('Arma virumque canō, Trōiae quī prīmus ab ōrīs');
    final manual = parseManualHexameter(
      ref: '1',
      sourceText: pack.passageText(0),
      annotation: '- u u | - u u | - // - | - - | - u u | - x',
    );
    final annotated = Pack.open(attachScansionLayer(pack, [manual]));
    await tester.pumpWidget(_reader(annotated));
    expect(find.text('Manual scansion'), findsNothing);
    await tester.tap(find.text('Latin hexameter'));
    await tester.pump();
    expect(find.text('Manual scansion'), findsOneWidget);
    expect(find.text('Stricter prose filter'), findsNothing);
    expect(find.text('Other possible breaks'), findsNothing);
    expect(find.text('Caesura in foot 3'), findsOneWidget);
    expect(find.text('—◡◡ | —◡◡ | — ‖ — | —— | —◡◡ | —×'), findsOneWidget);
    await tester.tap(find.text('Hide scansion'));
    await tester.pump();
    expect(find.text('Manual scansion'), findsNothing);
  });

  testWidgets('a saved Greek dactyl keeps the marked second position', (tester) async {
    final pack = _line('ἄνδρα μοι ἔννεπε Μοῦσα πολύτροπον ὃς μάλα πολλά', language: 'grc');
    final manual = parseManualHexameter(
      ref: '1',
      sourceText: pack.passageText(0),
      language: 'grc',
      annotation: '-uu|-uu|-u‖u|-uu|-uu|-x',
    );
    final stored = Pack.open(attachScansionLayer(pack, [manual]));
    await tester.pumpWidget(_reader(stored));
    await tester.tap(find.text('Experimental Greek hexameter'));
    await tester.pump();
    expect(find.text('—◡◡ | —◡◡ | —◡ ‖ ◡ | —◡◡ | —◡◡ | —×'), findsOneWidget);
    expect(find.text('Other possible breaks'), findsNothing);
    expect(stored.passageText(0), pack.passageText(0));
  });

  testWidgets('the reader exposes alternative pauses without editing the verse', (tester) async {
    const line = 'O passi graviora, dabit deus his quoque finem';
    final pack = _line(line);
    await tester.pumpWidget(_reader(pack));
    await tester.tap(find.text('Latin hexameter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other possible breaks'));
    await tester.pumpAndSettle();
    expect(find.textContaining('graviora, ‖ dabit'), findsOneWidget);
    expect(scansionOf(pack, 0), isNull);
  });

  testWidgets('short prose stays unresolved without altering the pack', (tester) async {
    final pack = _line('Gallia est');
    await tester.pumpWidget(_reader(pack));
    await tester.tap(find.text('Latin hexameter'));
    await tester.pump();
    expect(find.text('No reliable scansion for this line'), findsOneWidget);
    expect(scansionOf(pack, 0), isNull);
  });
}
