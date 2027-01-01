import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _morphPack(
  String id,
  List<(String ref, List<(String text, String lemma, String pos, String morph, String rel)>)>
  passages,
) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: 'la',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Sidecar Test',
      source: 'memory',
    ),
  );
  for (final (ref, toks) in passages) {
    b.passage(ref);
    for (var i = 0; i < toks.length; i++) {
      final (text, lemma, pos, morph, rel) = toks[i];
      b.token(
        text,
        after: i + 1 < toks.length ? ' ' : '\n',
        layers: {'lemma': lemma, 'pos': pos, 'morph': morph, 'relation': rel},
      );
    }
  }
  return Pack.open(b.build());
}

void main() {
  group('DH-40: Persistent Multi-Pack Sidecar Indexes (.cidx, .ridx, .ann)', () {
    test(
      '.folio-cidx indexes decomposed UD feat.* columns, round-trips binary, and updates incrementally',
      () {
        final p1 = _morphPack('t1', [
          (
            '1.1',
            [
              ('Deus', 'deus', 'NOUN', 'Case=Nom|Number=Sing', 'nsubj'),
              ('creatur', 'creo', 'VERB', 'Tense=Pres|Voice=Pass|Number=Sing', 'root'),
              ('mundus', 'mundus', 'NOUN', 'Case=Nom|Number=Sing', 'nsubj:pass'),
            ],
          ),
        ]);
        final p2 = _morphPack('t2', [
          (
            '1.1',
            [
              ('Rex', 'rex', 'NOUN', 'Case=Nom|Number=Sing', 'nsubj'),
              ('creavit', 'creo', 'VERB', 'Tense=Past|Voice=Act|Number=Sing', 'root'),
              ('urbem', 'urbs', 'NOUN', 'Case=Acc|Number=Sing', 'obj'),
            ],
          ),
        ]);

        final first = CorpusSidecarIndex.update([p1, p2]);
        expect(first.stats.indexedPacks, 2);
        expect(first.stats.reusedPacks, 0);
        expect(
          first.index.columns,
          containsAll(['lemma', 'pos', 'feat.Voice', 'feat.Tense', 'feat.Case']),
        );

        // Binary round-trip
        final raw = first.index.toBytes();
        final reopened = CorpusSidecarIndex.open(raw);
        expect(reopened.packs, hasLength(2));
        expect(reopened.totalTokens, 6);

        // Multi-pack conjunction query over decomposed UD feat.* columns
        final passiveVerbs = reopened.parseAndQuery('pos=VERB & feat.Voice=Pass');
        expect(passiveVerbs, hasLength(1));
        expect(passiveVerbs.single.packId, 't1');
        expect(passiveVerbs.single.token, 1);

        final allCreo = reopened.parseAndQuery('lemma=creo');
        expect(allCreo, hasLength(2));

        // Incremental update: p1 unchanged (reused), p2 removed, p3 added (indexed)
        final p3 = _morphPack('t3', [
          (
            '1.1',
            [
              ('Verbum', 'verbum', 'NOUN', 'Case=Nom|Number=Sing', 'nsubj:pass'),
              ('dicitur', 'dico', 'VERB', 'Tense=Pres|Voice=Pass', 'root'),
            ],
          ),
        ]);
        final second = CorpusSidecarIndex.update([p1, p3], existing: reopened);
        expect(second.stats.reusedPacks, 1);
        expect(second.stats.indexedPacks, 1);
        expect(second.stats.removedPacks, 1);
        expect(second.index.parseAndQuery('pos=VERB & feat.Voice=Pass'), hasLength(2));
      },
    );

    test(
      '.folio-ridx persists character and word winnowing shingles and updates incrementally',
      () {
        final p1 = _morphPack('r1', [
          (
            '1.1',
            [
              ('In', 'in', 'ADP', '_', 'case'),
              ('principio', 'principium', 'NOUN', 'Case=Abl', 'obl'),
              ('creavit', 'creo', 'VERB', 'Voice=Act', 'root'),
              ('deus', 'deus', 'NOUN', 'Case=Nom', 'nsubj'),
              ('caelum', 'caelum', 'NOUN', 'Case=Acc', 'obj'),
            ],
          ),
        ]);
        final p2 = _morphPack('r2', [
          (
            '1.1',
            [
              ('In', 'in', 'ADP', '_', 'case'),
              ('principio', 'principium', 'NOUN', 'Case=Abl', 'obl'),
              ('creavit', 'creo', 'VERB', 'Voice=Act', 'root'),
              ('deus', 'deus', 'NOUN', 'Case=Nom', 'nsubj'),
              ('terram', 'terra', 'NOUN', 'Case=Acc', 'obj'),
            ],
          ),
        ]);

        final recipe = const ReuseRecipe(feature: ReuseFeature.char);
        final built = ReuseSidecarIndex.update([p1, p2], recipe: recipe);
        expect(built.stats.indexedPacks, 2);
        expect(built.index.totalFingerprints, greaterThan(0));

        final reopened = ReuseSidecarIndex.open(built.index.toBytes());
        final seeds = reopened.candidateSeeds('r1');
        expect(seeds, isNotEmpty);
        expect(seeds.every((s) => s.sourcePackId == 'r2'), isTrue);

        // Unchanged corpus reuses both packs cleanly
        final incremental = ReuseSidecarIndex.update([p1, p2], existing: reopened, recipe: recipe);
        expect(incremental.stats.reusedPacks, 2);
        expect(incremental.stats.indexedPacks, 0);
      },
    );

    test(
      '.folio-ann HNSW index round-trips binary and retrieves cross-lingual paraphrase matches',
      () {
        final pA = _morphPack('grc', [
          (
            '1.1',
            [('logos', 'logos', 'NOUN', '_', 'root'), ('arche', 'arche', 'NOUN', '_', 'nmod')],
          ),
          ('1.2', [('thalassa', 'thalassa', 'NOUN', '_', 'root')]),
        ]);
        final pB = _morphPack('la', [
          (
            '1.1',
            [
              ('verbum', 'verbum', 'NOUN', '_', 'root'),
              ('principium', 'principium', 'NOUN', '_', 'nmod'),
            ],
          ),
          ('1.2', [('mare', 'mare', 'NOUN', '_', 'root')]),
        ]);

        final vecs = <String, ({String sha256, List<EmbeddedPiece> pieces})>{
          'grc': (
            sha256: sha256Hex(pA.bytes),
            pieces: [
              (
                passage: 0,
                start: 0,
                end: 2,
                vector: Float32List.fromList([0.98, 0.10, 0.05, 0.02]),
              ),
              (
                passage: 1,
                start: 2,
                end: 3,
                vector: Float32List.fromList([0.05, 0.99, 0.02, 0.01]),
              ),
            ],
          ),
          'la': (
            sha256: sha256Hex(pB.bytes),
            pieces: [
              (
                passage: 0,
                start: 0,
                end: 2,
                vector: Float32List.fromList([0.97, 0.12, 0.04, 0.03]),
              ),
              (
                passage: 1,
                start: 2,
                end: 3,
                vector: Float32List.fromList([0.04, 0.98, 0.05, 0.02]),
              ),
            ],
          ),
        };

        final built = AnnSidecarIndex.build(vecs, m: 8, efConstruction: 16);
        expect(built.index.vectorCount, 4);
        expect(built.index.dims, 4);

        final reopened = AnnSidecarIndex.open(built.index.toBytes());
        expect(reopened.vectorCount, 4);

        final nearest = reopened.search(
          Float32List.fromList([0.98, 0.10, 0.05, 0.02]),
          k: 2,
          excludePackId: 'grc',
        );
        expect(nearest, isNotEmpty);
        expect(nearest.first.packId, 'la');
        expect(nearest.first.passage, 0);
        expect(nearest.first.cosine, greaterThan(0.95));

        final paras = reopened.paraphraseMatches({'grc': pA, 'la': pB}, minCosine: 0.90);
        expect(paras, hasLength(2));
        expect(paras.every((m) => m.tier == 'paraphrase'), isTrue);

        // Re-building with unchanged SHA-256 reuses index immediately
        final reused = AnnSidecarIndex.build(vecs, existing: reopened, m: 8, efConstruction: 16);
        expect(reused.stats.reusedPacks, 2);
        expect(reused.stats.indexedPacks, 0);
      },
    );
  });
}
