import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/ocp.dart';
import 'package:test/test.dart';

final info = PackInfo(
  id: 'ocp.demo',
  title: 'Demo',
  language: 'grc',
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'Demo',
  source: 'https://example.org/demo.xml',
);

const xml = '''
<book title="Demo">
  <version title="Greek">
    <manuscripts>
      <ms abbrev="A" language="Greek"/>
      <ms abbrev="AA" language="Greek"/>
      <ms abbrev="B" language="Greek"/>
      <ms abbrev="L" language="Latin"/>
    </manuscripts>
    <text><div number="1"><div number="2">
      <unit id="1" group="9">
        <reading option="0" mss="AA">wrong</reading>
        <reading option="1" mss="A">λόγος</reading>
        <reading option="2" mss="B">ἀλήθεια</reading>
        <reading option="3" mss="L">verbum</reading>
      </unit>
      <unit id="2"><reading option="0" mss="A">ἐστίν</reading><reading option="1" mss="B"/></unit>
      <unit id="3"><reading option="0" mss="B">μόνον</reading></unit>
    </div></div></text>
  </version>
  <version title="English"><manuscripts><ms abbrev="T" language="English"/></manuscripts>
    <text><div number="1"><unit id="1"><reading option="0" mss="T">translation</reading></unit></div></text>
  </version>
</book>
''';

void main() {
  test('catalogue registers reviewed editions and rejects changed source bytes', () async {
    final entries = catalogue.where((e) => e.info().id.startsWith('ocp.')).toList();
    expect(entries.length, 21);
    expect(entries.map((e) => e.info().id).toSet().length, entries.length);
    final entry = await findEntry('ocp.testament-abraham-a-james');
    expect(entry, isNotNull);
    expect(entry!.info().licence.storeSafe, isTrue);
    expect(entry.info().revision, '95da2588e0bf9caaf3dce924ecd55d187c139f49');
    expect(entry.canBuild, isTrue);
    expect(entry.made, isNull);
    await expectLater(
      entry.build((url, {range}) async => Uint8List.fromList(utf8.encode(xml))),
      throwsFormatException,
    );
  });

  test('exact witness, no variant or translation contamination', () {
    final result = importOcpWitness(
      xml,
      info,
      versionIndex: 0,
      versionTitle: 'Greek',
      witness: 'A',
      alternatives: {'B'},
    );
    final pack = Pack.open(result.pack.build());
    expect(pack.tokenCount, 2);
    expect(List.generate(pack.passageCount, (i) => pack.refs[i]), ['1.2:u1', '1.2:u2']);
    final notes = pack.annotations.where((a) => a.type == 'reading').toList();
    expect(notes.map((n) => n.data['text']), ['ἀλήθεια', '', 'μόνον']);
    expect(notes[1].data['omission'], 'true');
    expect(notes[2].data['baseSupport'], 'unattested');
    expect(notes[2].start, notes[2].end);
    expect(notes[2].data['sourceRef'], '1.2:u3');
    expect(result.warnings['Unit not attested by selected witness'], 1);
  });

  test('reject mixed-language alternatives and changed version identity', () {
    expect(
      () => importOcpWitness(
        xml,
        info,
        versionIndex: 0,
        versionTitle: 'Greek',
        witness: 'A',
        alternatives: {'L'},
      ),
      throwsFormatException,
    );
    expect(
      () => importOcpWitness(xml, info, versionIndex: 1, versionTitle: 'Greek', witness: 'A'),
      throwsFormatException,
    );
  });

  test('reject ambiguous support and unknown structure', () {
    expect(
      () => importOcpWitness(
        xml.replaceFirst('mss="AA"', 'mss="A AA"'),
        info,
        versionIndex: 0,
        versionTitle: 'Greek',
        witness: 'A',
      ),
      throwsFormatException,
    );
    expect(
      () => importOcpWitness(
        xml.replaceFirst('λόγος', '<gap/>'),
        info,
        versionIndex: 0,
        versionTitle: 'Greek',
        witness: 'A',
      ),
      throwsFormatException,
    );
  });
}
