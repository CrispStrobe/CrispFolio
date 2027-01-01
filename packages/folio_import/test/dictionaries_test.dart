import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info(String language, [String references = 'lexicon']) => PackInfo(
  id: 'd',
  title: 'D',
  language: language,
  licence: Licence.parse('CC-BY-SA-4.0'),
  attribution: 'A',
  source: 's',
  references: references,
);

void main() {
  test('Arabic TEI exposes only unambiguous roots and keeps credits out of senses', () {
    final pack = Pack.open(
      importTeiDictionary(
        '<TEI><entry><form><orth>كَتَبَ</orth></form>'
        '<gramGrp><pos>verb</pos><gram type="root">ك ت ب</gram></gramGrp>'
        '<sense><def>كتب</def><note>credit</note></sense></entry>'
        '<entry><form><orth>نبي</orth></form><gramGrp>'
        '<gram type="root">ن ب و</gram><gram type="root">ن ب ء</gram></gramGrp>'
        '<sense><def>نبي</def></sense></entry></TEI>',
        qamusInfo(),
      ).pack.build(),
    );
    expect(pack.layer('root')!.value(0), 'كتب');
    expect(pack.layer('root')!.value(pack.start(1)), isEmpty);
    expect(pack.layer('teiSense')!.value(2), '1');
    expect(pack.layer('teiSense')!.value(3), isEmpty);
    expect(pack.passageText(0), contains('credit'));
  });

  test('only explicit senses survive as selectable lines across nested TEI', () {
    final pack = Pack.open(
      importTeiDictionary(
        '<TEI><entry n="homograph"><form><orth>test</orth></form>'
        '<def>direct</def><sense><note> </note><def>first</def><def>second</def>'
        '<cit type="example"><quote>quotation</quote></cit>'
        '<sense><cit type="trans"><quote>translation</quote></cit></sense>'
        '</sense><note>source</note></entry></TEI>',
        _info('la'),
      ).pack.build(),
    );
    expect(pack.annotationsOf(0).first.data['articleLabel'], 'homograph');
    expect(
      [
        for (var i = 0; i < pack.end(0); i++)
          if (pack.layer('teiSense')!.value(i) == '1') pack.layer('text')!.value(i),
      ],
      ['direct', 'first', 'second', '– translation'],
    );
  });
  test('local TEI imports keep numbered homographs and their definitions separate', () {
    const source =
        '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>'
        '<entry n="test,¹"><form><orth xml:lang="la">test</orth></form>'
        '<sense><def>first</def><def>second</def></sense></entry>'
        '<entry n="test (2)"><form><orth xml:lang="la">test</orth></form>'
        '<sense><def>other</def></sense></entry></body></text></TEI>';
    expect(isTeiDictionary(source), isTrue);
    expect(teiDictionaryLanguage(source), 'la');
    final result = importTeiDictionary(source, _info('la'));
    expect(result.warnings, isEmpty);
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 2);
    expect(pack.text(0, pack.end(0)), 'test\nfirst\nsecond');
    expect(pack.text(pack.start(1), pack.end(1)), 'test\nother');
  });

  test('Arabic lexical imports retain root, sense and verb-pattern evidence', () {
    final chain = importArabicChainBank(
      'PAR_LEMMA_AR,PAR_POS,ROOT,LEMMA_Ar,POS,GLOSS\n'
      'ن.ب.و,root,n.b.w,نُبُوَّة,noun,prophethood\n'
      'ن.ب.أ,root,n.b.>,نُبُوءَة,noun,"prophecy, prediction"\n',
      _info('ar'),
    );
    final chainPack = Pack.open(chain.pack.build());
    final first = chainPack.text(chainPack.start(0), chainPack.end(0));
    final second = chainPack.text(chainPack.start(1), chainPack.end(1));
    expect(first, contains('Root: ن ب و'));
    expect(second, contains('Root: ن ب أ'));
    expect(second, contains('prophecy, prediction'));
    expect(chainPack.layer('root')?.value(chainPack.start(0)), 'نبو');
    expect(chainPack.layer('root')?.value(chainPack.start(1)), 'نبأ');

    final wordnet = importArabicWordNet(
      '00000000-n\tarb:lemma\tنَبَأ\n00000000-n\tarb:lemma\tخَبَر\n',
      _info('ar'),
    );
    final synonymPack = Pack.open(wordnet.pack.build());
    expect(synonymPack.text(0, synonymPack.end(0)), contains('Synonyms: خَبَر'));
    expect(synonymPack.layer('synonyms')?.value(0), 'خَبَر');

    final verbs = importArabicVerbTables([
      '[{"الجذر":"كتب","فعَل يفعُل":"م","الحرف الأول للجذر":"ك"}]',
    ], _info('ar'));
    final verbPack = Pack.open(verbs.pack.build());
    expect(verbPack.text(0, verbPack.end(0)), contains('فعَل يفعُل · transitive'));
  });

  test('Hebrew WordNet retains distinct senses, definitions and qualified links', () {
    final pack = Pack.open(
      importHebrewWordNet(
        [
          '00002684-n\theb:lemma\t!חֵפֶץ',
          '00002684-n\theb:lemma\tאוֹבְּיֶקְט',
          '00002684-n\theb:def\t0\tדבר',
          '00002685-n\theb:lemma\tחֵפֶץ',
          '00002685-n\theb:def\t0\tרצון',
          '00002686-v\theb:lemma\tGAP!',
          '00002687-a\theb:lemma\tPSEUDOGAP!',
        ].join('\n'),
        _info('he'),
      ).pack.build(),
    );
    expect(pack.refs, hasLength(3));
    expect(pack.layer('lemma')!.value(0), 'חֵפֶץ');
    expect(pack.layer('synonyms')!.value(0), 'אוֹבְּיֶקְט');
    expect(pack.layer('approximateMapping')!.value(0), '1');
    expect(pack.passageText(0), contains('דבר'));
    expect(pack.passageText(2), contains('רצון'));
    expect(pack.passageText(2), isNot(contains('≈')));
  });

  test('Lane preserves vocalized headwords, root headings, and sense divisions', () async {
    final result = await importLane(
      Stream.fromIterable([
        '<TEI.2><div2 type="root"><head><foreign lang="ar">نبأ</foreign></head>'
            '<entryFree><form><orth lang="ar">نُبُوْءَةٌ</orth></form>'
            'He said <hi rend="ital">prophecy</hi>.'
            '<milestone unit="sense" n="2"/>For another use see <foreign lang="ar">نَبَأٌ</foreign>.'
            '</entryFree></div2></TEI.2>',
      ]),
      _info('ar'),
    );
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 1);
    expect(pack.layer('lemma')?.value(0), 'نُبُوْءَةٌ');
    expect(pack.layer('root')?.value(0), 'نبأ');
    expect(pack.text(1, pack.end(0)), 'He said prophecy.\nFor another use see نَبَأٌ.');
  });

  test('Lisān al-ʿArab records only marked roots and cleans OpenITI layout', () {
    final result = importLisanOpenIti([
      '######OpenITI#',
      '# المقدمة',
      '### || فصل الهمزة',
      '### \$ نبأ: النبأ: الخبر',
      '~~والجمع ms00189 أنباء. PageV01P023',
      '# والنبيء: المخبر',
      '### || فصل الباء',
      '### \$ كتب: كتب الكتاب',
    ], _info('ar'));
    final pack = Pack.open(result.pack.build());
    expect([pack.refs[0], pack.refs[1]], ['نبأ', 'كتب']);
    expect(pack.layer('root')?.value(pack.start(0)), 'نبأ');
    expect(pack.text(1, pack.end(0)), 'النبأ: الخبر والجمع أنباء.\nوالنبيء: المخبر');
    expect(pack.text(pack.start(1) + 1, pack.end(1)), 'كتب الكتاب');
  });

  test('people and places are listed at each verse that names them', () {
    String record(
      String id,
      String primary,
      String type,
      List<String> at,
      Map<String, Object> more,
    ) => jsonEncode({
      'id': id,
      'primary_id': primary,
      'type': type,
      'references': at,
      'localizations': {
        'eng': {
          'preferred_label': id.split(':').last,
          'descriptions': [
            {'source': 'acai', 'description': 'About $id'},
          ],
        },
        if (id.endsWith('Shechem')) 'fra': {'preferred_label': 'Sichem'},
      },
      ...more,
    });
    final records = [
      record(
        'place:Shechem',
        'place:Shechem',
        'place',
        ['01012006'],
        {
          'geocoordinates': {
            'obi': {'lat': '32.21361', 'lon': '35.28194'},
          },
        },
      ),
      record('person:Abram', 'person:Abraham', 'person', ['01012006'], {}),
      record(
        'person:Abraham',
        'person:Abraham',
        'person',
        ['01012006', '40001001', '99001001'],
        {
          'lemmas': {
            'he': ['Abraham', 'אַבְרָם'],
          },
        },
      ),
    ];
    final r = importAcai(records, _info('en', 'commentary')), pack = Pack.open(r.pack.build());
    expect((pack.refs[0], pack.refs[1], pack.passageCount), ('GEN.12.6', 'MAT.1.1', 2));
    expect(r.warnings.values, [1]);
    expect(
      pack.passageText(0),
      'People, places and things\nAbraham (Abram, אַבְרָם): About person:Abraham\n'
      'Shechem: About place:Shechem [32.214, 35.282]',
    );
    final french = Pack.open(importAcai(records, _info('fr', 'commentary')).pack.build());
    expect(french.passageText(0), contains('\nSichem: About place:Shechem'));
  });

  test('cross-references have the best first, without those voted down', () {
    final r = importCrossReferences([
      'From Verse\tTo Verse\tVotes\t#www.openbible.info CC-BY',
      'John.1.1\tProv.8.22-Prov.8.31\t108',
      'John.1.1\tGen.1.1\t347',
      'John.1.1\t2Kgs.1.1\t-4',
      'Gen.1.1\tJohn.1.1-John.1.3\t9',
      'Nowhere.1.1\tGen.1.1\t9',
    ], _info('en', crossReferences));
    final pack = Pack.open(r.pack.build());
    expect(r.warnings.values, [1]);
    expect(pack.refs[0], 'GEN.1.1');
    expect(pack.passageText(1), 'GEN.1.1 PRO.8.22-PRO.8.31');
    expect(crossReferencesFor(pack, 'JHN.1.1', _info('grc', 'bible')), [
      (ref: 'GEN.1.1', end: 'GEN.1.1', votes: 347),
      (ref: 'PRO.8.22', end: 'PRO.8.31', votes: 108),
    ]);
  });

  test('forms from inflection tables are looked up where texts have none', () {
    String entry(String word, List<Object> forms, {bool formOf = false}) => jsonEncode({
      'word': word,
      'pos': 'verb',
      'senses': [
        {
          'glosses': ['x'],
          if (formOf)
            'form_of': [
              {'word': 'fero'},
            ],
        },
      ],
      'forms': forms,
    });
    Object form(String form, [String tag = 'active']) => {
      'form': form,
      'source': 'conjugation',
      'tags': [tag],
    };
    final import = InflectionImport(_info('la', 'forms'))
      ..add(
        entry('fero', [
          form('tulī'),
          form('lātum est'),
          form('3', 'class'),
          {'form': 'nota'},
        ]),
      )
      ..add(entry('tuli', [form('tulis')], formOf: true))
      ..add(entry('tollo', [form('tulī')]));
    final table = Pack.open(import.finish().pack.build());
    expect(table.refs[0], 'fero');
    expect(table.passageText(0).trim(), 'fero tuli');
    final text = Pack.open(importPlain('Tulique nota', _info('la', 'plain')).pack.build());
    final seen = PackBuilder(_info('la', 'forms'))
      ..passage('tollo')
      ..token('tuli', layers: {'n': '1'});
    expect(Lemmatizer('la', [table], text: text).run(text), ['fero', '']);
    // One place in a text counts more than any table.
    final both = [Pack.open(seen.build()), table];
    expect(Lemmatizer('la', both, text: text).run(text), ['tollo', '']);
  });

  test('an entry of a Wiktionary, with smaller meanings below the larger', () {
    final import = WiktionaryImport(_info('grc'));
    import.add(
      jsonEncode({
        'word': 'λόγος',
        'pos': 'noun',
        'head_templates': [
          {'expansion': 'λόγος • (lógos) m'},
        ],
        'senses': [
          {
            'glosses': ['that which is said'],
          },
          {
            'glosses': ['that which is thought', 'reason'],
          },
          {
            'glosses': ['that which is thought', 'account'],
          },
        ],
        'derived': [
          {'word': 'ἄλογος'},
        ],
        'etymology_text': 'From λέγω.',
      }),
    );
    // Says only what word it is a form of.
    import.add(
      jsonEncode({
        'word': 'λόγου',
        'pos': 'noun',
        'senses': [
          {
            'glosses': ['genitive of λόγος'],
            'form_of': [
              {'word': 'λόγος'},
            ],
          },
        ],
      }),
    );
    final pack = Pack.open(import.result.pack.build());
    expect(pack.passageCount, 1);
    expect(
      pack.passageText(0),
      'λόγος\nλόγος • (lógos) m, noun\n1. that which is said\n2. that which is thought\n– reason\n'
      '– account\nDerived: ἄλογος\nEtymology: From λέγω.',
    );
    expect(pack.layer('lemma~')!.value(0), 'λογοσ');
  });

  String net(String language, String prefix, String word, String other) =>
      '''
<LexicalResource><Lexicon id="$prefix" label="L" language="$language" version="1">
<LexicalEntry id="e1"><Lemma writtenForm="$word" partOfSpeech="n"/><Sense id="s1" synset="$prefix-1"/></LexicalEntry>
<LexicalEntry id="e2"><Lemma writtenForm="$other" partOfSpeech="n"/><Sense id="s2" synset="$prefix-2"/></LexicalEntry>
<Synset id="$prefix-1" ili="i1" partOfSpeech="n"><Definition>D1 &amp; more</Definition>
<SynsetRelation relType="hypernym" target="$prefix-2"/></Synset>
<Synset id="$prefix-2" ili="i2" partOfSpeech="n"><SynsetRelation relType="hyponym" target="$prefix-1"/></Synset>
</Lexicon></LexicalResource>''';

  test('a wordnet names wider terms and the words of another language', () {
    final result = importWordnet(
      Wordnet(net('de', 'd', 'Haus', 'Bau')),
      _info('de'),
      other: Wordnet(net('en', 'e', 'house', 'building')),
    );
    final pack = Pack.open(result.pack.build());
    final houseIdx = pack.find('Haus').single;
    final house = pack.passageText(houseIdx);
    expect(house, contains('D1 & more'));
    expect(house, contains('Oberbegriffe: Bau'));
    expect(house, contains('Englisch: house'));
    expect(pack.passageText(pack.find('Bau').single), contains('Unterbegriffe: Haus'));

    // Structured WN-LMF sense/synset/ILI provenance is preserved non-destructively
    // without triggering biblical UBS listsPlaces.
    expect(listsPlaces(pack), isFalse);
    final wn = pack.annotations
        .where((a) => a.type == 'wordnet' && pack.passageOf(a.start) == houseIdx)
        .single;
    expect(wn.data['sense'], 's1');
    expect(wn.data['synset'], 'd-1');
    expect(wn.data['ili'], 'i1');
    expect(wn.data['entry'], 'e1');
    expect(wn.data['pos'], 'n');
    expect(wn.data['lexicon'], 'd');
    expect(wn.data['version'], '1');
    expect(wn.data['other_language'], 'en');
    expect(wn.data['other_lexicon'], 'e');
    expect(wn.data['other_synsets'], 'e-1');
  });

  test(
    'wordnet preserves Arabic-English cross-links, notices, unreviewed definitions, and ignores ili="in"',
    () {
      const arabicXml = '''
<LexicalResource xmlns:dc="https://globalwordnet.github.io/schemas/dc/">
<Lexicon id="awn" label="Arabic WordNet" language="ar" version="4.1" license="https://creativecommons.org/licenses/by/4.0/">
  <LexicalEntry id="awn-e1">
    <Lemma writtenForm="بيت" partOfSpeech="n"/>
    <Sense id="awn-s1" synset="awn-syn-1" dc:source="AWN 4.1"/>
    <Sense id="awn-s2" synset="awn-syn-2"/>
  </LexicalEntry>
  <Synset id="awn-syn-1" ili="i54779" partOfSpeech="n">
    <Definition dc:source="AI-assisted" note="unreviewed">مكان للسكن</Definition>
  </Synset>
  <Synset id="awn-syn-2" ili="in" partOfSpeech="n">
    <Definition>شطر من الشعر</Definition>
  </Synset>
</Lexicon>
</LexicalResource>''';
      const englishXml = '''
<LexicalResource>
<Lexicon id="oewn" label="Open English WordNet" language="en" version="2024" license="https://creativecommons.org/licenses/by/4.0/">
  <LexicalEntry id="e1"><Lemma writtenForm="house" partOfSpeech="n"/><Sense id="es1" synset="en-1"/></LexicalEntry>
  <LexicalEntry id="e2"><Lemma writtenForm="dwelling" partOfSpeech="n"/><Sense id="es2" synset="en-2"/></LexicalEntry>
  <LexicalEntry id="e3"><Lemma writtenForm="unrelated" partOfSpeech="n"/><Sense id="es3" synset="en-3"/></LexicalEntry>
  <Synset id="en-1" ili="i54779" partOfSpeech="n"><Definition>a dwelling</Definition></Synset>
  <Synset id="en-2" ili="i54779" partOfSpeech="n"><Definition>a habitation</Definition></Synset>
  <Synset id="en-3" ili="in" partOfSpeech="n"><Definition>proposed new concept</Definition></Synset>
</Lexicon>
</LexicalResource>''';

      final awn = Wordnet(arabicXml), oewn = Wordnet(englishXml);
      expect(awn.lexiconId, 'awn');
      expect(awn.version, '4.1');
      expect(awn.license, 'https://creativecommons.org/licenses/by/4.0/');
      expect(oewn.wordsFor('i54779'), ['house', 'dwelling']);
      expect(oewn.wordsFor('in'), isEmpty);

      final result = importWordnet(awn, _info('ar'), other: oewn);
      final pack = Pack.open(result.pack.build());
      final idx = pack.find('بيت').single;
      final article = pack.passageText(idx);
      expect(article, contains('مكان للسكن [unreviewed]'));
      expect(article, contains('English: house, dwelling'));
      expect(article, isNot(contains('German:')));
      expect(article, isNot(contains('unrelated')));

      final senses = pack.annotations
          .where((a) => a.type == 'wordnet' && pack.passageOf(a.start) == idx)
          .toList();
      expect(senses, hasLength(2));
      expect(senses[0].data['sense'], 'awn-s1');
      expect(senses[0].data['synset'], 'awn-syn-1');
      expect(senses[0].data['ili'], 'i54779');
      expect(senses[0].data['licence'], 'https://creativecommons.org/licenses/by/4.0/');
      expect(senses[0].data['definition_status'], 'unreviewed');
      expect(senses[0].data['other_language'], 'en');
      expect(senses[0].data['other_synsets'], 'en-1 en-2');
      expect(senses[1].data['sense'], 'awn-s2');
      expect(senses[1].data['synset'], 'awn-syn-2');
      expect(senses[1].data.containsKey('ili'), isFalse);
      expect(senses[1].data.containsKey('definition_status'), isFalse);
      expect(senses[1].data.containsKey('other_language'), isFalse);
    },
  );

  test(
    'wordnet propagates lexicon-level dc:description AI disclosure to unlabelled definitions',
    () {
      const awnHeaderAiXml = '''
<LexicalResource xmlns:dc="https://globalwordnet.github.io/schemas/dc/">
<Lexicon id="awn4" label="Arabic WordNet 4.1" language="arb" version="4.1"
         license="https://creativecommons.org/licenses/by/4.0/"
         dc:description="Arabic translation of Open English WordNet. Translations generated with AI assistance (Google Gemini 3 Pro Preview, Anthropic Claude)."
         dc:rights="CC BY 4.0. Attribution required to Open English WordNet and Princeton WordNet.">
  <LexicalEntry id="awn-e1">
    <Lemma writtenForm="عقل" partOfSpeech="n"/>
    <Sense id="awn-s1" synset="awn4-05619057-n"/>
  </LexicalEntry>
  <Synset id="awn4-05619057-n" ili="i66397">
    <Definition>مقر ملكة العقل</Definition>
  </Synset>
</Lexicon>
</LexicalResource>''';

      final net = Wordnet(awnHeaderAiXml);
      expect(net.lexiconUnreviewed, isTrue);
      expect(net.dcRights, contains('Princeton WordNet'));

      final pack = Pack.open(importWordnet(net, _info('ar')).pack.build());
      final idx = pack.find('عقل').single;
      expect(pack.passageText(idx), contains('مقر ملكة العقل [unreviewed]'));
      final ann = pack.annotations.singleWhere(
        (a) => a.type == 'wordnet' && pack.passageOf(a.start) == idx,
      );
      expect(ann.data['definition_status'], 'unreviewed');
      expect(ann.data['rights'], contains('Princeton WordNet'));
    },
  );
}
