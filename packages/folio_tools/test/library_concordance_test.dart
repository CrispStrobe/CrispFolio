import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:test/test.dart';

Pack _pack(String id, String language, String word, {String? layer, String? author = 'A'}) {
  final b =
      PackBuilder(
          PackInfo(
            id: id,
            title: id,
            author: author,
            language: language,
            licence: Licence.parse('CC0-1.0'),
            attribution: 'synthetic',
            source: 'fixture',
          ),
        )
        ..passage('1')
        ..token(word, layers: {?layer: '1:λογοσ'});
  return Pack.open(b.build());
}

void main() {
  test('generic links cannot connect unrelated works; explicit links can', () {
    final a = _pack('work.perseus-grc1', 'grc', 'λόγος');
    final b = _pack('work.en', 'en', 'word', layer: wordLinkLayer('grc'));
    final unrelated = _pack('other.en', 'en', 'unrelated', layer: wordLinkLayer('grc'));
    final direct = _pack('different.en', 'en', 'word', layer: linkLayer(a.info.id));
    bool pair(Pack b) =>
        storedConcordancePair(a.info, a.layerNames.toSet(), b.info, b.layerNames.toSet());
    expect(pair(b), isTrue);
    expect(pair(unrelated), isFalse);
    expect(pair(direct), isTrue);
    expect(pair(a), isFalse);
  });

  test('streamed search counts only safe pairs and reports unreadable editions', () async {
    final a = _pack('a.grc', 'grc', 'λόγος');
    final b = _pack('b.en', 'en', 'word', layer: linkLayer(a.info.id));
    final c = _pack('c.en', 'en', 'wrong', layer: wordLinkLayer('grc'));
    final d = _pack('d.en', 'en', 'missing');
    final unrelatedSource = _pack('x.grc', 'grc', 'λόγος', author: 'B');
    // Explicit links use bare source positions, not word-qualified positions.
    final actualB = Pack.open(
      (PackBuilder(b.info)
            ..passage('1')
            ..token('word', layers: {linkLayer(a.info.id): '1'}))
          .build(),
    );
    final packs = {
      for (final p in [a, actualB, c, unrelatedSource]) p.info.id: p,
    };
    final progress = <(int, int)>[];
    final result = (await searchLibraryConcordance(
      installed: [a.info, b.info, c.info, d.info, unrelatedSource.info],
      open: (id) async => packs[id]!,
      sourceLanguage: 'grc',
      targetLanguage: 'en',
      query: 'λογος',
      author: 'A',
      progress: (done, total) => progress.add((done, total)),
    ))!;
    expect(result.pairs, 1);
    expect(result.unreadable, [d.info.id]);
    expect(result.rows.single.rendering, 'word');
    expect(result.rows.single.examples.single.sourceAnchor?.resolve(a), 0);
    expect(result.rows.single.examples.single.targetAnchor?.resolve(actualB), 0);
    expect(progress.last, (4, 4));
  });

  test('cancelled searches return no misleading partial result', () async {
    final a = _pack('a.grc', 'grc', 'λόγος');
    final b = _pack('b.en', 'en', 'word');
    var cancelled = false;
    final result = await searchLibraryConcordance(
      installed: [a.info, b.info],
      open: (_) async {
        cancelled = true;
        return b;
      },
      sourceLanguage: 'grc',
      targetLanguage: 'en',
      query: 'λογος',
      cancelled: () => cancelled,
    );
    expect(result, isNull);
  });

  test(
    'ARI-05: skips opening linked targets when a source edition has zero query matches',
    () async {
      final hitSource = _pack('hit.grc', 'grc', 'λόγος');
      final missSource = _pack('miss.grc', 'grc', 'νοῦς');
      final hitTarget = Pack.open(
        (PackBuilder(
                PackInfo(
                  id: 'hit.en',
                  title: 'hit.en',
                  language: 'en',
                  licence: Licence.parse('CC0-1.0'),
                  attribution: 'synthetic',
                  source: 'fixture',
                ),
              )
              ..passage('1')
              ..token('word', layers: {linkLayer(hitSource.info.id): '1'}))
            .build(),
      );
      final missTarget = Pack.open(
        (PackBuilder(
                PackInfo(
                  id: 'miss.en',
                  title: 'miss.en',
                  language: 'en',
                  licence: Licence.parse('CC0-1.0'),
                  attribution: 'synthetic',
                  source: 'fixture',
                ),
              )
              ..passage('1')
              ..token('mind', layers: {linkLayer(missSource.info.id): '1'}))
            .build(),
      );
      final packs = {
        for (final p in [hitSource, missSource, hitTarget, missTarget]) p.info.id: p,
      };
      final opened = <String>[];
      final inspected = <String>[];
      final result = (await searchLibraryConcordance(
        installed: [for (final p in packs.values) p.info],
        open: (id) async {
          opened.add(id);
          return packs[id]!;
        },
        inspectLayers: (id) async {
          inspected.add(id);
          return packs[id]!.layerNames.toSet();
        },
        sourceLanguage: 'grc',
        targetLanguage: 'en',
        query: 'λογος',
      ))!;

      expect(result.pairs, 2);
      expect(result.rows.single.rendering, 'word');
      expect(inspected, containsAll(['hit.en', 'miss.en']));
      // Only hit.en is opened in full; miss.en is never loaded because miss.grc had zero hits.
      expect(opened, contains('hit.en'));
      expect(opened, isNot(contains('miss.en')));
    },
  );
}
