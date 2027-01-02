import 'package:flutter_test/flutter_test.dart';
import 'package:folio_import/folio_import.dart';

import 'support.dart';

void main() {
  for (final (language, word, dictionary, definition) in [
    (
      'hbo',
      'ברא',
      importHebrewStrong(
        '<lexicon><entry id="H1254"><w xml:lang="heb">בָּרָא</w>'
        '<meaning>to <def>create</def></meaning></entry></lexicon>',
        entryOf('hebrew-strong').info(),
      ),
      'to create',
    ),
    (
      'grc',
      'λογος',
      importAbbottSmith(
        '<body><entry n="λόγος|G3056"><sense><gloss>a word</gloss></sense></entry></body>',
        entryOf('abbott-smith').info(),
      ),
      'a word',
    ),
  ]) {
    testWidgets('open $language article from an unmarked word on first tap', (tester) async {
      final shelf = await shelfWith([
        importVerseLines(word, 'GEN 1:1', info('sample', language, 'bible')),
        dictionary,
      ], forStore: true);
      await show(tester, shelf, desktop, route: '/read/sample/GEN.1.1');
      await tapWord(tester, word);
      expect(find.textContaining(definition, findRichText: true), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}
