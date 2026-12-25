import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

Pack read(String body) => Pack.open(
  importPaged(
    '<TEI><text><body>$body</body></text></TEI>',
    PackInfo(
      id: 'fsw',
      title: 'Werke',
      language: 'de',
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'test',
      source: 'test',
    ),
  ).pack.build(),
);

Map<String, String> told(Pack p) => {
  for (var i = 0; i < p.passageCount; i++) p.refs[i]: p.passageText(i),
};

void main() {
  test('a printed edition is cited by page and paragraph, not by the depth of its parts', () {
    final p = read(
      '<pb n="[90]"/><div n="1"><head>Erster Theil</head><div n="2"><head>§. 1.</head>'
      '<p>Wir haben den Grund-<lb/>\n<pb n="91"/><fw type="header">§. 1. 91</fw><lb/>satz auf-<lb/>\nzusuchen.</p>'
      '<p>Er soll<pb n="92"/> gelten.</p><lg><l>Ein Vers</l><l>noch einer</l></lg></div></div>',
    );
    expect(told(p), {
      '90.1': 'Erster Theil',
      '90.2': '§. 1.',
      '90.3': 'Wir haben den Grundsatz aufzusuchen.',
      '91.1': 'Er soll gelten.',
      '92.1': 'Ein Vers',
      '92.2': 'noch einer',
    });
    expect([for (final i in p.resolve('92')) p.refs[i]], ['92.1', '92.2']);
  });

  test('a page within a long paragraph is found', () {
    final p = read('<pb n="1"/><p>Eins<pb n="2"/> zwei<pb n="3"/> drei</p><p>vier</p>');
    expect([for (final i in p.resolve('2')) p.refs[i]], ['1.1']);
  });

  test('words, paragraphs and notes that a page cuts in two are whole again', () {
    final p = read(
      '<div><pb n="201" type="body"/><p><lb n="1"/>kön<pc force="weak">-</pc><lb n="2" break="no"/>nen '
      'Begriffe<note n="*" xml:id="a">Ein<lb/>Wort</note> ver-</p>'
      '<pb n="202"/><p><lb n="1"/>schiedene<note xml:id="b" prev="#a">und<lb/>mehr</note> von der</p>'
      '<pb n="203"/><p>Vernunft.</p><pb n="204"/><p>Neu.</p></div>',
    );
    expect(told(p), {'201.1': 'können Begriffe verschiedene von der Vernunft.', '204.1': 'Neu.'});
    final notes = p.annotations.where((a) => a.type == 'note');
    expect(notes.single.data['text'], 'Ein Wort und mehr');
  });

  test('where paragraphs can end with a page, only a small letter goes on', () {
    final p = read(
      '<div><pb n="1"/><p>Goethe an</p><pb n="2"/><p>Schiller</p><pb n="3"/><p>und</p>'
      '<pb n="4"/><p>andere.</p></div>',
    );
    expect(told(p), {'1.1': 'Goethe an', '2.1': 'Schiller und andere.'});
  });
}
