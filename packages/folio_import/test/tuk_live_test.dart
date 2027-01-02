import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

Future<String> _fetchText(String url) async {
  final client = HttpClient()..userAgent = 'CrispFolio-LiveTest/1.0';
  try {
    final req = await client.getUrl(Uri.parse(url));
    final res = await req.close();
    if (res.statusCode != 200) {
      throw HttpException('HTTP ${res.statusCode} for $url');
    }
    return await res.transform(utf8.decoder).join();
  } finally {
    client.close(force: true);
  }
}

void main() {
  if (Platform.environment['FOLIO_LIVE'] != '1') {
    test('external source verification', () {}, skip: 'Set FOLIO_LIVE=1');
    return;
  }
  test('live: parses real Corpus Coranicum TUK intertext-00005.xml & intertext-00020.xml', () async {
    final xml5 = await _fetchText(
      'https://raw.githubusercontent.com/telota/corpus-coranicum-tei/main/data/quran_intertexts/intertext-00005.xml',
    );
    expect(isCorpusCoranicumTukTei(xml5), isTrue);
    final e5 = parseCorpusCoranicumTukTei(xml5);
    expect(e5.tukId, equals('5'));
    expect(e5.title, contains('Jesaja'));
    expect(e5.language, equals('hbo'));
    expect(e5.terminusAnteQuem, lessThan(0));
    expect(e5.quranRefs, contains('90:5-7'));
    expect(e5.transcription, contains('קְרָא'));
    expect(e5.translations['de'], contains('Rufe aus voller Kehle'));

    final xml20 = await _fetchText(
      'https://raw.githubusercontent.com/telota/corpus-coranicum-tei/main/data/quran_intertexts/intertext-00020.xml',
    );
    final e20 = parseCorpusCoranicumTukTei(xml20);
    expect(e20.tukId, equals('20'));
    expect(e20.summary, contains('Tötung'));
    expect(e20.quranRefs, containsAll(['7:127', '40:25']));

    // Verify Layer 4 graph merge & zero critical anachronisms
    final g = canonicalCrossTraditionGraph
        .merge(e5.toIntertextGraph())
        .merge(e20.toIntertextGraph());
    expect(g.nodes.containsKey('tuk:5'), isTrue);
    expect(g.auditGuardrails().where((f) => f.severity == GuardrailSeverity.critical), isEmpty);
  });

  test(
    'live: imports real Oxford-BYU Digital Syriac Corpus TEI (CC BY 4.0) & aligns Syriac cognates',
    () async {
      final syrXml = await _fetchText(
        'https://raw.githubusercontent.com/srophe/syriac-corpus/master/data/tei/1.xml',
      );
      expect(isSyriacaTei(syrXml), isTrue);
      final meta = extractSyriacaMetadata(syrXml);
      expect(meta['workUri'], equals('http://syriaca.org/work/8503'));
      expect(meta['author'], equals('Aphrahat'));

      final pack = Pack.open(
        importSyriacaTei(
          syrXml,
          PackInfo(
            id: 'aphrahat-demo-1',
            title: 'Aphrahat Demonstration 1',
            language: 'syr',
            licence: Licence.parse('CC-BY-4.0'),
            attribution: 'Oxford–BYU Digital Syriac Corpus (CC BY 4.0)',
            source: 'https://github.com/srophe/syriac-corpus',
            references: 'plain',
          ),
        ).pack.build(),
      );
      expect(pack.passageCount, greaterThan(10));

      // Align real Syriac text from Aphrahat against Arabic liturgical vocabulary!
      final sampleSyriac = [for (var i = 0; i < 5; i++) pack.passageText(i)].join(' ');
      final cog = alignSemiticCognates(
        'الصَّلَاةُ وَالسَّلَامُ وَالْمَلَكُوتُ وَالْقُدُّوسُ وَالنَّبِيُّ',
        SemiticLanguage.arabic,
        sampleSyriac,
        SemiticLanguage.syriac,
      );
      expect(cog.matches, isNotEmpty);
    },
  );
}
