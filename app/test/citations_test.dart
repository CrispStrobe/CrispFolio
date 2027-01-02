import 'dart:typed_data';

import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/citations_page.dart';
import 'package:crispfolio/parts/citations.dart';
import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart' show MeaningIndex, finishedModel;
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _packFromPassages({
  required String id,
  required String title,
  required String language,
  required String references,
  String? author,
  required List<(String ref, String text)> passages,
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      author: author,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'test',
      source: 'test',
      references: references,
    ),
  );
  final tokenRe = RegExp(r'([^\s.,;:()]+)(\s*[.,;:()]*\s*)');
  for (final (ref, text) in passages) {
    b.passage(ref);
    for (final m in tokenRe.allMatches(text)) {
      b.token(m[1]!, after: m[2]!);
    }
  }
  return ImportResult(b);
}

List<ImportResult> _citationLibrary() => [
  _packFromPassages(
    id: 'vulgate',
    title: 'Vulgate',
    language: 'la',
    references: 'bible',
    passages: const [
      ('ROM.5.12', 'Propterea sicut per unum hominem peccatum in hunc mundum intravit.'),
      ('ROM.5.13', 'Usque ad legem enim peccatum erat in mundo.'),
    ],
  ),
  _packFromPassages(
    id: 'aristotle-metaph',
    title: 'Metaphysica',
    author: 'Aristotle',
    language: 'la',
    references: 'plain',
    passages: const [('4.2', 'Ens autem dicitur multipliciter sed ad unum principium.')],
  ),
  _packFromPassages(
    id: 'aquinas-st',
    title: 'Summa Theologiae',
    author: 'Thomas Aquinas',
    language: 'la',
    references: 'plain',
    passages: const [
      ('1.1.1', 'Ut dicit Apostolus Rom. 5, 12 et Philosophus Arist. Metaph. IV 2 et Gen. 99, 1.'),
    ],
  ),
];

Future<void> openAquinas(WidgetTester tester) async {
  // Find the installed work even on screens that only show the top of Browse.
  await tester.enterText(find.byType(TextField), 'aquinas-st');
  await tester.pumpAndSettle();
  await tapVisible(tester, find.text('Summa Theologiae'));
}

