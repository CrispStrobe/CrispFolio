import 'package:folio_core/folio_core.dart';
import 'package:folio_import/src/quotations.dart';
import 'package:folio_import/src/athenaeus_quotes.dart';
import 'package:folio_import/src/gellius_quotes.dart';
import 'package:test/test.dart';

final _info = PackInfo(
  id: 'x',
  title: 'X',
  language: 'grc',
  licence: Licence.parse('CC-BY-SA-4.0'),
  attribution: 'Test',
  source: 'Test',
);

const _source =
    '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body><div type="edition">'
    '<div type="textpart" subtype="chapter" n="64"><p>Ἄλεξις φησι (<bibl>II 399 K</bibl>)· '
    '<quote rend="blockquote"><l>πίννας, κάραβον,</l><l>βολβούς.</l></quote> Ξέναρχος· '
    '<quote rend="blockquote"><sp><speaker>Α</speaker><l>βολβὸς φίλος.</l></sp></quote> καὶ πάλιν ὁ <quote>βολβός</quote>.</p></div>'
    '<div type="textpart" subtype="chapter" n="65"><p>ἡ δὲ παροιμία· '
    '<quote rend="blockquote"><l>οὐδέν σ’ ὀνήσει βολβός.</l></quote></p></div>'
    '</div></body></text></TEI>';

void main() {
  Pack read(int count) {
    final result = importQuotations(
      _source,
      _info,
      quotes: {
        'x': (
          by: 'Athenaeus',
          setOff: true,
          count: count,
          authors: {'Alexis': '0', 'Xenarchus': '1'},
        ),
      },
    )!;
    expect(result.warnings, count == 3 ? isEmpty : hasLength(1));
    return Pack.open(result.pack.build());
  }

  test('each quotation knows who wrote it', () {
    final pack = read(3);
    expect(speakersIn(pack).keys, unorderedEquals(['Athenaeus', 'Alexis', 'Xenarchus']));
    List<String> found(String query) => [
      for (final hit in Query.parse(query).run(pack))
        for (final s in hit.spans) '${pack.refs[hit.passage]} ${pack.text(s.start, s.end)}'.trim(),
    ];
    expect(found('speaker:Alexis βολβ*'), hasLength(1));
    expect(found('speaker:Xenarchus βολβ*').single, contains('βολβὸς'));
    // The proverb is nobody's.
    expect(found('speaker:Athenaeus βολβ*'), hasLength(2));
  });

  test('a line that only says where a quotation is from is by the author of the work', () {
    final result = importQuotations(
      '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body><div type="edition">'
      '<div type="textpart" subtype="chapter" n="5"><p><quote rend="blockquote"><l>Ἄμφις δ’ ἐν Πλάνῳ (<bibl>II 244 K</bibl>)·</l>'
      '<l>πρὸς τοὺς στρατηγούς</l></quote> <quote rend="blockquote"><l>πόσιος ἐξ ἔρον ἕντο (<bibl>Od. 1.150</bibl>)·</l>'
      '<l>μολπή</l></quote></p></div></div></body></text></TEI>',
      _info,
      quotes: {
        'x': (by: 'Athenaeus', setOff: true, count: 2, authors: {'Amphis': '0', 'Homer': '1'}),
      },
    )!;
    final pack = Pack.open(result.pack.build()), names = pack.layer(speakerLayer)!;
    final by = <String, String>{};
    for (var t = 0; t < pack.tokenCount; t++) {
      by.update(
        names.value(t),
        (s) => '$s ${pack.text(t, t + 1)}',
        ifAbsent: () => pack.text(t, t + 1),
      );
    }
    expect(by['Athenaeus'], startsWith('Ἄμφις'));
    expect(by['Amphis'], startsWith('πρὸς'));
    expect(by['Homer'], allOf(startsWith('πόσιος'), contains('μολπή')));
  });

  test('a part of a name is enough where nobody has it alone', () {
    final result = importQuotations(
      _source,
      _info,
      quotes: {
        'x': (
          by: 'Athenaeus',
          setOff: true,
          count: 3,
          authors: {'Philemon Comicus': '0', 'Philemon Iunior': '1'},
        ),
      },
    )!;
    final pack = Pack.open(result.pack.build());
    int found(String query) => Query.parse(query).run(pack).fold(0, (n, h) => n + h.spans.length);
    expect(found('speaker:Philemon βολβ*'), 2);
    expect(found('speaker:iunior βολβ*'), 1);
    expect(found('speaker:"Philemon Comicus" βολβ*'), 1);
    expect(found('speaker=Philemon βολβ*'), 0);
    expect(found('speaker:Phil βολβ*'), 0);
  });

  test('a quotation within a speech is by whom it quotes', () {
    final result = importQuotations(
      '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body><div type="edition">'
      '<div type="textpart" subtype="chapter" n="1"><p>Tum Favorinus: <q>Ennius</q>, inquit, <q>scripsit '
      '<quote rend="blockquote"><l>o Tite tute</l></quote> olim</q>. Haec ille.</p></div>'
      '</div></body></text></TEI>',
      _info,
      quotes: {
        'x': (by: 'Gellius', setOff: false, count: 3, authors: {'Favorinus': '0-1', 'Ennius': '2'}),
      },
    )!;
    final pack = Pack.open(result.pack.build()), names = pack.layer(speakerLayer)!;
    expect(
      [for (var t = 0; t < pack.tokenCount; t++) names.value(t)],
      [
        ...['Gellius', 'Gellius', 'Favorinus', 'Gellius', 'Favorinus'],
        ...['Ennius', 'Ennius', 'Ennius', 'Favorinus', 'Gellius', 'Gellius'],
      ],
    );
  });

  test('other quotations than expected name nobody', () {
    expect(read(4).layerNames, isNot(contains(speakerLayer)));
  });

  test('each quotation has one author at most', () {
    for (final MapEntry(key: id, value: (:count, :authors, by: _, setOff: _)) in {
      ...athenaeusQuotes,
      ...gelliusQuotes,
    }.entries) {
      final seen = <int>{};
      for (final MapEntry(key: author, value: numbers) in authors.entries) {
        for (final run in numbers.split(' ')) {
          final ends = [for (final n in run.split('-')) int.parse(n)];
          for (var i = ends.first; i <= ends.last; i++) {
            expect(seen.add(i) && i < count, isTrue, reason: '$id $author $i');
          }
        }
      }
    }
  });
}
