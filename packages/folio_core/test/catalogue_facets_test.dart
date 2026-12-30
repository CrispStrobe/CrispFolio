import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

const _subject = CatalogueFacetDimension.subject;
const _form = CatalogueFacetDimension.form;
const _region = CatalogueFacetDimension.region;

CatalogueFacetClaim _claim(
  String? path, {
  CatalogueFacetDimension dimension = _subject,
  CatalogueFacetScope scope = CatalogueFacetScope.edition,
  String targetId = 'edition-a',
  CatalogueFacetCertainty certainty = CatalogueFacetCertainty.reviewed,
  String licence = 'CC0-1.0',
}) => CatalogueFacetClaim(
  dimension: dimension,
  scope: scope,
  targetId: targetId,
  path: path,
  source: 'Test catalogue record',
  licence: Licence.parse(licence),
  certainty: certainty,
);

const _identity = ScholarlyIdentity(
  authorId: 'author:example',
  workId: 'work:example/work',
  translationId: 'translation:example/work:la:original',
  editionId: 'edition-a',
  canonicalAuthor: 'Example',
  canonicalWork: 'Work',
  language: 'la',
);

void main() {
  test('claims preserve translations, scope, source, uncertainty and reuse terms', () {
    final claim = CatalogueFacetClaim(
      dimension: _subject,
      scope: CatalogueFacetScope.work,
      targetId: _identity.workId,
      path: 'philosophy/ethics',
      source: 'Reviewed description',
      sourceRevision: 'v1',
      licence: Licence.parse('CC-BY-4.0'),
      certainty: CatalogueFacetCertainty.provisional,
      primary: true,
      labels: {'ar': 'الأخلاق', 'en': 'Ethics'},
    );
    final copy = CatalogueFacetClaim.fromJson(claim.toJson());
    expect(copy.toJson(), claim.toJson());
    expect(() => _claim('philosophy//ethics'), throwsFormatException);
    expect(
      () => CatalogueFacetClaim.fromJson({...claim.toJson()}..remove('path')),
      throwsFormatException,
    );
  });

  test('resolves explicit scopes and rejects non-store-safe metadata independently', () {
    final claims = [
      _claim('philosophy/ethics', scope: CatalogueFacetScope.work, targetId: _identity.workId),
      _claim(
        'region-a',
        dimension: _region,
        scope: CatalogueFacetScope.author,
        targetId: _identity.authorId,
      ),
      _claim('commentary', dimension: _form, licence: 'CC-BY-SA-4.0'),
      _claim('law', targetId: 'other-edition'),
      _claim('unlicensed', licence: 'LicenseRef-Unknown'),
    ];
    final open = CatalogueFacetIndex(claims, forStore: false).claimsFor(_identity);
    final store = CatalogueFacetIndex(claims, forStore: true).claimsFor(_identity);
    final expected = ['philosophy/ethics', 'region-a', 'commentary'];
    expect(open.map((claim) => claim.path), unorderedEquals(expected));
    expect(store.map((claim) => claim.path), unorderedEquals(['philosophy/ethics', 'region-a']));
    const ambiguous = ScholarlyIdentity(
      authorId: 'author:example',
      workId: 'work:example/work',
      translationId: 'translation:example/work:la:original',
      editionId: 'edition-a',
      canonicalAuthor: 'Example',
      canonicalWork: 'Work',
      language: 'la',
      ambiguousAuthor: true,
    );
    expect(
      CatalogueFacetIndex(claims, forStore: false).claimsFor(ambiguous).map((claim) => claim.path),
      ['commentary'],
    );
  });

  test('hierarchical any/all matching and independent dimensions', () {
    final claims = [
      _claim('philosophy/ethics'),
      _claim('literature/poetry'),
      _claim('commentary', dimension: _form),
    ];
    CatalogueFacetSelection subject(List<String> paths, CatalogueFacetMatch mode) =>
        CatalogueFacetSelection(dimension: _subject, paths: paths, mode: mode);
    expect(subject(['philosophy', 'law'], CatalogueFacetMatch.any).matches(claims), isTrue);
    expect(subject(['philosophy', 'law'], CatalogueFacetMatch.all).matches(claims), isFalse);
    expect(subject(['philosophy', 'literature'], CatalogueFacetMatch.all).matches(claims), isTrue);
    expect(subject(['phil'], CatalogueFacetMatch.any).matches(claims), isFalse);
    final selections = [
      subject(['philosophy'], CatalogueFacetMatch.all),
      CatalogueFacetSelection(dimension: _form, paths: ['commentary']),
    ];
    expect(matchesCatalogueFacets(claims, selections), isTrue);
    expect(matchesCatalogueFacets(claims.take(2), selections), isFalse);
  });

  test('counts editions, parent paths, explicit absence and missing evidence separately', () {
    final rows = [
      [_claim('philosophy/ethics'), _claim('philosophy/ethics'), _claim('philosophy/logic')],
      [_claim('philosophy/ethics')],
      [_claim(null)],
      <CatalogueFacetClaim>[],
      [_claim('law', certainty: CatalogueFacetCertainty.provisional)],
    ];
    final counts = countCatalogueFacets(rows, _subject);
    expect(counts.tags, {'philosophy': 2, 'philosophy/ethics': 2, 'philosophy/logic': 1});
    expect(counts.none, 1);
    expect(counts.unknown, 2);
    final including = countCatalogueFacets(rows, _subject, includeProvisional: true);
    expect(including.tags['law'], 1);
    expect(including.unknown, 1);
    final none = CatalogueFacetSelection(
      dimension: _subject,
      coverage: CatalogueFacetCoverage.none,
    );
    expect(none.matches(rows[2]), isTrue);
    expect(none.matches(rows[3]), isFalse);
    final unknown = CatalogueFacetSelection(
      dimension: _subject,
      coverage: CatalogueFacetCoverage.unknown,
    );
    expect(unknown.matches(rows[3]), isTrue);
    expect(unknown.matches(rows[4]), isTrue);
  });
}
