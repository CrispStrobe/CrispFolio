import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _info(
  String id, {
  String language = 'la',
  String references = 'plain',
  String? numbering,
}) => PackInfo(
  id: id,
  title: id,
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'none',
  source: 'none',
  references: references,
  numbering: numbering,
);

Pack _pack(List<String> refs, {PackInfo? info, Map<String, String> sections = const {}}) {
  final b = PackBuilder(info ?? _info('x'));
  for (final r in refs) {
    b.passage(r);
    if (sections[r] case final n?) {
      b.annotations.add(
        Annotation('milestone', b.tokenCount, b.tokenCount, {'unit': 'section', 'n': n}),
      );
    }
    b.token('verbum');
  }
  return Pack.open(b.build());
}

void main() {
  test('the passages that a dictionary cites, and what it says there', () async {
    final text = PackBuilder(_info('tlg0012.tlg001.x'));
    for (var line = 1; line < 12; line++) {
      text
        ..passage('1.$line')
        ..token('a');
    }
    final long = '${'word ' * 40}Il. 1.2', at = long.length - 7;
    final dictionary = PackBuilder(_info('d'))..passage('x');
    void line(String said, List<CitedPlace> places) =>
        dictionary.token(said, after: '\n', layers: {placesLayer: writePlaces(places)});
    line('of gods, Il. 1.2, 1', const [
      (start: 9, end: 16, work: 'tlg0012.tlg001', ref: '1.2'),
      (start: 18, end: 19, work: 'tlg0012.tlg002', ref: '1.1'),
    ]);
    line(long, [(start: at, end: long.length, work: 'tlg0012.tlg001', ref: '1.2')]);
    // A whole book says nothing about its lines.
    line('Il. 1', const [(start: 0, end: 5, work: 'tlg0012.tlg001', ref: '1')]);
    final pack = Pack.open(dictionary.build());
    var steps = 0;
    final cited = await dictionaryCitations(
      pack,
      Pack.open(text.build()),
      pause: () => ++steps == 1 ? Future.value() : null,
    );
    expect(steps, greaterThan(1));
    expect(cited.keys, [1]);
    expect(beforeCitation(pack, cited[1]!.first), 'of gods, Il. 1.2');
    final article = pack.text(pack.start(0) + 1, pack.end(0));
    expect(article.substring(placeInArticle(pack, cited[1]!.last)), startsWith('Il. 1.2'));
    final said = beforeCitation(pack, cited[1]!.last);
    expect(said, allOf(startsWith('… word '), endsWith('word Il. 1.2')));
    expect(said.length, lessThan(125));
  });

  test('places are written shortly and read again', () {
    const places = [
      (start: 3, end: 12, work: 'tlg0012.tlg001', ref: '24.80'),
      (start: 14, end: 16, work: 'tlg0012.tlg001', ref: '24.83'),
      (start: 20, end: 30, work: 'phi0474.phi049', ref: '4.(14).33'),
    ];
    final value = writePlaces(places);
    expect(value, '3+9=tlg0012.tlg001:24.80 14+2=:24.83 20+10=phi0474.phi049:4.(14).33');
    expect(readPlaces(value), places);
    expect(readPlaces('1+2=:3 nonsense 4+x=a:5'), isEmpty);
    expect(writePlaces(const []), '');
  });

  test('works are known by the ids of their editions', () {
    bool holds(String id, String work) => holdsWork(_info(id), work);
    expect(holds('tlg0012.tlg001.perseus-grc2', 'tlg0012.tlg001'), isTrue);
    expect(holds('tlg0012.tlg0010.perseus-grc2', 'tlg0012.tlg001'), isFalse);
    expect(holds('glaux.0012-001', 'tlg0012.tlg001'), isTrue);
    expect(holds('tlg0086.tlg040.reader-grc', 'tlg0086.tlg039'), isTrue);
    expect(holds('tlg0086.tlg039.1st1k-grc1', 'tlg0086.tlg039'), isFalse);
    expect(holds('tlg0086.tlg918.reader-grc', 'tlg0086.tlg037'), isTrue);
    expect(holds('glaux.0086-037', 'tlg0086.tlg037'), isTrue);
    expect(holds('phi1348.abo011.perseus-lat2', 'phi1348.phi011'), isTrue);
    final bible = _info('gnt', language: 'grc', references: 'bible');
    expect(holdsWork(bible, 'tlg0031.tlg004'), isTrue);
    expect(holdsWork(bible, 'tlg0527.tlg001'), isFalse);
    expect(holdsWork(bible, 'tlg0012.tlg001'), isFalse);
    final septuagint = _info('l', language: 'grc', references: 'bible', numbering: 'lxx;GEN=eng');
    expect(holdsWork(septuagint, 'tlg0527.tlg001'), isTrue);
  });

  test('places are found however the text counts', () {
    List<String> at(Pack p, String ref, [String work = 'w']) => [
      for (final i in findCitedPlace(p, work, ref)) p.refs[i],
    ];
    final verses = _pack(['1.1', '1.2', '1.3', '2.1', '2.2', '2.7']);
    expect(at(verses, '1.2'), ['1.2']);
    // A line alone, if only one has the number.
    expect(at(verses, '7'), ['2.7']);
    expect(at(verses, '3.5'), isEmpty);
    expect(at(verses, '1.9'), isEmpty);
    // A text without sections has the chapter.
    expect(at(verses, '1.2.9'), ['1.2']);

    final cicero = _pack(['4.14', '4.33', '80']);
    expect(at(cicero, '4.(14).33'), ['4.33']);
    // Section 14 is not chapter 14.
    expect(at(cicero, '4.(14).99'), isEmpty);
    expect(at(cicero, '(29).80'), ['80']);

    final pliny = _pack(
      ['10.1', '10.2', '10.3', '11.1'],
      sections: {'10.1': '1', '10.2': '7', '11.1': '3'},
    );
    expect(at(pliny, '10.§3'), ['10.1']);
    expect(at(pliny, '10.§8'), ['10.2']);
    expect(at(pliny, '12.§8'), isEmpty);

    // A column has many lines.
    final column = PackBuilder(_info('m'))..passage('1022b');
    for (final (i, word) in ['a', 'b', 'c'].indexed) {
      column.annotations.add(
        Annotation('milestone', i, i, {'unit': 'line', 'n': '1022b${i + 31}'}),
      );
      column.token(word);
    }
    final lines = Pack.open(column.build());
    expect(at(lines, '1022b.32'), ['1022b']);
    expect(startOfCitedPlace(lines, 0, '5.1022b.32'), 1);
    expect(startOfCitedPlace(lines, 0, '1022b'), 0);
    expect(startOfCitedPlace(lines, 0, '1022b.99'), 0);

    final play = _pack([
      '2.2.speaker1',
      '2.2.178',
      '2.2.speaker2',
      '2.2.178b',
      '2.2.179',
      '2.2.180',
    ]);
    expect(at(play, '2.2.#1'), ['2.2.178', '2.2.178b']);
    expect(at(play, '2.2.#2'), ['2.2.179']);
    expect(at(play, '2.2.#99'), ['2.2.180']);

    final aristotle = _pack(['1.1022a', '1.1022b']);
    expect(at(_pack(['1022a', '1022b']), '5.1022b.32'), ['1022b']);
    expect(at(_pack(['1022a', '1022b']), '1022b.32'), ['1022b']);
    expect(at(aristotle, '1022b'), ['1.1022b']);

    final bible = _pack([
      'JHN.1.1',
      'JHN.1.2',
      'JHN.2.1',
      'PHM.1.12',
    ], info: _info('b', references: 'bible'));
    expect(at(bible, '1.2', 'tlg0031.tlg004'), ['JHN.1.2']);
    expect(at(bible, '1.2', 'tlg0031.tlg001'), isEmpty);
    expect(at(bible, '12', 'tlg0031.tlg018'), ['PHM.1.12']);
    expect(at(bible, '5', 'tlg0031.tlg004'), isEmpty);
  });
}
