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
    expect(CatalogueFilterState.fromUri(Uri.parse('/catalogue?q=%FF')).isEmpty, isTrue);
  });
  test('known date coverage retains inclusive bounds and unknown dates ignore them', () {
    final original = CatalogueFilterState(
      dateKind: HistoricalDateKind.death,
      dateCoverage: HistoricalDateCoverage.known,
      dateFrom: HistoricalYear(400, HistoricalDateEra.bce),
      dateThrough: HistoricalYear(300, HistoricalDateEra.bce),
      dateOrder: 'newest',
    );
    final decoded = CatalogueFilterState.fromUri(original.toShareUri());
    expect(decoded.toQueryParameters(), original.toQueryParameters());
    expect(decoded.dateFrom?.year, 400);
    expect(decoded.dateThrough?.year, 300);

    final unknown = CatalogueFilterState.fromQueryParameters({
      ...original.toQueryParameters(),
      'dcov': 'unknown',
    });
    expect(unknown.dateFrom, isNull);
    expect(unknown.dateThrough, isNull);
    expect(unknown.dateCoverage, HistoricalDateCoverage.unknown);
    expect(unknown.dateOrder, 'newest');
  });

  test('malformed bounds cannot crash a catalogue link', () {
    for (final params in [
      {'df': '100001:ce'},
      {'df': '0:ah'},
      {'df': '-1:bce'},
      {'df': '2:ce', 'dt': '1:ce'},
      {'df': '300:bce', 'dt': '400:bce'},
      {'df': '20:ah', 'dt': '19:ah'},
    ]) {
      final state = CatalogueFilterState.fromQueryParameters({
        ...params,
        'dcov': 'known',
        'dk': 'birth',
        'q': 'Plato',
      });
      expect(state.dateFrom, isNull, reason: '$params');
      expect(state.dateThrough, isNull, reason: '$params');
      expect(state.dateCoverage, HistoricalDateCoverage.known);
      expect(state.dateKind, HistoricalDateKind.birth);
      expect(state.query, 'Plato');
    }
    expect(CatalogueFilterState.fromQueryParameters({'letter': 'P'}).letter, isNull);
    expect(CatalogueFilterState.fromQueryParameters({'group': 'work', 'letter': 'P'}).letter, 'P');
  });

  test('Arabic coverage metrics, limits, and edition constraints survive sharing', () {
    for (final metric in ['words', 'letters', 'finalMarks', 'everyLetter']) {
      final original = CatalogueFilterState(
        arabicCoverage: CatalogueArabicCoverage(
          metric: metric,
          min: 15,
          max: 80,
          tierA: true,
          excludeOcr: true,
        ),
      );
      expect(original.isEmpty, isFalse);
      final decoded = CatalogueFilterState.fromUri(original.toShareUri());
      expect(decoded.toQueryParameters(), original.toQueryParameters());
      expect(decoded.arabicCoverage?.metric, metric);
      expect(decoded.arabicCoverage?.min, 15);
      expect(decoded.arabicCoverage?.max, 80);
      expect(decoded.arabicCoverage?.tierA, isTrue);
      expect(decoded.arabicCoverage?.excludeOcr, isTrue);
    }
    const unknown = CatalogueFilterState(
      arabicCoverage: CatalogueArabicCoverage(metric: 'letters', unknown: true, excludeOcr: true),
    );
    final decoded = CatalogueFilterState.fromUri(unknown.toShareUri());
    expect(decoded.toQueryParameters(), unknown.toQueryParameters());
    expect(decoded.arabicCoverage?.unknown, isTrue);
    expect(decoded.arabicCoverage?.excludeOcr, isTrue);
    for (final params in [
      {'am': 'invented'},
      {'am': 'words', 'amin': '90', 'amax': '10'},
      {'am': 'words', 'amin': '-1'},
      {'am': 'words', 'amax': '101'},
      {'am': 'words', 'amax': 'bad'},
    ]) {
      expect(CatalogueFilterState.fromQueryParameters(params).arabicCoverage, isNull);
    }
  });
}
