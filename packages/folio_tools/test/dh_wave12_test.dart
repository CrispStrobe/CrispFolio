import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:test/test.dart';

Command _cmd(String cli) => commands.firstWhere((c) => c.name == cli);

void main() {
  late Directory tempDir;
  late FolderLibrary library;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('folio_wave12_');

    // 1. TEI-annotated Latin pack with <cit>, <quote>, <bibl>, <said @who>, <persName>.
    final info = PackInfo(
      id: 'lat-tei',
      title: 'Augustine TEI Test',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'none',
    );
    final b = PackBuilder(info);
    b.passage('1.1');
    for (final w in ['In', 'principio', 'Ioan', '1', 'ait', 'Augustinus', 'cum', 'Plato']) {
      b.token(w, after: ' ');
    }
    b.annotations.addAll([
      Annotation(teiStructureType, 0, 2, {'tag': 'quote'}),
      Annotation(teiStructureType, 2, 4, {'tag': 'bibl', 'corresp': 'JHN.1.1'}),
      Annotation(teiStructureType, 0, 4, {'tag': 'cit', 'type': 'biblical'}),
      Annotation(teiStructureType, 0, 6, {'tag': 'said', 'who': '#aug'}),
      Annotation(teiStructureType, 5, 6, {'tag': 'persName', 'ref': '#aug'}),
      Annotation(teiStructureType, 7, 8, {'tag': 'persName', 'ref': '#plato'}),
    ]);
    await File('${tempDir.path}/lat-tei.folio').writeAsBytes(b.build());

    // 2. Apparatus pack with 4 witnesses and 2 variation places (clean + contaminated).
    final appRes = importTei(
      '<TEI><teiHeader><listWit>'
      '<witness n="A"/><witness n="B"/><witness n="C"/><witness n="D"/>'
      '</listWit></teiHeader><text><body><p n="1">'
      '<app><rdg n="a" wit="A B">unus</rdg><rdg n="b" wit="C D">duo</rdg></app> '
      '<app><rdg n="a" wit="A C">tres</rdg><rdg n="b" wit="B D">quattuor</rdg></app>'
      '</p></body></text></TEI>',
      PackInfo(
        id: 'app-stemma',
        title: 'Contaminated Tradition',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'none',
      ),
    );
    await File('${tempDir.path}/app-stemma.folio').writeAsBytes(appRes.pack.build());

    library = FolderLibrary(tempDir);
  });

  tearDown(() async {
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  test('DH-49: tei-extract extracts structured <cit> rows in table/csv/markdown', () async {
    final cmd = _cmd('tei-extract');
    final res = await cmd.run(library, {
      'text': 'lat-tei',
      'selector': 'cit',
      'children': 'quote,bibl',
      'where_attr': 'bibl/@corresp',
      'where_pattern': 'JHN',
      'limit': 50,
      'format': 'csv',
    });
    expect(res['total_matched'], 1);
    final rows = (res['rows'] as List).cast<Map<String, Object?>>();
    expect(rows.single['speaker'], '#aug');
    expect((rows.single['children'] as Map)['quote'], 'In principio');
    expect(cmd.show(res), contains('pack,ref,tag,speaker,text'));
    expect(cmd.show(res), contains('JHN.1.1'));
  });

  test('DH-49: tei-network builds <persName> co-occurrence graph in GraphML & DOT', () async {
    final cmd = _cmd('tei-network');
    final gml = await cmd.run(library, {
      'text': 'lat-tei',
      'tag': 'persName',
      'group_by': 'auto',
      'unit': 'passage',
      'min_weight': 1,
      'format': 'graphml',
    });
    expect((gml['nodes'] as List), hasLength(2));
    expect((gml['edges'] as List), hasLength(1));
    expect(cmd.show(gml), contains('<graphml'));

    final dot = await cmd.run(library, {
      'text': 'lat-tei',
      'tag': 'persName',
      'group_by': 'auto',
      'unit': 'passage',
      'min_weight': 1,
      'format': 'dot',
    });
    expect(cmd.show(dot), contains('graph TeiCooccurrence'));
  });

  test('DH-50: stemma-diagnostics supports outgroup rooting, PAUP* CI/RI, RF & SVG', () async {
    final cmd = _cmd('stemma-diagnostics');
    final textRes = await cmd.run(library, {
      'text': 'app-stemma',
      'root': 'D',
      'bootstrap': 20,
      'format': 'text',
    });
    expect(textRes['witness_count'], 4);
    expect(textRes['site_count'], 2);
    final diag = textRes['diagnostics'] as Map<String, Object?>;
    expect((diag['ensemble_ci'] as num), lessThan(1.0));
    expect((diag['homoplastic_sites'] as int), greaterThan(0));
    final shown = cmd.show(textRes);
    expect(shown, contains('Ensemble CI='));
    expect(shown, contains('Robinson-Foulds:'));

    final svgRes = await cmd.run(library, {
      'text': 'app-stemma',
      'root': 'midpoint',
      'bootstrap': 20,
      'format': 'svg',
    });
    final svg = cmd.show(svgRes);
    expect(svg, contains('<svg '));
    expect(svg, contains('Contaminated Tradition'));
    expect(svg, contains('</svg>'));

    final csvRes = await cmd.run(library, {
      'text': 'app-stemma',
      'root': 'midpoint',
      'bootstrap': 0,
      'format': 'csv',
    });
    expect(cmd.show(csvRes), contains('site,distinct_states,min_steps,observed_steps'));
  });
}
