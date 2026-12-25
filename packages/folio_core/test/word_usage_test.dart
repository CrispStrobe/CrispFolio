import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackBuilder _builder() {
  final info = PackInfo(
    id: 'test',
    title: 'Test',
    language: 'grc',
    licence: Licence.parse('CC0-1.0'),
    attribution: 'test',
    source: 'test',
  );
  return PackBuilder(info);
}

void main() {
  test('the same spelling can have different analyses and a wider lemma count', () {
    final b = _builder();
    b.passage('1');
    b.token('τὰ');
    b.token('δῶρα', layers: {'lemma': 'δῶρον', 'morph': 'Case=Nom'});
    b.token('καλά');
    b.passage('2');
    b.token('δῶρα', layers: {'lemma': 'δῶρον', 'morph': 'Case=Acc'});
    b.token('καλά');
    b.token('δῶρον', layers: {'lemma': 'δῶρον'});
    final usage = WordUsage(Pack.open(b.build()), 1);
    expect(usage.count, 2);
    expect(usage.lemmaCount, 3);
    expect(usage.readings.map((r) => r.value.morph), ['Case=Nom', 'Case=Acc']);
    expect(usage.readings.last.example, 3);
    expect(usage.before.single.value, 'τὰ');
    expect(usage.after.single.count, 2);
    expect(usage.after.single.example, 1);
  });

  test('canonical equivalents count together, unaccented tokens stay separate', () {
    final b = _builder();
    b.passage('1');
    b.token('λόγος');
    b.passage('2');
    b.token('λο\u0301γος');
    b.passage('3');
    b.token('λογος');
    final pack = Pack.open(b.build());
    final usage = WordUsage(pack, 0);
    expect(WordUsage.occurrences(pack, 'λόγος', byLemma: true), isNull);
    expect(WordUsage.occurrences(pack, 'λόγος', byLemma: false), 2);
    expect(WordUsage.occurrences(pack, 'ἄλλος', byLemma: false), 0);
    expect(usage.count, 2);
    expect(usage.lemmaCount, isNull);
    expect(usage.readings, isEmpty);
    expect(usage.before, isEmpty);
    expect(usage.after, isEmpty);
  });
}
