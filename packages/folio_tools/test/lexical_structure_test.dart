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
}
