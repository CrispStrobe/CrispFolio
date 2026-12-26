import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('each epigram knows its poet', () {
    String epigram(int n, String key, String name, String verses) =>
        '<div type="textpart" subtype="epigram" n="$n"><docAuthor><persName key="$key">'
        '$name</persName></docAuthor>$verses</div>';
    final pack = Pack.open(
      importAnthology(
        '<TEI><text><body><div type="edition"><div type="textpart" subtype="book" n="5">'
        '${epigram(1, 'tlg-1492', 'Meleager', '<l n="1">ἔρως γλυκύς</l><l n="2">καὶ νύξ</l>')}'
        '${epigram(2, 'tlg-0114?', 'Antipater', '<l n="1">ἔρως πικρός</l>')}'
        '${epigram(3, 'tlg-0138', 'Anonymi Epigrammatici', '<l n="1">ἔρως τινός</l>')}'
        '${epigram(4, 'tlg-0533', 'Callimachus', '<label>ἄνευ στίχων</label><p/>')}'
        '</div></div></body></text></TEI>',
        PackInfo(
          id: 'tlg7000.test',
          title: 'Anthology',
          language: 'grc',
          licence: Licence.parse('CC0-1.0'),
          attribution: 'Test',
          source: 'Test',
        ),
      ).pack.build(),
    );
    expect(
      {for (var p = 0; p < pack.passageCount; p++) pack.refs[p]: speakersOf(pack, p).join()},
      {
        '5.1.text1': 'Meleager',
        '5.1.1': 'Meleager',
        '5.1.2': 'Meleager',
        '5.2.text1': 'Antipater Thessalonicensis',
        '5.2.1': 'Antipater Thessalonicensis',
        '5.3.text1': '',
        '5.3.1': '',
        '5.4': 'Callimachus',
      },
    );
    final hits = Query.parse('speaker:Meleager ερως').run(pack);
    expect(pack.refs[hits.single.passage], '5.1.1');
    // Only the word is marked, not that which has the name.
    expect(hits.single.spans, hasLength(1));
    expect(Query.parse('speaker:Meleager').run(pack), hasLength(3));
    expect(Query.parse('ερως -speaker:Meleager').run(pack), hasLength(2));
  });
}
