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

  test('identical suggestions and supplied readings retain separate counts', () {
    final b = _builder();
    b.passage('1');
    b.token('δῶρα', layers: {'lemma': 'δῶρον'});
    b.token('δῶρα', layers: {'lemma': 'δῶρον', 'guess': 'yes'});
    final pack = Pack.open(b.build());
    final mixed = WordUsage(pack, 0);
    expect(mixed.readings.single.count, 1);
    expect(mixed.suggestions.single.example, 1);
    final automatic = WordUsage(pack, 0, generated: true);
    expect(automatic.readings, isEmpty);
    expect(automatic.suggestions.single.count, 2);
    expect(automatic.count, mixed.count);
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
    expect(usage.collocationsBefore, isEmpty);
    expect(usage.collocationsAfter, isEmpty);
  });

  test('collocations rank distinctive neighbours ahead of ubiquitous filler words', () {
    final b = _builder();
    // "καί" appears almost everywhere (high background frequency), whereas
    // "ἱερόν" appears exclusively right after "δῶρα".
    for (var i = 0; i < 4; i++) {
      b.passage('p$i');
      b.token('δῶρα');
      b.token('καί');
    }
    for (var i = 0; i < 3; i++) {
      b.passage('q$i');
      b.token('δῶρα');
      b.token('ἱερόν');
    }
    for (var i = 0; i < 20; i++) {
      b.passage('bg$i');
      b.token('καί');
      b.token('ἄλλος');
      b.token('καί');
    }
    final pack = Pack.open(b.build());
    final usage = WordUsage(pack, 0);
    // By raw frequency "καί" (4) beats "ἱερόν" (3).
    expect(usage.after.first.value, 'καί');
    // Scored against background frequency, "ἱερόν" clearly outranks "καί".
    expect(usage.collocationsAfter, isNotEmpty);
    expect(usage.collocationsAfter.first.value, 'ἱερόν');
    expect(usage.collocationsAfter.first.count, 3);
    expect(usage.collocationsAfter.first.background, 3);
    expect(usage.collocationsAfter.first.score, greaterThan(0));
  });
}
