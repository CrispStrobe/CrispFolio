import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

PackInfo _info(String id) => PackInfo(
  id: id,
  title: 'Divan',
  language: 'fa',
  licence: Licence.parse('CC-BY-SA-4.0'),
  attribution: '',
  source: '',
);

String _tei(String body) =>
    '<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><title>divan</title></teiHeader><text>'
    '<body><div n="urn:cts:perslit:x" type="edition">$body</div></body></text></TEI>';

String _line(int n, String a, String b) =>
    '<l n="$n">\n<seg n="a">$a</seg>\n<seg n="b">$b</seg>\n</l>';

String _div(String level, String n, String inner, [String? genre]) =>
    '<div n="$n" subtype="$level" type="textpart"${genre == null ? '' : ' genre="$genre"'}>'
    '\n$inner</div>';

Map<String, String> _texts(ImportResult r) {
  final p = Pack.open(r.pack.build());
  return {for (var i = 0; i < p.passageCount; i++) p.refs[i]: p.passageText(i).trim()};
}

List<String> _heads(ImportResult r) => [
  for (final a in r.pack.annotations)
    if (a.type == 'head') a.data['text']!,
];

void main() {
  test('Poems are counted within their kind, however the file writes it', () {
    final through = importPersian(
      _tei(
        _div('poem', '1', _line(1, 'آ', 'ب') + _line(2, 'ج', 'د'), 'Gh') +
            _div('poem', '2', _line(1, 'ه', 'و'), 'Gh') +
            _div('poem', '3', _line(1, 'ز', ''), 'R'),
      ),
      _info('pdl.hafez.divan'),
    );
    final expected = {'ghazal.1.1': 'آ / ب', 'ghazal.1.2': 'ج / د', 'ghazal.2.1': 'ه / و'};
    expect(_texts(through), {...expected, 'rubai.1.1': 'ز'});
    expect(_heads(through), ['غزلیات', 'رباعیات']);

    final grouped = importPersian(
      _tei(
        _div(
              'genre',
              'Gh',
              _div('poem', '1', _line(1, 'آ', 'ب') + _line(2, 'ج', 'د')) +
                  _div('poem', '2', _line(1, 'ه', 'و')),
            ) +
            _div('genre', 'robaee', _div('poem', '1', _line(1, 'ز', ''))),
      ),
      _info('pdl.rumi.divan'),
    );
    expect(_texts(grouped), _texts(through));
    expect(_heads(grouped), _heads(through));
  });

  test('Two groups of one kind, and kinds that nobody has explained', () {
    final r = importPersian(
      _tei(
        _div('poem', '1', _line(1, 'آ', 'ب'), 'Gh') +
            _div('poem', '2', _line(1, 'ج', 'د'), 'Ghk') +
            _div('poem', '3', _line(1, 'ه', 'و'), 'Gr') +
            _div('poem', '4', _line(1, 'ز', 'ح'), 'Tk'),
      ),
      _info('pdl.saeb.divan'),
    );
    expect(_texts(r).keys, ['ghazal.1.1', 'ghazal-g2.1.1', 'gr.1.1', 'takbeyt.1.1']);
  });

  test('Sections in the order of the alphabet come into their own, and once', () {
    String page(int n, String text) => _div('page', '$n', _div('paragraph', '1', text));
    final r = importPersian(
      _tei(
        _div('chapter', 'late', page(1, 'سه')) +
            _div(
              'chapter',
              'early',
              page(1, 'یک') + page(10, 'ده') + page(10, 'ده') + page(2, 'دو'),
            ),
      ),
      _info('pdl.x.prose'),
      chapters: [
        (code: 'early', number: '1', title: 'باب اول'),
        (code: 'late', number: '2', title: 'باب دوم'),
      ],
    );
    expect(_texts(r), {'1.1.1': 'یک', '1.2.1': 'دو', '1.10.1': 'ده', '2.1.1': 'سه'});
    expect(_texts(r).keys, ['1.1.1', '1.2.1', '1.10.1', '2.1.1']);
    expect(_heads(r), ['باب اول', 'باب دوم']);
    expect(r.warnings, {'section twice in the source': 1});
  });

  test('Verses in prose, and couplets through a book', () {
    final prose = importPersian(
      _tei(
        _div(
          'page',
          '1',
          _div('paragraph', '1', 'نثر') +
              _div('poem', '2', '<seg n="a">آ</seg>\n<seg n="b">ب</seg>') +
              _div('paragraph', '3', 'نثر'),
        ),
      ),
      _info('pdl.x.prose'),
    );
    expect(_texts(prose), {'1.1': 'نثر', '1.2': 'آ / ب', '1.3': 'نثر'});
    final masnavi = importPersian(
      _tei(
        _div(
              'chapter',
              'daftar1',
              _div('page', '1', _line(1, 'آ', 'ب')) + _div('page', '2', _line(1, 'ج', 'د')),
            ) +
            _div('chapter', 'daftar2', _div('page', '1', _line(1, 'ه', 'و'))),
      ),
      _info('pdl.rumi.masnavi'),
      through: true,
      chapters: [
        (code: 'daftar1', number: '1', title: 'دفتر اول'),
        (code: 'daftar2', number: '2', title: 'دفتر دوم'),
      ],
    );
    expect(_texts(masnavi), {'1.1': 'آ / ب', '1.2': 'ج / د', '2.1': 'ه / و'});
  });

  test('The list of the works is that of the catalogue', () async {
    // CI runs the tests from the root, `dart test` in the package from there.
    const path = 'tool/persian_works.json';
    final list = File(path).existsSync() ? File(path) : File('../../$path');
    final listed = jsonDecode(list.readAsStringSync()) as Map<String, Object?>;
    final works = await worksOf(collections.firstWhere((c) => c.id == 'persian'));
    final sources = (listed['works']! as List<Object?>).cast<Map<String, Object?>>();
    expect(works.map((w) => w.id), sources.map((w) => w['id']));
    for (final (i, w) in sources.indexed) {
      expect(works[i].place.split('|').first, w['file']);
      // The files do not name editions, so nothing from the lifetime of people today.
      expect(w['died'], lessThan(1955), reason: works[i].id);
    }
  });
}
