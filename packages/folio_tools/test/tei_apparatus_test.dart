import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

PackInfo _info() => PackInfo(
  id: 'test',
  title: 'Test',
  language: 'la',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'nobody',
  source: 'test',
);

Pack _read(String xml) => Pack.open(importTei(xml, _info()).pack.build());
String _write(Pack pack) => utf8.decode(exportText(pack, 'tei'));

/// What each state has in every passage, with signs where nothing is known.
Map<String, List<String>> _texts(Pack pack) {
  final states = TextStates.of(pack);
  return {
    for (final s in states.states.values)
      s.sign: [
        for (var p = 0; p < pack.passageCount; p++) markedStateText(states.textOf(pack, p, s.id)),
      ],
  };
}

/// Writes [pack] and reads it again: every state must still have its text.
String _comesBack(Pack pack) {
  final xml = _write(pack), again = _read(xml);
  expect(again.passageCount, pack.passageCount);
  for (var p = 0; p < pack.passageCount; p++) {
    expect(again.refs[p], pack.refs[p]);
    expect(again.passageText(p), pack.passageText(p));
  }
  expect(_texts(again), _texts(pack));
  return xml;
}

void main() {
  test('gaps of witnesses, struck out verses and moved words come back', () {
    final pack = _read('''
<TEI><text><body><ab n="1">a <delSpan spanTo="#z"/>b</ab><ab n="2">c <anchor xml:id="z"/>d</ab>
<ab n="3">e <app><lem>f</lem><rdg wit="#G"><lacunaStart/></rdg></app> g</ab>
<ab n="4">h <app><lem>i</lem><rdg wit="#G"><lacunaEnd/></rdg><rdg wit="#A">I</rdg></app> k</ab>
<ab n="5">l <seg xml:id="p">m</seg> <seg xml:id="q">n</seg> o</ab></body>
<back><listTranspose><transpose hand="#H"><ptr target="#q"/><ptr target="#p"/></transpose></listTranspose></back>
</text></TEI>''');
    final states = TextStates.of(pack);
    expect(
      stateText(states.textOf(pack, 4, 'H')).replaceAll(RegExp(r'\s+'), ' ').trim(),
      'l n m o',
    );
    final again = _read(_comesBack(pack));
    expect(
      [for (final a in again.annotations.where(isStruckOut)) again.text(a.start, a.end).trim()],
      ['b', 'c'],
    );
  });

  test('an apparatus stands in the text, with its witnesses in the header', () {
    final pack = _read('''
<TEI><teiHeader><fileDesc><sourceDesc>
<listWit><witness xml:id="M">Codex Mediceus <ref target="https://example.org/canvas/1">facsimile</ref><listWit><witness xml:id="Mc">its corrector<ptr target="https://example.org/canvas/2"/></witness></listWit></witness>
<witness xml:id="P"/></listWit>
<listBibl><bibl xml:id="Lachmann">Karl Lachmann<ptr target="https://example.org/edition #local"/></bibl></listBibl></sourceDesc></fileDesc></teiHeader>
<text><body><ab n="1">Arma <app type="substantive"><lem wit="#M">virumque</lem>
<rdg wit="#Mc #P" type="spelling">uirumque</rdg><rdg source="#Lachmann">virum</rdg></app> cano<app><lem/>
<rdg wit="#P">rum</rdg></app>, Troiae <app><lem wit="#M">qui</lem><rdg wit="#P"/></app> primus
ab <app><lem wit="#M">oris</lem><rdg wit="#P"><gap/></rdg></app>.</ab></body></text></TEI>''');
    final xml = _comesBack(pack);
    final document = XmlDocument.parse(xml);
    expect(document.findAllElements('app'), hasLength(4));
    expect(document.findAllElements('anchor'), isEmpty);
    expect(
      document.findAllElements('variantEncoding').single.getAttribute('method'),
      'parallel-segmentation',
    );
    expect(xml, contains('<rdg type="spelling" wit="#Mc #P">uirumque</rdg>'));
    expect(xml, contains('<rdg source="#Lachmann">virum</rdg>'));
    final links = {for (final witness in pack.states) witness.id: witness.sourceLinks};
    expect(links['M'], ['https://example.org/canvas/1']);
    expect(links['Mc'], ['https://example.org/canvas/2']);
    expect(links['Lachmann'], ['https://example.org/edition']);
    final again = _read(xml);
    expect([for (final s in again.states) s.toJson()], [for (final s in pack.states) s.toJson()]);
  });

  test('variants that overlap or go beyond a passage point to the text', () {
    final builder = PackBuilder(_info());
    addPassage(builder, '1', 'unus duo tres quattuor');
    addPassage(builder, '2', 'quinque sex');
    void app(String n, int start, int end, String other, String wit) {
      builder.annotations
        ..add(Annotation('reading', start, end, {'app': n, 'text': '', 'shown': 'yes', 'wit': 'A'}))
        ..add(Annotation('reading', start, end, {'app': n, 'text': other, 'wit': wit}));
    }

    app('1', 0, 2, 'I II', 'B');
    app('2', 1, 3, 'II III', 'C');
    app('3', 3, 5, 'IV V', 'D');
    app('4', 5, 6, 'VI', 'B');
    final xml = _comesBack(Pack.open(builder.build()));
    final document = XmlDocument.parse(xml);
    expect(document.findAllElements('anchor'), hasLength(4));
    expect(document.findAllElements('listApp').single.childElements, hasLength(2));
    expect(document.findAllElements('variantEncoding'), hasLength(2));
  });

  test('signs that XML does not allow as names stay what they are', () {
    final builder = PackBuilder(_info());
    addPassage(builder, '1', 'unus duo');
    builder.states.addAll(const [
      TextState('01', name: 'Sinaiticus'),
      TextState('01*', kind: StateKind.hand, base: '01'),
      TextState('01C1', kind: StateKind.hand, base: '01', name: 'first corrector'),
      TextState('NA28°', kind: StateKind.editor),
    ]);
    builder.annotations
      ..add(
        Annotation('reading', 0, 1, {'app': '1', 'text': 'unus', 'shown': 'yes', 'wit': '01C1'}),
      )
      ..add(Annotation('reading', 0, 1, {'app': '1', 'text': 'una', 'wit': '01*'}))
      ..add(Annotation('reading', 0, 1, {'app': '1', 'text': 'unum', 'source': 'NA28°'}));
    final xml = _comesBack(Pack.open(builder.build()));
    for (final e in XmlDocument.parse(xml).descendantElements) {
      final id = e.getAttribute('xml:id');
      if (id != null) expect(id, matches(r'^[A-Za-z_][A-Za-z0-9._-]*$'));
    }
  });

  test('stages, deletions and additions come back', () {
    final xml = _comesBack(
      _read('''
<TEI><teiHeader><fileDesc/><profileDesc><creation><listChange ordered="true"><change xml:id="a">ink</change>
<change xml:id="b">pencil</change></listChange></creation></profileDesc></teiHeader><text><body>
<ab n="1">occup<del change="#a">ie</del><add change="#a">y</add>d <add change="#b">all <del change="#b">of</del> their</add>
place<del change="#a">.</del><add change="#b">,</add> with a <del change="#b">very <add change="#a">very</add> old</del>
kite <add change="#a">&amp;</add> string</ab></body></text></TEI>'''),
    );
    expect(xml, contains('<del change="#b">very <add>very</add> old </del>kite'));
    expect(xml, contains('<listChange ordered="true">'));
  });

  test('a page that begins after a bracket does not divide the text', () {
    final pack = _read(
      '<TEI><text><body><ab n="1">unus (<pb n="7" break="no"/>duo) tres <pb n="8"/>quattuor</ab></body></text></TEI>',
    );
    final xml = _comesBack(pack);
    expect(xml, contains('(<pb n="7" break="no"/>duo) tres <pb n="8"/>quattuor'));
  });

  test('words of a reading that stand apart bring their space with them', () {
    String of(String app) => _texts(
      _read('<TEI><text><body><ab n="1">unus$app, tres</ab></body></text></TEI>'),
    )['A']!.single;
    expect(of('<app><lem/><rdg wit="#A">duo</rdg></app>'), 'unusduo, tres');
    expect(of('<app><lem/><rdg wit="#A"> duo</rdg></app>'), 'unus duo, tres');
  });

  test('variants beside the text can begin and end within words', () {
    final pack = _read('''
<TEI><teiHeader><encodingDesc><variantEncoding method="double-end-point" location="external"/></encodingDesc></teiHeader>
<text><body><ab n="1">vi<anchor xml:id="a"/>rum<anchor xml:id="b"/>que cano<anchor xml:id="c"/>, Troiae</ab>
<listApp><app from="#a" to="#b"><lem>rum</lem><rdg wit="#A">ros</rdg></app>
<app from="#c"><lem/><rdg wit="#A">bo</rdg></app></listApp></body></text></TEI>''');
    expect(_texts(pack)['A']!.first, 'virosque cano bo, Troiae');
  });
}
