import 'package:crispfolio/pages/reader_page.dart';
import 'package:crispfolio/parts/details.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

ImportResult _bible(String id, String language, Map<String, String> verses) {
  final result = ImportResult(PackBuilder(info(id, language, 'bible')));
  for (final MapEntry(key: ref, value: text) in verses.entries) {
    result.pack
      ..passage(ref)
      ..token(text);
  }
  return result;
}

void main() {
  testWidgets('a verse has its cross-references, from another Bible if need be', (tester) async {
    final shelf = await shelfWith([
      _bible('gnt', 'grc', {'JHN.1.1': 'Ἐν ἀρχῇ', 'JHN.17.5': 'καὶ νῦν'}),
      _bible('kjv', 'en', {'GEN.1.1': 'In the beginning God', 'JHN.17.5': 'And now'}),
      importCrossReferences([
        'John.1.1\tJohn.17.5\t247',
        'John.1.1\tGen.1.1\t347',
        'John.1.1\tRev.19.13\t240',
      ], info('cross', 'en', crossReferences)),
    ]);
    await show(tester, shelf, phone);
    final pack = await shelf.open('gnt');
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Material(
              child: DetailView(detail: Detail.passage(pack, 0), onSearch: (_) {}),
            ),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text('Cross-references'), findsOneWidget);
    // Its own text where it has the verse.
    expect(find.text('John 17:5'), findsOneWidget);
    expect(find.text('καὶ νῦν'), findsOneWidget);
    // No text of the library has it.
    expect(find.text('Revelation 19:13'), findsOneWidget);
    await tester.ensureVisible(find.text('In the beginning God'));
    await tester.tap(find.text('In the beginning God'));
    await tester.pumpAndSettle();
    final reader = tester.widget<ReaderPage>(find.byType(ReaderPage));
    expect((reader.id, reader.ref), ('kjv', 'GEN.1.1'));
  });
}
