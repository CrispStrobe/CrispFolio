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
    expect(cataloguePilotDateClaims, hasLength(64));
    expect(cataloguePilotDateClaims.map((c) => c.authorId).toSet(), hasLength(23));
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
    for (final name in ['al-Kindī', 'Alkindi', 'الكندي']) {
      expect(chronology.authorIdForName(name), 'author:al-kindi');
    }
    expect(chronology.authorIdForName('Anselm of Canterbury'), 'author:anselm-of-canterbury');
    expect(chronology.authorIdForName('Anselm of Laon'), isNull);
    expect(chronology.authorIdFor(edition('unknown', null)), isNull);
    expect(chronology.authorIdFor(edition('ambiguous', 'Thomas')), isNull);
    expect(chronology.authorIdFor(edition('ambiguous-albert', 'Albert')), isNull);
    expect(chronology.claimsFor(chronology.authorIdForName('Patañjali')), isEmpty);
  });

  test('alternative claims do not fill the gap between competing dates', () {
    final chronology = CatalogueAuthorChronology(forStore: true);
    final index = chronology.index;
    const birth = HistoricalDateKind.birth;
    final ghazali = chronology.authorIdForName('Al-Ghazali')!;
    final maimonides = chronology.authorIdForName('Maimonides')!;
    final bonaventure = chronology.authorIdForName('Bonaventure')!;
    final shankara = chronology.authorIdForName('Śaṅkara')!;
    bool inYear(String id, int year, {HistoricalDateKind kind = birth}) => index.matches(
      id,
      kind,
      range: HistoricalDateBounds(earliest: year, latest: year),
    );
    expect(index.claimsFor(ghazali, birth), hasLength(2));
    expect(inYear(ghazali, 1055), isTrue);
    expect(inYear(ghazali, 1057), isFalse);
    expect(inYear(ghazali, 1059), isTrue);
    expect(inYear(maimonides, 1135), isTrue);
    expect(inYear(maimonides, 1137), isFalse);
    expect(inYear(maimonides, 1138), isTrue);
    expect(inYear(bonaventure, 1217), isTrue);
    expect(inYear(bonaventure, 1219), isFalse);
    expect(inYear(bonaventure, 1221), isTrue);
    expect(inYear(shankara, 725, kind: HistoricalDateKind.floruit), isTrue);
    expect(inYear(shankara, 770, kind: HistoricalDateKind.floruit), isFalse);
    expect(inYear(shankara, 800, kind: HistoricalDateKind.floruit), isTrue);
    expect(
      index.matches(ghazali, HistoricalDateKind.death, range: HistoricalDateBounds(latest: 1059)),
      isFalse,
    );
  });

  test('ordering and open bounds use explicit events, keeping undated authors last', () {
    final chronology = CatalogueAuthorChronology(forStore: true);
    const death = HistoricalDateKind.death;
    final ids = [
      'author:patanjali',
      'author:aristotle',
      'author:al-farabi',
      'author:kant',
      'author:augustine',
      'author:plato',
    ];
    ids.sort((a, b) => chronology.index.compareAuthors(a, b, death));
    expect(ids, [
      'author:plato',
      'author:aristotle',
      'author:augustine',
      'author:al-farabi',
      'author:kant',
      'author:patanjali',
    ]);
    ids.sort((a, b) => chronology.index.compareAuthors(a, b, death, descending: true));
    expect(ids, [
      'author:kant',
      'author:al-farabi',
      'author:augustine',
      'author:aristotle',
      'author:plato',
      'author:patanjali',
    ]);
    expect(
      chronology.index.matches(
        'author:plato',
        death,
        range: HistoricalDateBounds.fromYears(through: HistoricalYear(1, HistoricalDateEra.bce)),
      ),
      isTrue,
    );
    expect(
      chronology.index.matches('author:patanjali', death, coverage: HistoricalDateCoverage.unknown),
      isTrue,
    );
  });
}
