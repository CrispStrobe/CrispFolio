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
      final selected = await commands.singleWhere((c) => c.name == 'notes')(lib, {
        'ref': 'JHN.5.4',
        'sources': 'gill-mat, geneva-notes',
      });
      expect(selected['notes'], isEmpty);
      final notes = await commands.singleWhere((c) => c.name == 'notes')(lib, {'ref': 'JHN.5.4'});
      expect(((notes['notes'] as List).single as Json)['text'], contains('ἄγγελος'));
    },
  );
  test('an edition of the table of STEP has its own words where the table gives them', () {
    final rows = [
      'Mat.1.7#01=NKO\tκαὶ (kai)\tand\tG2532=CONJ\tκαί=and\tNA28+TR+Byz\t\t\t\t\t\tG2532',
      'Mat.1.7#02=N(k)O\tἈσάφ (Asaph)\tAsa\tG0760=N-ASM-P\tἈσά=Asa\tNA28+TR+Byz\t\tTR+Byz: Ἀσά ;\t\t\t\tG0760',
      'Mat.1.7#03=NKO\tἦν (ēn)\twas\tG1510=V-IAI-3S\tεἰμί=be\tNA28+TR»01+Byz\t\t\t\t\t\tG1510',
      'Mat.1.7#04=K\tὁ (ho)\tthe\tG3588=T-NSM\tὁ=the\tTR\t\t\t\t\t\tG3588',
    ];
    final p = Pack.open(importTagnt(rows, entry('tagnt').info()).pack.build());
    final states = TextStates.of(p);
    String of(String id) => stateText(states.textOf(p, 0, id));
    expect(p.passageText(0), 'καὶ Ἀσάφ ἦν');
    expect([of('NA28'), of('TR')], ['καὶ Ἀσάφ ἦν', 'καὶ Ἀσά ἦν ὁ']);
    // TR has the third word elsewhere, and the table does not say that the others leave the fourth out.
    expect(
      [
        for (final r in states.textOf(p, 0, 'TR'))
          if (r.basis != StateBasis.common) r.basis.name,
      ],
      ['attested', 'unrecorded', 'attested'],
    );
    final notes = importTagnt(rows, entry('tagnt-notes').info(), apparatus: true).pack.build();
    expect(TextStates.of(Pack.open(notes)).states, isEmpty);
  });
  test('variant sigla, grammar and spelling stay on their own source rows', () async {
    final rows = [
      'Mat.13.4#13=N(k)(o)\tἐλθόντα (elthonta)\thaving come\tG2064=V-2AAP-NPN\tἔρχομαι=come\tNA28\tἦλθεν (t=ēlthen) it came - G2064=V-2AAI-3S in: TR+Byz ¦ ἦλθον (o=ēlthon) they came - G2064=V-2AAI-3P in: Treg\tWH: spelling1 ; +TR»2: spelling2 ;\t\t\t\tG2064',
      'Jhn.5.4#01=K\tἄγγελος (angelos)\tangel\tG0032=N-NSM\tἄγγελος=angel\tTR\t\t\t\t\t\tG0032',
    ];
    final command = commands.singleWhere((c) => c.name == 'variants');
    for (final id in ['tagnt', 'tagnt-notes']) {
      final pack = Pack.open(
        importTagnt(rows, entry(id).info(), apparatus: id == 'tagnt-notes').pack.build(),
      );
      final lib = MemoryLibrary([pack]);
      Future<Json> query(Json a) => command(lib, {'text': id, ...a});
      final hit = await query({'strong': 'G2064', 'witness': 'TR', 'kind': 'meaning'});
      expect(hit['total'], 1);
      final reading = (hit['readings'] as List).single as Json;
      final base = reading['base'] as Json;
      expect(base['position'], (reading['data'] as Json)['position']);
      expect(base['text'], 'ἐλθόντα');
      expect(base['wit'], 'NA28');
      expect(base['morph'], 'V-2AAP-NPN');
      expect((hit['source'] as Json)['revision'], entry(id).info().revision);
      expect(command.show(hit), contains('ἐλθόντα'));
      expect(command.show(hit), contains('V-2AAI-3S'));
      expect(command.show(hit), isNot(contains('V-2AAI-3P')));
      expect((await query({'morph': 'V-2AAI-3P', 'witness': 'Treg'}))['total'], 1);
      expect((await query({'kind': 'spelling', 'witness': 'tr'}))['total'], 1);
      final page = await query({'within': 'MAT.13.4', 'offset': 1, 'limit': 1});
      expect(page['total'], 5);
      expect(page['readings'], hasLength(1));
      final extra = await query({'strong': 'G0032'});
      expect(extra['total'], id == 'tagnt' ? 0 : 1);
      if (id == 'tagnt-notes') {
        expect((extra['readings'] as List).single as Json, isNot(contains('base')));
      }
    }
  });

  test('local archives use the same pinned source checks as the catalogue', () async {
    expect(entry('asv').verifiedArchive!.pathSegments.last, 'eng-asv_usfm.zip');
    for (final id in ['tagnt', 'jfb']) {
      await expectLater(verifiedLocalArchive(entry(id), Uint8List(3)), throwsFormatException);
    }
  });
}
