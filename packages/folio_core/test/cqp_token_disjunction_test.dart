import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  final b = PackBuilder(
    PackInfo(
      id: 'query-disjunction',
      title: 'Query disjunction',
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Constructed regression fixture',
      source: 'test',
    ),
  )..passage('s1');
  b
    ..token('dixit', layers: {'pos': 'VERB', 'morph': 'Tense=Past'})
    ..token('est', layers: {'pos': 'AUX', 'morph': 'Tense=Pres'})
    ..token('dicit', layers: {'pos': 'VERB', 'morph': 'Tense=Pres'})
    ..token('res', layers: {'pos': 'NOUN', 'morph': 'Case=Nom'});
  final pack = Pack.open(b.build());

  List<int> starts(String query) => [
    for (final hit in Query.parse(query).run(pack))
      for (final span in hit.spans) span.start,
  ];

  test('CQP predicate OR matches both branches and preserves value alternatives', () {
    expect(starts('[pos="VERB" | pos="AUX"]'), [0, 1, 2]);
    expect(starts('[pos="VERB"|pos="AUX"]'), [0, 1, 2]);
    expect(starts('[pos="VERB" || pos="AUX"]'), [0, 1, 2]);
    expect(starts('[pos="VERB|AUX"]'), [0, 1, 2]);
    expect(starts('[pos=VERB|AUX]'), [0, 1, 2]);
    expect(starts('[pos=/VERB|AUX/]'), [0, 1, 2]);
  });

  test('CQP flat conjunction binds more tightly than predicate disjunction', () {
    expect(starts('[pos="VERB" & morph=/Tense=Past/ | pos="AUX"]'), [0, 1]);
    expect(starts('[pos="VERB" | pos="VERB" & morph=/Tense=Past/]'), [0, 2]);
  });

  test('CQP token labels remain bound across predicate alternatives', () {
    expect(starts('a:[pos="VERB" | pos="AUX"] :: a.Tense == "Past"'), [0]);
  });
}
