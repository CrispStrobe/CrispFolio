import 'package:crispfolio/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('manuscripts of an edition stand beside it, as many as one likes', (tester) async {
    final shelf = await shelfWith([
      importTei(
        '''
<TEI><teiHeader><listWit><witness xml:id="M">M: Codex Mediceus</witness></listWit></teiHeader><text><body>
<p n="1">Arma <app><lem wit="#B">virum</lem><rdg wit="#M">viros</rdg><rdg wit="#P">vires</rdg></app> cano
<app><lem wit="#B">Troiae</lem><rdg wit="#P">Romae</rdg></app></p></body></text></TEI>''',
        PackInfo(
          id: 'aen',
          title: 'Aeneis',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'x',
          source: 'x',
          references: 'numbers',
        ),
      ),
    ]);
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/aen/1'));
    await tester.pumpAndSettle();
    Finder text(String words) => find.textContaining(words, findRichText: true);

    Future<void> choose(String name) async {
      await tester.tap(find.byTooltip('Show another text beside this one'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manuscripts, hands and stages…'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    await choose('M: Codex Mediceus');
    expect(text('Arma viros cano Troiae'), findsWidgets);
    expect(shelf.beside['aen'], 'aen.state-M');
    expect(shelf.has('aen.state-M'), isTrue);
    expect(shelf.packs, hasLength(1));

    await tester.tap(find.byTooltip('Reading view'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Side by side').last);
    await tester.pumpAndSettle();
    await choose('P');
    expect(text('Arma viros cano Troiae'), findsWidgets);
    expect(text('Arma vires cano Romae'), findsWidgets);

    // Its words can be asked about like others, though no file has them.
    await tapWord(tester, 'viros');
    expect(tester.takeException(), isNull);
    expect(find.text('In the edition: virum'), findsOneWidget);

    // Who has which text of the whole passage.
    await tester.tap(find.textContaining('1', findRichText: true).first);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('3 texts of the whole passage'));
    expect(tester.takeException(), isNull);

    // It can be compared as well, and what nobody recorded is said.
    await chooseInMenu(tester, 'Collate with witness');
    expect(text('virum → viros'), findsOneWidget);
    expect(text('does not say what it has at 1 places'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await shelf.remove('aen');
    expect(shelf.has('aen.state-M'), isFalse);
  });

  testWidgets('words that the editor strikes out stand back, and the details say so', (
    tester,
  ) async {
    final shelf = await shelfWith([
      importTei(
        '<TEI><text><body><ab n="1">Arma virum <delSpan spanTo="#z"/>cano Troiae<anchor xml:id="z"/> qui</ab></body></text></TEI>',
        PackInfo(
          id: 'aen',
          title: 'Aeneis',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'x',
          source: 'x',
          references: 'numbers',
        ),
      ),
    ]);
    await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/aen/1'));
    await tester.pumpAndSettle();
    final line = find.textContaining('Arma virum cano Troiae qui', findRichText: true).first;
    final muted = Theme.of(tester.element(line)).colorScheme.onSurfaceVariant;
    final lighter = <String>[];
    tester.widget<RichText>(line).text.visitChildren((s) {
      if (s is TextSpan && s.style?.color == muted) lighter.add(s.text ?? '');
      return true;
    });
    expect(lighter, ['cano', 'Troiae']);
    await tester.tap(find.textContaining('1', findRichText: true).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Struck out by the editor'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
