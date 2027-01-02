import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/pages/bilingual_concordance_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

PackBuilder _biblePack(
  String id,
  String language,
  List<(String ref, List<String> words)> passages, {
  Map<String, List<String>> layers = const {},
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: 'Title $id',
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Fixture',
      source: 'fixture',
      references: 'bible',
    ),
  );
  for (final (ref, words) in passages) {
    b.passage(ref);
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 == words.length ? '' : ' ');
    }
  }
  for (final MapEntry(:key, :value) in layers.entries) {
    b.layer(key, value);
  }
  return b;
}

void main() {
  testWidgets(
    'BIB-09: LibraryConcordancePage auto-selects target language and auto-searches prefilled lexical query across installed linked editions',
    (tester) async {
      final greek = _biblePack(
        'gnt-fixture',
        'grc',
        [
          ('JHN.1.1', ['Ἐν', 'ἀρχῇ', 'ἦν', 'λόγος']),
        ],
        layers: {
          'lemma': ['ἐν', 'ἀρχή', 'εἰμί', 'λόγος'],
        },
      );
      final english1 = _biblePack(
        'en-fixture-a',
        'en',
        [
          ('JHN.1.1', ['In', 'beginning', 'was', 'Word']),
        ],
        layers: {
          linkLayer('gnt-fixture'): ['1', '2', '3', '4'],
        },
      );
      final english2 = _biblePack(
        'en-fixture-b',
        'en',
        [
          ('JHN.1.1', ['Initially', 'existed', 'Message']),
        ],
        layers: {
          linkLayer('gnt-fixture'): ['1 2', '3', '4'],
        },
      );

      final shelf = await shelfWith([
        ImportResult(greek),
        ImportResult(english1),
        ImportResult(english2),
      ]);
      addTearDown(shelf.dispose);

      await tester.pumpWidget(
        ShelfScope(
          shelf: shelf,
          child: const MaterialApp(
            home: LibraryConcordancePage(
              sourceLanguage: 'grc',
              initialQuery: 'λόγος',
              autoSearch: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Prefilled query auto-runs across both installed English editions and shows both renderings.
      expect(find.textContaining('Word'), findsWidgets);
      expect(find.textContaining('Message'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
