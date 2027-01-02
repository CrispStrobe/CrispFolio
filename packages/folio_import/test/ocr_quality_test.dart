import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

String row({
  required String id,
  required String place,
  String description = '',
  String edition = 'Edition',
  String credit = 'Credit',
  String licence = 'LicenseRef-Public-Domain',
}) => [
  id,
  'de',
  '100',
  'Author',
  'Title',
  edition,
  place,
  licence,
  credit,
  'plain',
  '',
  '',
  '',
  description,
  'https://example.org',
].join('\t');

void main() {
  test('poor OCR is inferred from scan path and quality metadata', () {
    final raw = Work(
      row(
        id: 'dataset-etext.abc',
        place:
            'authors/friedrich-schleiermacher/works/dialektik-1839/'
            'schleiermacher-ocr/de-ocr.txt|rev|sha',
        description: 'OCR (Internet Archive scan; not proofread; Fraktur OCR errors remain)',
      ),
    );
    expect(raw.poorOcr, isTrue);
    final ia = Work(
      row(
        id: 'christian-theology.ia-abc',
        place: 'authors/a/works/w/internet-archive/en-ia.txt',
        description: 'plain text OCR (Internet Archive djvu.txt; transcription errors possible)',
      ),
    );
    expect(ia.poorOcr, isTrue);
    final bkv = Work(
      row(
        id: 'bkv.abc',
        place: 'authors/a/works/w/bkv/de.txt',
        description: 'digital transcription (BKV; not proofread)',
      ),
    );
    expect(bkv.poorOcr, isFalse);
    final pg = Work(
      row(
        id: 'christian-theology.pg123',
        place: 'authors/a/works/w/project-gutenberg/en-pg123.txt',
        description: 'plain text (Project Gutenberg; transcription errors possible)',
      ),
    );
    expect(pg.poorOcr, isFalse);
  });

  test('remaining unproofread OCR collections are marked poor', () {
    for (final collection in const [
      'csel',
      'early-writings',
      'first1k',
      'german-fathers-scans',
      'historical-arabic-judaica',
      'otzar-dicta',
      'patrologia-graeca',
      'patrologia-graeca-migne',
      'patrologia-graeca-works',
      'patrologia-latina',
      'patrologia-latina-migne',
    ]) {
      final work = Work(
        row(id: '$collection.example', place: 'pack:example'),
        collection: collection,
      );
      expect(work.poorOcr, isTrue, reason: collection);
    }

    final bonaventure = Work(
      row(id: 'bonaventure.la-quaracchi-t1a', place: 'pack:doctorisseraphic11bona'),
      collection: 'bonaventure',
    );
    expect(bonaventure.poorOcr, isTrue);
    final scta = Work(
      row(id: 'bonaventure.sentences-scta', place: 'pack:example'),
      collection: 'bonaventure',
    );
    expect(scta.poorOcr, isFalse);

    final cusanus = Work(
      row(id: 'public-domain.cusanus-opera-1514', place: 'pack:example'),
      collection: 'public-domain',
    );
    expect(cusanus.poorOcr, isTrue);
    final bkv = Work(
      row(id: 'public-domain.bkv-ambrose', place: 'authors/a/works/w/bkv/de.txt'),
      collection: 'public-domain',
    );
    expect(bkv.poorOcr, isFalse);

    final schleiermacher = Work(
      row(id: 'tlg0059.tlg001.schleiermacher-deu', place: 'pack:platonswerke11plat'),
      collection: 'plato',
    );
    expect(schleiermacher.poorOcr, isTrue);
    final burnet = Work(
      row(id: 'tlg0059.tlg001.plato-grc', place: 'authors/plato/works/euthyphro/grc.json'),
      collection: 'plato',
    );
    expect(burnet.poorOcr, isFalse);

    final multilingualEdition = Work(
      row(id: 'ldlt.calpurnius-siculus', place: 'pack:example', credit: 'LDLT'),
      collection: 'editions',
    );
    expect(multilingualEdition.poorOcr, isFalse);
    final machineEdition = Work(
      row(id: 'ogl.commentaria-01', place: 'pack:example', credit: ''),
      collection: 'editions',
    );
    expect(machineEdition.poorOcr, isTrue);
  });

  test('explicit OCR quality labels and paths are marked poor', () {
    final sefariaOcr = Work(
      row(
        id: 'otzar-etext-a.x',
        place: 'authors/a/works/w/he-json.json',
        description:
            'Edition as supplied; no independent proofreading or completeness claim. '
            'Quality: ocr; niqqud: source-supplied',
      ),
    );
    expect(sefariaOcr.poorOcr, isTrue);
    final sefariaTranscription = Work(
      row(
        id: 'otzar-etext-a.y',
        place: 'authors/a/works/w/he-json.json',
        description:
            'Edition as supplied; no independent proofreading or completeness claim. '
            'Quality: transcription; niqqud: source',
      ),
    );
    expect(sefariaTranscription.poorOcr, isFalse);

    final adFontes = Work(
      row(
        id: 'speculative-philosophy-a.averroes',
        place: 'authors/averroes/works/poetics/ad-fontes/la-source-text.txt',
        description:
            'Public-domain historical Latin text extracted from Ad Fontes Library; '
            'OCR not proofread.',
      ),
    );
    expect(adFontes.poorOcr, isTrue);
    final adFontesPath = Work(
      row(
        id: 'speculative-philosophy-a.aquinas',
        place: 'authors/aquinas/works/scg/internet-archive-scg/en-ocr.txt|rev|sha',
      ),
    );
    expect(adFontesPath.poorOcr, isTrue);

    final persianOcr = Work(
      row(
        id: 'persian-en.hafez-divan-clarke-ocr-1',
        place: 'authors/hafez/works/divan/ia-divan/en-ocr.txt|rev|sha',
        description: 'Uncorrected independent print OCR; no Persian passage alignment.',
      ),
    );
    expect(persianOcr.poorOcr, isTrue);

    final textorUncollated = Work(
      row(
        id: 'medieval-tei-research.textor-x',
        place: 'authors/x/works/textor-x',
        edition: 'CESURA Textor · uncollated OCR, provisional',
        description: 'Provider-labelled OCR reading track.',
      ),
    );
    expect(textorUncollated.poorOcr, isTrue);
    final textorAnnotated = Work(
      row(
        id: 'medieval-tei-research.textor-z',
        place: 'authors/x/works/textor-z',
        edition: 'CESURA Textor · annotated openMGH reading',
        description: 'Source warns of AI-assisted analyses and possible OCR errors.',
      ),
    );
    expect(textorAnnotated.poorOcr, isTrue);

    final textorProofread = Work(
      row(
        id: 'medieval-tei-research.textor-y',
        place: 'authors/x/works/textor-y',
        edition: 'CESURA Textor · source-proofread historical print',
        description: 'Source-proofread historical print, independently checked.',
      ),
    );
    expect(textorProofread.poorOcr, isFalse);

    final correctedVetera = Work(
      row(
        id: 'vetera-library-b.aristotelis-grc',
        place: 'authors/aristotle/works/x/vetera-novis/grc-tei.xml',
        credit:
            'Greek text from OpenGreekAndLatin First1KGreek; OCR errors corrected by Vetera Novis.',
      ),
    );
    expect(correctedVetera.poorOcr, isFalse);
  });

  test('poor OCR editions carry a visible metadata note', () {
    final raw = Work(
      row(
        id: 'dataset-etext.abc',
        place: 'authors/a/works/w/internet-archive/en-ia.txt',
        description: 'plain text OCR (Internet Archive djvu.txt; transcription errors possible)',
      ),
    );
    final c = Collection(
      id: 'dataset-etext',
      title: 'Additional dataset e-texts',
      about: 'x',
      licence: 'LicenseRef-Public-Domain',
      credit: 'x',
      source: 'x',
      build: (info, work, fetch) => throw UnimplementedError(),
    );
    final info = c.entry(raw).info();
    expect(info.notes, contains(poorOcrNote));
    expect(isPoorOcrInfo(info), isTrue);
  });
}
