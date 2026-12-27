import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info(String language) => PackInfo(
  id: 't',
  title: 'T',
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 't',
  source: 't',
);

ImportResult _import(String source, {String? base, String language = 'en', bool sure = false}) =>
    importCollation(readCollation(source, sure: sure)!, _info(language), base: base);

Pack _pack(String source, {String? base, String language = 'en'}) =>
    Pack.open(_import(source, base: base, language: language).pack.build());

/// The words of the witness with [sign], or null where its page is lost.
String? _text(Pack pack, String sign, [int passage = 0]) {
  final states = TextStates.of(pack);
  final id = states.states.values.firstWhere((s) => s.sign == sign).id;
  final runs = states.textOf(pack, passage, id);
  if (runs.any((r) => r.basis == StateBasis.lacking)) return null;
  return RegExp(
    r'[\p{L}\p{N}]+',
    unicode: true,
  ).allMatches(runs.map((r) => r.text).join(' ')).map((m) => m[0]).join(' ');
}

// What CollateX 2.3 makes of the three sentences in [_cats].
const _cats = {
  'A': 'the black cat sat on the mat',
  'B': 'the white cat sat on a black mat',
  'C': 'the cat sat on the mat',
};
const _rows =
    'A,the ,black ,cat sat ,,on ,the ,mat\r\n'
    'B,the ,white ,cat sat ,,on ,a black ,mat\r\n'
    'C,the ,,cat sat,", ",on ,the ,mat\r\n';
const _columns =
    'A,B,C\r\nthe ,the ,the \r\nblack ,white ,\r\ncat sat ,cat sat ,cat sat\r\n'
    ',,", "\r\non ,on ,on \r\nthe ,a black ,the \r\nmat,mat,mat\r\n';
const _tei =
    '<?xml version="1.0" ?><cx:apparatus xmlns:cx="http://interedition.eu/collatex/ns/1.0" '
    'xmlns="http://www.tei-c.org/ns/1.0">the <app><rdg wit="#A">black</rdg><rdg wit="#B">white</rdg></app>'
    ' cat sat <app><rdg wit="#C">,</rdg></app> on <app><rdg wit="#A #C">the</rdg><rdg wit="#B">a black'
    '</rdg></app> mat</cx:apparatus>';

List<int> _zip(Map<String, String> files) {
  final archive = Archive();
  files.forEach((name, text) => archive.add(ArchiveFile.bytes(name, utf8.encode(text))));
  return ZipEncoder().encode(archive);
}

