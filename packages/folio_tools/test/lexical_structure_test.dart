import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

PackInfo _info(String id, String language, String references) => PackInfo(
  id: id,
  title: id,
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'test',
  source: 'test',
  references: references,
);

void main() {
  test('form evidence stays within a language and preserves competing lemmas', () async {
    final forms = PackBuilder(_info('en-forms', 'en', 'forms'))
      ..passage('see')
      ..token('saw')
      ..passage('saw')
      ..token('saw');
    Pack dictionary(String language) {
      final builder = PackBuilder(_info('dict-$language', language, 'lexicon'))
        ..passage('see')
        ..token('see', layers: const {'lemma': 'see'})
        ..token('definition');
      if (language == 'en') {
        builder
          ..passage('saw')
          ..token('saw', layers: const {'lemma': 'saw'})
          ..token('tool');
      }
      return Pack.open(builder.build());
    }

    final lib = MemoryLibrary([Pack.open(forms.build()), dictionary('en'), dictionary('de')]);
    final define = commands.singleWhere((c) => c.name == 'define');
    final response = await define(lib, {'word': 'saw', 'field': 'form'});
    final rows = (response['entries'] as List).cast<Json>();
    expect(rows.map((r) => r['headword']), ['saw', 'see']);
    expect(rows.map((r) => r['dictionary']), everyElement('dict-en'));
    expect(rows.last['matchedForm'], 'saw');
    final exact = await define(lib, {'word': 'saw', 'field': 'headword'});
    expect(exact['entries'], hasLength(1));
  });

  test('TEI senses are preserved and exposed through define and lexical records', () async {
    const xml = '''<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
      <entry xml:id="caput" n="caput-1"><form><orth xml:lang="la">caput</orth></form>
        <sense xml:id="caput-s1" n="1"><def>head</def>
          <cit type="example"><quote>caput eius</quote></cit></sense>
        <sense xml:id="caput-s2" n="2"><def>leader</def></sense>
      </entry></body></text></TEI>''';
    final result = importTeiDictionary(xml, _info('latin-test', 'la', 'lexicon'));
    final pack = Pack.open(result.pack.build());
    final record = lexicalEntryRecord(pack, 0);
    expect(record.structure, 'explicit');
    expect(record.headword, 'caput');
    expect(record.senses.map((s) => s.id), ['caput-s1', 'caput-s2']);
    expect(record.senses.map((s) => s.definition), ['head', 'leader']);
    expect(record.senses.first.examples, ['caput eius']);

    final define = commands.singleWhere((c) => c.name == 'define');
    final response = await define(MemoryLibrary([pack]), {'word': 'caput', 'language': 'la'});
    final hit = (response['entries'] as List).single as Json;
    final lexical = hit['lexical'] as Json;
    expect((lexical['senses'] as List), hasLength(2));
    expect(define.show(response), contains('1. head'));
    expect(define.show(response), contains('2. leader'));
  });

  test('Perseus XML entries carry explicit sense records', () {
    const xml = '''<entryFree id="n1" key="creo">
      <orth>creo</orth><sense n="1">to bring forth, produce</sense>
      <sense n="2">to elect, appoint</sense></entryFree>''';
    final result = importElementaryLewis(xml, _info('perseus-sample', 'la', 'lexicon'));
    final pack = Pack.open(result.pack.build());
    final record = lexicalEntryRecord(pack, 0);
    expect(record.structure, 'explicit');
    expect(record.senses.map((s) => s.definition), [
      'to bring forth, produce',
      'to elect, appoint',
    ]);
  });

  test('HebrewStrong emits an explicit lexical sense record', () {
    const xml = '''<lexicon xmlns="http://openscriptures.github.com/morphhb/namespace">
      <entry id="H1254"><w pos="v" xlit="bara" xml:lang="heb">ברא</w>
        <meaning>to <def>create</def>, <def>cut down</def></meaning>
        <usage>to create</usage></entry></lexicon>''';
    final result = importHebrewStrong(xml, _info('hbo-test', 'hbo', 'lexicon'));
    final record = lexicalEntryRecord(Pack.open(result.pack.build()), 0);
    expect(record.structure, 'explicit');
    expect(record.senses.single.definition, contains('create'));
    expect(record.senses.single.labels, contains('usage: to create'));
  });

  test('legacy teiSense lines provide a conservative structured fallback', () {
    final builder = PackBuilder(_info('legacy', 'la', 'lexicon'))
      ..passage('ratio')
      ..token('ratio', after: '\n', layers: const {'lemma': 'ratio'})
      ..token('reckoning', after: '\n', layers: const {'teiSense': '1'})
      ..token('Cic. Tusc. 1.10', after: '\n')
      ..token('reason', after: '\n', layers: const {'teiSense': '1'});
    final pack = Pack.open(builder.build());
    final record = lexicalEntryRecord(pack, 0);
    expect(record.structure, 'teiSense');
    expect(record.senses.map((s) => s.definition), ['reckoning\nCic. Tusc. 1.10', 'reason']);
  });

  test('numbered older articles become ordered candidate senses without source markup', () {
    final builder = PackBuilder(_info('numbered', 'la', 'lexicon'))
      ..passage('creo')
      ..token('creo', after: '\n', layers: const {'lemma': 'creo'})
      ..token('1. to make, create', after: '\n')
      ..token('2. to elect', after: '\n');
    final record = lexicalEntryRecord(Pack.open(builder.build()), 0);
    expect(record.structure, 'numbered');
    expect(record.senses.map((s) => s.definition), ['1. to make, create', '2. to elect']);
  });

  test('form lookup maps inflected forms through installed tables to dictionary entries', () async {
    final forms = PackBuilder(_info('greek-forms', 'grc', 'forms'))
      ..passage('λυω')
      ..token('ελυσα', layers: const {'n': '4'})
      ..token('λυσω', layers: const {'n': '2'})
      ..passage('λυμαινομαι')
      ..token('ελυσα', layers: const {'n': '1'});
    final dictionary = PackBuilder(_info('luo-dict', 'grc', 'lexicon'))
      ..passage('λυω')
      ..token('λυω', after: '\n', layers: const {'lemma': 'λυω'})
      ..token('to loose', after: '\n', layers: const {'teiSense': '1'});
    final library = MemoryLibrary([Pack.open(forms.build()), Pack.open(dictionary.build())]);
    final define = commands.singleWhere((c) => c.name == 'define');
    final response = await define(library, {'word': 'ἔλυσα', 'field': 'form', 'language': 'grc'});
    final hit = (response['entries'] as List).single as Json;
    expect(hit['headword'], 'λυω');
    expect(hit['matchedForm'], 'ἔλυσα');
    expect((hit['formCandidates'] as List), hasLength(1));
    final lexical = hit['lexical'] as Json;
    expect((lexical['forms'] as List), isNotEmpty);
    expect(define.show(response), contains('matched form: ἔλυσα'));
    final automatic = await define(library, {'word': 'ἔλυσα', 'language': 'grc'});
    final automaticHit = (automatic['entries'] as List).single as Json;
    expect(automaticHit['headword'], 'λυω');
    expect(automaticHit['matchedForm'], 'ἔλυσα');
  });

  test(
    'BDB, STEP, WORDS, Arabic, UBS, and Wiktionary unify lexical records, senses, POS, and folded search',
    () async {
      // 1. BDB XML: hierarchical <sense n> in pre-order, preamble in notes (not sense 1), normalized POS.
      const bdbXml = '''<bdb>
      <entry id="a1"><w>אב</w><pos>n.m.</pos> primitive noun
        <sense n="1"><def>father</def> of an individual
          <sense n="a"><def>ancestor</def> forefather</sense>
        </sense>
        <sense n="2"><def>chief</def> ruler</sense>
      </entry>
    </bdb>''';
      const bdbIndex = '<index><entry id="1"><xref bdb="a1"/></entry></index>';
      const bdbAug = '<aug><w aug="1">1</w></aug>';
      final bdbPack = Pack.open(
        importBdb(bdbXml, bdbIndex, bdbAug, _info('bdb-test', 'hbo', 'lexicon')).pack.build(),
      );
      final bdbRec = lexicalEntryRecord(bdbPack, 0);
      expect(bdbRec.partOfSpeech, 'noun');
      expect(bdbRec.senses.map((s) => s.id), ['a1.1', 'a1.1.a', 'a1.2']);
      expect(bdbRec.notes, isNotEmpty);
      expect(bdbRec.senses.first.definition, isNot(contains('primitive noun')));
      expect(extractArticleSenses(bdbPack, 0).map((s) => s.id), ['a1.1', 'a1.1.a', 'a1.2']);

      // 2. STEPBible: normalized POS and no duplicate numbering in CLI define output.
      const stepTsv =
          '1:G3056\tG3056 = word\tG3056\tλόγος\tlogos\tN-NSM\tword\t1) a word, speech<br>2) reason, account';
      final stepPack = Pack.open(
        importStepLexicon(stepTsv, _info('step-test', 'grc', 'lexicon')).pack.build(),
      );
      final stepRec = lexicalEntryRecord(stepPack, 0);
      expect(stepRec.partOfSpeech, 'noun');
      expect(stepRec.senses, hasLength(2));

      // 3. Whitaker WORDS: unique homograph sense IDs, normalized POS, and | continuation merge.
      String wordsRow(String s1, String s2, String s3, String s4, String codes, String meaning) {
        final stems = [s1, s2, s3, s4].map((s) => s.padRight(19)).join();
        return '$stems${codes.padRight(30)}   A $meaning';
      }

      final wordsSource = [
        wordsRow('puell', 'puell', '', '', 'N      1 1 F T', 'girl; maiden'),
        wordsRow('puell', 'puell', '', '', 'N      1 1 F T', '|young woman; sweetheart'),
        wordsRow('am', 'am', 'amav', 'amat', 'V      1 1 TRANS', 'love, like; fall in love with'),
      ].join('\n');
      final wordsPack = Pack.open(
        importWordsLexicon(wordsSource, _info('whitaker-la', 'la', 'lexicon')).pack.build(),
      );
      expect(
        lexicalEntryRecord(wordsPack, 0).senses.single.id,
        isNot(lexicalEntryRecord(wordsPack, 1).senses.single.id),
      );

      // 4. Arabic ChainBank: Root / Derivative stay in notes, NOT bogus senses.
      const chainCsv =
          'PAR_LEMMA_AR,PAR_POS,ROOT,LEMMA_Ar,POS,GLOSS\n'
          'ك.ت.ب,root,ktb,كَتَبَ,V,to_write;to_compose\n'
          'كَتَبَ,V,ktb,كِتَاب,N,book;letter\n';
      final chainPack = Pack.open(
        importArabicChainBank(chainCsv, _info('chain-ar', 'ar', 'lexicon')).pack.build(),
      );
      final katabaIdx = chainPack.find('كَتَبَ').first;
      final katabaRec = lexicalEntryRecord(chainPack, katabaIdx);
      expect(katabaRec.senses, hasLength(1));
      expect(katabaRec.senses.single.definition, contains('to write'));
      expect(katabaRec.notes.any((n) => n.startsWith('Root: ')), isTrue);
      expect(katabaRec.notes.any((n) => n.startsWith('Derivative: ')), isTrue);

      // 5. Arabic WordNet: single sense per synset (not 2 bogus senses).
      const awnTsv = '00001740-n\tarb:lemma\tكتاب\n00001740-n\tarb:lemma\tسفر\n';
      final awnPack = Pack.open(
        importArabicWordNet(awnTsv, _info('awn-ar', 'ar', 'lexicon')).pack.build(),
      );
      final awnRec = lexicalEntryRecord(awnPack, 0);
      expect(awnRec.senses, hasLength(1));
      expect(awnRec.senses.single.id, '00001740-n');
      expect(awnRec.partOfSpeech, 'noun');

      // 6. Arabic Verb Tables: verb POS + pattern label.
      const verbJson = '[{"الجذر":"كتب","فَعَلَ":"م"}]';
      final verbPack = Pack.open(
        importArabicVerbTables([verbJson], _info('verbs-ar', 'ar', 'lexicon')).pack.build(),
      );
      expect(lexicalEntryRecord(verbPack, 0).partOfSpeech, 'verb');

      // 7. UBS `sense` annotation: span text preserved (not truncated to short gloss) in both paths.
      final ubsBuilder = PackBuilder(_info('ubs-test', 'grc', 'lexicon'))
        ..passage('χάρις')
        ..token('χάρις', after: '\n', layers: const {'lemma': 'χάρις', 'pos': 'noun'});
      final sStart = ubsBuilder.tokenCount;
      ubsBuilder
        ..token('unmerited', after: ' ')
        ..token('grâce', after: ' ')
        ..token('and', after: ' ')
        ..token('favor', after: '\n');
      ubsBuilder.annotations.add(
        Annotation('sense', sStart, ubsBuilder.tokenCount, {
          'id': '001',
          'gloss': 'grâce',
          'domain': 'Attitudes',
        }),
      );
      final ubsPack = Pack.open(ubsBuilder.build());
      expect(extractArticleSenses(ubsPack, 0).single.definition, 'unmerited grâce and favor');
      final ubsLex = lexicalEntryRecord(ubsPack, 0);
      expect(ubsLex.structure, 'explicit');
      expect(ubsLex.senses.single.definition, 'unmerited grâce and favor');

      // 8. End-to-end CLI/MCP verification: define, lexicon-search, lexicon-senses.
      final lib = MemoryLibrary([
        bdbPack,
        stepPack,
        wordsPack,
        chainPack,
        awnPack,
        verbPack,
        ubsPack,
      ]);
      final define = commands.singleWhere((c) => c.name == 'define');
      final searchLemmas = commands.singleWhere((c) => c.name == 'lexicon-search');
      final searchSenses = commands.singleWhere((c) => c.name == 'lexicon-senses');

      // WORDS continuation merged into text, senses, AND lexical.senses.
      final puella = await define(lib, {'word': 'puella', 'dictionary': 'whitaker-la'});
      final puellaRow = (puella['entries'] as List).single as Json;
      expect(puellaRow['text'], contains('young woman'));
      expect(((puellaRow['senses'] as List).single as Map)['definition'], contains('young woman'));
      expect(
        (((puellaRow['lexical'] as Map)['senses'] as List).single as Map)['definition'],
        contains('young woman'),
      );

      // STEP CLI define must not produce duplicate numbering "1. 1) ".
      final stepRes = await define(lib, {'word': 'G3056', 'dictionary': 'step-test'});
      final stepShown = define.show(stepRes);
      expect(stepShown, contains('1) a word, speech'));
      expect(stepShown, isNot(contains('1. 1)')));

      // Normalized POS filter works across WORDS (V), BDB (n.m.), STEP (N-NSM), Verb Tables.
      final verbHits = await searchLemmas(lib, {
        'query': 'am*',
        'dictionary': 'whitaker-la',
        'pos': 'verb',
      });
      expect((verbHits['hits'] as List).map((h) => (h as Map)['headword']), ['amo']);

      // Reverse sense search works on Annotation('lexical') packs (BDB) + diacritic folding (UBS).
      final bdbSenseHits = await searchSenses(lib, {
        'query': 'forefather',
        'dictionary': 'bdb-test',
        'pos': 'noun',
      });
      expect((bdbSenseHits['hits'] as List).single['sense']['id'], 'a1.1.a');

      final foldedHits = await searchSenses(lib, {'query': 'grace', 'dictionary': 'ubs-test'});
      expect((foldedHits['hits'] as List).single['headword'], 'χάρις');
    },
  );

  test(
    'Abbott-Smith, Perseus, Ramminger, UBS, Sedra, and Elyot preserve senses, notes, and POS',
    () async {
      // 1. Abbott-Smith: preamble goes to notes (not Sense 1), POS extracted.
      const asXml = '''<TEI><text><body>
        <entry n="λόγος|G3056"><form><orth>λόγος</orth>, -ου, <gen>ὁ</gen></form>
          <sense n="I"><gloss>word</gloss>, speech</sense>
          <sense n="II"><gloss>reason</gloss>, account</sense>
        </entry></body></text></TEI>''';
      final asPack = Pack.open(
        importAbbottSmith(asXml, _info('abbott-test', 'grc', 'lexicon')).pack.build(),
      );
      final asRec = lexicalEntryRecord(asPack, 0);
      expect(asRec.partOfSpeech, 'noun');
      expect(asRec.senses.map((s) => s.id), ['G3056.I', 'G3056.II']);
      expect(asRec.senses.first.order, 1);
      expect(asRec.notes, isNotEmpty);

      // 2. Perseus: level-0 principal parts/etymology preserved in notes, <pos> extracted.
      const perseusXml = '''<entryFree id="n2" key="creo">
        <orth>creo</orth>, avi, atum, 1, <pos>v. a.</pos> <etym>root kar-</etym>
        <sense n="1">to bring forth, produce</sense>
        <sense n="2">to elect, appoint</sense></entryFree>''';
      final perseusPack = Pack.open(
        importElementaryLewis(perseusXml, _info('perseus-pos', 'la', 'lexicon')).pack.build(),
      );
      final perseusRec = lexicalEntryRecord(perseusPack, 0);
      expect(perseusRec.partOfSpeech, 'verb');
      expect(perseusRec.senses, hasLength(2));
      expect(perseusRec.notes.single, contains('avi, atum'));

      // 3. Ramminger: structured senses carry citations in labels and attestations in examples.
      const rammingerJsonl =
          '{"id":"ram1","headword":"humanista","pos":"noun","senses":['
          '{"definition":"Humanist","citations":["Erasm. ep."],"attestations":["humanista doctus"]},'
          '{"definition":"Philologe"}]}';
      final ramPack = Pack.open(
        importRammingerJsonl(rammingerJsonl, _info('ram-test', 'la', 'lexicon')).pack.build(),
      );
      final ramRec = lexicalEntryRecord(ramPack, 0);
      expect(ramRec.partOfSpeech, 'noun');
      expect(ramRec.senses, hasLength(2));
      expect(ramRec.senses.first.labels, contains('Erasm. ep.'));
      expect(ramRec.senses.first.examples, ['humanista doctus']);

      // 4. UBS: normalized POS, structured senses + Notes, AND SensePlaces preserved.
      const ubsEntries = '''[{
        "MainId": "3056",
        "Lemma": "λόγος",
        "StrongCodes": ["G3056"],
        "BaseForms": [{
          "PartsOfSpeech": ["Noun"],
          "LEXMeanings": [{
            "LEXEntryCode": "33.98",
            "LEXDomains": [{"DomainCode": "033"}],
            "LEXSubDomains": [{"DomainCode": "033006"}],
            "LEXReferences": ["04300100100008"],
            "LEXSenses": [{"Glosses": ["word"], "DefinitionShort": "a spoken communication"}]
          }]
        }],
        "Notes": [{"Content": "See John 1:1"}]
      }]''';
      const ubsDomains = '''[
        {"Code": "033", "SemanticDomainLocalizations": [{"Label": "Communication"}]},
        {"Code": "033006", "SemanticDomainLocalizations": [{"Label": "Speak, Talk"}]}
      ]''';
      final ubsPack = Pack.open(
        importUbs(ubsEntries, ubsDomains, _info('ubs-full', 'grc', 'lexicon')).pack.build(),
      );
      final ubsRec = lexicalEntryRecord(ubsPack, 0);
      expect(ubsRec.partOfSpeech, 'noun');
      expect(ubsRec.senses.single.id, '33.98');
      expect(ubsRec.senses.single.definition, 'word: a spoken communication');
      expect(ubsRec.notes.single, 'Note: See John 1:1');
      expect(
        ubsPack
            .annotationsOf(0)
            .any((a) => a.type == 'sense' && (a.data['places'] ?? '').isNotEmpty),
        isTrue,
      );

      // 5. Sedra V: structured senses + Root/Etym/Translit/Source notes.
      final sedraPack = Pack.open(
        importSedraV(
          lexemesJsonl:
              '{"id":10,"syriac":"ܡܠܟܐ","syriac_vocalized":"ܡܰܠܟܳܐ","category_type_id":1,"root_id":2,"source_id":3,"translit_hugoye":"malko"}',
          glossesJsonl:
              '{"id":1,"lexeme_id":10,"language_id":1,"meaning":"king","sort_order":1,"source_id":3}',
          rootsJsonl: '{"id":2,"syriac":"ܡܠܟ"}',
          sourcesJsonl: '{"id":3,"abbreviation":"PS"}',
          categoryTypesJsonl: '{"id":1,"name":"noun"}',
          languagesJsonl: '{"id":1,"iso_code":"eng","name":"English"}',
          etymologiesJsonl:
              '{"id":1,"lexeme_id":10,"language_id":1,"source_word":"mlk","meaning":"reign","sort_order":1}',
          info: _info('sedra-test', 'syc', 'lexicon'),
        ).pack.build(),
      );
      final sedraRec = lexicalEntryRecord(sedraPack, 0);
      expect(sedraRec.partOfSpeech, 'noun');
      expect(sedraRec.senses.single.definition, 'king');
      expect(sedraRec.notes.any((n) => n.startsWith('Root: ')), isTrue);
      expect(sedraRec.notes.any((n) => n.startsWith('Etym.: ')), isTrue);

      // 6. Elyot 1538: explicit lexical record + page and marginal notes.
      const elyotXml = '''<TEI><text><body><div type="dictionary">
        <pb n="A1r"/>
        <item><label>Abbatiſſa,</label> an abbeſſe.<note>Marginal gloss</note></item>
      </div></body></text></TEI>''';
      final elyotPack = Pack.open(
        importElyot1538(elyotXml, _info('elyot-test', 'la', 'lexicon')).pack.build(),
      );
      final elyotRec = lexicalEntryRecord(elyotPack, 0);
      expect(elyotRec.structure, 'explicit');
      expect(elyotRec.senses.single.definition, 'an abbeſſe.');
      expect(elyotRec.notes, containsAll(['Page: A1r', 'Marginal gloss']));

      // Cross-dictionary POS + sense search works across all 6.
      final lib = MemoryLibrary([asPack, perseusPack, ramPack, ubsPack, sedraPack, elyotPack]);
      final searchLemmas = commands.singleWhere((c) => c.name == 'lexicon-search');
      final searchSenses = commands.singleWhere((c) => c.name == 'lexicon-senses');
      expect(
        (await searchLemmas(lib, {
          'query': 'cre*',
          'dictionary': 'perseus-pos',
          'pos': 'verb',
        }))['hits'],
        hasLength(1),
      );
      expect(
        (await searchLemmas(lib, {
          'query': 'λογ*',
          'dictionary': 'ubs-full',
          'pos': 'noun',
        }))['hits'],
        hasLength(1),
      );
      expect(
        (await searchSenses(lib, {
          'query': 'Humanist',
          'dictionary': 'ram-test',
          'pos': 'noun',
        }))['hits'],
        hasLength(1),
      );
      expect(
        (await searchSenses(lib, {
          'query': 'king',
          'dictionary': 'sedra-test',
          'pos': 'noun',
        }))['hits'],
        hasLength(1),
      );
    },
  );

  test(
    'TEI dictionary importer preserves FreeDict <cit type="trans">, TEI Lex-0 POS, <etym>/<note>, and OCR needs_review provisional status',
    () async {
      const teiXml = '''<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
        <entry xml:id="fd1">
          <form><orth xml:lang="de">Haus</orth></form>
          <gramGrp><gram type="pos">Substantiv</gram></gramGrp>
          <etym>OHG hūs</etym>
          <note type="review">needs_review</note>
          <note type="source">Column OCR p. 42</note>
          <sense n="1">
            <cit type="trans"><quote>house</quote><quote>home</quote></cit>
            <cit type="example"><quote>ein großes Haus</quote></cit>
          </sense>
          <sense n="2">
            <cit type="translation"><quote>dynasty</quote></cit>
          </sense>
        </entry>
      </body></text></TEI>''';
      final pack = Pack.open(
        importTeiDictionary(teiXml, _info('freedict-ocr-test', 'de', 'lexicon')).pack.build(),
      );
      final rec = lexicalEntryRecord(pack, 0);
      expect(rec.structure, 'explicit');
      expect(rec.partOfSpeech, 'Substantiv');
      expect(rec.provisional, isTrue);
      expect(rec.senses, hasLength(2));
      expect(rec.senses.first.definition, 'house, home');
      expect(rec.senses.first.examples, ['ein großes Haus']);
      expect(rec.senses.first.provisional, isTrue);
      expect(rec.senses.last.definition, 'dynasty');
      expect(rec.senses.last.examples, isEmpty);
      expect(rec.notes, containsAll(['OHG hūs', 'Column OCR p. 42']));

      final lib = MemoryLibrary([pack]);
      final searchLemmas = commands.singleWhere((c) => c.name == 'lexicon-search');
      final searchSenses = commands.singleWhere((c) => c.name == 'lexicon-senses');
      // German 'Substantiv' matches normalized --pos noun.
      expect(
        (await searchLemmas(lib, {
          'query': 'Haus',
          'dictionary': 'freedict-ocr-test',
          'pos': 'noun',
        }))['hits'],
        hasLength(1),
      );
      expect(
        (await searchSenses(lib, {
          'query': 'dynasty',
          'dictionary': 'freedict-ocr-test',
          'pos': 'noun',
        }))['hits'],
        hasLength(1),
      );
    },
  );

  test(
    'unpadded Strong numbers (H430, H1) and multi-dictionary pagination work deterministically',
    () async {
      // Unpadded HebrewStrong IDs (< 4 digits) must match H430, h430, and H0430.
      const strongXml = '''<lexicon xmlns="http://openscriptures.github.com/morphhb/namespace">
        <entry id="H1"><w pos="n-m" xlit="ab" xml:lang="heb">אב</w>
          <meaning><def>father</def></meaning><usage>father</usage></entry>
        <entry id="H430"><w pos="n-m" xlit="elohim" xml:lang="heb">אלהים</w>
          <meaning><def>God</def>, rulers</meaning><usage>God</usage></entry>
      </lexicon>''';
      final hsPack = Pack.open(
        importHebrewStrong(strongXml, _info('hebrew-strong', 'hbo', 'lexicon')).pack.build(),
      );
      final unpaddedStrong = PackBuilder(_info('strong-unpadded', 'grc', 'lexicon'))
        ..passage('G30')
        ..token('ἀγγεῖον', after: '\n', layers: const {'lemma': 'ἀγγεῖον', 'strong': 'G30'})
        ..token('vessel', after: '\n');
      final lib = MemoryLibrary([hsPack, Pack.open(unpaddedStrong.build())]);
      final define = commands.singleWhere((c) => c.name == 'define');
      for (final query in ['H430', 'h430', 'H0430']) {
        final res = await define(lib, {'word': query, 'field': 'strong'});
        final rows = (res['entries'] as List).cast<Json>();
        expect(rows, hasLength(1), reason: 'query=$query');
        expect(rows.single['ref'], 'H0430');
      }
      for (final query in ['G30', 'g30', 'G0030']) {
        final res = await define(lib, {'word': query, 'field': 'strong'});
        final rows = (res['entries'] as List).cast<Json>();
        expect(rows, hasLength(1), reason: 'query=$query');
        expect(rows.single['ref'], 'G30');
      }
      final h1 = await define(lib, {'word': 'H1'});
      expect((h1['entries'] as List).single['ref'], 'H0001');

      // Deterministic pagination across multiple dictionaries + negative offset clamping.
      Pack dictWith(String id, List<(String, String)> items) {
        final b = PackBuilder(_info(id, 'la', 'lexicon'));
        for (final (head, def) in items) {
          final start = b.tokenCount;
          final ref = b.passage(head);
          b.annotations.add(Annotation('head', start, start, {'text': head}));
          b.token(head, after: '\n', layers: {'lemma': head, 'pos': 'noun'});
          b.token(def, after: '\n');
          b.annotations.add(
            Annotation('lexical', start, b.tokenCount, {
              'json':
                  '{"id":"$ref","headword":"$head","language":"la","partOfSpeech":"noun","structure":"explicit","senses":[{"id":"$id.$head.1","order":1,"definition":"$def"}]}',
            }),
          );
        }
        return Pack.open(b.build());
      }

      final multiLib = MemoryLibrary([
        dictWith('dict-b', [('pax', 'peace and concord')]),
        dictWith('dict-a', [('pax', 'peace and treaty')]),
      ]);
      final searchSenses = commands.singleWhere((c) => c.name == 'lexicon-senses');
      final page1 = await searchSenses(multiLib, {'query': 'peace', 'offset': 0, 'limit': 1});
      expect(page1['offset'], 0);
      expect(page1['total'], 2);
      expect(page1['hasMore'], isTrue);
      expect((page1['hits'] as List).single['dictionary'], 'dict-a');

      final page2 = await searchSenses(multiLib, {'query': 'peace', 'offset': 1, 'limit': 1});
      expect(page2['hasMore'], isFalse);
      expect((page2['hits'] as List).single['dictionary'], 'dict-b');
    },
  );

  test(
    'untyped OCR <note>...needs_review</note> and PackInfo OCR metadata propagate reviewStatus and provisional across define/search/senses',
    () async {
      // 1. Untyped <note> (like Forcellini, Wahrmund, Sen, Smith & Hall, Ingerslev, Horae, Du Cange).
      const ocrTei = '''<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
        <entry xml:id="f1" n="f1">
          <form><orth xml:lang="la">virtus</orth></form>
          <sense><def>courage, excellence</def></sense>
          <note>Forcellini 1828, vol. 2, OCR line 120; needs_review</note>
        </entry>
      </body></text></TEI>''';
      final teiPack = Pack.open(
        importTeiDictionary(ocrTei, _info('forcellini-test', 'la', 'lexicon')).pack.build(),
      );
      expect(lexicalEntryRecord(teiPack, 0).provisional, isTrue);

      // 2. Already-built OCR pack without head.review, carrying needs_review in PackInfo.notes.
      final ocrInfo = PackInfo(
        id: 'legacy-ocr',
        title: 'Legacy OCR Lexicon',
        language: 'la',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'OCR scan, needs_review',
        source: 'test',
        references: 'lexicon',
        notes: const ['Automated OCR candidate extraction, needs_review.'],
      );
      final legacyBuilder = PackBuilder(ocrInfo);
      final start = legacyBuilder.tokenCount;
      legacyBuilder
        ..passage('fides')
        ..token('fides', after: '\n', layers: const {'lemma': 'fides'})
        ..token('trust, faith', after: '\n');
      legacyBuilder.annotations
        ..add(Annotation('head', start, start, const {'text': 'fides'}))
        ..add(
          Annotation('lexical', start, legacyBuilder.tokenCount, const {
            'json':
                '{"id":"fides","headword":"fides","language":"la","structure":"explicit","senses":[{"id":"fides.s1","order":1,"definition":"trust, faith"}]}',
          }),
        );
      final legacyPack = Pack.open(legacyBuilder.build());
      expect(lexicalEntryRecord(legacyPack, 0).provisional, isTrue);

      final lib = MemoryLibrary([teiPack, legacyPack]);
      final define = commands.singleWhere((c) => c.name == 'define');
      final searchLemmas = commands.singleWhere((c) => c.name == 'lexicon-search');
      final searchSenses = commands.singleWhere((c) => c.name == 'lexicon-senses');

      for (final (word, dict, meaning) in [
        ('virtus', 'forcellini-test', 'courage'),
        ('fides', 'legacy-ocr', 'trust'),
      ]) {
        final defRes = await define(lib, {'word': word, 'dictionary': dict});
        final entry = (defRes['entries'] as List).single as Json;
        expect(entry['reviewStatus'], 'needs_review', reason: dict);
        expect((entry['lexical'] as Map)['provisional'], isTrue, reason: dict);
        expect(
          ((await searchLemmas(lib, {'query': word, 'dictionary': dict}))['hits'] as List)
              .single['reviewStatus'],
          'needs_review',
          reason: dict,
        );
        expect(
          ((await searchSenses(lib, {'query': meaning, 'dictionary': dict}))['hits'] as List)
              .single['reviewStatus'],
          'needs_review',
          reason: dict,
        );
      }
    },
  );

  test(
    'historical-dict respects --language across installed packs and exports matched entries in TSV and Markdown',
    () async {
      const latinTei = '''<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
        <entry xml:id="la1"><form><orth xml:lang="la">ratio</orth></form>
          <gramGrp><pos>noun</pos></gramGrp>
          <sense n="1"><def>reckoning, account</def></sense>
          <sense n="2"><def>reason, faculty of thought</def></sense>
        </entry></body></text></TEI>''';
      const greekTei = '''<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
        <entry xml:id="gr1"><form><orth xml:lang="grc">ratio</orth></form>
          <sense n="1"><def>transliterated entry</def></sense>
        </entry></body></text></TEI>''';
      final laPack = Pack.open(
        importTeiDictionary(latinTei, _info('lewis-short', 'la', 'lexicon')).pack.build(),
      );
      final grPack = Pack.open(
        importTeiDictionary(greekTei, _info('lsj', 'grc', 'lexicon')).pack.build(),
      );
      final lib = MemoryLibrary([laPack, grPack]);
      final hd = commands.singleWhere((c) => c.name == 'historical-dict');

      final filtered = await hd(lib, {'query': 'ratio', 'language': 'la'});
      final entries = (filtered['entries'] as List).cast<Json>();
      expect(entries, hasLength(1));
      expect(entries.single['dictionaryId'], 'lewis-short');
      expect(entries.single['partOfSpeech'], 'noun');

      final tsvRes = await hd(lib, {'query': 'ratio', 'language': 'la', 'format': 'tsv'});
      final tsv = hd.show(tsvRes);
      expect(tsv, startsWith('dictionary_id\tedition\tlemma\theadword\t'));
      expect(tsv, contains('lewis-short\t'));
      expect(tsv, contains('reckoning, account'));
      expect(tsv, contains('reason, faculty of thought'));

      final mdRes = await hd(lib, {'query': 'ratio', 'language': 'la', 'format': 'markdown'});
      final md = hd.show(mdRes);
      expect(md, contains('# Historical Dictionary Entries (1)'));
      expect(md, contains('## ratio (`lewis-short`'));
      expect(md, contains('reason, faculty of thought'));
    },
  );

  test(
    'Latin WordNet compound synsets expand cleanly across define, lexicon-search, and per-sense POS lexicon-senses',
    () async {
      const wnTei = '''<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
        <entry xml:id="lwn2-000001" n="lwn2-000001">
          <form><orth xml:lang="la">creo</orth></form>
          <sense><def>[noun] a king
[verb] create or produce
[verb] elect</def></sense>
          <note>POS: noun, verb · Latin WordNet 2.0, CC BY-SA 4.0</note>
        </entry>
      </body></text></TEI>''';
      final wnPack = Pack.open(
        importTeiDictionary(wnTei, _info('latin-wordnet', 'la', 'lexicon')).pack.build(),
      );
      final record = lexicalEntryRecord(wnPack, 0);
      expect(record.partOfSpeech, 'noun, verb');
      expect(record.senses, hasLength(3));
      expect(record.senses.map((s) => s.definition), [
        '[noun] a king',
        '[verb] create or produce',
        '[verb] elect',
      ]);

      final lib = MemoryLibrary([wnPack]);
      final define = commands.singleWhere((c) => c.name == 'define');
      final search = commands.singleWhere((c) => c.name == 'lexicon-search');
      final searchSenses = commands.singleWhere((c) => c.name == 'lexicon-senses');

      final defRes = await define(lib, {'word': 'creo', 'places': 'no'});
      final defEntry = (defRes['entries'] as List).cast<Json>().single;
      expect(defEntry['pos'], 'noun, verb');
      expect(defEntry['senseCount'], 3);
      final defText = define.show(defRes);
      expect(defText, contains('3. [verb] elect'));
      expect(defText, isNot(contains('[verb] elect [verb]')));

      final searchRes = await search(lib, {'query': 'cre*', 'pos': 'verb'});
      expect(searchRes['total'], 1);

      final verbHit = await searchSenses(lib, {'query': 'elect', 'pos': 'verb'});
      expect(verbHit['total'], 1);
      final hit = (verbHit['hits'] as List).cast<Json>().single;
      expect(hit['pos'], 'verb');
      expect((hit['sense'] as Map)['definition'], '[verb] elect');

      // Per-sense POS filter must not leak [noun] synset when filtering by verb.
      final wrongPos = await searchSenses(lib, {'query': 'king', 'pos': 'verb'});
      expect(wrongPos['total'], 0);

      final nounHit = await searchSenses(lib, {'query': 'king', 'pos': 'noun'});
      expect(nounHit['total'], 1);
      expect(((nounHit['hits'] as List).cast<Json>().single)['pos'], 'noun');

      // CLI show() on OCR homograph entries must surface [articleLabel] and [needs_review].
      const ocrHomograph = '''<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
        <entry xml:id="h1" n="1. RATIO">
          <form><orth xml:lang="la">ratio</orth></form>
          <gramGrp><pos>noun</pos></gramGrp>
          <sense n="I"><def>reckoning, calculation</def></sense>
          <note type="review">needs_review</note>
        </entry>
      </body></text></TEI>''';
      final ocrLib = MemoryLibrary([
        Pack.open(
          importTeiDictionary(ocrHomograph, _info('ocr-test', 'la', 'lexicon')).pack.build(),
        ),
      ]);
      final searchCli = search.show(await search(ocrLib, {'query': 'rat*'}));
      expect(searchCli, contains('[1. RATIO]'));
      expect(searchCli, contains('[needs_review]'));
      final senseCli = searchSenses.show(await searchSenses(ocrLib, {'query': 'reckoning'}));
      expect(senseCli, contains('[1. RATIO]'));
      expect(senseCli, contains('[needs_review]'));
    },
  );

  test(
    'latinDictionaryArticles exposes selectable explicit senses for non-TEI structured Latin dictionaries',
    () {
      const rammingerJsonl =
          '{"id":"creo-1","headword":"creo","pos":"verb","senses":['
          '{"definition":"erschaffen, hervorbringen","attestations":["Deus creavit caelum."]},'
          '{"definition":"wählen, ernennen"}'
          ']}';
      final ramminger = Pack.open(
        importRammingerJsonl(rammingerJsonl, _info('ramminger', 'la', 'lexicon')).pack.build(),
      );
      final articles = latinDictionaryArticles(ramminger, ['creo']);
      expect(articles, hasLength(1));
      final defs = articles.single.lines.where((l) => l.definition).map((l) => l.text).toList();
      final notes = articles.single.lines.where((l) => !l.definition).map((l) => l.text).toList();
      expect(defs, ['1. erschaffen, hervorbringen', '2. wählen, ernennen']);
      expect(notes, ['· Deus creavit caelum.']);
    },
  );
}
