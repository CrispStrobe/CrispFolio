import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:crispfolio/parts/study_sections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

PackBuilder _greekPack() {
  final b = PackBuilder(
    PackInfo(
      id: 'src-grc',
      title: 'Greek Source',
      language: 'grc',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Fixture',
      source: 'fixture',
      references: 'bible',
    ),
  );
  b
    ..passage('John.1.1')
    ..token('Ἐν', after: ' ')
    ..token('ἀρχῇ', after: ' ')
    ..token('ἦν', after: ' ')
    ..token('λόγος')
    ..passage('John.1.2')
    ..token('λόγος', after: ' ')
    ..token('ζωῆς');
  b.layer('lemma', ['ἐν', 'ἀρχή', 'εἰμί', 'λόγος', 'λόγος', 'ζωή']);
  return b;
}

PackBuilder _englishPack({bool editorial = false, List<String>? corrected}) {
  final b = PackBuilder(
    PackInfo(
      id: 'tgt-en',
      title: 'English Translation',
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Fixture',
      source: 'fixture',
      references: 'bible',
    ),
  );
  b
    ..passage('John.1.1')
    ..token('In', after: ' ')
    ..token('the', after: ' ')
    ..token('beginning', after: ' ')
    ..token('was', after: ' ')
    ..token('Word')
    ..passage('John.1.2')
    ..token('Speech', after: ' ')
    ..token('of', after: ' ')
    ..token('life');
  if (editorial) {
    // Language-wide wordLinkLayer (`link:@grc`) represents an editorial / supplied alignment.
    b.layer(wordLinkLayer('grc'), [
      wordLink(1, 'Ἐν', 'grc'),
      '',
      wordLink(2, 'ἀρχῇ', 'grc'),
      wordLink(3, 'ἦν', 'grc'),
      wordLink(4, 'λόγος', 'grc'),
      wordLink(1, 'λόγος', 'grc'),
      '',
      wordLink(2, 'ζωῆς', 'grc'),
    ]);
  } else {
    // Pack-specific linkLayer (`link:src-grc`) represents an automatic alignment.
    b.layer(linkLayer('src-grc'), ['1', '2', '2', '3', '4', '1', '', '2']);
  }
  if (corrected != null) {
    b.layer(correctedLinkLayer('src-grc'), corrected);
  }
  return b;
}

