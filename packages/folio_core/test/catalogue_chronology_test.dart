import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

HistoricalYear ce(int year) => HistoricalYear(year, HistoricalDateEra.ce);
HistoricalYear bce(int year) => HistoricalYear(year, HistoricalDateEra.bce);
HistoricalYear ah(int year) => HistoricalYear(year, HistoricalDateEra.ah);
HistoricalYear bh(int year) => HistoricalYear(year, HistoricalDateEra.bh);

AuthorDateClaim claim(
  String id,
  HistoricalDateKind kind,
  HistoricalYear? from,
  HistoricalYear? through, {
  HistoricalDatePrecision precision = HistoricalDatePrecision.range,
  String licence = 'CC0-1.0',
}) => AuthorDateClaim(
  authorId: 'author:$id',
  kind: kind,
  precision: precision,
  originalLabel: 'Fixture date',
  source: 'Fixture authority',
  sourceRevision: 'v1',
  licence: Licence.parse(licence),
  from: from,
  through: through,
);

void main() {
  test('BCE/CE bounds have no display year zero and preserve chronology', () {
    expect(bce(1).ceBounds.earliest, 0);
    expect(ce(1).ceBounds.earliest, 1);
    expect(bce(400).ceBounds.earliest, -399);
    expect(() => ce(0), throwsFormatException);
    expect(
      () => HistoricalDateBounds.fromYears(from: bce(2), through: bce(3)),
      throwsFormatException,
    );
    final across = HistoricalDateBounds.fromYears(from: bce(1), through: ce(1));
    expect(across.overlaps(HistoricalDateBounds(earliest: 0, latest: 0)), isTrue);
    expect(across.overlaps(HistoricalDateBounds(earliest: 2)), isFalse);
  });

  test('Hijri years retain their source era and use approximate inclusive CE bounds', () {
    final year = ah(100), converted = ahToCeYear(100);
    expect(year.ceBounds.earliest, converted - 1);
    expect(year.ceBounds.latest, converted + 1);
    expect(HistoricalYear.fromJson(year.toJson()).era, HistoricalDateEra.ah);
    expect(bh(20).ceBounds.latest!, lessThan(ah(20).ceBounds.earliest!));
    expect(
      () => HistoricalDateBounds.fromYears(from: ah(2), through: ah(1)),
      throwsFormatException,
    );
    expect(
      () => HistoricalDateBounds.fromYears(from: ah(1), through: bh(1)),
      throwsFormatException,
    );
  });

  test('event-specific claims retain evidence and require explicit date limits', () {
    final dated = claim(
      'a',
      HistoricalDateKind.death,
      ce(100),
      ce(100),
      precision: HistoricalDatePrecision.exactYear,
    );
    expect(AuthorDateClaim.fromJson(dated.toJson()).toJson(), dated.toJson());
    expect(
      () => claim(
        'a',
        HistoricalDateKind.death,
        ce(100),
        ce(101),
        precision: HistoricalDatePrecision.exactYear,
      ),
      throwsFormatException,
    );
    expect(() => claim('a', HistoricalDateKind.death, null, null), throwsFormatException);
    final record = ScholarlyAuthorRecord(
      id: 'author:a',
      preferredName: 'A',
      floruit: '100–120',
      dateClaims: [dated],
    );
    expect(record.toJson()['dateClaims'], [dated.toJson()]);
    const displayOnly = ScholarlyAuthorRecord(
      id: 'author:b',
      preferredName: 'B',
      floruit: '100–120',
    );
    final other = ScholarlyAuthorRecord(id: 'author:c', preferredName: 'C', dateClaims: [dated]);
    final index = catalogueChronologyForAuthors([record, displayOnly, other], forStore: true);
    expect(index.claimsFor('author:a', HistoricalDateKind.death), hasLength(1));
    expect(index.claimsFor('author:b', HistoricalDateKind.death), isEmpty);
    expect(index.claimsFor('author:c', HistoricalDateKind.death), isEmpty);
  });

  test('date filters preserve uncertainty, explicit event kind and independent rights', () {
    const kind = HistoricalDateKind.death;
    final claims = [
      claim('a', kind, ce(100), ce(110)),
      claim('a', kind, ce(120), ce(130)),
      claim('b', HistoricalDateKind.floruit, ce(100), ce(110)),
      claim('c', kind, null, ce(100)),
      claim('d', kind, ce(100), ce(100), licence: 'CC-BY-SA-4.0'),
    ];
    final index = CatalogueChronologyIndex(claims, forStore: true);
    final range = HistoricalDateBounds(earliest: 110, latest: 120);
    expect(index.matches('author:a', kind, range: range), isTrue);
    expect(index.claimsFor('author:a', kind), hasLength(2));
    expect(index.matches('author:b', kind, range: range), isFalse);
    expect(index.matches('author:b', kind, coverage: HistoricalDateCoverage.unknown), isTrue);
    expect(index.matches('author:d', kind, coverage: HistoricalDateCoverage.unknown), isTrue);
    expect(
      CatalogueChronologyIndex(
        claims,
        forStore: false,
      ).matches('author:d', kind, coverage: HistoricalDateCoverage.known),
      isTrue,
    );
    expect(index.matches('author:c', kind, range: HistoricalDateBounds(latest: 100)), isTrue);
    expect(index.matches('author:c', kind, range: HistoricalDateBounds(earliest: 101)), isFalse);
    expect(
      () => index.matches('author:b', kind, range: range, coverage: HistoricalDateCoverage.unknown),
      throwsArgumentError,
    );
  });

  test('chronological sort is deterministic, unknown and open lower bounds last', () {
    const kind = HistoricalDateKind.birth;
    final index = CatalogueChronologyIndex([
      claim('b', kind, bce(3), bce(2)),
      claim('a', kind, ce(3), ce(3)),
      claim('c', kind, null, ce(4)),
    ], forStore: false);
    final ids = ['author:d', 'author:a', 'author:b', 'author:c'];
    ids.sort((a, b) => index.compareAuthors(a, b, kind));
    expect(ids, ['author:b', 'author:a', 'author:c', 'author:d']);
    ids.sort((a, b) => index.compareAuthors(a, b, kind, descending: true));
    expect(ids, ['author:a', 'author:b', 'author:c', 'author:d']);
  });
}
