import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info() => PackInfo(
  id: 'ms-test',
  title: 'Test Codex',
  language: 'la',
  licence: Licence.parse('CC-BY-4.0'),
  attribution: 'Test',
  source: 'test',
);

Map<String, String> _passages(ImportResult result) {
  final pack = Pack.open(result.pack.build());
  return {for (var i = 0; i < pack.passageCount; i++) pack.refs[i]: pack.passageText(i)};
}

List<String?> _notes(ImportResult result) => [
  for (final a in result.pack.annotations)
    if (a.type == 'note') a.data['text'],
];

String _alto(String pages, {String tags = '', String file = 'cod_012r.jpg'}) =>
    '<alto xmlns="http://www.loc.gov/standards/alto/ns-v4#"><Description><sourceImageInformation>'
    '<fileName>$file</fileName></sourceImageInformation></Description><Tags>$tags</Tags>'
    '<Layout>$pages</Layout></alto>';

String _altoPage(String content) =>
    '<Page WIDTH="1000" HEIGHT="1500"><PrintSpace>$content</PrintSpace></Page>';

String _altoLine(String text, {String between = '<SP/>'}) =>
    '<TextLine>${text.split(' ').map((w) => '<String CONTENT="$w"/>').join(between)}</TextLine>';

String _page(String content) =>
    '<PcGts xmlns="http://schema.primaresearch.org/PAGE/gts/pagecontent/2013-07-15">'
    '<Page imageFilename="cod_012r.jpg" imageWidth="1200" imageHeight="1500">$content</Page></PcGts>';

String _coords(int x, int y, int width) =>
    '<Coords points="$x,$y ${x + width},$y ${x + width},${y + 40} $x,${y + 40}"/>';

String _line(String text, int x, int y) =>
    '<TextLine id="l-$x-$y">${_coords(x, y, 390)}'
    '<TextEquiv><Unicode>$text</Unicode></TextEquiv></TextLine>';

String _region(
  String id,
  int x,
  int y,
  List<String> lines, {
  int width = 400,
  String attributes = '',
}) =>
    '<TextRegion id="$id" $attributes>${_coords(x, y, width)}'
    '${[for (final (i, l) in lines.indexed) _line(l, x, y + i * 40)].join()}</TextRegion>';

