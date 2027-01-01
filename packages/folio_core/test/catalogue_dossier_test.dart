import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('CAT-04 separates verified external source IDs from pack ID and preserves calendar', () {
    final info = PackInfo(
      id: 'farabi-ara-ar-1890',
      author: 'al-Fārābī',
      title: 'Arāʾ ahl al-madīna al-fāḍila',
      language: 'ar',
      edition: 'Leiden: Brill, 1310 AH, 2nd ed., ed. Friedrich Dieterici',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: 'Friedrich Dieterici (1895)',
      source:
          'https://archive.org/details/alfarabisabhand00dietgoog (0339Farabi.AraAhlMadina.Shamela001)',
      revision: 'hf-2026-12-31',
      notes: const ['Provisional OCR text from 1895 print scan'],
    );
    final builder = PackBuilder(info)
      ..passage('1.1')
      ..token('الموجود', after: ' ', layers: {'lemma': 'موجود', 'root': 'وجد'})
      ..token('الأول', after: ' ', layers: {'lemma': 'أول', 'root': 'أول'})
      ..token('هو', after: ' ', layers: {'lemma': 'هو'})
      ..token('السبب', after: '.', layers: {'lemma': 'سبب', 'root': 'سبب'});
    builder.annotations.add(Annotation('page', 0, 2, {'vol': '1', 'n': '14'}));
    builder.annotations.add(Annotation('page', 2, 4, {'vol': '1', 'n': '15'}));
    final pack = Pack.open(builder.build());

    final dossier = buildEditionDossier(info, pack: pack)!;
    expect(dossier.packId, 'farabi-ara-ar-1890');
    expect(dossier.hasVerifiedExternalSourceId, isTrue);
    expect(dossier.verifiedSourceIds.map((s) => s.scheme), containsAll(['ia', 'openiti']));
    expect(dossier.verifiedSourceIds.any((s) => s.value == dossier.packId), isFalse);
    expect(dossier.sourceRelease, 'hf-2026-12-31');

    // Imprint preserves original Hijri calendar verbatim without silent conversion.
    expect(dossier.imprint.place, 'Leiden');
    expect(dossier.imprint.publisher, 'Brill');
    expect(dossier.imprint.publicationDate, '1310 AH');
    expect(dossier.imprint.publicationCalendar, 'AH');
    expect(dossier.imprint.editionNumber, '2nd ed.');
    expect(dossier.imprint.editors, contains('Friedrich Dieterici'));
    expect(dossier.imprint.uncertaintyNotes, isNotEmpty);

    // Measured counts and deep links.
    expect(dossier.metrics.installed, isTrue);
    expect(dossier.metrics.tokenCount, 4);
    expect(dossier.metrics.passageCount, 1);
    expect(dossier.metrics.printedPageCount, 2);
    expect(dossier.metrics.indexedPageCount, 2);
    expect(dossier.metrics.pageEvidenceKind, CitationLocationKind.editionPrintPage);
    expect(dossier.metrics.layers, containsAll(['lemma', 'root']));
    expect(dossier.metrics.qualityFlags, contains('Provisional OCR text from 1895 print scan'));
    expect(dossier.deepLink, '/read/farabi-ara-ar-1890');
    expect(dossier.firstPassageDeepLink, '/read/farabi-ara-ar-1890/1.1');
  });

  test('CAT-04 counts facsimile canvases and reviewed print folios independently', () {
    final info = PackInfo(
      id: 'dux-test-copy',
      author: 'Maimonides',
      title: 'Dux neutrorum',
      language: 'la',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: 'Test',
      source: 'local',
    );
    final builder = PackBuilder(info)
      ..passage('14r.1')
      ..token('Scias')
      ..passage('14v.1')
      ..token('quod');
    builder.annotations.add(
      Annotation('page', 0, 1, {
        'n': '14r',
        'scan': '22',
        'canvas': 'https://example.org/canvas/22',
      }),
    );
    final manuscript = Pack.open(builder.build());
    final localInfo = PackInfo.fromJson({...info.toJson(), 'licence': 'LicenseRef-Unknown'});
    expect(buildEditionDossier(localInfo, pack: manuscript), isNull);
    expect(buildEditionDossier(localInfo, includeLocalPack: true), isNull);
    expect(
      buildEditionDossier(localInfo, pack: manuscript, includeLocalPack: true, forStore: true),
      isNull,
    );
    final manuscriptDossier = buildEditionDossier(
      localInfo,
      pack: manuscript,
      includeLocalPack: true,
    )!;
    expect(manuscriptDossier.licence, 'LicenseRef-Unknown');
    expect(manuscriptDossier.metrics.indexedPageCount, 1);
    expect(manuscriptDossier.metrics.printedPageCount, isNull);
    expect(manuscriptDossier.metrics.pageEvidenceKind, CitationLocationKind.scanImage);

    builder.annotations.add(
      Annotation('page', 1, 2, {
        'n': '14v',
        'scan': '23',
        'canvas': 'https://example.org/canvas/23',
        'printed_folio': 'XIVv',
      }),
    );
    final print = Pack.open(builder.build());
    final printDossier = buildEditionDossier(info, pack: print)!;
    expect(printDossier.metrics.indexedPageCount, 2);
    expect(printDossier.metrics.printedPageCount, 1);
    expect(printDossier.metrics.pageEvidenceKind, CitationLocationKind.editionPrintPage);
    expect(EditionCitation.passages(print, 1, 1).pageEvidence.labels, ['XIVv']);
  });

  test(
    'CAT-04 leaves uninstalled counts null, flags unverified sources and translator uncertainty',
    () {
      final info = PackInfo(
        id: 'local-edition-only',
        author: 'Aristotle',
        title: 'Metaphysics',
        language: 'en',
        translator: 'W. D. Ross (attributed)',
        edition: 'n.d.?',
        licence: Licence.parse('CC-BY-4.0'),
        attribution: 'Local transcription',
        source: 'private working copy',
      );
      final dossier = buildEditionDossier(info)!;
      expect(dossier.hasVerifiedExternalSourceId, isFalse);
      expect(dossier.verifiedSourceIds, isEmpty);
      expect(dossier.metrics.installed, isFalse);
      expect(dossier.metrics.tokenCount, isNull);
      expect(dossier.metrics.passageCount, isNull);
      expect(dossier.metrics.printedPageCount, isNull);
      expect(dossier.metrics.indexedPageCount, isNull);
      expect(dossier.imprint.translatorUncertain, isTrue);
      expect(dossier.imprint.uncertaintyNotes, isNotEmpty);
      expect(dossier.isTranslation, isTrue);
      expect(dossier.firstPassageDeepLink, isNull);
    },
  );

  test(
    'CAT-04 aggregates author works without double-counting translations or excerpts and enforces forStore',
    () {
      final orig = PackInfo(
        id: 'aristotle-metaph-grc',
        author: 'Aristotle',
        title: 'Metaphysics',
        language: 'grc',
        licence: Licence.parse('CC-BY-4.0'),
        attribution: 'Perseus',
        source: 'urn:cts:greekLit:tlg0086.tlg025.perseus-grc2',
      );
      final trEn = PackInfo(
        id: 'aristotle-metaph-en',
        author: 'Aristotle',
        title: 'Metaphysics',
        language: 'en',
        translator: 'W. D. Ross',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'Ross 1924',
        source: 'https://archive.org/details/aristotlesmetaph00aris',
      );
      final trDe = PackInfo(
        id: 'aristotle-metaph-de',
        author: 'Aristotle',
        title: 'Metaphysik',
        language: 'de',
        translator: 'Hermann Bonitz',
        licence: Licence.parse('LicenseRef-Public-Domain'),
        attribution: 'Bonitz 1890',
        source: 'https://de.wikisource.org/wiki/Metaphysik_(Aristoteles)',
      );
      final excerpt = PackInfo(
        id: 'aristotle-metaph-excerpt',
        author: 'Aristotle',
        title: 'Metaphysics (Excerpts)',
        language: 'grc',
        licence: Licence.parse('CC-BY-NC-SA-4.0'),
        attribution: 'Tier B sample',
        source: 'urn:cts:greekLit:tlg0086.tlg025.sample',
        notes: const ['Selection from Book Alpha only'],
      );

      final origPack = Pack.open(
        (PackBuilder(orig)
              ..passage('1.1')
              ..token('πάντες', after: ' ')
              ..token('ἄνθρωποι', after: '.'))
            .build(),
      );

      final full = buildAuthorDossier(
        authorName: 'Aristotle',
        editions: [orig, trEn, trDe, excerpt],
        installedPacks: {orig.id: origPack},
        regions: const [AuthorRegionClaim(region: 'Stagira / Athens', provenance: 'SEP Aristotle')],
        forStore: false,
      );
      expect(full.authorId, 'author:aristotle');
      expect(full.authorAmbiguous, isFalse);
      expect(full.lifeDates, isNotEmpty);
      expect(full.regions.single.region, 'Stagira / Athens');
      expect(full.aggregation.totalEditionCount, 4);
      expect(full.aggregation.originalEditionCount, 1);
      expect(full.aggregation.translationEditionCount, 2);
      expect(full.aggregation.excerptEditionCount, 1);
      expect(full.aggregation.installedEditionCount, 1);
      expect(full.aggregation.uninstalledEditionCount, 3);
      expect(full.aggregation.measuredTokenCount, 2);
      expect(full.aggregation.tokenCountPartial, isTrue);

      // Store build strictly strips Tier B CC BY-NC-SA excerpt.
      final store = buildAuthorDossier(
        authorName: 'Aristotle',
        editions: [orig, trEn, trDe, excerpt],
        installedPacks: {orig.id: origPack},
        forStore: true,
      );
      expect(store.aggregation.totalEditionCount, 3);
      expect(store.aggregation.distinctWorkCount, 1);
      expect(store.editions.map((e) => e.packId), isNot(contains(excerpt.id)));
    },
  );

  test('CAT-04 isolates ambiguous bare short author names without fabricating life dates', () {
    final info = PackInfo(
      id: 'ambig-ibn-ezra',
      author: 'Ibn Ezra',
      title: 'Sefer',
      language: 'he',
      licence: Licence.parse('LicenseRef-Public-Domain'),
      attribution: 'Anonymous',
      source: 'local',
    );
    final dossier = buildAuthorDossier(authorName: 'Ibn Ezra', editions: [info]);
    expect(dossier.authorAmbiguous, isTrue);
    expect(dossier.lifeDates, isEmpty);
    expect(dossier.canonicalName, isNull);
  });
}
