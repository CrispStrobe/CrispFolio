import 'package:crispfolio/parts/citations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio_core/folio_core.dart';

void main() {
  CitationEdge edge(String id, String ref, String target) => CitationEdge(
    fromPack: id,
    fromRef: ref,
    toPack: 'bible',
    toRef: target,
    display: target,
    kind: CitationKind.scripture,
  );

  test('overlapping ranges keep one link per source passage, excluding the current one', () {
    final first = edge('a', '2', 'JHN.1.1');
    final other = edge('b', '1', 'JHN.1.2');
    final links = distinctCitingPassages([
      edge('a', '1', 'JHN.1.1'),
      first,
      edge('a', '2', 'JHN.1.2'),
      other,
      other,
    ], 'a', '1');
    expect(links, [first, other]);
  });

  test('a lone self-reference produces no links', () {
    expect(distinctCitingPassages([edge('a', '1', 'JHN.1.1')], 'a', '1'), isEmpty);
  });
}
