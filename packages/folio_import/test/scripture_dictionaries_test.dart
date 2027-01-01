import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info(String id, String language) => PackInfo(
  id: id,
  title: id,
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'test',
  source: 'test',
  references: 'lexicon',
);

void main() {
  test('HebrewStrong preserves ids, Strong links, language and glosses', () {
    final result = importHebrewStrong(
      '''<lexicon xmlns="http://openscriptures.github.com/morphhb/namespace">
      <entry id="H1"><w pos="n-m" pron="awb" xlit="ʼâb" xml:lang="heb">אָב</w>
      <meaning><def>father</def>, ancestor</meaning><usage>father</usage></entry>
      <entry id="H2"><w pos="n-m" xlit="ʼab" xml:lang="arc">אַב</w>
      <source>corresponding to <w src="H1">1</w><note>editorial</note></source>
      <usage>father.</usage></entry>
      </lexicon>''',
      _info('hebrew-strong', 'hbo'),
    );
    final pack = Pack.open(result.pack.build());
    expect(List.generate(pack.passageCount, (i) => pack.refs[i]), ['H0001', 'H0002']);
    expect(pack.layer('strong')!.value(pack.start(0)), 'H0001');
    expect(pack.layer('gloss')!.value(pack.start(0)), 'father');
    expect(pack.layer('source-lang')!.value(pack.start(1)), 'arc');
    expect(pack.layer('strong-links')!.value(pack.start(1)), 'H0001');
    expect(pack.layer('editorial-note')!.value(pack.start(1)), 'editorial');
  });

  test('Abbott-Smith keeps nested senses, Strong ranges and OSIS refs', () {
    final result = importAbbottSmith(
      '''<TEI xmlns="http://www.crosswire.org/2013/TEIOSIS/namespace"><text>
      <body><div>
        <entry n="ἅγιος|G40|G39">
          <note type="occurrencesNT">2</note>
          <form><orth>ἅγιος</orth>, -α, -ον</form>
          <sense n="I.">Basic meaning
            <sense n="1."><gloss>holy</gloss>:
            <ref osisRef="John.1.1">Jo 1:1</ref>, <ref osisRef="Luke.2.3">Lk 2:3</ref>.</sense>
          </sense>
        </entry>
      </div></body><back><entry><form>appendix</form></entry></back>
      </text></TEI>''',
      _info('abbott-smith', 'grc'),
    );
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 1);
    expect(pack.refs[0], 'G0040');
    expect(pack.layer('strong')!.value(0), 'G0040 G0039');
    expect(pack.layer('lemma')!.value(0), 'ἅγιος');
    expect(pack.layer('occurrencesNT')!.value(0), '2');
    expect(pack.layer('gloss')!.value(0), 'holy');
    expect(pack.layer('sensePath')!.value(3), 'I. 1.');
    expect(readPlaces(pack.layer(placesLayer)!.value(3)).length, 2);
  });

  test('Thayer JSONL keeps Strong numbers, provisional ids and review state', () {
    final source = [
      jsonEncode({
        'id': 'G2532',
        'strongs': 'G2532',
        'lemma': 'καί',
        'transliteration': 'kaí',
        'grammar': 'conj.',
        'text': 'and, even, also',
        'paragraphs': ['and, even, also', 'a second paragraph'],
        'source': {
          'print_pages': ['315'],
        },
        'extraction': {'review_status': 'needs_review'},
      }),
      jsonEncode({
        'id': 'T0001',
        'strongs': null,
        'lemma': 'Α, α, ἄλφα',
        'text': 'alpha',
        'paragraphs': ['alpha'],
      }),
      jsonEncode({
        'id': 'G2532',
        'strongs': null,
        'lemma': 'καί',
        'text': 'and a second paragraph',
        'paragraphs': ['and a second paragraph'],
        'source': {
          'print_pages': ['316'],
        },
        'extraction': {'review_status': 'needs_review'},
      }),
    ].join('\n');
    final result = importThayerJsonl(source, _info('thayer-grc', 'grc'));
    final pack = Pack.open(result.pack.build());
    expect(List.generate(pack.passageCount, (i) => pack.refs[i]), ['G2532', 'T0001']);
    expect(pack.layer('strong')!.value(pack.start(0)), 'G2532');
    expect(pack.layer('lemma')!.value(pack.start(0)), 'καί');
    expect(pack.layer('review')!.value(pack.start(0)), 'needs_review');
    expect(pack.layer('source-page')!.value(pack.start(0)), '315, 316');
    expect(pack.passageText(0), contains('and, even, also'));
    expect(pack.passageText(0), contains('a second paragraph'));
    expect(pack.layer('strong')?.value(pack.start(1)), isEmpty);
  });

  test('Elyot preserves historical spelling and the addition division', () {
    final result = importElyot('''<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
      <div type="dictionary"><head>A.</head><list>
        <item><label>Abatis,</label> two wordes made of <hi>a</hi>, and a ca<g ref="char:EOLhyphen"/>ſe.</item>
      </list></div>
      <div type="addition"><head>THE ADDICION</head><list>
        <item><label>Additio,</label> a putting to.</item>
      </list></div></body></text></TEI>''', _info('elyot-1538', 'la'));
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 2);
    expect(pack.layer('lemma')!.value(pack.start(0)), 'Abatis');
    expect(pack.passageText(0), contains('Abatis, two wordes made of a, and a caſe.'));
    expect(pack.layer('section')!.value(pack.start(1)), 'addition');
  });

  test('Ramminger NLW keeps ordered senses, citations and attestations', () {
    final source = [
      jsonEncode({
        'id': 'l_93133',
        'headword': 'cathedrarius',
        'senses': [
          {
            'definition': 'Lehrer an einer Universität',
            'label': '',
            'citations': ['PETRARCA'],
            'attestations': ['ep 1 cathedrarius philosophus'],
          },
          {
            'definition': 'adi.',
            'label': 'adi.',
            'citations': <String>[],
            'attestations': <String>[],
          },
        ],
      }),
    ].join('\n');
    final result = importRammingerJsonl(source, _info('ramminger-nlw', 'la'));
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 1);
    expect(pack.refs[0], 'l_93133');
    expect(pack.layer('lemma')!.value(0), 'cathedrarius');
    expect(pack.layer('gloss')!.value(0), 'Lehrer an einer Universität');
    expect(pack.passageText(0), contains('[PETRARCA]'));
    expect(pack.passageText(0), contains('cathedrarius philosophus'));
  });

  test('Autenrieth keeps Homeric headwords, glosses and citations', () {
    final result = importAutenrieth('''<TEI.2><text><body><div1>
      <entryFree key="μῆνις"><orth>μῆνις</orth>: <gloss>wrath</gloss>,
      <bibl n="Hom. Il. 1.1">Il. 1.1</bibl>.</entryFree>
      </div1></body></text></TEI.2>''', _info('autenrieth', 'grc'));
    final pack = Pack.open(result.pack.build());
    expect(pack.passageCount, 1);
    expect(pack.layer('lemma')!.value(0), 'μῆνις');
    expect(pack.layer('gloss')!.value(0), 'wrath');
    expect(pack.passageText(0), contains('Il. 1.1'));
  });

  final root = Platform.environment['FOLIO_LEXICON_SOURCES'];
  for (final (id, count, article, word) in [
    ('hebrew-strong', 8674, 'H0001', 'אָב'),
    ('abbott-smith', 5896, 'G3056', 'λόγος'),
    ('thayer-grc', 5927, 'G3056', 'λόγος'),
    ('elyot-1538', 26338, 'Abatis', 'Abatis'),
    ('ramminger-nlw', 21396, 'l_93133', 'cathedrarius'),
    ('autenrieth', 9824, 'ἀάατος', 'ἀάατος'),
    ('sophocles', 46916, 'A', 'A'),
  ]) {
    test('$id full mirrored source verifies and builds $count articles', () async {
      final entry = catalogue.firstWhere((e) => e.info().id == id);
      final pack = await entry.build((uri, {range}) async {
        final segments = uri.pathSegments;
        final at = segments.indexOf('lexicons');
        final path = '$root/${segments.skip(at).join('/')}';
        return Uint8List.fromList(await File(path).readAsBytes());
      });
      final opened = Pack.open(pack.pack.build());
      expect(opened.passageCount, count);
      final found = opened.find(article);
      expect(found, isNotEmpty);
      expect(opened.layer('lemma')!.value(opened.start(found.single)), word);
      if (id == 'thayer-grc') {
        final g792 = opened.find('G792').single;
        expect(opened.layer('source-page')!.value(opened.start(g792)), '81, 82');
        expect(opened.passageText(g792), contains('down]; a star'));
      }
    }, skip: root == null ? 'Set FOLIO_LEXICON_SOURCES to the staged mirror root' : false);
  }
}
