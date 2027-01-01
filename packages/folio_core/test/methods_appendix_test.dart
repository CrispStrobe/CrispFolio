import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String text, {String licence = 'CC0-1.0', List<String> notes = const []}) {
  final info = PackInfo(
    id: id,
    title: 'Title $id',
    language: 'la',
    licence: Licence.parse(licence),
    attribution: 'Test Editor',
    source: 'https://example.org/$id',
    notes: notes,
  );
  final b = PackBuilder(info)..passage('1.1');
  final words = text.split(' ');
  for (var i = 0; i < words.length; i++) {
    b.token(words[i], after: i + 1 == words.length ? '' : ' ');
  }
  return Pack.open(b.build());
}

void main() {
  test('pure-Dart FIPS 180-4 SHA-256 matches NIST test vectors (DH-43)', () {
    expect(sha256Text(''), 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855');
    expect(sha256Text('abc'), 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
    expect(
      sha256Text('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'),
      '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
    );
  });

  test(
    'buildMethodsAppendix produces Zenodo bundle with SHA-256, licences, CFF, and OCR notice (DH-43)',
    () {
      final clean = _pack('la.clean', 'In principio creavit Deus caelum', licence: 'CC-BY-4.0');
      final ocr = _pack(
        'la.ocr',
        'In pryncipio creavit Deus terram',
        licence: 'CC0-1.0',
        notes: const ['Provisional OCR from 1510 print'],
      );
      final appendix = buildMethodsAppendix(
        title: 'Patristic Genesis Study',
        packs: [clean, ocr],
        folioVersion: '0.1.0',
        generatedAt: DateTime.utc(2027, 1, 1, 12),
        script: '\$m = matrix all format=csv',
        recipes: const {'unit': 'lemma'},
        tables: const {'dfm.csv': 'doc_id,tokens,deus\nla.clean,5,1\n'},
        figures: const {'plot.svg': '<svg/>'},
        authors: const ['Jane Scholar'],
        notes: const ['Held-out Latin subcorpus'],
      );

      expect(appendix.licences, ['CC-BY-4.0', 'CC0-1.0']);
      expect(appendix.provisionalOcrShare, closeTo(0.5, 1e-6));
      expect(appendix.packs.first.sha256, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(appendix.packs.first.sha256, canonicalPackSha256(clean));

      final md = appendix.toMarkdown();
      expect(md, contains('# Patristic Genesis Study'));
      expect(md, contains('**OCR sensitivity notice:** 50.0%'));
      expect(md, contains('`CC-BY-4.0`, `CC0-1.0`'));
      expect(md, contains(r'$m = matrix all format=csv'));

      final cff = appendix.toCitationCff();
      expect(cff, contains('cff-version: 1.2.0'));
      expect(cff, contains('name: "Jane Scholar"'));
      expect(cff, contains('date-released: "2027-01-01"'));

      final bundle = appendix.toBundleFiles();
      expect(
        bundle.keys,
        containsAll([
          'METHODS_APPENDIX.md',
          'CITATION.cff',
          'analysis.folio',
          'recipes.json',
          'tables/dfm.csv',
          'figures/plot.svg',
          'manifest.json',
        ]),
      );
      final manifest = jsonDecode(bundle['manifest.json']!) as Map<String, Object?>;
      expect(manifest['schema'], 'crispfolio.methods-appendix.v1');
      expect((manifest['artifacts'] as List).length, 6);
    },
  );
}