void main() {
  test('all that CollateX writes gives the same text', () {
    List<Object?> tokens(String cell) => [
      for (final m in RegExp(r'\S+\s*').allMatches(cell)) {'t': m[0], 'n': m[0]!.trim()},
    ];
    final rows = [
      for (final row in parseTable(_rows)) [for (final c in row.skip(1)) tokens(c)],
    ];
    final java = {
      'witnesses': ['A', 'B', 'C'],
      'table': [
        for (var i = 0; i < rows.first.length; i++) [for (final r in rows) r[i]],
      ],
    };
    final python = {
      'table': [
        for (final row in rows) [for (final c in row) c.isEmpty ? null : c],
      ],
      'witnesses': ['A', 'B', 'C'],
    };
    for (final source in [_rows, _columns, _tei, jsonEncode(java), jsonEncode(python)]) {
      final pack = _pack(source);
      expect(pack.passageText(0).trim(), _cats['A']);
      for (final MapEntry(key: sign, value: text) in _cats.entries) {
        expect(_text(pack, sign), text, reason: source);
      }
      final places = TextStates.of(pack).places;
      expect([for (final p in places) p.lemmaOf(pack)], ['black', 'the']);
      expect(_pack(source, base: 'B').passageText(0).trim(), _cats['B']);
    }
    // The comma that only C has.
    expect(_import(_rows).warnings.values, [1]);
    expect(
      isCollateX(_tei) && isCollateX(jsonEncode(java)) && isCollateX(jsonEncode(python)),
      isTrue,
    );
    expect(() => _import(_rows, base: 'D'), throwsFormatException);
  });

  test('whole verses in a spreadsheet are put side by side', () {
    const verses =
        'ref;M;P 66;01;01C1;note\n'
        '1.1;arma uirumque cano, Troiae qui primus;arma cano Troiae qui nunc primus;;'
        'arma uirumque cano Troiae qui primus;x\n'
        '1.2;Italiam fato profugus uenit litora;om.;Italiam fato profugus venit litora;=;\n'
        '1.3;multum ille et terris iactatus;=;lac.;multum ille et alto iactatus;';
    final pack = _pack(verses, language: 'la');
    expect([for (var p = 0; p < 3; p++) pack.refs[p]], ['1.1', '1.2', '1.3']);
    expect(pack.passageText(0).trim(), 'arma uirumque cano, Troiae qui primus');
    expect(_text(pack, 'P 66'), 'arma cano Troiae qui nunc primus');
    expect(_text(pack, 'P 66', 1), '');
    expect(_text(pack, 'P 66', 2), 'multum ille et terris iactatus');
    // Nothing in a whole verse is a lost page, and the corrector still has it.
    expect(_text(pack, '01'), isNull);
    expect(_text(pack, '01C1'), 'arma uirumque cano Troiae qui primus');
    expect(_text(pack, '01', 1), 'Italiam fato profugus venit litora');
    expect(_text(pack, '01', 2), isNull);
    expect(_text(pack, '01C1', 2), 'multum ille et alto iactatus');

    final states = TextStates.of(pack);
    expect(states.states['01C1']!.base, '01');
    final spelled = states.places.firstWhere((p) => p.lemmaOf(pack) == 'uenit');
    expect(spelled.readings.last.data['kind'], 'spelling');
  });

  test('the text of the edition is no witness', () {
    final pack = _pack(
      'ref\ttext\tA\tB\n1\tin principio\tin principio\tin primo\n1\terat\test\terat',
    );
    expect(pack.passageText(0).trim(), 'in principio erat');
    expect(TextStates.of(pack).states.keys, ['A', 'B']);
    expect(_text(pack, 'A'), 'in principio est');
    expect(_text(pack, 'B'), 'in primo erat');

    // Its words are not lost if a manuscript leads.
    final other = _pack(
      'ref\ttext\tA\tB\n\tin principio\tin principio\tin primo\n1\terat\test\terat',
      base: 'B',
    );
    expect([other.refs[0], other.refs[1]], ['0', '1']);
    expect(other.passageText(0).trim(), 'in primo');
    expect(_text(other, 'text'), 'in principio');
    expect(_text(other, 'A', 1), 'est');
  });

  test('a text and its translations are no collation', () {
    for (final table in [
      'ref;la;de;note\n1.1;unum duo;eins zwei;N\n1.2;tria;drei;',
      'text\tde\nunum\teins\nduo\tzwei',
      // Two editions in one language.
      'ref,la,la-x-old\n1,unum duo,unum duo\n2,tria,tria',
      '{"ref":"1","text":"x","de":"z"}\n{"ref":"2","text":"y","de":"u"}',
      'Ein Text, der nur ein Text ist.\nUnd noch einer.',
      '<TEI><text><body><p>a</p></body></text></TEI>',
      '',
    ]) {
      expect(readCollation(table), isNull, reason: table);
    }
  });

  test('a witness that CollateX does not name is missed', () {
    final result = _import(
      '<cx:apparatus xmlns:cx="x">a b <app><rdg wit="#A">c</rdg></app></cx:apparatus>',
    );
    expect(result.warnings.keys, ['witness that the file does not name']);
  });

  test('spreadsheets of Excel and LibreOffice', () {
    final excel = _zip({
      'xl/workbook.xml':
          '<workbook xmlns:r="r"><sheets><sheet name="leer" r:id="r1"/><sheet name="x" r:id="r2"/></sheets></workbook>',
      'xl/_rels/workbook.xml.rels':
          '<Relationships><Relationship Id="r1" Target="worksheets/sheet1.xml"/>'
          '<Relationship Id="r2" Target="/xl/worksheets/sheet2.xml"/></Relationships>',
      'xl/worksheets/sheet1.xml': '<worksheet><sheetData/></worksheet>',
      'xl/worksheets/sheet2.xml':
          '<worksheet><sheetData><row><c r="A1" t="s"><v>0</v></c><c r="C1" t="inlineStr"><is><t>B</t></is></c></row>'
          '<row/><row><c r="A3"><v>1.1</v></c><c r="B3" t="s"><v>1</v></c></row></sheetData></worksheet>',
      'xl/sharedStrings.xml':
          '<sst><si><t>ref</t></si><si><r><t>a "b"</t></r><r><t>;\tc</t></r><rPh><t>no</t></rPh></si></sst>',
    });
    expect(parseTable(spreadsheetText(excel)), [
      ['ref', '', 'B'],
      ['1.1', 'a "b";\tc', ''],
    ]);
    final open = _zip({
      'mimetype': 'application/vnd.oasis.opendocument.spreadsheet',
      'content.xml':
          '<o xmlns:t="t" xmlns:x="x"><t:table><t:table-row><t:table-cell><x:p>ref</x:p></t:table-cell>'
          '<t:table-cell t:number-columns-repeated="2"><x:p>a<x:s x:c="2"/>b</x:p></t:table-cell>'
          '<t:table-cell t:number-columns-repeated="16000"/></t:table-row>'
          '<t:table-row t:number-rows-repeated="1000000"><t:table-cell t:number-columns-repeated="16000"/>'
          '</t:table-row></t:table></o>',
    });
    expect(parseTable(spreadsheetText(open)), [
      ['ref', 'a  b', 'a  b'],
    ]);
    expect(isSpreadsheet(ZipDecoder().decodeBytes(open)), isTrue);
    expect(isSpreadsheet(ZipDecoder().decodeBytes(_zip({'word/document.xml': ''}))), isFalse);
  });
}
