@TestOn('vm')
library;

import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/neoplatonic_timaeus.g.dart';
import 'package:test/test.dart';

void main() {
  final collection = collections.singleWhere((c) => c.id == 'neoplatonic');
  const revision = '6a0e6c7bdb36030f42cd098a82f91a151082cdf1';

  test('seven immutable downloads verify bytes before reading', () async {
    final works = await worksOf(collection);
    expect(works, hasLength(7));
    expect(works.map((w) => w.id).toSet(), hasLength(7));
    expect(works.map((w) => w.language).toSet(), {'ar', 'la', 'grc', 'en'});
    for (final work in works) {
      final entry = collection.entry(work);
      final [path, rev, digest] = work.place.split('|');
      expect(rev, revision);
      expect(digest, matches(RegExp(r'^[a-f0-9]{64}$')));
      expect(entry.info().licence.storeSafe, isTrue);
      expect(entry.info().notes, contains(work.description));
      await expectLater(
        entry.build((uri, {range}) async {
          expect(
            uri.toString(),
            'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/$revision/$path',
          );
          return Uint8List(0);
        }),
        throwsFormatException,
      );
    }
  });

  test('proposition references survive paragraph differences, skipped numbers and notes', () async {
    final work = (await worksOf(
      collection,
    )).singleWhere((w) => w.id == 'neoplatonic.elements-taylor');
    final info = collection.entry(work).info();
    const xml =
        '<TEI><text xml:lang="en"><body>'
        '<div type="proposition" n="75"><p>One.</p><p>Two.</p></div>'
        '<div type="proposition" n="75-2"><p>Other label.</p></div>'
        '<div type="notes" n="notes"><p>Historical note.</p></div>'
        '</body></text></TEI>';
    final pack = Pack.open(importNeoplatonic(xml, info).pack.build());
    expect([for (var i = 0; i < pack.passageCount; i++) pack.refs[i]], ['75', '75-2', 'notes.1']);
    expect(pack.passageText(0), 'One.\n\nTwo.');
    expect(() => importNeoplatonic(xml.replaceFirst('75-2', '75'), info), throwsFormatException);
    expect(() => importNeoplatonic(xml.replaceFirst('"en"', '"grc"'), info), throwsFormatException);
    for (final ref in ['75', '75-2', '76', 'notes.1']) {
      expect(neoplatonicLinks(work.id, ref, forStore: false), isEmpty);
    }
  });

  test('propositions, primary references and comparisons retain distinct meanings', () {
    final greek = neoplatonicLinks('neoplatonic.elements-creuzer', '56', forStore: true);
    expect(greek.singleWhere((l) => l.relation == NeoplatonicRelation.proposition).ref, '56');
    expect(greek.where((l) => l.relation == NeoplatonicRelation.primary).map((l) => l.id).toSet(), {
      'neoplatonic.causis-la',
      'neoplatonic.causis-ar',
    });
    final ldc = neoplatonicLinks('neoplatonic.causis-la', '8', forStore: true);
    expect(ldc.where((l) => l.relation == NeoplatonicRelation.primary), isEmpty);
    expect(ldc.where((l) => l.relation == NeoplatonicRelation.compare).map((l) => l.ref), [
      '12',
      '180',
    ]);
    expect(
      ldc.singleWhere((l) => l.relation == NeoplatonicRelation.proposition).id,
      'neoplatonic.causis-ar',
    );
    expect(
      neoplatonicLinks('vetera-novis.elementatio-theologica-proclus', '56', forStore: false),
      isEmpty,
    );
  });

  test('Cratylus has two Greek entry points and observes explicit omissions', () {
    const greek = 'vetera-novis.proclus-in-platonis-cratylum';
    const sections = 'vetera-commentaries-a.proclus-in-platonis-cratylum-grc';
    const english = 'neoplatonic.cratylus-taylor';
    expect(neoplatonicLinks(greek, '1.1', forStore: true).single.ref, '2');
    expect(neoplatonicLinks(english, '2', forStore: true).map((l) => l.ref), ['1.1', '2.1']);
    expect(neoplatonicLinks(sections, 'section-93143', forStore: true).map((l) => l.ref), [
      '9',
      '10',
    ]);
    for (final ref in ['5.1', '13.1', '175.1']) {
      expect(neoplatonicLinks(greek, ref, forStore: false), isEmpty);
    }
    for (final ref in ['1', '240', '273']) {
      expect(neoplatonicLinks(english, ref, forStore: false), isEmpty);
    }
    expect(neoplatonicLinks(english, '35', forStore: true).single.ref, '184.1');
    expect(neoplatonicLinks(english, '36', forStore: true).single.ref, '102.1');
    expect(neoplatonicLinks(english, '115', forStore: true).map((l) => l.ref), ['102.1', '104.1']);
    expect(neoplatonicLinks(english, '43', forStore: true).map((l) => l.ref), ['51.2', '51.3']);
    expect(
      neoplatonicLinks(sections, 'section-93184', forStore: true).where((l) => l.ref == '43'),
      hasLength(1),
    );
    expect(neoplatonicLinks(english, 'notes.26', forStore: false), isEmpty);
  });

  test('Timaeus navigates only real adjacent columns and respects store rights', () {
    const taylor = 'neoplatonic.timaeus-taylor';
    final rows = neoplatonicTimaeusRows.trim().split('\n');
    expect(rows, hasLength(41));
    for (final line in rows) {
      final [ref, first, last] = line.split('\t');
      final open = neoplatonicLinks(taylor, ref, forStore: false);
      expect(open, hasLength(2));
      for (final link in open) {
        expect((link.ref, link.endRef), (first, last));
        for (final column in [first, last]) {
          expect(
            neoplatonicLinks(link.id, column, forStore: false).map((l) => l.ref),
            contains(ref),
          );
        }
      }
      expect(neoplatonicLinks(taylor, ref, forStore: true).single.language, 'grc');
    }
    expect(neoplatonicLinks('tlg0059.tlg031.plato-grc', '17e', forStore: false), isEmpty);
    expect(neoplatonicLinks(taylor, 'I.70', forStore: false), isEmpty);
  });
}
