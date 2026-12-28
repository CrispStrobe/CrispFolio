import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final info = PackInfo(
    id: 'openmgh.test',
    title: 'Test',
    language: 'la',
    licence: Licence.parse('CC-BY-4.0'),
    attribution: 'MGH',
    source: 'https://www.mgh.de',
  );
  (Pack, Map<String, int>) read(String source) {
    final result = importMgh(source, info);
    return (Pack.open(result.pack.build()), result.warnings);
  }

  Map<String, String> passages(Pack p) => {
    for (var i = 0; i < p.passageCount; i++) p.refs[i]: p.passageText(i),
  };
  List<(String, int)> heads(Pack p) => [
    for (final a in p.annotations)
      if (a.type == 'head') (a.data['text']!, a.start),
  ];

  test('a volume is cited by its pages, with the works above them', () {
    final (pack, warnings) = read('''
<TEI><text><body><div type="volume">
<div n="Epitaphium Enn." type="work"><ab><pb n="(LVIII)"/><lb n="1"/>Unus duo <pb n="LX"/>
<lb n="1"/>... tres quattuor.</ab></div>
<div n="Floriani ep." type="work">
  <div type="part"><ab>Quinque sex.</ab></div>
  <div type="part"><ab>Septem <pb n="LXI"/> octo.</ab></div>
  <div type="part"><ab><pb n="LXII"/>Novem.</ab></div>
</div></div></body></text></TEI>''');
    expect(passages(pack), {
      'LVIII': 'Unus duo',
      'LX': '... tres quattuor.',
      'LX.2': 'Quinque sex.',
      'LX.3': 'Septem',
      'LXI': 'octo.',
      'LXII': 'Novem.',
    });
    expect(heads(pack), [('Epitaphium Enn.', 0), ('Floriani ep.', 4)]);
    expect(pack.annotations.where((a) => a.type == 'page').map((a) => a.data['n']), [
      '(LVIII)', 'LX', 'LXI', 'LXII', //
    ]);
    expect(warnings, isEmpty);
  });

  test('words divided at the end of a line or page are put together', () {
    String divided(int n, String word, String first, String second, String between) =>
        '<w lemma="$word" xml:id="w$n" corresp="#w$n #w${n + 1}">$first</w>$between'
        '<w lemma="$word" xml:id="w${n + 1}" corresp="#w$n #w${n + 1}">$second</w>';
    final (pack, _) = read(
      '<TEI><text><body><div n="A" type="work"><ab><pb n="1"/>Dixit '
      '${divided(1, 'quomodo', 'quo-', 'modo', '\n<lb n="2"/>')}, et '
      '${divided(3, 'argumentum', 'ar(gumen-', 'tum', '\n<lb n="3"/>')}) <hi>'
      '${divided(5, 'reducebat', 'redu-', 'cebat', '</hi>\n<pb n="2"/><lb n="1"/><hi>')}</hi>. '
      '${divided(7, 'vulneratus', 'vul-', 'primo', '\n<lb n="2"/>')} die.'
      '</ab></div></body></text></TEI>',
    );
    expect(passages(pack), {
      '1': 'Dixit quomodo, et ar(gumentum) reducebat.',
      '2': 'vul- primo die.',
    });
    expect(pack.layerNames, isNot(contains('lemma')));
  });

  String charter(String title, String number, String date, String text) =>
      '''
<TEI><teiHeader><fileDesc><titleStmt><title>$title</title></titleStmt><sourceDesc><bibl>
<idno type="charternum">$number</idno><date>$date</date></bibl></sourceDesc></fileDesc></teiHeader>
<text><body><div type="tenor">$text</div></body></text></TEI>''';
  String volume(List<String> charters) => '<teiCorpus>${charters.join('\n')}</teiCorpus>';

  test('charters are cited by their numbers', () {
    final (pack, warnings) = read(
      volume([
        charter('MGH D F I 316', '316', '1160', '<ab><pb n="7"/>In nomine <pb n="8"/>dei.</ab>'),
        charter('MGH D F I (add) 316a', '316a', '1161', '<ab>Amen.</ab>'),
        charter('MGH D F I * 317', '* 317', '1162', ''),
        charter('MGH D F I * 318', '* 318', '', '<ab>Fridericus rex.</ab>'),
        charter('658  Zweifelhaft', '658  Zweifelhaft', '', '<ab>Rex.</ab>'),
      ]),
    );
    expect(passages(pack), {
      '316': 'In nomine dei.',
      '316a': 'Amen.',
      '318': 'Fridericus rex.',
      '658': 'Rex.',
    });
    expect(heads(pack).map((h) => h.$1), [
      'D F I 316 · 1160', 'D F I (add) 316a · 1161', 'D F I * 318', '658 Zweifelhaft', //
    ]);
    expect(warnings, {'charter of which the edition has no text': 1});
  });

  test('where the charters of several rulers are counted apart, they are named', () {
    final (pack, _) = read(
      volume([
        charter('MGH D Lo I 1', '1', '822', '<ab>Hlotharius.</ab>'),
        charter('MGH D Lo II 1', '1', '855', '<ab>Item.</ab>'),
      ]),
    );
    expect(passages(pack).keys, ['Lo_I.1', 'Lo_II.1']);
  });

  test('what is left of the marks of notes is taken out', () {
    final (pack, _) = read(
      volume([
        charter(
          'MGH D F I 1',
          '1',
          '',
          '<ab>F(ridericus)) deiʹ) gratiaʹʹ), rex") et) semper s) augustus. 13) Si qui) etiam.8) '
              'de ęc-\n<lb n="2"/>clesiaʹ [nostra]) <w lemma="famulantes" xml:id="w1" corresp="#w1 #w2">famu-</w>\n'
              '<lb n="3"/><w lemma="famulantes" xml:id="w2" corresp="#w1 #w2">lantesʹ)</w>, sancte *) Cho#x030c;nradi '
              'librarum V) auri (SR. NN.)ʹ) (M.)) subscripsi) ʹ) (SI.) largissimix02b9; ʹ.</ab>',
        ),
      ]),
    );
    expect(passages(pack), {
      '1':
          'F(ridericus) dei gratia, rex et semper augustus. 13) Si qui etiam. '
          'de ęcclesia [nostra] famulantes, sancte Cho\u030cnradi librarum V auri (SR. NN.) (M.) subscripsi (SI.) largissimi.',
    });
  });

  test('a volume with few brackets keeps them, and works keep their quotation marks', () {
    String work(String text) =>
        '<TEI><text><body><div n="A" type="work"><ab><pb n="1"/>$text</ab></div></body></text></TEI>';
    final many = List.filled(250, 'verbum').join(' ');
    expect(passages(read(work('$many finis).')).$1)['1'], endsWith('verbum finis).'));
    expect(
      passages(read(work("serviat 'ultima Thyle'). habet regnum) et")).$1)['1'],
      "serviat 'ultima Thyle'. habet regnum et",
    );
  });
}
