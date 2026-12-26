import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

void main() {
  CatalogueEntry entry(String id) => catalogue.singleWhere((e) => e.info().id == id);
  test('historical editions and apparatus have distinct identities and tiers', () {
    final ids = catalogue.map((e) => e.info().id).toList();
    expect(ids.toSet().length, ids.length);
    for (final id in [
      'asv',
      'web',
      'geneva1599',
      'byz',
      'tr',
      'tischendorf',
      'tcent',
      'tagnt',
      'tagnt-notes',
      'jfb',
      'mhc-mat',
      'mhcc',
      'gill-mat',
      'geneva-notes',
      'lightfoot',
      'scofield',
      'calvin-mat',
    ]) {
      expect(entry(id).info().licence.storeSafe, isTrue, reason: id);
    }
    for (final id in ['ulb', 'fbv']) {
      if (storeBuild) {
        expect(ids, isNot(contains(id)));
      } else {
        expect(entry(id).info().licence.corpusTier, CorpusTier.b);
        expect(entry(id).info().licence.storeSafe, isFalse);
      }
    }
    expect(ids, isNot(contains('turytc')));
    final aids = aidsFor(
      entry('tr').info(),
    ).where((a) => a.kind == AidKind.commentary).map((a) => a.id);
    final volumes = aidsFor(entry('tr').info()).where((a) => a.id.startsWith('gill-'));
    expect(volumes.map((a) => a.title).toSet(), hasLength(7));
    expect(volumes.firstWhere((a) => a.id == 'gill-mat').title, contains('MAT–ACT'));
    expect(aids, containsAll(['jfb', 'gill-mat', 'tagnt-notes']));
    expect(aidsFor(entry('quran').info()).where((a) => a.kind == AidKind.commentary), isEmpty);
  });
  test('changed commentary bytes are refused before extraction', () async {
    await expectLater(
      entry('jfb').build((uri, {range}) async => Uint8List(3)),
      throwsFormatException,
    );
  });
  test(
    'variant rows stay out of lexical counts and remain available at their own reference',
    () async {
      List<String> rows = [
        'Jhn.1.18[1.17]#01=N(K)O\tθεὸς (theos)\tGod\tG2316=N-NSM-T\tθεός=God\tSBL+WH\tυἱός in: TR+Byz\t\t\t\t\tG2316_A',
        'Jhn.1.18#02=K\tὁ (ho)\tthe\tG3588=T-NSM\tὁ=the\tTR\t\t\t\t\t\tG3588',
        'Jhn.5.4#01=K\tἄγγελος (angelos)\tangel\tG0032=N-NSM\tἄγγελος=angel\tTR\t\t\t\t\t\tG0032',
      ];
      final p = Pack.open(importTagnt(rows, entry('tagnt').info()).pack.build());
      final a = Pack.open(
        importTagnt(rows, entry('tagnt-notes').info(), apparatus: true).pack.build(),
      );
      expect(p.tokenCount, 1);
      expect(studyWord(p, 'G2316').total, 1);
      expect(studyWord(p, 'G3588').total, 0);
      expect(p.token(0)['morph'], 'N-NSM-T');
      final lib = MemoryLibrary([p, a]);
      final compare = await commands.singleWhere((c) => c.name == 'compare')(lib, {
        'ref': 'JHN.1.18',
      });
      expect(
        commands.singleWhere((c) => c.name == 'compare').show(compare),
        contains('wit=TR+Byz'),
      );
      final edition = (compare['editions'] as List).single as Json;
      final readings = (edition['apparatus'] as List).cast<Json>();
      expect((readings[1]['data'] as Map)['wit'], 'TR+Byz');
      final notes = await commands.singleWhere((c) => c.name == 'notes')(lib, {'ref': 'JHN.5.4'});
      expect(((notes['notes'] as List).single as Json)['text'], contains('ἄγγελος'));
    },
  );
}
