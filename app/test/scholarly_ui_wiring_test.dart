import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:crispfolio/parts/entries.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets(
    'SCH-08: Entries surfaces historical dictionary author, edition, licence, and primary citation count',
    (tester) async {
      final lex = PackBuilder(
        PackInfo(
          id: 'lewis-short',
          title: 'A Latin Dictionary (Lewis and Short)',
          language: 'la',
          licence: Licence.parse('CC-BY-SA-3.0'),
          attribution: 'Lewis & Short (1879), via Perseus Digital Library',
          source: 'https://github.com/PerseusDL/lexica',
          references: 'lexicon',
        ),
      );
      lex
        ..passage('ratio')
        ..token('ratio', after: ': ')
        ..token('reckoning, ', after: '')
        ..token('Cic. Tusc. 1.10');

      final shelf = await shelfWith([ImportResult(lex)]);
      addTearDown(shelf.dispose);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Entries([
                  {
                    'dictionary': 'lewis-short',
                    'ref': 'ratio',
                    'headword': 'ratio',
                    'text': 'ratio: reckoning, Cic. Tusc. 1.10',
                    'places': [
                      {'work': 'Cic. Tusc.', 'ref': '1.10', 'start': 18, 'end': 33},
                    ],
                  },
                ]),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final provenance = find.byKey(const ValueKey('historical-dict-provenance-lewis-short'));
      expect(provenance, findsOneWidget);
      final text = tester.widget<Text>(provenance).data!;
      expect(text, contains('Charlton T. Lewis & Charles Short'));
      expect(text, contains('Oxford: Clarendon Press, 1879'));
      expect(text, contains('1 primary citation'));
    },
  );

  testWidgets(
    'SCH-05: PassageDetails distinguishes Reviewed explicit quote annotations from unreviewed Candidate quotation matches',
    (tester) async {
      final src = PackBuilder(
        PackInfo(
          id: 'vulgate-ex',
          title: 'Vulgate Genesis',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Vulgate Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      src
        ..passage('1.1')
        ..token('In', after: ' ')
        ..token('principio', after: ' ')
        ..token('creavit', after: ' ')
        ..token('Deus', after: ' ')
        ..token('caelum', after: ' ')
        ..token('et', after: ' ')
        ..token('terram')
        ..passage('1.3')
        ..token('Fiat', after: ' ')
        ..token('lux', after: ' ')
        ..token('et', after: ' ')
        ..token('facta', after: ' ')
        ..token('est', after: ' ')
        ..token('lux');

      final comm = PackBuilder(
        PackInfo(
          id: 'schol-comm',
          title: 'Scholastic Commentary',
          language: 'la',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Commentary Fixture',
          source: 'fixture',
          references: 'numbers',
        ),
      );
      comm
        ..passage('q1')
        ..token('Scriptura', after: ' ')
        ..token('dicit', after: ' ')
        ..token('In', after: ' ')
        ..token('principio', after: ' ')
        ..token('creavit', after: ' ')
        ..token('Deus', after: ' ')
        ..token('caelum', after: ' ')
        ..token('et', after: ' ')
        ..token('terram', after: ' ')
        ..token('item', after: ' ')
        ..token('Fiat', after: ' ')
        ..token('lux', after: ' ')
        ..token('et', after: ' ')
        ..token('facta', after: ' ')
        ..token('est', after: ' ')
        ..token('lux');
      // Only Genesis 1.1 is explicitly reviewed; Genesis 1.3 remains an unreviewed candidate.
      comm.annotations.add(
        Annotation('quote', 2, 9, const {
          'source': 'vulgate-ex',
          'ref': '1.1',
          'status': 'verified',
        }),
      );

      final shelf = await shelfWith([ImportResult(src), ImportResult(comm)]);
      addTearDown(shelf.dispose);
      final commPack = await shelf.open('schol-comm');

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: MaterialApp(
            home: Scaffold(
              body: DetailView(detail: Detail.passage(commPack, 0), onSearch: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Related passages section if collapsed, or scroll directly to Quotation candidates.
      final related = find.text('Related passages');
      if (related.evaluate().isNotEmpty) {
        await tester.scrollUntilVisible(related, 200, scrollable: find.byType(Scrollable).first);
        if (find.text('Quotation candidates').evaluate().isEmpty) {
          await tester.tap(related);
          await tester.pumpAndSettle();
        }
      }

      expect(find.text('Quotation candidates'), findsOneWidget);
      expect(find.text('Reviewed'), findsOneWidget);
      expect(find.text('Candidate'), findsOneWidget);
    },
  );
}
