import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/loader.dart' show Loader, linesOf;
import 'package:test/test.dart';

PackInfo info(String language) => PackInfo(
  id: 't',
  title: 'Test',
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
);

Map<String, String> texts(ImportResult r) {
  final p = Pack.open(r.pack.build());
  return {for (var i = 0; i < p.passageCount; i++) p.refs[i]: p.passageText(i)};
}

String tei(String body) =>
    '<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><title>no</title></teiHeader>'
    '<text><body>$body</body></text></TEI>';

void main() {
  test('lines come one by one as LineSplitter divides them', () async {
    for (final text in ['', 'a', 'a\n', 'a\r\nb', 'a\rb\n\nc', '\n\r\r\n', 'ἀρχῇ\tב\r\nλόγος']) {
      final bytes = utf8.encode(text);
      expect(linesOf(bytes), const LineSplitter().convert(text), reason: jsonEncode(text));
    }
    expect(linesOf(Uint8List.fromList([0x61, 0xFF, 0x0A, 0x62])), ['a\uFFFD', 'b']);
    final lines = await Loader((_, {range}) async => utf8.encode('x\ny')).lines(Uri());
    // They can be gone through again.
    expect([...lines, ...lines], ['x', 'y', 'x', 'y']);
  });

  group('TEI', () {
    test('numbered divisions, lines and headings name the passages', () {
      final r = importTei(
        tei(
          '<div n="1"><head>De   deo</head><p n="1">Deus est.</p><p>Item</p></div>'
          '<div n="2"><lg><l n="1">arma</l><l n="2">virum</l></lg></div>',
        ),
        info('la'),
      );
      expect(texts(r), {
        '1.head1': 'De deo',
        '1.1': 'Deus est.',
        '1.p1': 'Item',
        '2.1': 'arma',
        '2.2': 'virum',
      });
      expect(r.warnings, isEmpty);
    });

    test('words broken at the end of a line are whole, and the marks stay in their places', () {
      final r = importTei(
        tei(
          '<p n="1">uasta- <lb/>\n  tione Pas\u00AD\n<lb/>chasii et no<hi>men-</hi><pb n="7"/>\ntum con-\n sul. '
          'pro\u00ADpheta fi- delis fidelis labor- contra</p>'
          '<p n="2">transponunt- <lb/>RB twenty-two ait twenty-\n<lb/>two mori-<note>multi</note> turi</p>'
          '<p n="3">finis-</p><p n="4">alius</p>',
        ),
        info('la'),
      );
      expect(texts(r), {
        '1': 'uastatione Paschasii et nomentum consul. propheta fidelis fidelis labor- contra',
        '2': 'transponunt- RB twenty-two ait twenty-two mori- turi',
        '3': 'finis-',
        '4': 'alius',
      });
      final pack = Pack.open(r.pack.build());
      final page = pack.annotations.firstWhere((a) => a.type == 'page');
      expect(pack.passageOf(page.start), 0);
      final german = importTei(tei('<p>Haupt-\nund Neben-\nsache</p>'), info('de'));
      expect(texts(german).values, ['Haupt- und Nebensache']);
    });

    test('keeps the printed text and moves the editor to annotations', () {
      final r = importTei(
        tei(
          '<p n="1">Die <choice><orig>Theile</orig><reg>Teile</reg></choice> der '
          '<app><lem wit="#A">Welt</lem><rdg wit="#B">Erde</rdg></app>'
          '<note resp="#ed">Vgl. § 2</note> <del>nicht</del><pb n="12"/>sind Ver<lb break="no"/>\n nunft</p>',
        ),
        info('de'),
      );
      expect(texts(r), {'1': 'Die Theile der Welt sind Vernunft'});
      final a = {
        for (final x in r.pack.annotations) '${x.type}:${x.data['text'] ?? x.data['n']}': x,
      };
      expect(
        a.keys,
        containsAll([
          'alternative:Teile',
          'reading:Welt',
          'reading:Erde',
          'note:Vgl. § 2',
          'deleted:nicht',
          'page:12',
        ]),
      );
      expect([a['reading:Erde']!.start, a['reading:Erde']!.end], [3, 4]);
      expect(a['page:12']!.start, 4);
    });

    test('page breaks between passages belong to the next one', () {
      final r = importTei(tei('<p n="1">a b</p><pb n="2"/><p n="2">c</p>'), info('la'));
      expect(Pack.open(r.pack.build()).page(2), '2');
      expect(Pack.open(r.pack.build()).page(1), null);
    });

    test('verse inside a paragraph stays there; marks inside can be cited', () {
      final r = importTei(
        tei(
          '<div n="7"><p><milestone unit="section" n="514a"/>eins <quote><l>zwei</l><l>drei</l></quote> vier'
          '</p><p><milestone unit="section" n="514b"/>fünf</p><p>sechs</p></div>',
        ),
        info('de'),
      );
      expect(texts(r), {'7.p1': 'eins zwei drei vier', '7.p2': 'fünf', '7.p3': 'sechs'});
      final p = Pack.open(r.pack.build());
      expect(p.resolve('514a'), [0]);
      expect(p.resolve('514b'), [1, 2]);
      expect(p.resolve('514c'), isEmpty);
    });

    test('word elements keep their analysis', () {
      final r = importTei(
        tei('<p n="1"><w lemma="λέγω" pos="verb">εἶπεν</w> <w lemma="δέ">δ᾽</w>, ὁ</p>'),
        info('grc'),
      );
      final p = Pack.open(r.pack.build());
      expect(p.passageText(0), 'εἶπεν δ᾽, ὁ');
      expect(p.token(0), containsPair('lemma', 'λέγω'));
      expect(p.token(2).containsKey('lemma'), isFalse);
    });

    test('a word that ends in trimmed space stays inside the text', () {
      final r = importTei(tei('<p n="1">a <w lemma="x">b </w></p>'), info('la'));
      final p = Pack.open(r.pack.build());
      expect(p.passageText(0), 'a b');
      expect(p.token(1), containsPair('lemma', 'x'));
    });

    test('entities from the document, a table and nowhere', () {
      final table = parseEntities('<!ENTITY A.macr "&#0100;" >', hexWithoutX: true);
      final r = importTei(
        '<!DOCTYPE TEI [<!ENTITY own "x&#x304;">]>${tei('<p n="1">&own; &A.macr; &auml; &nix;</p>')}',
        info('la'),
        entities: table,
      );
      expect(texts(r)['1'], startsWith('x\u0304 Ā ä'));
      expect(r.warnings, {'unknown entity &nix;': 1});
    });

    test('is refused without a text', () {
      expect(() => importTei('<a/>', info('la')), throwsFormatException);
    });
  });

  test('MACULA keeps open layers and drops the licensed ones', () {
    final r = importMacula([
      'xml:id\tref\tclass\tgloss\ttext\tafter\tlemma\tstrong\tmorph\tdomain\tln',
      'n1\tJHN 1:1!1\tprep\tIn\tἘν\t \tἐν\t976\tPREP\t067002\t67.33',
      'n2\tJHN 1:1!2\tnoun\tbeginning\tἀρχῇ\t,\tἀρχή\t746\tN-DSF\t067003\t67.65',
      'n3\tJHN 1:2!1\tnoun\tx\t\t\t\t\t\t\t',
    ], info('grc'));
    final p = Pack.open(r.pack.build());
    expect(p.passageText(p.find('JHN.1.1').single), 'Ἐν ἀρχῇ,');
    expect(p.token(0), containsPair('strong', 'G0976'));
    expect(p.layerNames, isNot(contains('domain')));
    expect(
      p.token(1).keys,
      unorderedEquals(['text', 'form', 'lemma', 'pos', 'morph', 'strong', 'gloss']),
    );
    expect(r.warnings, {'unwritten word (elided article) left out': 1});
  });

  test('MACULA says whom a pronoun means and who does what', () {
    final p = Pack.open(
      importMacula([
        'xml:id\tref\ttext\tafter\tframe\tsubjref\treferent',
        'n1\tJHN 1:1!1\tἸησοῦς\t \t\t\t',
        'n2\tJHN 1:1!2\tλέγει\t \tA0:n1 A1:n0;n4 A2:n3\tn1\t',
        'n3\tJHN 1:1!3\tαὐτῷ\t \t\t\tn4',
        'n4\tJHN 1:2!1\tΦίλιππος\t.\t\t\t',
      ], info('grc')).pack.build(),
    );
    expect(p.layer('frame')!.value(1), 'A0:0 A1:3 A2:2');
    expect(namedBy(p, 1), [
      (how: 'subject', from: 0, to: 1),
      (how: 'A0', from: 0, to: 1),
      (how: 'A1', from: 3, to: 4),
      (how: 'A2', from: 2, to: 3),
    ]);
    expect(namedBy(p, 2), [(how: 'refers', from: 3, to: 4)]);
  });

  test('a UBS dictionary says what a word means at its place', () {
    Map<String, Object?> meaning(String gloss, String domain, List<String> places) => {
      'LEXEntryCode': '33.98',
      'LEXDomains': [
        {'DomainCode': '033'},
      ],
      'LEXSubDomains': [
        {'DomainCode': domain},
      ],
      'LEXSenses': [
        {
          'DefinitionShort': 'see {L:ῥῆμα<SDBG:ῥῆμα>}{N:001} in {S:04300100300002}',
          'Glosses': [gloss, 'x'],
        },
      ],
      'LEXReferences': places,
    };
    final r = importUbs(
      '\uFEFF${jsonEncode([
        {
          'MainId': '1',
          'Lemma': 'λόγος',
          'StrongCodes': ['G3056'],
          'BaseForms': [
            {
              'PartsOfSpeech': ['noun, m.'],
              'LEXMeanings': [
                meaning('word', '033006', ['04300100100006']),
                meaning('reason', '033007', ['04300100100002{N:1}', '04300100200002']),
              ],
            },
          ],
        },
      ])}',
      jsonEncode([
        for (final (code, label) in [
          ('033', 'Communication'),
          ('033006', 'Speak, Talk'),
          ('033007', 'Think'),
        ])
          {
            'Code': code,
            'SemanticDomainLocalizations': [
              {'Label': label},
            ],
          },
      ]),
      PackInfo(
        id: 'd',
        title: 'd',
        language: 'grc',
        licence: Licence.parse('CC-BY-SA-4.0'),
        attribution: '',
        source: '',
        references: 'lexicon',
      ),
    );
    final dictionary = Pack.open(r.pack.build());
    expect(
      dictionary.passageText(0),
      'λόγος\nnoun, m.\n'
      '1. word, x: see ῥῆμα in John 1:3 [33.98 Communication › Speak, Talk]\n'
      '2. reason, x: see ῥῆμα in John 1:3 [33.98 Communication › Think]',
    );
    final text = Pack.open(
      importMacula([
        'ref\ttext\tafter\tstrong',
        'JHN 1:1!1\tλόγος\t \t3056',
        'JHN 1:1!2\tκαὶ\t \t2532',
        'JHN 1:1!3\tλόγος\t \t3056',
        'JHN 1:2!1\tλόγῳ\t.\t3056',
      ], info('grc')).pack.build(),
    );
    final (:senses, :domains) = sensesIn(text, dictionary);
    expect(senses, ['reason, x', '', 'word, x', 'reason, x']);
    final marked = Pack.open(
      (PackBuilder.from(text)
            ..layer('sense', senses)
            ..layer('domain', domains))
          .build(),
    );
    int found(String query) => Query.parse(query).run(marked).fold(0, (n, h) => n + h.spans.length);
    expect(found('domain:think'), 2);
    expect(found('domain:speak,_talk'), 1);
    expect(found('domain:talk'), 1);
    expect(found('domain:communication'), 3);
    expect(found('domain:comm*&sense:word'), 1);
  });

  test('Hebrew paragraph marks and paseq stand apart from words', () {
    final r = importMacula([
      'ref\ttext\tafter\tstrongnumberx',
      'GEN 1:5!1\tאלהים\t\u05C0\t',
      'GEN 1:5!2\tאחד\t\u05C3\u05E4\t',
      'GEN 1:6!1\tעל\t\u05BE\t',
      'GEN 1:6!2\tכן\t\u05C3\t',
    ], info('hbo'));
    final p = Pack.open(r.pack.build());
    expect(p.passageText(0), 'אלהים\u05C0 אחד\u05C3 \u05E4');
    expect(p.passageText(1), 'על\u05BEכן\u05C3');
  });

  test('the report on the Hebrew text says what was preferred and why', () {
    const report =
        '<HOTTP_Entries><HOTTP_Entry Id="1"><References><Reference>00301600100022</Reference>'
        '<Reference>00301600200024</Reference></References><Remark />'
        '<Suggestion>when they approached</Suggestion><SuggestionFR>en s’approchant</SuggestionFR>'
        '<Alternatives><Alternative><Source>בקרבתם</Source><Rating>A</Rating><Versions><Version>'
        '<Text>RSV</Text><Content>when they drew near</Content></Version></Versions><Factors />'
        '<Literal>when they approached</Literal><LiteralFR>lorsqu’ils s’approchèrent</LiteralFR>'
        '</Alternative><Alternative><Source>[בהקריבם]</Source><Rating /><Versions />'
        '<Factors><Factor>5</Factor></Factors><Literal>when they brought</Literal></Alternative>'
        '</Alternatives></HOTTP_Entry><HOTTP_Entry Id="2"><References /></HOTTP_Entry></HOTTP_Entries>';
    final english = importHottp(report, info('en'));
    final p = Pack.open(english.pack.build());
    expect(english.warnings.values, [1]);
    expect(p.refs[0], 'LEV.16.1-LEV.16.2');
    expect(
      p.passageText(0),
      'The Hebrew text\nבקרבתם – A\n"when they approached"; RSV: when they drew near\n'
      '[בהקריבם]\n"when they brought"\nReasons: made like a parallel passage\n'
      'Suggested translation: when they approached',
    );
    final french = Pack.open(importHottp(report, info('fr')).pack.build());
    expect(french.passageText(0), contains('Causes: assimilé à un passage parallèle'));
  });

  test('an article on a thing stands with each word for it', () {
    const article =
        '<Thematic_Lexicon><ThemLex_Entry Key="1"><Title>Goad</Title><Sections><Section>'
        '<Heading>References:</Heading><LanguageSets>'
        '<LanguageSet Language="Hebrew"><Lemma>דָּרְבָן, מַלְמַד</Lemma><Transliteration>darvan</Transliteration>'
        '<References><Reference>00901302100030</Reference></References></LanguageSet>'
        '<LanguageSet Language="Greek"><Lemma>κέντρον</Lemma><Transliteration>kentron</Transliteration>'
        '<References><Reference>G04402601400048</Reference><Reference>L07103802500020</Reference>'
        '</References></LanguageSet></LanguageSets></Section><Section><Heading>Usage:</Heading>'
        '<Paragraphs><Paragraph><Image Id="x"/>A <i>stick</i> in <s>H00700303100030</s>, see '
        '<l target="REALIA:2.6">2.6 Javelin&lt;REALIA:2.6&gt;</l>.</Paragraph><Paragraph>———'
        '</Paragraph></Paragraphs></Section></Sections></ThemLex_Entry></Thematic_Lexicon>';
    final greek = Pack.open(importHandbooks([article], info('grc')).pack.build());
    expect(greek.passageCount, 1);
    expect(
      greek.passageText(0),
      'κέντρον\nGoad: kentron\nActs 26:14, Sirach 38:25\nAlso: דָּרְבָן, מַלְמַד darvan\nUsage:\n'
      'A stick in Judges 3:31, see 2.6 Javelin.',
    );
  });

  test('parallel passages are listed at each of their verses', () {
    final r = importParallels(
      '<Passages><Passage><Verse HEB="0">GEN 2:24</Verse><Verse GRK="0">MRK 10:7-8</Verse>'
      '<Verse GRK="0">MAT 19:5</Verse></Passage><Passage><Verse>GEN 2:24</Verse>'
      '<Verse>EPH 5:31</Verse></Passage></Passages>',
      info('en'),
    );
    final p = Pack.open(r.pack.build());
    expect(p.refs[0], 'GEN.2.24');
    expect(p.passageText(0), 'Parallel passages\nMatthew 19:5\nMark 10:7–8\nEphesians 5:31');
    expect(p.passageCount, 4);
  });

  test('the SBL apparatus stands with the words it is about', () {
    final r = importMacula([
      'ref\ttext\tafter',
      'MRK 8:36!1\tκερδῆσαι\t ',
      'MRK 8:36!2\tτὸν\t ',
      'MRK 8:36!3\tκόσμον\t ',
      'MRK 8:36!4\tὅλον\t ',
      'MRK 8:36!5\tκαὶ\t ',
      'MRK 8:36!6\tτὸν\t. ',
      'MRK 8:37!1\tτί\t; ',
    ], info('grc'));
    addSblApparatus(r, [
      'ΚΑΤΑ ΜΑΡΚΟΝ\n\nMark 8:36\n'
          '36\u00A0κερδῆσαι … ὅλον WH NA28 ] τίς; Treg; ἐὰν κερδήσῃ ⟦RP⟧ \n'
          '• ⸀καὶ WH ] + τὴν Treg \n• τὸν Treg ] – RP\n• τὸν τί WH ] τὸ τί RP\n'
          '• ἄλλος WH ] – RP\n• κόσμον WH ] + υἱοῦ θεοῦ Treg; υἱοῦ τοῦ θεοῦ RP\n\nMark 9:44\n44 α WH ] β RP',
    ]);
    final found = [
      for (final a in Pack.open(r.pack.build()).annotations)
        '${a.start}-${a.end} ${a.data['text']} (${a.data['wit']})',
    ];
    expect(found, [
      '0-4 κερδῆσαι … ὅλον (WH NA28)',
      '0-4 τίς; (Treg)',
      '0-4 ἐὰν κερδήσῃ (⟦RP⟧)',
      '4-5 καὶ (WH)',
      '4-5 καὶ τὴν (Treg)',
      '5-6 τὸν (Treg)',
      '5-6 – (RP)',
      '5-7 τὸν τί (WH)',
      '5-7 τὸ τί (RP)',
      '0-0 ἄλλος (WH)',
      '0-0 – (RP)',
      '2-3 κόσμον (WH)',
      '2-3 κόσμον υἱοῦ θεοῦ (Treg)',
      '2-3 κόσμον υἱοῦ τοῦ θεοῦ (RP)',
    ]);
    expect(r.warnings.length, 2);
  });

  group('LXX', () {
    String analysis(String ref, String word, String lemma, [String by = 'morpheus']) =>
        '$ref N- ----NSF- $word $word $word $lemma grc $by\n';

    Pack lxx(String text, String analysis) => Pack.open(
      importLxx([(name: '1Kgdms', text: text, analysis: analysis)], info('grc')).pack.build(),
    );

    test('keeps words that the analysed text lacks', () {
      final p = lxx(
        '9.1.1 ἡ\n9.1.1 δὲ\n9.1.1 γῆ\n9.1.1 ἦν\n9.1.1 ἀόρατος,\n9.1.1 καὶ\n9.1.1 ἡ\n9.1.1 γῆ\n',
        analysis('009001001', 'ἡ', 'ὁ') +
            analysis('009001001', 'δὲ', 'δέ') +
            analysis('009001001', 'γῆ', 'γ ῆ') +
            analysis('009001001', 'καὶ', 'καί', 'morpheus-proper'),
      );
      expect(p.refs[0], '1SA.1.1');
      expect(p.passageText(0), 'ἡ δὲ γῆ ἦν ἀόρατος, καὶ ἡ γῆ');
      expect(
        [for (var t = 0; t < 8; t++) p.token(t)['lemma']],
        ['ὁ', 'δέ', 'γῆ', null, null, 'καί', 'ὁ', 'γῆ'],
      );
      expect(
        [for (var t = 0; t < 8; t++) p.token(t)['guess']],
        [null, null, null, null, null, 'yes', 'yes', 'yes'],
      );
    });

    test('2 Esdras is Ezra and Nehemiah', () {
      final p = Pack.open(
        importLxx([
          (name: '2Esd', text: '18.10.44 α\n18.11.1 β\n', analysis: ''),
        ], info('grc')).pack.build(),
      );
      expect([p.refs[0], p.refs[1]], ['EZR.10.44', 'NEH.1.1']);
    });

    test('titles before verse 1 become verse 0', () {
      final p = lxx('9.1.5 α\n9.2.5 ᾠδή\n9.2.1 β\n9.2.5 γ\n', '');
      expect(
        [for (var i = 0; i < p.passageCount; i++) p.refs[i]],
        ['1SA.1.5', '1SA.2.0', '1SA.2.1', '1SA.2.5'],
      );
    });
  });

  test('OpenITI: headings, joined lines, pages that close', () {
    final r = importOpenIti(
      '######OpenITI#\n#META#Header#End#\n### | AUTO باب\n# كلام\n~~طويل ms01\n# PageV01P005\n# آخر PageV01P006\n',
      info('ar'),
    );
    expect(texts(r), {'1.h': 'باب', '1.1': 'كلام طويل', '1.2': 'آخر'});
    final p = Pack.open(r.pack.build());
    expect([p.page(0), p.page(2), p.page(3)], ['1:5', '1:5', '1:6']);
  });

  test('Ganjoor: couplets are counted through the book', () {
    Map<String, Object?> section(String title, List<String> lines) => {
      'Title': title,
      'Verses': [
        for (var i = 0; i < lines.length; i++)
          {'Position': i.isEven ? 'Right' : 'Left', 'Text': lines[i], 'CoupletIndex': i ~/ 2},
      ],
    };
    final r = importGanjoor(
      [
        section('یک', ['آ', 'ب']),
        section('دو', ['ج', 'د']),
      ],
      info('fa'),
      book: '1',
    );
    expect(texts(r), {'1.1': 'آ / ب', '1.2': 'ج / د'});
  });

  test('STEPBible lexicon entries', () {
    final p = Pack.open(
      importStepLexicon(
        'Header\n3258:G3056\tG3056 =\tG3056\tλόγος\tlogos\tG:N-M\tword\t<b>λόγος</b>, ὁ<BR /> __1. <b>a word</b>\n',
        info('grc'),
      ).pack.build(),
    );
    expect(p.passageText(p.find('G3056').single), 'λόγος λόγος, ὁ\n1. a word');
    expect(Query.parse('lemma:λογος').run(p), hasLength(1));
  });

  test('Bible Aquifer notes are named by the verses they cover', () {
    final r = ImportResult(PackBuilder(info('en')));
    importAquifer([
      {
        'index_reference': '43001001-43001018',
        'title': 'John 1:1–18',
        'content': '<p>A &amp; <em>b</em>.</p><p>C</p>',
      },
      {'index_reference': 'aaron', 'title': 'Aaron', 'content': '<h1>AARON</h1>'},
    ], r);
    expect(texts(r), {'JHN.1.1-JHN.1.18': 'John 1:1–18\nA & b.\nC', 'aaron': 'Aaron\nAARON'});
  });

  test('Brown-Driver-Briggs articles carry the numbers of the Hebrew text', () {
    final r = importBdb(
      '<lexicon><part><section><entry id="a.b"><w>אָב</w> <pos>n.m</pos> <def>father</def>'
          '\n<sense n="1">of an individual</sense><status p="1">done</status></entry>'
          '<entry id="a.c"><w>אבב</w> root<status p="1">base</status></entry></section></part></lexicon>',
      '<index><entry id="x"><w>אב</w><xref bdb="a.b"/></entry></index>',
      '<index><w aug="1">x</w><w aug="25a">x</w></index>',
      info('hbo'),
    );
    expect(texts(r), {'H0001': 'אָב אָב n.m father\n1 of an individual', 'a.c': 'אבב אבב root'});
    expect(Pack.open(r.pack.build()).token(0)['strong'], 'H0001 H0025a');
    expect(r.warnings, {'article is only an outline': 1});
  });

  test('a word that goes on after a break is one word, however the file is laid out', () {
    const lines =
        '<w>Γλυκέρ\n   <lb n="2" break="no"/>α</w> <w><supplied>χρη </supplied>\n'
        '<pb n="2" break="no"/>\n<lb n="3" break="no"/>στή</w>\n<lb n="4"/><w>χαῖρε</w>';
    final inscription = importEpidoc([
      (
        ref: '1',
        source: '<TEI><text><body><div type="edition"><ab>$lines</ab></div></body></text></TEI>',
        heading: '',
      ),
    ], info('grc'));
    expect(texts(inscription).values.single.split(RegExp(r'\s+')), ['Γλυκέρα', 'χρηστή', 'χαῖρε']);
    ImportResult read(String p) =>
        importTei('<TEI><text><body><p n="1">$p</p></body></text></TEI>', info('grc'));
    expect(texts(read(lines)).values.single, 'Γλυκέρα χρηστή χαῖρε');
    // But not over a gap.
    const gap = '<gap reason="lost"/>', line = '<lb n="2" break="no"/>';
    expect(texts(read('χθον $gap $line<w>εθαμβ</w>')).values.single, 'χθον εθαμβ');
    expect(texts(read('χθον $line$gap εθαμβ')).values.single, 'χθον εθαμβ');
    expect(texts(read('χθον$gap\n$line<w>εθαμβ</w>')).values.single, 'χθον εθαμβ');
  });
}
