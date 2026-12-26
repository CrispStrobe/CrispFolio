import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('Strong’s numbers are the same however they are written', () {
    bool same(String number, String value) => strongMatcher(number)!(value);
    expect(same('H559', 'H0559'), isTrue);
    expect(same('h0559', 'H559'), isTrue);
    expect(same('G25', '25'), isTrue, reason: 'a text with one language needs no letter');
    expect(same('0025', 'G0025'), isTrue);
    expect(same('G4053', 'G1537+G4053'), isTrue);
    expect(same('H725', 'H1886a|H0725'), isTrue);
    expect(same('H25', 'G0025'), isFalse);
    expect(same('H55', 'H0559'), isFalse);
    expect(same('H3509A', 'H3509a'), isTrue);
    expect(same('H3509a', 'H3509b'), isFalse, reason: 'another word');
    expect(same('G25', ''), isFalse);
    expect(strongMatcher('G25*'), isNull);
    expect(isStrongNumber('H0559'), isTrue);
    expect(isStrongNumber('559'), isFalse);
  });

  test('the search finds them', () {
    final builder = PackBuilder(
      PackInfo(
        id: 'numbers',
        title: 'Numbers',
        language: 'grc',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'test',
        source: 'test',
        references: 'plain',
      ),
    );
    for (final (i, (word, number)) in const [
      ('ἀγαπᾷ', 'G0025'),
      ('λόγος', 'G3056'),
      ('ὑπερεκπερισσοῦ', 'G5228+G1537+G4053'),
    ].indexed) {
      builder
        ..passage('${i + 1}')
        ..token(word, after: ' ', layers: {'strong': number});
    }
    final pack = Pack.open(builder.build());
    List<String> found(String query) => [
      for (final hit in Query.parse(query).run(pack)) pack.refs[hit.passage],
    ];
    for (final query in ['strong:G25', 'strong:G0025', 'strong:g25', 'strong:25', 'strong=G0025']) {
      expect(found(query), ['1'], reason: query);
    }
    expect(found('strong=G25'), isEmpty, reason: 'exactly as written');
    expect(found('strong:G4053'), ['3']);
    expect(found('strong:G25|G3056'), ['1', '2']);
    expect(found('strong:G3*'), ['2']);
    expect(found('strong:H25'), isEmpty);
  });
}
