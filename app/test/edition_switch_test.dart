import 'package:crispfolio/parts/passage_text.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _gr = 'tlg0016.tlg001.perseus-grc2';
const _en = 'tlg0016.tlg001.perseus-eng2';

ImportResult _edition(String id, String ref, String words) => importTei(
  '<TEI><text><body><p n="$ref">$words</p></body></text></TEI>',
  info(id, id == _gr ? 'grc' : 'en', 'numbers'),
  cited: true,
);

Future<void> _switch(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Menu'));
  await tester.pumpAndSettle();
  await tapVisible(tester, find.text('Switch edition at this passage').last);
}

Finder _excerpt(String text) =>
    find.byWidgetPredicate((w) => w is SelectableText && (w.data ?? '').contains(text));

void main() {
  for (final size in [phone, desktop]) {
    testWidgets('switch to a renumbered passage and inspect its place ($size)', (tester) async {
      final shelf = await shelfWith([
        _edition(_gr, '6.49.2', 'Ἀθηναῖοι'),
        _edition(
          _en,
          '6.49.3',
          'The <name type="place" key="tgn,1"><reg>Modern label</reg>Athenians</name>',
        ),
      ]);
      await show(tester, shelf, size, route: '/read/$_gr/6.49.2');
      await _switch(tester);
      await tapVisible(tester, find.text('Title of $_en · en'));
      expect(find.text('6.49.2 → 6.49.3'), findsOneWidget);
      expect(find.text('Different numbering · unreviewed'), findsOneWidget);
      expect(_excerpt('6.49.3  The Athenians'), findsOneWidget);
      expect(_excerpt('Modern label'), findsNothing);
      await tapVisible(tester, find.text('Places'));
      expect(_excerpt('Modern label'), findsOneWidget);
      await tapVisible(tester, find.text('Open at 6.49.3'));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is PassageText &&
              w.pack.info.id == _en &&
              w.pack.text(w.from, w.to).contains('Athenians'),
        ),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an absent Greek section never opens the nearest passage', (tester) async {
    final shelf = await shelfWith([
      _edition(_en, '6.122.1', 'Callias'),
      _edition(_gr, '6.121.2', 'Καλλίης'),
    ]);
    await show(tester, shelf, phone, route: '/read/$_en/6.122.1');
    await _switch(tester);
    await tapVisible(tester, find.text('Title of $_gr · grc'));
    expect(shelf.notices.past.first.text, 'No unique corresponding passage in this edition.');
    expect(find.text('Open at 6.121.2'), findsNothing);
  });
}
