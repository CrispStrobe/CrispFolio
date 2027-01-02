import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'GRC-OCR-6: parses Hexapla TSV & Markdown tables (Hebrew, Aquila, Symmachus, LXX, Theodotion)',
    () {
      const md = '''
| Verse | PG | Heb. | αʹ | σʹ | οʹ | θʹ | Note |
| --- | --- | --- | --- | --- | --- | --- | --- |
| GEN.1.1 | 15.145 | בְּרֵאשִׁית | ἐν κεφαλαίῳ | — | ἐν ἀρχῇ | ἐν ἀρχῇ [?] | Aquila renders reshit literally |
| GEN.1.2 | 15.146 | תֹהוּ וָבֹהוּ | κένωμα καὶ οὐδέν | ἀργὸν καὶ ἀδιάκριτον | ἀόρατος καὶ ἀκατασκεύαστος | κενὸν καὶ οὐδέν | |
''';

      final table = parseHexaplaMarkdownTable(
        md,
        volume: 'PG 15',
        title: 'Origen, Hexapla (Genesis)',
      );
      expect(table.rows, hasLength(2));

      final r1 = table.rowsForRef('GEN.1.1').single;
      expect(r1.pgColumn, '15.145');
      expect(r1.textOf(HexaplaColumn.hebrew), 'בְּרֵאשִׁית');
      expect(r1.textOf(HexaplaColumn.aquila), 'ἐν κεφαλαίῳ');
      expect(r1.cell(HexaplaColumn.symmachus), isNull);
      expect(r1.textOf(HexaplaColumn.lxx), 'ἐν ἀρχῇ');
      expect(r1.cell(HexaplaColumn.theodotion)?.uncertain, isTrue);
      expect(r1.textOf(HexaplaColumn.theodotion), 'ἐν ἀρχῇ');
      expect(r1.apparatusNote, contains('literally'));

      final cmp = table.compareColumns(HexaplaColumn.aquila, HexaplaColumn.lxx);
      expect(cmp, hasLength(2));
      expect(cmp[0].differs, isTrue);
      expect(cmp[0].left, 'ἐν κεφαλαίῳ');
      expect(cmp[0].right, 'ἐν ἀρχῇ');

      // TSV parsing and JSON round-trip match.
      const tsv =
          'verse\thebrew\taquila\tsymmachus\tlxx\ttheodotion\n'
          'PSA.22.1\tאֵלִי אֵלִי\tἰσχυρέ μου ἰσχυρέ μου\tὁ θεός μου\tὁ θεός ὁ θεός μου\tὁ θεός μου\n';
      final fromTsv = parseHexaplaTsv(tsv, volume: 'PG 16.1');
      expect(fromTsv.rows.single.presentColumns, [
        HexaplaColumn.hebrew,
        HexaplaColumn.aquila,
        HexaplaColumn.symmachus,
        HexaplaColumn.lxx,
        HexaplaColumn.theodotion,
      ]);
      final roundTripped = HexaplaTable.fromJson(fromTsv.toJson());
      expect(roundTripped.rows.single.textOf(HexaplaColumn.aquila), 'ἰσχυρέ μου ἰσχυρέ μου');

      // Converts cleanly into a searchable Pack preserving PG milestones and hexapla column annotations.
      final pack = table.toPack(
        PackInfo(
          id: 'pg15-hexapla-gen',
          title: 'Origen, Hexapla (Genesis)',
          language: 'grc',
          references: 'bible',
          attribution: 'Migne, PG 15',
          source: 'PG 15',
          licence: Licence.parse('CC0-1.0'),
        ),
      );
      expect(pack.passageCount, 2);
      expect(pack.passageText(0), 'ἐν ἀρχῇ');
      final hexAnns = pack.annotationsOf(0).where((a) => a.type == 'hexapla').toList();
      expect(
        hexAnns.map((a) => a.data['column']),
        containsAll(['hebrew', 'aquila', 'lxx', 'theodotion']),
      );
    },
  );
}
