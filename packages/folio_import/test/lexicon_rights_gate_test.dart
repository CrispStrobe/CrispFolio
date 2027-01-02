import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('lexicon catalogue excludes all ND/NoC-NC/held titles and gates Tier B strictly', () {
    final lexicons = [
      for (final entry in catalogue)
        if (entry.info().references == 'lexicon') entry.info(),
    ];
    expect(lexicons, isNotEmpty);

    const excludedIds = {
      'klein',
      'klein-hebrew',
      'steingass-dsal',
      'steingass-comprehensive',
      'dehkhoda-fa',
      'du-cange',
      'du-cange-xml',
      'pape-chaerephon-pta',
      'gaffiot-2016',
      'blaise-christian',
      'blaise-medieval',
      'firminus-verris',
      'souter-later-latin',
      'montepessulanus',
    };

    final byId = <String, PackInfo>{};
    for (final info in lexicons) {
      byId[info.id] = info;
      expect(
        excludedIds.contains(info.id),
        isFalse,
        reason: 'Held/excluded lexicon "${info.id}" must never enter the catalogue.',
      );
      expect(
        info.licence.noDerivatives,
        isFalse,
        reason: 'Lexicon "${info.id}" carries a no-derivatives licence (${info.licence.id}).',
      );
      expect(
        info.licence.corpusTier,
        isNot(CorpusTier.excluded),
        reason: 'Lexicon "${info.id}" has excluded licence tier (${info.licence.id}).',
      );
      expect(
        info.licence.id.toUpperCase(),
        isNot(contains('-ND')),
        reason: 'Lexicon "${info.id}" has ND in licence ID (${info.licence.id}).',
      );
      expect(
        info.source.toLowerCase(),
        isNot(contains('dsal.uchicago.edu/dictionaries/steingass')),
        reason: 'DSAL Steingass (CC BY-NC-ND 2.0) must never be a catalogue source.',
      );
      expect(
        info.source.toLowerCase(),
        isNot(contains('ducange.enc.sorbonne.fr')),
        reason: 'École des chartes Du Cange XML (CC BY-NC-ND 2.0 FR) must stay excluded.',
      );
      if (info.licence.availableInCorpus(forStore: true)) {
        expect(info.licence.corpusTier, CorpusTier.a);
        expect(info.licence.shareAlike, isFalse, reason: '${info.id} is share-alike');
        expect(info.licence.nonCommercial, isFalse, reason: '${info.id} is non-commercial');
        expect(
          info.source.toLowerCase(),
          isNot(contains('api.digitale-sammlungen.de')),
          reason: 'MDZ NoC-NC 1.0 manifests may never enter Tier A store builds.',
        );
      } else {
        expect(info.licence.corpusTier, CorpusTier.b);
        expect(
          info.licence.shareAlike || info.licence.nonCommercial,
          isTrue,
          reason: 'Tier B lexicon "${info.id}" must be share-alike or non-commercial.',
        );
      }
    }

    // RightsStatements NoC-NC 1.0 (e.g. BSB MDZ Google PPP scans) is strictly Tier B.
    final nocNc = Licence.parse('LicenseRef-NoC-NC-1.0');
    expect(nocNc.corpusTier, CorpusTier.b);
    expect(nocNc.nonCommercial, isTrue);
    expect(nocNc.noDerivatives, isFalse);
    expect(nocNc.availableInCorpus(forStore: true), isFalse);
    expect(nocNc.availableInCorpus(forStore: false), isTrue);

    // Verify key Tier B share-alike/NC/GPL lexicons stay excluded from store builds.
    for (final tierBId in const [
      'elementary-lewis',
      'lewis-short',
      'lsj-full',
      'autenrieth',
      'ramminger-nlw',
      'qamus-ilc-pilot',
      'dehkhoda-fa-en',
      'freedict-lat-eng',
      'freedict-lat-deu',
      'freedict-ara-eng',
      'wikt-la',
      'wikt-grc',
      'wikt-he',
      'ubs-greek',
      'ubs-hebrew',
      'sedra-syriac',
      'camena-gesner-1749',
      'camena-nolte-1744',
      'camena-junius-1606',
      'camena-dausque-1677',
      'camena-hackspan-1664',
      'camena-kahl-1612',
      'camena-hofmann-nomenclator-1698',
      'camena-ducange-1710',
      'camena-tixier-1607',
      'camena-weinrich-1677',
      'camena-koenig-1678',
      'camena-manutius-adagia-1603',
      'camena-teissier-1686',
      'camena-alegambe-1643',
      'camena-lycosthenes-1602',
      'camena-pena-lobel-1571',
      'camena-giovio-1596',
      'camena-lycosthenes-parabolae-1602',
      'camena-rossi-1645',
      'camena-lonitzer-1551',
      'camena-cartari-1581',
      'camena-dupuy-1634',
      'camena-pexenfelder-juridica-1704',
      'camena-pexenfelder-de-la-1704',
      'camena-lauterbach-compendium',
      'camena-lotichius-1625',
      'camena-beze-1580',
      'camena-reusner-1719',
      'camena-junius-appendix-1606',
      'camena-kahl-appendix-1612',
      'camena-jonston-1650',
      'camena-sj-privilegia-1615',
      'camena-bartholin-1660',
      'camena-pexenfelder-apparatus-1670',
      'camena-zwinger-1724',
      'vullers-1864-vol2-ocr',
    ]) {
      final info = byId[tierBId];
      expect(info, isNotNull, reason: 'Expected Tier B lexicon "$tierBId" in open catalogue.');
      expect(
        info!.licence.availableInCorpus(forStore: true),
        isFalse,
        reason:
            'Tier B lexicon "$tierBId" (${info.licence.id}) must be excluded from store builds.',
      );
      expect(
        info.licence.availableInCorpus(forStore: false),
        isTrue,
        reason: 'Tier B lexicon "$tierBId" must remain opt-in available in open builds.',
      );
    }

    // Verify core Tier A permissive lexicons remain store-safe.
    for (final tierAId in const [
      'elyot-1538',
      'abbott-smith',
      'hebrew-strong',
      'bdb-unabridged',
      'gesenius-buhl-de',
      'gesenius-buhl-en',
      'fuerst-1867-en',
      'gesenius-hebrew-en',
      'whitaker-la',
      'strongs-greek',
      'thayer-grc',
      'ingerslev-de',
      'doederlein-synonymes',
      'ducange-1736-ocr',
      'forcellini-devit-ocr',
      'steingass-1892-ocr',
      'payne-smith-1903-ocr',
      'smith-hall-1871-ocr',
      'steingass-1884-ocr',
      'kazimirski-1860-ocr',
      'sen-1841-ocr',
      'barb-1886-ocr',
      'wahrmund-1870-ocr',
      'freytag-1837-ocr',
      'wahrmund-1887-ar-de-ocr',
      'zenker-1866-ocr',
      'vullers-1855-ocr',
      'pape-1864-ocr',
      'bretschneider-1840-ocr',
      'steingass-1892-fa-ocr',
      'steingass-1882-en-ar-ocr',
      'georges-1843',
      'radak-shorashim',
      'sefer-hearukh',
      'alexandre-1861-ocr',
      'quicherat-1892-ocr',
    ]) {
      final info = byId[tierAId];
      expect(info, isNotNull, reason: 'Expected Tier A lexicon "$tierAId" in catalogue.');
      expect(
        info!.licence.availableInCorpus(forStore: true),
        isTrue,
        reason: 'Tier A lexicon "$tierAId" (${info.licence.id}) must be store-safe.',
      );
    }
  });
}