void main() {
  group('Lines and columns', () {
    test('lines are counted through the paragraphs of a column', () {
      final xml = _page(
        _region('r1', 100, 100, ['Incipit liber', 'de anima']) +
            _region('r2', 100, 500, ['Secundum capitulum', 'sequitur']),
      );
      expect(_passages(importPageXml(xml, _info())), {
        '12r.1': 'Incipit liber',
        '12r.2': 'de anima',
        '12r.3': 'Secundum capitulum',
        '12r.4': 'sequitur',
      });
    });

    test('a column with a title and two paragraphs is one column', () {
      final xml = _page(
        _region('h', 100, 20, ['Titulus'], width: 900) +
            _region('a1', 100, 100, ['alpha una']) +
            _region('a2', 100, 500, ['alpha duo']) +
            _region('b1', 600, 100, ['beta una']),
      );
      expect(_passages(importPageXml(xml, _info())), {
        '12ra.1': 'Titulus',
        '12ra.2': 'alpha una',
        '12ra.3': 'alpha duo',
        '12rb.1': 'beta una',
      });
    });

    test('an initial beside the text does not make columns', () {
      final xml = _page(
        _region('i', 100, 100, ['I'], width: 50) +
            _region('r', 100, 100, ['n principio']) +
            _region('n', 450, 200, ['v'], width: 40),
      );
      expect(_passages(importPageXml(xml, _info())).keys, ['12r.1', '12r.2', '12r.3']);
    });

    test('columns that the file numbers may have several regions', () {
      final xml = _alto(
        _altoPage(
          '<TextBlock TAGREFS="A">${_altoLine('alpha')}</TextBlock>'
          '<TextBlock TAGREFS="A">${_altoLine('beta')}</TextBlock>'
          '<TextBlock TAGREFS="B">${_altoLine('gamma')}</TextBlock>',
        ),
        tags:
            '<OtherTag ID="A" LABEL="MainZone:column#1"/>'
            '<OtherTag ID="B" LABEL="MainZone:column#2"/>',
      );
      expect(_passages(importAlto(xml, _info())).keys, ['12ra.1', '12ra.2', '12rb.1']);
    });
  });

  group('Nothing of a PAGE file is lost', () {
    test('tables, regions in regions, and regions without lines', () {
      String cell(int row, int col, String text) =>
          '<TableCell row="$row" col="$col" id="c$row$col">${_coords(100 + col * 500, 500, 390)}'
          '${_line(text, 100 + col * 500, 500 + row * 40)}</TableCell>';
      final xml = _page(
        '<TextRegion id="r1">${_coords(100, 100, 900)}${_line('Census villae', 100, 100)}'
        '${_region('r2', 100, 200, ['interior'])}</TextRegion>'
        '<TableRegion id="t">${_coords(100, 500, 900)}'
        '${cell(1, 0, 'Petrus')}${cell(0, 0, 'Iohannes')}${cell(0, 1, 'sex')}</TableRegion>'
        '<TextRegion id="r3">${_coords(100, 900, 900)}'
        '<TextEquiv><Unicode>solum in\nregione</Unicode></TextEquiv></TextRegion>',
      );
      final result = importPageXml(xml, _info());
      expect(_passages(result), {
        '12r.1': 'Census villae',
        '12r.2': 'interior',
        '12r.3': 'Iohannes',
        '12r.4': 'sex',
        '12r.5': 'Petrus',
        '12r.6': 'solum in',
        '12r.7': 'regione',
      });
      expect(result.warnings, isEmpty);
    });

    test('the text of a region is not read twice', () {
      final xml = _page(
        '<TextRegion id="r1">${_coords(100, 100, 900)}${_line('verbum', 100, 100)}'
        '<TextEquiv><Unicode>verbum</Unicode></TextEquiv></TextRegion>',
      );
      expect(_passages(importPageXml(xml, _info())).values, ['verbum']);
    });
  });

  group('Readings of a line', () {
    String line(String content) =>
        _page('<TextRegion id="r"><TextLine>$content</TextLine></TextRegion>');
    String reading(String text, [String attributes = '']) =>
        '<TextEquiv $attributes><Unicode>$text</Unicode></TextEquiv>';

    test('the first of several readings counts', () {
      final xml = line(
        reading('uerbnm clei', 'index="1" conf="0.21"') +
            reading('verbum dei', 'index="0" conf="0.98"') +
            reading('uerbum del', 'index="2" conf="0.1"'),
      );
      final result = importPageXml(xml, _info());
      expect(_passages(result).values, ['verbum dei']);
      expect(result.pack.annotations.where((a) => a.type == 'doubt'), isEmpty);
      expect(_passages(importPageXml(line(reading('unum') + reading('duo')), _info())).values, [
        'unum',
      ]);
    });

    test('words stand in for an empty line, and are not taken from their first letter', () {
      String word(String text) => '<Word><Glyph>${reading(text[0])}</Glyph>${reading(text)}</Word>';
      expect(
        _passages(importPageXml(line(word('verbum') + word('dei') + reading('')), _info())).values,
        ['verbum dei'],
      );
    });
  });

  test('each page of an ALTO file has its own folio', () {
    String page(int n) =>
        '<Page PHYSICAL_IMG_NR="$n"><PrintSpace><TextBlock>${_altoLine('pagina')}</TextBlock></PrintSpace></Page>';
    final xml = _alto([page(0), page(1), page(1)].join(), file: 'codex.tif');
    expect(_passages(importAlto(xml, _info())).keys, ['0.1', '1.1', '1-2.1']);
    expect([for (final p in parseAltoPages(xml, folio: '3r')) p.folio], ['3r', '3r-2', '3r-3']);
  });

  group('What stands in the margin', () {
    test('ALTO margins and quire marks become notes', () {
      final xml = _alto(
        '<Page WIDTH="1000" HEIGHT="1500">'
        '<TopMargin><TextBlock>${_altoLine('LIBER PRIMUS')}</TextBlock></TopMargin>'
        '<PrintSpace><TextBlock>${_altoLine('textus principalis')}</TextBlock>'
        '<TextBlock TAGREFS="Q">${_altoLine('dei gratia')}</TextBlock></PrintSpace></Page>',
        tags: '<OtherTag ID="Q" LABEL="QuireMarksZone"/>',
      );
      final result = importAlto(xml, _info());
      expect(_passages(result), {'12r.1': 'textus principalis'});
      expect(_notes(result), ['LIBER PRIMUS', 'dei gratia']);
    });

    test('the type of a PAGE region is found after other values', () {
      final xml = _page(
        _region('r1', 100, 100, ['textus']) +
            _region(
              'r2',
              600,
              100,
              ['nota'],
              attributes:
                  'custom="readingOrder {index:1;} structure {score:0.9; type:marginalia;}"',
            ),
      );
      final result = importPageXml(xml, _info());
      expect(_passages(result), {'12r.1': 'textus'});
      expect(_notes(result), ['nota']);
    });
  });

  group('Reading order', () {
    test('groups are read one after the other', () {
      final xml = _page(
        '<ReadingOrder><OrderedGroup id="ro">'
        '<OrderedGroupIndexed id="g2" index="1"><RegionRefIndexed index="0" regionRef="b1"/>'
        '<RegionRefIndexed index="1" regionRef="b2"/></OrderedGroupIndexed>'
        '<OrderedGroupIndexed id="g1" index="0"><RegionRefIndexed index="1" regionRef="a2"/>'
        '<RegionRefIndexed index="0" regionRef="a1"/></OrderedGroupIndexed>'
        '</OrderedGroup></ReadingOrder>'
        '${_region('b2', 600, 500, ['b duo'])}${_region('b1', 600, 100, ['b unum'])}'
        '${_region('a1', 100, 100, ['a unum'])}${_region('a2', 100, 500, ['a duo'])}',
      );
      expect(_passages(importPageXml(xml, _info())), {
        '12ra.1': 'a unum',
        '12ra.2': 'a duo',
        '12rb.1': 'b unum',
        '12rb.2': 'b duo',
      });
    });

    test('regions that it does not name keep their order', () {
      final xml = _page(
        '<ReadingOrder><OrderedGroup id="ro"><RegionRefIndexed index="0" regionRef="r39"/>'
        '</OrderedGroup></ReadingOrder>'
        '${[
          for (var i = 0; i < 40; i++) _region('r$i', 100, i * 30, ['linea $i']),
        ].join()}',
      );
      expect(_passages(importPageXml(xml, _info())).values, [
        'linea 39',
        for (var i = 0; i < 39; i++) 'linea $i',
      ]);
    });
  });

  test('words of ALTO stay apart where the file has no spaces at all', () {
    String text(String line) => _passages(
      importAlto(_alto(_altoPage('<TextBlock>$line</TextBlock>')), _info()),
    ).values.single;
    expect(text(_altoLine('In principio erat', between: '')), 'In principio erat');
    expect(
      text(
        '<TextLine><String CONTENT="uer"/><String CONTENT="bum"/><SP/><String CONTENT="dei"/></TextLine>',
      ),
      'uerbum dei',
    );
    expect(text('<TextLine><String CONTENT="uer"/><HYP CONTENT="-"/></TextLine>'), 'uer-');
  });
}