void main() {
  testWidgets('across languages ranks a different reference and opens it', (tester) async {
    final shelf = await shelfWith([
      _packFromPassages(
        id: 'aquinas-st',
        title: 'Summa Theologiae',
        language: 'la',
        references: 'plain',
        passages: const [('1', 'Lux in tenebris lucet semper.'), ('2', 'Via per silvam ducit.')],
      ),
      _packFromPassages(
        id: 'english',
        title: 'English witness',
        language: 'en',
        references: 'plain',
        passages: const [('1', 'A path through the wood.'), ('9', 'Light shines in the darkness.')],
      ),
    ]);
    for (final id in ['aquinas-st', 'english']) {
      final index = MeaningIndex(await shelf.open(id), finishedModel);
      for (final n in (id == 'english' ? [1, 0] : [0, 1])) {
        index.add(Float32List.fromList(n == 0 ? [1, 0] : [0, 1]));
      }
      await shelf.writeDirections(id, finishedModel, index.bytes);
    }
    await show(tester, shelf, desktop);
    await openAquinas(tester);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Across languages'));
    expect(find.text('English witness · 1'), findsNothing);
    await tapVisible(tester, find.text('English witness · 9'));
    expect(find.text('English witness'), findsAtLeastNWidgets(1));
  });

  testWidgets('across languages switches between context, related and similarity modes', (
    tester,
  ) async {
    final shelf = await shelfWith([
      _packFromPassages(
        id: 'aquinas-st',
        title: 'Summa Theologiae',
        language: 'la',
        references: 'plain',
        passages: const [
          ('1', 'Lux vera in tenebris lucet.'),
          ('2', 'Via longa per silvam ducit.'),
          ('3', 'Aqua viva de fonte manat.'),
          ('4', 'Mons altus supra vallem stat.'),
          ('5', 'Ignis sacer in altari ardet.'),
          ('6', 'Vesper placidus super mare venit.'),
        ],
      ),
      _packFromPassages(
        id: 'aligned-en',
        title: 'Aligned witness',
        language: 'en',
        references: 'plain',
        passages: const [
          ('a1', 'Light shines brightly in darkness.'),
          ('a2', 'Shadows gather over the sea.'),
          ('a3', 'True light shines in darkness.'),
          ('a4', 'A long path leads through the wood.'),
          ('a5', 'Living water flows from the spring.'),
          ('a6', 'A quiet evening comes over the sea.'),
        ],
      ),
      _packFromPassages(
        id: 'unaligned-de',
        title: 'Unaligned witness',
        language: 'de',
        references: 'plain',
        passages: const [
          ('u1', 'Kaltes Wasser im tiefen Tal.'),
          ('u2', 'Wahres Licht leuchtet in der Finsternis.'),
          ('u3', 'Ein hoher Berg steht im Norden.'),
          ('u4', 'Feuer brennt auf dem alten Altar.'),
        ],
      ),
    ]);
    Future<void> addVectors(String id, List<List<double>> vecs) async {
      final index = MeaningIndex(await shelf.open(id), finishedModel);
      for (final v in vecs) {
        index.add(Float32List.fromList(v));
      }
      await shelf.writeDirections(id, finishedModel, index.bytes);
    }

    await addVectors('aquinas-st', const [
      [1, 0],
      [0, 1],
      [-1, 0],
      [0, -1],
      [1, 1],
      [-1, -1],
    ]);
    // Aligned witness: a3 mirrors passage 1 and a4 mirrors passage 2 -> confirmed counterpart a3.
    await addVectors('aligned-en', const [
      [1, 0],
      [0, -1],
      [1, 0.1],
      [0, 1],
      [-1, 0],
      [-1, -0.1],
    ]);
    // Unaligned witness: u2 matches passage 1 semantically, but its neighbours do not align.
    await addVectors('unaligned-de', const [
      [-1, 0],
      [1, 0],
      [0, -1],
      [-1, -1],
    ]);

    await show(tester, shelf, desktop);
    await openAquinas(tester);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Across languages'));

    // Default: Context and wording surfaces the confirmed counterpart a3 first.
    expect(find.text('Aligned witness · a3'), findsOneWidget);
    expect(find.text('Unaligned witness · u2'), findsOneWidget);

    // Switch to Related passages: excludes confirmed counterpart a3 with "via a3",
    // but retains Unaligned witness · u2 without an empty "via " badge.
    await tapVisible(tester, find.text('Related passages'));
    expect(find.text('Aligned witness · a3'), findsNothing);
    expect(find.text('Aligned witness · a1'), findsOneWidget);
    expect(find.textContaining('via a3'), findsAtLeastNWidgets(1));
    expect(find.text('Unaligned witness · u2'), findsOneWidget);
    expect(find.textContaining('via \n'), findsNothing);

    // Switch to Similarity only: restores raw vector order including a3.
    await tapVisible(tester, find.text('Similarity only'));
    expect(find.text('Aligned witness · a1'), findsOneWidget);
    expect(find.text('Aligned witness · a3'), findsOneWidget);
  });

  testWidgets('a displayed citation leads to another citing work and a wording match', (
    tester,
  ) async {
    final shelf = await shelfWith([
      ..._citationLibrary(),
      _packFromPassages(
        id: 'other-la',
        title: 'Second witness',
        language: 'la',
        references: 'plain',
        passages: const [
          ('8', 'Ut dicit Apostolus Rom. 5, 12 et Philosophus Arist. Metaph. IV 2 et Gen. 99, 1.'),
        ],
      ),
    ]);
    await show(tester, shelf, desktop);
    await openAquinas(tester);
    await tapVisible(tester, find.text('Cited by · Rom. 5, 12'));
    expect(find.text('Second witness'), findsOneWidget);
    await tapVisible(tester, find.text('Close'));
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Possible parallels'));
    expect(find.textContaining('Shared wording · Second witness'), findsOneWidget);
    await tapVisible(tester, find.textContaining('Shared wording · Second witness'));
    expect(find.text('Second witness'), findsAtLeastNWidgets(1));
  });

  testWidgets('verified inline citations are underlined and jump to target passage on tap', (
    tester,
  ) async {
    final shelf = await shelfWith(_citationLibrary());
    await show(tester, shelf, desktop);
    await openAquinas(tester);

    // Verified citations (Rom. 5, 12 and Arist. Metaph. IV 2) are underlined;
    // unresolvable Gen. 99, 1 stays plain.
    final richText = tester.widget<RichText>(
      find.descendant(of: find.byType(PassageText).first, matching: find.byType(RichText)),
    );
    final underlined = <String>[];
    richText.text.visitChildren((span) {
      if (span is TextSpan &&
          span.text != null &&
          span.style?.decoration == TextDecoration.underline) {
        underlined.add(span.text!);
      }
      return true;
    });
    expect(underlined.join(' '), contains('Rom. 5, 12'));
    expect(underlined.join(' '), contains('Arist. Metaph. IV 2'));
    expect(underlined.join(' '), isNot(contains('Gen. 99, 1')));

    // Tapping a normal word still opens WordDetails rather than navigating away.
    await tester.tapOnText(
      find.textRange.ofSubstring(
        'Apostolus',
        descendentOf: find.descendant(
          of: find.byType(PassageText).first,
          matching: find.byType(RichText),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Summa Theologiae'), findsOneWidget);

    // Tapping the inline Scripture citation opens the Vulgate at Romans 5:12.
    await tester.tapOnText(
      find.textRange.ofSubstring(
        'Rom. 5, 12',
        descendentOf: find.descendant(
          of: find.byType(PassageText).first,
          matching: find.byType(RichText),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Vulgate'), findsOneWidget);
    expect(
      find.textContaining('Propterea sicut per unum hominem', findRichText: true),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('passage details show outgoing Citations and incoming Cited by backlinks', (
    tester,
  ) async {
    final shelf = await shelfWith(_citationLibrary());
    await show(tester, shelf, desktop);

    // Outgoing citations in Aquinas passage details.
    await openAquinas(tester);
    await tester.tap(find.bySemanticsLabel('Details of 1.1.1'));
    await tester.pumpAndSettle();
    expect(find.text('Citations'), findsAtLeastNWidgets(1));
    expect(find.text('Romans 5:12 · Vulgate'), findsOneWidget);
    expect(find.text('4.2 · Metaphysica'), findsOneWidget);
    expect(find.textContaining('Propterea sicut'), findsOneWidget);

    // Tapping a citation tile opens the cited passage.
    await tapVisible(tester, find.text('Romans 5:12 · Vulgate'));
    expect(find.text('Vulgate'), findsOneWidget);

    // Incoming "Cited by" backlink on Vulgate Romans 5:12.
    await tester.tap(find.bySemanticsLabel('Details of Romans 5:12'));
    await tester.pumpAndSettle();
    expect(find.text('Cited by'), findsOneWidget);
    expect(find.text('1.1.1 · Summa Theologiae'), findsOneWidget);
    expect(find.textContaining('Ut dicit Apostolus'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CitationsPage explorer filters by direction, kind, and work', (tester) async {
    final shelf = await shelfWith(_citationLibrary());
    await show(tester, shelf, desktop);

    // Open CitationsPage from the menu of the reader on Aquinas.
    await openAquinas(tester);
    await chooseInMenu(tester, 'Inline citations');
    expect(find.byType(CitationsPage), findsOneWidget);
    expect(find.text('Cites (2)'), findsOneWidget);
    expect(find.text('Cited by (0)'), findsOneWidget);
    expect(find.text('Romans 5:12 · Vulgate'), findsOneWidget);
    expect(find.text('4.2 · Metaphysica'), findsOneWidget);

    // Filter to Classical only.
    await choose(tester, 'Kinds of citations', 'Classical');
    expect(find.text('4.2 · Metaphysica'), findsOneWidget);
    expect(find.text('Romans 5:12 · Vulgate'), findsNothing);

    // Open target from explorer -> opens Metaphysica.
    await tester.tap(find.text('4.2 · Metaphysica'));
    await tester.pumpAndSettle();
    expect(find.text('Metaphysica'), findsOneWidget);

    // Opening Citations on Metaphysica defaults to Cited by (1).
    await chooseInMenu(tester, 'Inline citations');
    expect(find.text('Cited by (1)'), findsOneWidget);
    expect(find.text('1.1.1 · Summa Theologiae'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a citation is marked at its place in a later part of a passage', (tester) async {
    final shelf = await shelfWith(_citationLibrary());
    final pack = await shelf.open('aquinas-st');
    final citations = await resolvePassageCitations(shelf, pack, 0);
    // Beside a translation a passage is shown in pieces. This one begins at "Rom."
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: PassageText(
            pack: pack,
            from: 3,
            to: pack.end(0),
            style: const TextStyle(),
            citations: citations,
          ),
        ),
      ),
    );
    final underlined = <String>[];
    tester.widget<RichText>(find.byType(RichText)).text.visitChildren((span) {
      if (span is TextSpan && span.style?.decoration == TextDecoration.underline) {
        underlined.add(span.text!);
      }
      return true;
    });
    expect(underlined, ['Rom. 5, 12', 'Arist. Metaph. IV 2']);
  });

  test('only the texts that a citation can mean are read', () async {
    final shelf = await shelfWith([
      ..._citationLibrary(),
      _packFromPassages(
        id: 'kjv',
        title: 'King James Version',
        language: 'en',
        references: 'bible',
        passages: const [('ROM.5.12', 'Wherefore, as by one man sin entered into the world.')],
      ),
    ]);
    final opened = <String>[];
    final counting = _Counting(shelf, opened);
    final summa = await shelf.open('aquinas-st');
    final found = await resolvePassageCitations(counting, summa, 0);
    expect([for (final r in found) r.targetPackId], ['vulgate', 'aristotle-metaph']);
    // Genesis 99 is missing in the Latin Bible, so the English one is read as well.
    expect(opened, ['vulgate', 'kjv', 'aristotle-metaph']);

    opened.clear();
    final vulgate = await shelf.open('vulgate');
    final index = await loadCitationIndex(counting, vulgate);
    expect([for (final e in index.incoming) (e.fromPack, e.toRef)], [('aquinas-st', 'ROM.5.12')]);
    expect(opened, isNot(contains('kjv')));
    final again = await incomingCitationsForPassage(counting, vulgate, 0);
    expect(again.single.fromRef, '1.1.1');
    expect(await incomingCitationsForPassage(counting, vulgate, 1), isEmpty);
  });
}

class _Counting implements Shelf {
  _Counting(this._shelf, this._opened);

  final Shelf _shelf;
  final List<String> _opened;

  @override
  List<PackInfo> get packs => _shelf.packs;

  @override
  Future<Pack> openTransient(String id) {
    _opened.add(id);
    return _shelf.openTransient(id);
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
