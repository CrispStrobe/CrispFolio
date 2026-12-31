import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo edition(String id, String? author) => PackInfo(
  id: 'chronology-test.$id',
  title: 'Unrelated title',
  author: author,
  language: 'la',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test fixture',
  source: 'Test fixture',
);

void main() {
  test('every pilot factual claim has a reviewed authority, rights and evidence', () {
    final ids = canonicalScholarlyAuthors.map((a) => a.id).toSet();
    expect(cataloguePilotDateClaims, hasLength(25));
    expect(cataloguePilotDateClaims.map((c) => c.authorId).toSet(), hasLength(9));
    for (final claim in cataloguePilotDateClaims) {
      expect(ids, contains(claim.authorId));
      expect(claim.licence.storeSafe, isTrue);
      expect(Uri.tryParse(claim.source)?.scheme, 'https');
      expect(claim.sourceRevision, isNotEmpty);
      expect(AuthorDateClaim.fromJson(claim.toJson()).toJson(), claim.toJson());
    }
  });

  test('the pilot resolves script variants without inventing dates or identities', () {
    final chronology = CatalogueAuthorChronology(forStore: true);
    for (final name in ['Avicenna', 'Ibn Sīnā', 'ابن سينا', 'אבן סינא']) {
      expect(chronology.authorIdForName(name), 'author:ibn-sina');
      expect(chronology.authorIdFor(edition(name, name)), 'author:ibn-sina');
    }
    expect(chronology.authorIdFor(edition('unknown', null)), isNull);
    expect(chronology.authorIdFor(edition('ambiguous', 'Thomas')), isNull);
    expect(chronology.claimsFor(chronology.authorIdForName('Al-Farabi')), isEmpty);
  });

  test('alternative claims do not fill the gap between competing dates', () {
    final chronology = CatalogueAuthorChronology(forStore: true);
    final index = chronology.index;
    const birth = HistoricalDateKind.birth;
    final ghazali = chronology.authorIdForName('Al-Ghazali')!;
    final maimonides = chronology.authorIdForName('Maimonides')!;
    bool inYear(String id, int year) => index.matches(
      id,
      birth,
      range: HistoricalDateBounds(earliest: year, latest: year),
    );
    expect(index.claimsFor(ghazali, birth), hasLength(2));
    expect(inYear(ghazali, 1055), isTrue);
    expect(inYear(ghazali, 1057), isFalse);
    expect(inYear(ghazali, 1059), isTrue);
    expect(inYear(maimonides, 1135), isTrue);
    expect(inYear(maimonides, 1137), isFalse);
    expect(inYear(maimonides, 1138), isTrue);
    expect(
      index.matches(ghazali, HistoricalDateKind.death, range: HistoricalDateBounds(latest: 1059)),
      isFalse,
    );
  });

  test('ordering and open bounds use explicit events, keeping undated authors last', () {
    final chronology = CatalogueAuthorChronology(forStore: true);
    const death = HistoricalDateKind.death;
    final ids = ['author:al-farabi', 'author:aristotle', 'author:augustine', 'author:plato'];
    ids.sort((a, b) => chronology.index.compareAuthors(a, b, death));
    expect(ids, ['author:plato', 'author:aristotle', 'author:augustine', 'author:al-farabi']);
    ids.sort((a, b) => chronology.index.compareAuthors(a, b, death, descending: true));
    expect(ids, ['author:augustine', 'author:aristotle', 'author:plato', 'author:al-farabi']);
    expect(
      chronology.index.matches(
        'author:plato',
        death,
        range: HistoricalDateBounds.fromYears(through: HistoricalYear(1, HistoricalDateEra.bce)),
      ),
      isTrue,
    );
    expect(
      chronology.index.matches('author:al-farabi', death, coverage: HistoricalDateCoverage.unknown),
      isTrue,
    );
  });
}
