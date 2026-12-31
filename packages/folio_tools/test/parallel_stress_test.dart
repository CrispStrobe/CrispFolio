import 'package:test/test.dart';

import '../../../tool/benchmark_parallel_stress.dart';

void main() {
  test('damage changes actual Unicode words deterministically', () {
    const source = 'αβγ δέλتا العربية quartus quintus sextus septimus';
    expect(damage(source), 'αβγ δέλتا العربي quartus sextus septimus');
    expect(damage('single'), 'single');
  });
  test('permutation and omissions retain identities only for evaluation', () {
    final a = [for (var i = 0; i < 12; i++) unit('$i', 'left passage number $i is here today')];
    final b = [for (var i = 0; i < 12; i++) unit('$i', 'right passage number $i is here today')];
    final cases = {for (final s in scenarios(a, b)) s.name: s};
    expect(cases.length, 10);
    final moved = cases['global-permutation']!.target;
    expect(moved, isNot(b));
    expect(
      moved.map((u) => u.label.refs.single).toSet(),
      b.map((u) => u.label.refs.single).toSet(),
    );
    expect(cases['target-omissions']!.target.length, 9);
    expect(cases['target-corruption']!.target[1].label.text, isNot(b[1].label.text));
    expect(cases['target-corruption']!.target[1].label.refs, b[1].label.refs);
    expect(cases['target-corruption']!.target[1].windows, isNot(b[1].windows));
    final disjoint = cases['disjoint']!;
    expect(
      disjoint.source
          .expand((u) => u.label.refs)
          .toSet()
          .intersection(disjoint.target.expand((u) => u.label.refs).toSet()),
      isEmpty,
    );
  });
  test('reciprocal scoring can recover globally moved exact matches without labels', () {
    final a = [for (var i = 0; i < 8; i++) unit('source-$i', 'left $i')];
    final b = [for (var i = 0; i < 8; i++) unit('source-$i', 'right $i')];
    final moved = scenarios(a, b).firstWhere((s) => s.name == 'global-permutation');
    double similarity(String x, String y) => x.split(' ').last == y.split(' ').last ? .98 : .4;
    final report = score(moved, similarity);
    expect((report['supportedReciprocal'] as Map)['correctEdges'], 8);
    expect((report['supportedReciprocal'] as Map)['falseEdges'], 0);
    expect((report['orderedPath'] as Map)['correctEdges'], lessThan(8));
    final disjoint = scenarios(a, b).last;
    expect((score(disjoint, similarity)['supportedReciprocal'] as Map)['acceptedEdges'], 0);
  });
}