void main() {
  testWidgets('Latin word study shows the linked rendering alongside morphology once', (
    tester,
  ) async {
    PackBuilder pack(String id, String language, String line) {
      final result = PackBuilder(
        PackInfo(
          id: id,
          title: id,
          language: language,
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Fixture',
          source: 'fixture',
          references: 'bible',
        ),
      );
      result.passage('GEN.1.1');
      for (final word in line.split(' ')) {
        result.token(word, after: ' ');
      }
      return result;
    }

    final latin = pack('src-la', 'la', 'In principio creavit Deus');
    final german = pack('tgt-de', 'de', 'Am Anfang schuf Gott')
      ..layer(linkLayer('src-la'), ['1', '2', '3', '4']);
    final shelf = await shelfWith([ImportResult(latin), ImportResult(german)]);
    addTearDown(shelf.dispose);
    final source = await shelf.open('src-la');
    final translation = await shelf.open('tgt-de');
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(
            body: DetailView(
              detail: Detail.word(source, 2),
              beside: (_) => translation,
              onSearch: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('schuf'), findsOneWidget);
    expect(find.byKey(const ValueKey('word-link-origin')), findsOneWidget);
    final intro = tester
        .widgetList<StudySections>(find.byType(StudySections))
        .singleWhere((section) => section.scope == 'word')
        .introduction;
    expect(
      find.ancestor(of: find.text('schuf'), matching: find.byWidgetPredicate(intro.contains)),
      findsOneWidget,
    );
  });

  testWidgets(
    'PAR-02: distinguishes Automatic, Reviewed, and Editorial word links, supports bidirectional multiword editing, and lists frequency counts with occurrence jumps',
    (tester) async {
      final shelf = await shelfWith([ImportResult(_greekPack()), ImportResult(_englishPack())]);
      addTearDown(shelf.dispose);

      var grc = await shelf.open('src-grc');
      var en = await shelf.open('tgt-en');

      // 1. Source -> target direction: multiword link ("ἀρχῇ" -> "the beginning") shows Automatic badge.
      expect(linkedTo(grc, 1, 2, en), {1, 2});
      // Target -> source direction: "the" and "beginning" both map back to "ἀρχῇ".
      expect(linkedTo(en, 1, 2, grc), {1});
      expect(linkedTo(en, 2, 3, grc), {1});

      var linkedCallbackCount = 0;
      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(
              body: DetailView(
                detail: Detail.word(grc, 3), // "λόγος" in 1.1
                beside: (_) => en,
                onSearch: (_) {},
                onLinked: () => linkedCallbackCount++,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Automatic alignment shows "Automatic" provenance badge and counterpart "Word".
      expect(find.byKey(const ValueKey('word-link-origin')), findsOneWidget);
      expect(find.text('Automatic'), findsOneWidget);
      expect(find.text('Word'), findsOneWidget);

      // Looking at the method alone must neither start an edit nor run the count.
      await tapVisible(tester, find.byTooltip('How word links are corrected'));
      expect(
        find.textContaining('English Translation, the local correction layer'),
        findsOneWidget,
      );
      expect(find.textContaining('link:=src-grc takes priority over link:src-grc'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Close'));
      expect(linkedCallbackCount, 0);
      expect(find.text('Tap the words that belong to it'), findsNothing);
      await tapVisible(tester, find.byTooltip('How counterparts are counted'));
      final lemma = grc.layer('lemma~')!.value(3);
      expect(find.textContaining('normalized lemma “$lemma” in Greek Source'), findsOneWidget);
      expect(find.textContaining('400 evenly spaced occurrences'), findsOneWidget);
      expect(find.textContaining('12 most frequent groups'), findsOneWidget);
      expect(find.textContaining('30 distinct passage references'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Close'));
      expect(find.text('2 of 2 places have a linked word'), findsNothing);

      // 2. Edit the link to include a multiword span ("was Word"), save, and verify Reviewed badge persists.
      final correctBtn = find.text('Correct the link');
      await tester.ensureVisible(correctBtn);
      await tester.pumpAndSettle();
      await tester.tap(correctBtn);
      await tester.pumpAndSettle();

      final wasChip = find.widgetWithText(FilterChip, 'was');
      await tester.ensureVisible(wasChip);
      await tester.pumpAndSettle();
      await tester.tap(wasChip);
      await tester.pumpAndSettle();
      final saveBtn = find.widgetWithText(FilledButton, 'Save');
      await tester.ensureVisible(saveBtn);
      await tester.pumpAndSettle();
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(linkedCallbackCount, 1);
      expect(find.text('Reviewed'), findsOneWidget);
      expect(find.text('was Word'), findsOneWidget);
      final afterEdit = await shelf.openTransient('tgt-en');
      expect(linkedTo(grc, 3, 4, afterEdit), {3, 4});
      expect(linkedTo(afterEdit, 3, 4, grc), {3});
      expect(linkedTo(afterEdit, 4, 5, grc), {3});

      // 3. Undo returns the link to Automatic.
      final undoBtn = find.text('Back to the link of the program');
      await tester.ensureVisible(undoBtn);
      await tester.pumpAndSettle();
      await tester.tap(undoBtn);
      await tester.pumpAndSettle();
      expect(find.text('Automatic'), findsOneWidget);
      final afterUndo = await shelf.openTransient('tgt-en');
      expect(linkedTo(grc, 3, 4, afterUndo), {4});

      // 4. Expand frequency counts ("Its counterparts throughout the text") and reveal jumpable occurrence refs.
      final renderingsBtn = find.text('Its counterparts throughout the text');
      await tester.ensureVisible(renderingsBtn);
      await tester.pumpAndSettle();
      await tester.tap(renderingsBtn);
      await tester.pumpAndSettle();

      // "λόγος" occurs twice across 1.1 ("Word") and 1.2 ("Speech").
      expect(find.text('2 of 2 places have a linked word'), findsOneWidget);
      final speechChip = find.byWidgetPredicate(
        (w) =>
            w is ChoiceChip &&
            (w.label as Text).textSpan!.toPlainText().toLowerCase().startsWith('speech'),
      );
      expect(speechChip, findsOneWidget);
      await tester.ensureVisible(speechChip);
      await tester.pumpAndSettle();
      await tester.tap(speechChip);
      await tester.pumpAndSettle();
      // Selecting the frequency chip reveals a jump button for John.1.2 ("John 1:2").
      expect(find.widgetWithText(TextButton, 'John 1:2'), findsOneWidget);
    },
  );

  testWidgets(
    'PAR-02: Editorial (human-supplied) alignments display Editorial badge in both directions',
    (tester) async {
      final shelf = await shelfWith([
        ImportResult(_greekPack()),
        ImportResult(_englishPack(editorial: true)),
      ]);
      addTearDown(shelf.dispose);

      final grc = await shelf.open('src-grc');
      final en = await shelf.open('tgt-en');

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(
              body: DetailView(
                detail: Detail.word(en, 4), // "Word" -> "λόγος" (reverse direction)
                beside: (_) => grc,
                onSearch: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('word-link-origin')), findsOneWidget);
      expect(find.text('Editorial'), findsOneWidget);
      expect(find.text('λόγος'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('How word links are corrected'));
      expect(find.textContaining('link:=src-grc takes priority over link:@grc'), findsOneWidget);
      expect(
        find.textContaining('English Translation, the local correction layer'),
        findsOneWidget,
      );
      await tapVisible(tester, find.widgetWithText(TextButton, 'Close'));
      await tapVisible(tester, find.byTooltip('How counterparts are counted'));
      expect(find.textContaining('This word has no lemma.'), findsOneWidget);
      expect(find.textContaining('in English Translation by their estimated stem'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Close'));
      expect(find.text('Editorial'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
