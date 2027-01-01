import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'CAT-03 shareable filter state round-trips facets, chronology bounds, sort, and grouping',
    () {
      final original = CatalogueFilterState(
        query: 'Metaphysics',
        collectionId: ':catalogue',
        language: 'grc',
        licence: 'tierA',
        sort: 'editionCountDesc',
        groupBy: 'work',
        letter: 'A',
        facets: {
          CatalogueFacetDimension.subject: CatalogueFacetSelection(
            dimension: CatalogueFacetDimension.subject,
            paths: const ['philosophy/metaphysics', 'philosophy/ethics'],
            mode: CatalogueFacetMatch.all,
          ),
          CatalogueFacetDimension.tradition: CatalogueFacetSelection(
            dimension: CatalogueFacetDimension.tradition,
            paths: const ['peripatetic'],
          ),
          CatalogueFacetDimension.region: CatalogueFacetSelection(
            dimension: CatalogueFacetDimension.region,
            coverage: CatalogueFacetCoverage.tagged,
          ),
        },
        dateKind: HistoricalDateKind.death,
        dateFrom: HistoricalYear(400, HistoricalDateEra.bce),
        dateThrough: HistoricalYear(1200, HistoricalDateEra.ce),
        dateOrder: 'oldest',
      );

      final uri = original.toShareUri();
      expect(uri.path, '/catalogue');
      final decoded = CatalogueFilterState.fromUri(uri);
      expect(decoded.query, 'Metaphysics');
      expect(decoded.collectionId, ':catalogue');
      expect(decoded.language, 'grc');
      expect(decoded.licence, 'tierA');
      expect(decoded.sort, 'editionCountDesc');
      expect(decoded.groupBy, 'work');
      expect(decoded.letter, 'A');
      expect(
        decoded.facets[CatalogueFacetDimension.subject]?.paths,
        unorderedEquals(['philosophy/metaphysics', 'philosophy/ethics']),
      );
      expect(decoded.facets[CatalogueFacetDimension.subject]?.mode, CatalogueFacetMatch.all);
      expect(decoded.facets[CatalogueFacetDimension.tradition]?.paths, {'peripatetic'});
      expect(
        decoded.facets[CatalogueFacetDimension.region]?.coverage,
        CatalogueFacetCoverage.tagged,
      );
      expect(decoded.dateKind, HistoricalDateKind.death);
      expect(decoded.dateFrom?.year, 400);
      expect(decoded.dateFrom?.era, HistoricalDateEra.bce);
      expect(decoded.dateThrough?.year, 1200);
      expect(decoded.dateThrough?.era, HistoricalDateEra.ce);
      expect(decoded.dateOrder, 'oldest');
    },
  );

  test('CAT-03 shareable filter state ignores malformed untrusted URI parameters safely', () {
    final decoded = CatalogueFilterState.fromUri(
      Uri.parse('/catalogue?f_subject=INVALID%20PATH!!&df=notayear&group=bogus&letter=123'),
    );
    expect(decoded.facets, isEmpty);
    expect(decoded.dateFrom, isNull);
    expect(decoded.groupBy, 'source');
    expect(decoded.letter, isNull);
    expect(decoded.isEmpty, isTrue);
  });
}
