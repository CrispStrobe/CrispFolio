import 'package:crispfolio/data/shelf.dart';
import 'package:crispfolio/main.dart';
import 'package:crispfolio/parts/entries.dart';
import 'package:crispfolio/words/words.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  tearDown(() => appLanguage = 'en');

  testWidgets('WordNet provenance and unreviewed AI badge show in define and Entries', (
    tester,
  ) async {
    const arabicXml = '''
<LexicalResource xmlns:dc="https://globalwordnet.github.io/schemas/dc/">
<Lexicon id="awn" label="Arabic WordNet" language="ar" version="4.1" license="CC-BY-4.0">
  <LexicalEntry id="awn-e1">
    <Lemma writtenForm="بيت" partOfSpeech="n"/>
    <Sense id="awn-s1" synset="awn-syn-1"/>
  </LexicalEntry>
  <Synset id="awn-syn-1" ili="i54779" partOfSpeech="n">
    <Definition dc:source="AI-assisted" note="unreviewed">مكان للسكن</Definition>
  </Synset>
</Lexicon>
</LexicalResource>''';
    const englishXml = '''
<LexicalResource>
<Lexicon id="oewn" label="Open English WordNet" language="en" version="2024" license="CC-BY-4.0">
  <LexicalEntry id="e1"><Lemma writtenForm="house" partOfSpeech="n"/><Sense id="es1" synset="en-1"/></LexicalEntry>
  <Synset id="en-1" ili="i54779" partOfSpeech="n"><Definition>a dwelling</Definition></Synset>
</Lexicon>
</LexicalResource>''';

    final wn = importWordnet(
      Wordnet(arabicXml),
      PackInfo(
        id: 'awn-test',
        title: 'Arabic WordNet 4.1',
        language: 'ar',
        licence: Licence.parse('CC-BY-4.0'),
        attribution: 'Arabic WordNet 4.1',
        source: 'https://example.org/awn',
        references: 'lexicon',
      ),
      other: Wordnet(englishXml),
    );
    final shelf = await shelfWith([wn]);
    addTearDown(shelf.dispose);

    final defined = await runCommand(shelf, 'define', {
      'word': 'بيت',
      'language': 'ar',
      'dictionary': 'awn-test',
    });
    final entries = (defined['entries'] as List).cast<Map<String, Object?>>();
    expect(entries, hasLength(1));
    expect(entries.single['unreviewed'], isTrue);
    final senses = (entries.single['senses'] as List).cast<Map<String, Object?>>();
    expect(senses.single['sense'], 'awn-s1');
    expect(senses.single['synset'], 'awn-syn-1');
    expect(senses.single['ili'], 'i54779');

    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: Entries(entries))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('ILI i54779'), findsOneWidget);
    expect(find.textContaining('awn-syn-1'), findsOneWidget);
    expect(find.textContaining('awn-s1'), findsOneWidget);
    expect(find.text('Unreviewed AI-assisted definition'), findsOneWidget);

    appLanguage = 'de';
    await tester.pumpWidget(
      ShelfScope(
        shelf: shelf,
        child: MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: Entries(entries))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ungeprüfte KI-gestützte Definition'), findsOneWidget);
  });

  testWidgets(
    'Tatoeba dual sentence IDs, contributor credit and per-sentence licence show in reader',
    (tester) async {
      const detailedEn =
          '101\teng\tPeace be upon you.\talice\t2020-01-02 03:04:05\t2020-01-02 03:04:05\n';
      const detailedDe =
          '201\tdeu\tFriede sei mit dir.\tbob\t2020-01-03 04:05:06\t2020-01-03 04:05:06\n';
      final tatoeba = importTatoeba(
        PackInfo(
          id: 'tatoeba-sample',
          title: 'Tatoeba EN-DE',
          language: 'en',
          licence: Licence.parse('CC-BY-2.0-FR'),
          attribution: 'Tatoeba contributors',
          source: 'https://tatoeba.org',
        ),
        source: detailedEn,
        translation: detailedDe,
        links: '101\t201\n',
        sourceLanguage: 'en',
        translationLanguage: 'de',
        cc0SentenceIds: const {'201'},
        requireAttribution: true,
      );
      final shelf = await shelfWith([tatoeba]);
      addTearDown(shelf.dispose);

      final read = await runCommand(shelf, 'read', {'text': 'tatoeba-sample', 'ref': '101.de'});
      final passages = (read['passages'] as List).cast<Map<String, Object?>>();
      final ann = (passages.single['annotations'] as List).cast<Map<String, Object?>>().single;
      expect(ann['type'], 'tatoeba');
      expect((ann['data'] as Map)['id'], '201');
      expect((ann['data'] as Map)['source_id'], '101');
      expect((ann['data'] as Map)['author'], 'bob');
      expect((ann['data'] as Map)['licence'], 'CC0-1.0');

      tester.view
        ..physicalSize = const Size(1200, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(FolioApp(shelf: shelf, initialRoute: '/read/tatoeba-sample/101.de'));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Details of 101.de').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Tatoeba sentence'), findsOneWidget);
      expect(find.textContaining('#201'), findsOneWidget);
      expect(find.textContaining('translation of #101'), findsOneWidget);
      expect(find.textContaining('by bob'), findsOneWidget);
      expect(find.textContaining('CC0-1.0'), findsOneWidget);
    },
  );
}
