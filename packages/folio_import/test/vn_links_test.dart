@TestOn('vm')
library;

import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('a source section offers only the exact paired witnesses', () async {
    final link = veteraCommentariesAt('tlg0086.tlg025.reader-grc', '980a').first;
    expect(link.reference, 'section-122039');
    final ids = <String>{
      for (final c in collections.where((c) => c.id.startsWith('vetera-commentaries-')))
        for (final work in await worksOf(c)) work.id,
    };
    expect(
      link.candidates.where((candidate) => ids.contains(candidate.id)).map((c) => c.language),
      ['grc', 'en'],
    );
    expect(link.candidates.any((c) => c.id.startsWith('vetera-novis.')), isFalse);
  });

  test('multiple Categories commentators; exact edition and source URLs', () {
    final links = veteraCommentariesAt('tlg0086.tlg006.reader-grc', '1a');
    expect(
      links.map((x) => x.slug).toSet(),
      containsAll([
        'ammonius-in-categorias',
        'porphyry-in-categorias',
        'dexippus-in-categorias',
        'simplicius-in-categorias',
      ]),
    );
    expect(links.map((x) => x.url).toSet().length, links.length);
    for (final l in links) {
      expect(l.url.host, 'veteranovis.org');
      expect(l.url.queryParameters['sec'], '${l.sectionId}');
    }
    expect(veteraCommentariesAt('tlg0086.tlg006.other-grc', '1a'), isEmpty);
  });

  test('multiple overlapping canonical columns; no cross-work matches', () {
    final links = veteraCommentariesAt('tlg0086.tlg002.reader-grc', '402a', '403b');
    expect(
      links.map((l) => l.slug).toSet(),
      containsAll([
        'themistius-in-de-anima',
        'philoponus-in-de-anima',
        'pseudo-simplicius-in-de-anima',
      ]),
    );
    expect(links.any((x) => x.locus == '402a1-403b19'), isTrue);
    expect(veteraCommentariesAt('tlg0086.tlg002.reader-grc', '403b', '402a'), isEmpty);
    expect(veteraCommentariesAt('tlg0086.tlg002.reader-grc', 'book.1'), isEmpty);
    expect(veteraCommentariesAt('tlg0086.tlg002.reader-grc', '402c'), isEmpty);
  });

  test('verified paired witness IDs support exact reverse navigation', () {
    final links = veteraCommentariesAt('tlg0086.tlg002.reader-grc', '402a');
    final link = links.firstWhere((l) => l.slug == 'philoponus-in-de-anima');
    expect(link.greekEdition, 'vetera-commentaries-b.philoponus-in-de-anima-grc');
    expect(link.englishEdition, 'vetera-commentaries-a.philoponus-in-de-anima-en');
    expect(veteraPrimaryLinks(link.greekEdition!, link.localRef).single, same(link));
    expect(veteraPrimaryLinks(link.englishEdition!, link.localRef).single, same(link));
    expect(veteraPrimaryLinks(link.englishEdition!, 'section-0'), isEmpty);
    expect(veteraPrimaryLinks('earlier-edition', link.localRef), isEmpty);
    expect(link.firstColumn, matches(RegExp(r'^\d+[ab]$')));
    expect(link.lastColumn, matches(RegExp(r'^\d+[ab]$')));
    final michael = veteraCommentariesAt('tlg0086.tlg010.reader-grc', '1129a');
    expect(michael.where((l) => l.slug == 'michael-in-ethica-v'), isNotEmpty);
    expect(
      michael
          .where((l) => l.slug == 'michael-in-ethica-v')
          .every((l) => l.greekEdition == null && l.englishEdition == null),
      isTrue,
    );
    final proclus = veteraCommentariesAt('tlg0059.tlg005.plato-grc', '383b');
    expect(proclus.every((l) => l.greekEdition != null && l.englishEdition == null), isTrue);
  });

  test('Stephanus has five columns and preserves source ranges', () {
    final links = veteraCommentariesAt('tlg0059.tlg005.plato-grc', '383b');
    expect(links, isNotEmpty);
    expect(links.every((l) => l.slug == 'proclus-in-platonis-cratylum'), isTrue);
    expect(links.any((l) => l.locus == '383a-384c'), isTrue);
    expect(veteraCommentariesAt('tlg0059.tlg005.plato-grc', '384c'), isNotEmpty);
    expect(veteraCommentariesAt('tlg0059.tlg005.plato-grc', '383b1'), isEmpty);
  });
}
