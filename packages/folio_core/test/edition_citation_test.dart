import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack edition(String language, {bool wroot = false}) {
  final b = PackBuilder(
    PackInfo(
      id: wroot ? 'wroot-bonaventure.bon-test-la' : 'aristotle-test-$language',
      title: 'Work',
      author: 'Author',
      edition: 'Test edition',
      translator: language == 'en' ? 'Translator' : null,
      language: language,
      licence: Licence.parse(wroot ? 'CC-BY-NC-4.0' : 'CC0-1.0'),
      source: wroot ? 'https://bonaventure.wrootpress.com/' : 'https://aristotle.johnhboyer.com/',
      attribution: 'Credit',
      revision: 'immutable',
    ),
  );
  b.passage(wroot ? 'bon-test-1' : '1094a');
  b.token('alpha');
  b.token('beta');
  b.token('gamma');
  b.annotations.addAll([
    Annotation('milestone', 0, 0, {'unit': 'line', 'n': '1094a1', 'placement': 'source'}),
    Annotation('milestone', 1, 1, {'unit': 'line', 'n': '1094a5', 'placement': 'aligned'}),
    Annotation('milestone', 2, 2, {'unit': 'line', 'n': '1094a10'}),
    Annotation('page', 1, 1, {'n': '12'}),
  ]);
  b.passage(wroot ? 'bon-test-2' : '1094b');
  b.token('delta');
  return Pack.open(b.build());
}

void main() {
  test('exports source, licence, translator, and marker placement evidence', () {
    final e = EditionCitation.passages(edition('en'), 0, 1);
    expect(e.reference, contains('1094a–1094b'));
    expect(e.reference, contains('attested line markers: 1094a1'));
    expect(e.reference, isNot(contains('1094a10')));
    expect(e.reference, contains('other line placements approximate'));
    expect(e.reference, contains('trans. Translator'));
    expect(e.quotation, contains('immutable'));
    expect(e.quotation, contains('CC0-1.0; Credit'));
    expect(e.toJson()['endRef'], '1094b');
    expect(e.marks.where((m) => m.evidence == 'approximate'), hasLength(1));
    expect(e.marks.where((m) => m.evidence == 'aligned'), hasLength(1));
  });
  test('does not present a Wroot page marker as a Bekker line or certified edition', () {
    final e = EditionCitation.passages(edition('la', wroot: true), 0, 0);
    expect(e.reference, contains('bon-test-1'));
    expect(e.reference, contains('page markers: 12'));
    expect(e.reference, contains('working draft'));
    expect(e.reference, isNot(contains('Bekker')));
    expect(e.quotation, contains('CC-BY-NC-4.0'));
    expect(e.marks, hasLength(1));
    expect(() => EditionCitation.passages(edition('en'), 1, 0), throwsRangeError);
  });
}
