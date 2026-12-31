import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack edition(String language, {bool wroot = false}) {
  final b = PackBuilder(
    PackInfo(
      id: wroot ? 'wroot-bonaventure.bon-test-la' : 'aristotle-test-$language',
      title: 'Work',
      author: 'Author',
      edition: 'Test edition',
      translator: language == 'en' ? 'Translator' : null,
      language: language,
      licence: Licence.parse(wroot ? 'CC-BY-NC-4.0' : 'CC0-1.0'),
      source: wroot ? 'https://bonaventure.wrootpress.com/' : 'https://aristotle.johnhboyer.com/',
      attribution: 'Credit',
      revision: 'immutable',
    ),
  );
  b.passage(wroot ? 'bon-test-1' : '1094a');
  b.token('alpha');
  b.token('beta');
  b.token('gamma');
  b.annotations.addAll([
    Annotation('milestone', 0, 0, {'unit': 'line', 'n': '1094a1', 'placement': 'source'}),
    Annotation('milestone', 1, 1, {'unit': 'line', 'n': '1094a5', 'placement': 'aligned'}),
    Annotation('milestone', 2, 2, {'unit': 'line', 'n': '1094a10'}),
    Annotation('page', 1, 1, {'n': '12'}),
  ]);
  b.passage(wroot ? 'bon-test-2' : '1094b');
  b.token('delta');
  return Pack.open(b.build());
}

