import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack() {
  final b = PackBuilder(
    PackInfo(
      id: 'scope.gaps',
      title: 'Scoped test',
      language: 'en',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Generated test',
      source: 'none',
    ),
  )..passage('1.1');
  for (final word in ['left', 'anchor', 'hidden', 'bridge', 'anchor', 'right', 'outside']) {
    b.token(word);
  }
  b.annotations
    ..add(Annotation(teiStructureType, 0, 2, {'tag': 'quote'}))
    ..add(Annotation(teiStructureType, 3, 6, {'tag': 'quote'}));
  return Pack.open(b.build());
}

void main() {
  final pack = _pack();
  final allowed = Subcorpus.ofPacks('quote', [
    pack,
  ], structure: 'quote').slices.single.tokens().toSet();
  final scope = {pack: allowed};
  final query = Query.parse('anchor');

  test('collocation windows stop at original excluded positions', () {
    expect(allowed, {0, 1, 3, 4, 5});
    final result = collocationsFor([pack], query, window: 4, minFreq: 1, tokenScope: scope);
    final counts = {for (final row in result) row.word: row.cooccurrence};
    expect(counts, {'left': 1, 'bridge': 1, 'right': 1});
    expect(result.every((row) => row.corpusFreq == 1), isTrue);
    expect(collocationsFor([pack], query, tokenScope: {}), isEmpty);
    final network = collocationNetwork([pack], 'anchor', tokenScope: scope);
    expect(network.nodes, unorderedEquals(['anchor', 'left', 'bridge', 'right']));
  });

  test('scoped dispersion excludes partial spans and uses scoped denominator', () {
    final hits = <Hit>[
      (passage: 0, spans: [(start: 1, end: 3), (start: 4, end: 5)]),
    ];
    final result = computeDispersion(pack, hits, allowedTokens: allowed);
    expect(result.totalMatches, 1);
    expect(result.totalWords, 5);
    expect(result.partsCount, 1);
    expect(result.parts.single.per10k, 2000);
    final empty = computeDispersion(pack, hits, allowedTokens: {});
    expect(empty.totalMatches, 0);
    expect(empty.totalWords, 0);
    expect(empty.partsCount, 0);

    final kwic = kwicFromHits(pack, hits, allowedTokens: allowed);
    expect(kwic.lines.single.start, 4);
    expect(kwic.lines.single.end, 5);
    expect(kwic.dispersion.single.tokenCount, 7);
    expect(kwic.dispersion.single.eligibleTokenCount, 5);
    expect(kwic.dispersion.single.positions.single, closeTo(4 / 6, 1e-10));
  });

  test('scoped word sketch keeps both lexical endpoints and supports negation', () {
    final result = wordSketch([pack], 'anchor', structure: 'quote');
    expect(result.totalOccurrences, 2);
    final words = result.relations.values.expand((rows) => rows).map((r) => r.word);
    expect(words, unorderedEquals(['left', 'bridge', 'right']));
    expect(wordSketch([pack], 'anchor', structure: '-quote').totalOccurrences, 0);
  });

  test('grammatical sketch excludes out-of-scope heads and dependents', () {
    final builder = PackBuilder(
      PackInfo(
        id: 'scope.syntax',
        title: 'Scoped syntax',
        language: 'en',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Generated test',
        source: 'none',
      ),
    )..passage('1');
    builder
      ..token('root', layers: {'lemma': 'root', 'pos': 'VERB', 'relation': 'root'})
      ..token('anchor', layers: {'lemma': 'anchor', 'pos': 'NOUN', 'head': '0', 'relation': 'obj'})
      ..token(
        'partner',
        layers: {'lemma': 'partner', 'pos': 'ADJ', 'head': '1', 'relation': 'amod'},
      )
      ..token(
        'hidden',
        layers: {'lemma': 'hidden', 'pos': 'NOUN', 'head': '1', 'relation': 'nmod'},
      );
    builder.annotations.add(Annotation(teiStructureType, 1, 3, {'tag': 'quote'}));
    final result = wordSketch([Pack.open(builder.build())], 'anchor', structure: 'quote');
    expect(result.hasSyntax, isTrue);
    expect(result.totalOccurrences, 1);
    expect(result.relations.values.expand((rows) => rows).map((r) => r.word), ['partner']);
  });
}
