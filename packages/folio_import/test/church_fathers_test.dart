import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

const _tei =
    '<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><title>Confessions</title></teiHeader>'
    '<text xml:lang="eng"><body><div type="translation" xml:lang="eng">'
    '<div type="textpart" subtype="book" n="1">'
    '<head>Book I<note n="1" place="foot">Written in 397.</note></head>'
    '<div type="textpart" subtype="chapter" n="1"><head>Chapter I. He Praises God</head>'
    '<div type="textpart" subtype="section" n="1"><p>Great art Thou, O Lord.</p></div></div>'
    '<div type="textpart" subtype="chapter" n="2"><head/>'
    '<div type="textpart" subtype="section" n="2"><p>And how shall I call</p><p>upon my God?</p></div>'
    '</div></div></div></body></text></TEI>';

ImportResult _import({required bool above}) => importTei(
  _tei,
  PackInfo(
    id: 'fathers.x',
    title: 'Confessions',
    language: 'en',
    licence: Licence.parse('LicenseRef-Public-Domain'),
    attribution: '',
    source: '',
  ),
  cited: true,
  headingsAbove: above,
);

void main() {
  test('Headings of a translation stand above its text and take no place', () {
    final pack = Pack.open(_import(above: true).pack.build());
    expect(
      [for (var i = 0; i < pack.passageCount; i++) pack.refs[i]],
      ['1.1.1', '1.2.2'],
      reason: 'the places of the Latin',
    );
    expect(pack.passageText(0).trim(), 'Great art Thou, O Lord.');
    expect(pack.passageText(1), contains('upon my God?'));
    final first = pack.annotationsOf(0);
    expect(
      [
        for (final a in first)
          if (a.type == 'head') a.data['text'],
      ],
      ['Book I', 'Chapter I. He Praises God'],
      reason: 'without the notes in them',
    );
    expect(
      [
        for (final a in first)
          if (a.type == 'note') a.data['text'],
      ],
      ['Written in 397.'],
    );
    expect(pack.annotationsOf(1).where((a) => a.type == 'head'), isEmpty);
  });

  test('Without the option they are read as before', () {
    final pack = Pack.open(_import(above: false).pack.build());
    expect([for (var i = 0; i < pack.passageCount; i++) pack.refs[i]], contains('1.1.1'));
    expect(
      pack.annotationsOf(0).where((a) => a.type == 'head').map((a) => a.data['text']),
      isNot(contains('Chapter I. He Praises God')),
    );
  });

  for (final (collection, file, prefix) in [
    ('church-fathers', 'fathers_works.json', 'fathers.'),
    ('early-writings', 'early_works.json', 'early.'),
    ('wikisource-translations', 'wikisource_works.json', 'wikisource.'),
    ('early-english-books', 'early_english_works.json', 'eebo.'),
    ('wikisource-french', 'wikisource_french_works.json', 'wikisource-fr.'),
    ('wikisource-german', 'wikisource_german_works.json', 'wikisource-de.'),
    ('ganjoor', 'ganjoor_works.json', 'ganjoor.'),
    ('persian-translations', 'persian_translations_works.json', 'persian-'),
    ('german-fathers', 'german_fathers_works.json', 'bkv.'),
    ('german-fathers-scans', 'german_scans_works.json', 'bkv-scan.'),
  ]) {
    test('The list of $collection is that of the catalogue, and its originals are there', () async {
      // CI runs the tests from the root, `dart test` in the package from there.
      final path = 'tool/$file';
      final list = File(path).existsSync() ? File(path) : File('../../$path');
      final listed = (jsonDecode(list.readAsStringSync()) as Map<String, Object?>)['works']!;
      final sources = (listed as List<Object?>).cast<Map<String, Object?>>();
      final works = await worksOf(collections.firstWhere((c) => c.id == collection));
      expect(works.map((w) => w.id), sources.map((w) => w['id']));
      final corpus = corpusOf(await corpusTexts(collections));
      final beside = <String>{
        for (final a in corpus.authors)
          for (final w in a.works)
            if (w.variants.any((t) => !t.id.startsWith(prefix))) ...w.variants.map((t) => t.id),
      };
      final together = {
        for (final a in corpus.authors)
          for (final w in a.works)
            for (final t in w.variants) t.id: {for (final o in w.variants) o.id},
      };
      for (final (i, w) in sources.indexed) {
        expect(works[i].place.split('|').first, endsWith(w['file']! as String));
        final of = w['of'];
        if (of is String && of.startsWith(prefix)) {
          // Two translations of one work in the same collection.
          expect(together[w['id']], contains(of), reason: '${w['id']} stands without $of');
        } else if (of != null) {
          expect(beside, contains(w['id']), reason: '${w['id']} stands alone');
        }
      }
    });
  }
}