void main() {
  test('exports source, licence, translator, and marker placement evidence', () {
    final e = EditionCitation.passages(edition('en'), 0, 1);
    expect(e.reference, contains('1094a–1094b'));
    expect(e.reference, contains('attested line markers: 1094a1'));
    expect(e.reference, isNot(contains('1094a10')));
    expect(e.reference, contains('other line placements approximate'));
    expect(e.reference, contains('trans. Translator'));
    expect(e.quotation, contains('immutable'));
    expect(e.quotation, contains('CC0-1.0; Credit'));
    expect(e.toJson()['endRef'], '1094b');
    expect(e.marks.where((m) => m.evidence == 'approximate'), hasLength(1));
    expect(e.marks.where((m) => m.evidence == 'aligned'), hasLength(1));
  });

  test('does not present a Wroot page marker as a Bekker line or certified edition', () {
    final e = EditionCitation.passages(edition('la', wroot: true), 0, 0);
    expect(e.reference, contains('bon-test-1'));
    expect(e.reference, contains('page markers: 12'));
    expect(e.reference, contains('working draft'));
    expect(e.reference, isNot(contains('Bekker')));
    expect(e.quotation, contains('CC-BY-NC-4.0'));
    expect(e.marks, hasLength(1));
    expect(() => EditionCitation.passages(edition('en'), 1, 0), throwsRangeError);
  });

  group('CAT-05: Chicago/MLA styles and explicit page evidence', () {
    test('formats Chicago & MLA styles with non-numeric volume/folio print labels and scripts', () {
      final b = PackBuilder(
        PackInfo(
          id: 'ibn-sina-shifa-ar',
          title: 'The Healing: Metaphysics',
          author: 'Ibn Sina',
          edition: 'Cairo: al-Matba‘a al-Amiriyya, 1960',
          translator: 'Michael E. Marmura',
          language: 'ar',
          licence: Licence.parse('CC-BY-4.0'),
          source: 'https://huggingface.co/datasets/cstr/crispfolio-sources',
          attribution: 'Cairo 1960 contributors',
          revision: 'rev-abc123',
          references: 'chapters',
        ),
      );
      b.passage('1.5');
      b.token('الموجود');
      b.annotations.add(Annotation('page', 0, 0, {'vol': 'II', 'n': 'fol. 32v'}));

      final c = EditionCitation.passages(Pack.open(b.build()), 0, 0);
      expect(c.pageEvidence.kind, CitationLocationKind.editionPrintPage);
      expect(c.pageEvidence.verifiedPrintPagination, isTrue);
      expect(c.pageEvidence.omissionReason, isNull);
      expect(c.pageEvidence.labels, ['vol. II, fol. 32v']);

      // Supplied native script & transliteration appear when provided, omitted by default.
      final chicagoNote = c.format(
        CitationStyle.chicagoNote,
        nativeTitle: 'الشفا: الإلهيات',
        transliteratedTitle: 'al-Shifāʾ: al-Ilāhiyyāt',
      );
      expect(
        chicagoNote,
        contains(
          'Ibn Sina, The Healing: Metaphysics الشفا: الإلهيات [al-Shifāʾ: al-Ilāhiyyāt], '
          'trans. Michael E. Marmura, Cairo: al-Matba‘a al-Amiriyya, 1960, '
          '1.5 (vol. II, fol. 32v), CrispFolio edition ibn-sina-shifa-ar',
        ),
      );
      expect(chicagoNote, contains('rev. rev-abc123'));
      expect(c.chicagoNote, isNot(contains('الشفا')));

      final chicagoBib = c.chicagoBibliography;
      expect(chicagoBib, startsWith('Ibn Sina. The Healing: Metaphysics.'));
      expect(chicagoBib, contains('Translated by Michael E. Marmura.'));
      expect(chicagoBib, contains('Cairo 1960 contributors.'));
      expect(chicagoBib, contains('CC-BY-4.0.'));

      expect(c.mlaInText, '(Ibn Sina vol. II, fol. 32v)');
      expect(c.mlaWorksCited, contains('CrispFolio, edition ibn-sina-shifa-ar'));
      expect(c.mlaWorksCited, contains('CC-BY-4.0; Cairo 1960 contributors.'));

      final json = c.toJson(nativeTitle: 'الشفا: الإلهيات');
      expect(json['editionId'], 'ibn-sina-shifa-ar');
      expect(json['sourceVersion'], 'rev-abc123');
      expect((json['pageEvidence']! as Map)['verifiedPrintPagination'], isTrue);
      expect(((json['styles']! as Map)['chicagoNote'] as String), contains('الشفا: الإلهيات'));
    });

    test(
      'distinguishes scanImage, canonicalPassage, and syntheticSegment and explains omissions',
      () {
        // 1. Scan-only manuscript witness (no verified print pagination)
        final scanPack = PackBuilder(
          PackInfo(
            id: 'munich-hebr-32v',
            title: 'Middle Commentary on De interpretatione',
            language: 'he',
            licence: Licence.parse('CC0-1.0'),
            source: 'https://api.digitale-sammlungen.de/iiif/bsb00095513',
            attribution: 'BSB Munich',
            references: 'plain',
          ),
        );
        scanPack.passage('1');
        scanPack.token('באור');
        scanPack.annotations.add(
          Annotation('page', 0, 0, {'n': 'f. 32v', 'canvas': 'bsb00095513/canvas/70'}),
        );
        final scanCite = EditionCitation.passages(Pack.open(scanPack.build()), 0, 0);
        expect(scanCite.pageEvidence.kind, CitationLocationKind.scanImage);
        expect(scanCite.pageEvidence.verifiedPrintPagination, isFalse);
        expect(scanCite.pageEvidence.omissionReason, contains('scan/image'));
        expect(scanCite.chicagoNote, contains('scan f. 32v; unpaged'));
        expect(scanCite.mlaInText, '(Middle Commentary on De interpretatione scan f. 32v)');

        // 2. Canonical biblical passage without print-edition page markers or publisher/year
        final biblePack = PackBuilder(
          PackInfo(
            id: 'wlc-minimal',
            title: 'Westminster Leningrad Codex',
            language: 'he',
            licence: Licence.parse('CC0-1.0'),
            source: 'https://example.org/wlc',
            attribution: 'WLC',
            references: 'bible',
          ),
        );
        biblePack.passage('GEN.1.1');
        biblePack.token('בְּרֵאשִׁית');
        final bibleCite = EditionCitation.passages(Pack.open(biblePack.build()), 0, 0);
        expect(bibleCite.pageEvidence.kind, CitationLocationKind.canonicalPassage);
        expect(bibleCite.pageEvidence.verifiedPrintPagination, isFalse);
        expect(bibleCite.pageEvidence.omissionReason, contains('canonical passage'));
        expect(bibleCite.mlaInText, '(Westminster Leningrad Codex GEN.1.1)');
        // Clean formatting with no author, no publisher/year, no revision
        expect(bibleCite.chicagoBibliography, isNot(contains('..')));
        expect(bibleCite.mlaWorksCited, isNot(contains('..')));

        // 3. Synthetic chunk segmentation without page mapping
        final synthPack = PackBuilder(
          PackInfo(
            id: 'thomas-unpaged',
            title: 'Quaestiones disputatae',
            author: 'Thomas Aquinas',
            language: 'la',
            licence: Licence.parse('CC0-1.0'),
            source: 'https://example.org/qd',
            attribution: 'Open Latin',
            references: 'plain',
          ),
        );
        synthPack.passage('chunk-4');
        synthPack.token('veritas');
        final synthCite = EditionCitation.passages(Pack.open(synthPack.build()), 0, 0);
        expect(synthCite.pageEvidence.kind, CitationLocationKind.syntheticSegment);
        expect(synthCite.pageEvidence.verifiedPrintPagination, isFalse);
        expect(synthCite.pageEvidence.omissionReason, contains('synthetic segmentation'));
        expect(synthCite.chicagoNote, contains('sec. chunk-4'));
        expect(synthCite.mlaInText, '(Aquinas sec. chunk-4)');
        expect(
          synthCite.chicagoBibliography,
          startsWith('Aquinas, Thomas. Quaestiones disputatae.'),
        );
      },
    );
  });
}
