import 'package:crispfolio/parts/latin_dictionary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';

import 'support.dart';

void main() {
  testWidgets('Latin hints and dictionary choices are available without a model', (tester) async {
    final shelf = await shelfWith([
      importVerseLines(
        'In principio creavit Deus cælum et terram.',
        'GEN 1:1',
        info('vulgata', 'la', 'bible'),
      ),
    ], forStore: true);
    await show(tester, shelf, desktop, route: '/read/vulgata/GEN.1.1');
    for (final (word, hint) in [
      ('creavit', 'creo · create, bring into being'),
      ('Deus', 'deus · god, deity'),
      ('cælum', 'caelum · sky, heaven'),
      ('terram', 'terra · earth, land'),
    ]) {
      await tapWord(tester, word);
      expect(find.text(hint), findsOneWidget);
    }
    await tester.tap(find.byType(LatinDictionaryDownloads));
    await tester.pumpAndSettle();
    expect(find.textContaining("Whitaker's WORDS"), findsOneWidget);
    expect(find.textContaining('Wiktionary'), findsNothing);
    expect(shelf.has('whitaker-la'), isFalse);
  });
}
