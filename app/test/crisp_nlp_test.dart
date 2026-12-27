import 'dart:async';
import 'dart:io';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/crisp_nlp.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_tools/folio_tools.dart' show Json;
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('a passage prediction needs consent and preserves the edition', (tester) async {
    final shelf = await shelfWith([latin()]);
    final book = await shelf.open('vulgate');
    final lemma = book.layer('lemma')!.value(0);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(home: Scaffold(body: PassageNlp(book, 0))),
      ),
    );
    await tester.pumpAndSettle();
    expect(shelf.installedModels, isEmpty);
    await tester.tap(find.textContaining('Download CrispNLP v3'));
    await tester.pumpAndSettle();
    final expected = switch (Platform.environment['CRISPNLP_REFINED']) {
      '0' || '1' => 'nlp-la-v3',
      _ => 'nlp-la-v3-distilled',
    };
    expect(shelf.installedModels, equals({expected}));
    expect(find.textContaining('NOUN'), findsOneWidget);
    expect((await shelf.open('vulgate')).layer('lemma')!.value(0), lemma);
    await tester.tap(find.textContaining('Remove CrispNLP v3'));
    await tester.pumpAndSettle();
    expect(shelf.installedModels, isEmpty);
    expect(find.textContaining('NOUN'), findsNothing);
  });

  testWidgets('pasted Arabic needs no book or model and editing clears old results', (
    tester,
  ) async {
    final shelf = await shelfWith([]);
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: InspectText())),
        ),
      ),
    );
    await tester.tap(find.text('Analyse text without a book'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'وَالْكِتَابُ');
    await tester.tap(find.text('Analyse'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Possible root · كتب'), findsOneWidget);
    expect(find.text('Analysis as JSON'), findsOneWidget);
    expect(find.textContaining('Download CrispNLP v3'), findsOneWidget);
    expect(shelf.installedModels, isEmpty);
    await tester.enterText(find.byType(TextField), 'نور');
    await tester.pumpAndSettle();
    expect(find.textContaining('Possible root'), findsNothing);
    expect(find.textContaining('Download CrispNLP v3'), findsNothing);
  });

  testWidgets('Arabic metre preserves separators and ignores outdated replies', (tester) async {
    const draft = 'قَلَمٌ   كَتَبَ';
    final pending = Completer<List<Json>>();
    final sent = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: InspectText(
              arud: (text, cancel) async {
                sent.add(text);
                if (sent.length == 1) return pending.future;
                return [
                  {'status': 'needs_vowels'},
                ];
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Analyse text without a book'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), draft);
    await tester.tap(find.text('Scan Arabic metre'));
    await tester.pump();
    expect(sent, [draft]);
    await tester.enterText(find.byType(TextField), 'كتب # قلم');
    pending.complete([
      {'status': 'separator'},
    ]);
    await tester.pumpAndSettle();
    expect(find.text('1. Separate the halves with # or three spaces'), findsNothing);
    await tester.tap(find.text('Scan Arabic metre'));
    await tester.pumpAndSettle();
    expect(find.text('1. Add vowels to both halves'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'كتب # قلم');
  });
}
