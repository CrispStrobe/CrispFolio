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
    expect(cataloguePilotDateClaims, hasLength(195));
    expect(cataloguePilotDateClaims.map((c) => c.authorId).toSet(), hasLength(69));
    for (final claim in cataloguePilotDateClaims) {
      expect(ids, contains(claim.authorId));
      expect(claim.licence.storeSafe, isTrue);
      expect(Uri.tryParse(claim.source)?.scheme, 'https');
      expect(claim.sourceRevision, isNotEmpty);
      expect(AuthorDateClaim.fromJson(claim.toJson()).toJson(), claim.toJson());
    }
  });

  test('new authorities retain uncertainty and resolve the catalogue spellings', () {
    final chronology = CatalogueAuthorChronology(forStore: true);
    for (final (name, id) in [
      ('البيروني', 'al-biruni'),
      ('al-Bīrūnī', 'al-biruni'),
      ('רש״י', 'rashi'),
      ('Rashi', 'rashi'),
      ('Γαληνός', 'galen'),
      ('Galen', 'galen'),
      ('Beda Venerabilis', 'bede'),
      ('Bede', 'bede'),
    ]) {
      expect(chronology.authorIdFor(edition(name, name)), 'author:$id');
    }
    final galen = chronology.index.claimsFor('author:galen', HistoricalDateKind.death);
    expect(galen.map((c) => c.from!.year), unorderedEquals([200, 216]));
    expect(galen.every((c) => c.precision == HistoricalDatePrecision.approximate), isTrue);
    final bede = chronology.index.claimsFor('author:bede', HistoricalDateKind.birth).single;
    expect((bede.from!.year, bede.through!.year), (672, 673));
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
    for (final name in ['Solomon ibn Gabirol', 'Avicebron', 'שלמה אבן גבירול', 'ابن جبيرول']) {
      expect(chronology.authorIdForName(name), 'author:solomon-ibn-gabirol');
    }
    for (final name in ['Proclus', 'Πρόκλος', 'برقلس']) {
      expect(chronology.authorIdForName(name), 'author:proclus');
    }
    for (final name in ['Origen', 'Origenes', 'Ὠριγένης', 'Origène']) {
      expect(chronology.authorIdForName(name), 'author:origen');
    }
    for (final name in ['Suhrawardī', 'السهروردي', 'سهروردی']) {
      expect(chronology.authorIdForName(name), 'author:suhrawardi');
    }
    for (final name in ['Mullā Ṣadrā', 'صدر الدين الشيرازي', 'ملاصدرا']) {
      expect(chronology.authorIdForName(name), 'author:mulla-sadra');
    }
    for (final name in ['Ibn ʿArabī', 'Ibn Arabi', 'ابن عربي']) {
      expect(chronology.authorIdForName(name), 'author:ibn-arabi');
    }
    for (final name in ['Desiderius Erasmus', 'Erasmus', 'Érasme']) {
      expect(chronology.authorIdForName(name), 'author:erasmus');
    }
    expect(chronology.authorIdForName('Anselm of Canterbury'), 'author:anselm-of-canterbury');
    expect(chronology.authorIdForName('Anselm of Laon'), isNull);
    expect(chronology.authorIdForName('Seneca'), 'author:seneca');
    expect(chronology.authorIdForName('Seneca the Elder'), isNull);
    expect(chronology.authorIdForName('Francis Bacon'), 'author:francis-bacon');
    expect(chronology.authorIdForName('Roger Bacon'), isNull);
    expect(chronology.authorIdForName('Nicolas Malebranche'), 'author:malebranche');
    expect(chronology.authorIdForName('Nicholas'), isNull);
    expect(chronology.authorIdFor(edition('unknown', null)), isNull);
    expect(chronology.authorIdFor(edition('ambiguous', 'Thomas')), isNull);
    expect(chronology.authorIdFor(edition('ambiguous-albert', 'Albert')), isNull);
    expect(chronology.claimsFor(chronology.authorIdForName('Patañjali')), isEmpty);
  });

  test('alternative claims do not fill the gap between competing dates', () {
    final chronology = CatalogueAuthorChronology(forStore: true);
    final index = chronology.index;
    const birth = HistoricalDateKind.birth;
    const death = HistoricalDateKind.death;
    final ghazali = chronology.authorIdForName('Al-Ghazali')!;
    final maimonides = chronology.authorIdForName('Maimonides')!;
    final bonaventure = chronology.authorIdForName('Bonaventure')!;
    final shankara = chronology.authorIdForName('Śaṅkara')!;
    final gabirol = chronology.authorIdForName('Solomon ibn Gabirol')!;
    final sadra = chronology.authorIdForName('Mullā Ṣadrā')!;
    final origen = chronology.authorIdForName('Origen')!;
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
    expect(index.claimsFor(gabirol, birth), hasLength(2));
    expect(inYear(gabirol, 1021), isTrue);
    expect(inYear(gabirol, 1024), isFalse);
    expect(inYear(gabirol, 1026), isTrue);
    expect(index.claimsFor(gabirol, death), hasLength(4));
    expect(inYear(gabirol, 1050, kind: death), isTrue);
    expect(inYear(gabirol, 1052, kind: death), isFalse);
    expect(inYear(gabirol, 1058, kind: death), isTrue);
    expect(inYear(gabirol, 1065, kind: death), isFalse);
    expect(inYear(gabirol, 1070, kind: death), isTrue);
    expect(index.claimsFor(sadra, death), hasLength(2));
    expect(inYear(sadra, 1635, kind: death), isTrue);
    expect(inYear(sadra, 1638, kind: death), isFalse);
    expect(inYear(sadra, 1640, kind: death), isTrue);
    expect(index.claimsFor(origen, death), hasLength(2));
    expect(inYear(origen, 253, kind: death), isTrue);
    expect(inYear(origen, 254, kind: death), isTrue);
    expect(index.matches(ghazali, death, range: HistoricalDateBounds(latest: 1059)), isFalse);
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
