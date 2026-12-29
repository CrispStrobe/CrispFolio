import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String language, List<(String, String, String)> words, {String? source}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      author: 'Scholar',
      source: 'fixture',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'synthetic',
      references: 'numbers',
    ),
  )..passage('1');
  for (final (word, lemma, link) in words) {
    b.token(
      word,
      after: ' ',
      layers: {if (lemma.isNotEmpty) 'lemma~': lemma, if (source != null) linkLayer(source): link},
    );
  }
  return Pack.open(b.build());
}

void main() {
  test('editing preserves standalone indexes until the edition supplies lemmas', () {
    final original = _pack('l', 'la', [('Dei', 'deus', '')]);
    final edited = Pack.open(
      (PackBuilder.from(original)..layer('tatoeba-credit~', ['translator'])).build(),
    );
    final copy = Pack.open(PackBuilder.from(edited).build());
    expect(copy.layer('lemma~')!.value(0), 'deus');
    expect(copy.layer('tatoeba-credit~')!.value(0), 'translator');
    final revised = Pack.open((PackBuilder.from(copy)..layer('lemma', ['Amor'])).build());
    expect(revised.layer('lemma~')!.value(0), 'amor');
  });

  test('bilingual evidence groups lemmas, excludes doubt, and preserves token positions', () {
    final a = _pack('g', 'grc', [('λόγος', 'λόγος', ''), ('λόγου', 'λόγος', '')]);
    final b = _pack('l', 'la', [
      ('verbum', 'verbum', '1'),
      ('Dei', 'deus', '1'),
      ('sermo', 'sermo', '2?'),
    ], source: 'g');
    final rows = bilingualConcordance([(a, b), (a, b)], 'λογος');
    expect(rows.single.rendering, 'verbum deus');
    expect(rows.single.sure, 1);
    expect(rows.single.examples.single.targetTokens, [0, 1]);
    expect(rows.single.examples.single.sourceRef, '1');
    expect(rows.single.examples.single.sourceId, 'g');
    final all = bilingualConcordance([(a, b)], 'λόγος', includeDoubtful: true);
    expect(all.length, 2);
    expect(all.singleWhere((r) => r.rendering == 'sermo').doubtful, 1);
    expect(bilingualConcordance([(b, a)], 'VERBUM').single.rendering, 'λόγος');
    expect(bilingualConcordance([(a, b)], 'λόγος', author: 'other'), isEmpty);
    expect(
      bilingualConcordance([(a, b)], 'λόγος', examplesPerRendering: 0).single.examples,
      isEmpty,
    );
  });

  test('Arabic and English use folded queries and never invent unlinked evidence', () {
    final a = _pack('ar', 'ar', [('عِلْم', 'علم', ''), ('علم', 'علم', '')]);
    final b = _pack('en', 'en', [
      ('knowledge', 'knowledge', '1'),
      ('knowledge', 'knowledge', '2'),
    ], source: 'ar');
    expect(bilingualConcordance([(a, b)], 'علم').single.sure, 2);
    expect(bilingualConcordance([(b, a)], 'knowledge').single.rendering, 'علم');
    final no = _pack('unlinked', 'en', [('knowledge', 'knowledge', '')]);
    expect(bilingualConcordance([(a, no)], 'علم'), isEmpty);
    expect(bilingualConcordance([(a, b)], ''), isEmpty);
  });
  test('streamed pairs cap evidence but not counts, and capture stale-safe anchors', () {
    final a = _pack('g', 'grc', [('λόγος', 'λόγος', ''), ('λόγου', 'λόγος', '')]);
    final b = _pack('l', 'la', [('verbum', 'verbum', '1')], source: 'g');
    final c = _pack('l2', 'la', [('verbum', 'verbum', '2')], source: 'g');
    final search = BilingualConcordance('λογος', examplesPerRendering: 1)
      ..add(a, b)
      ..add(a, c)
      ..add(a, b);
    expect(search.pairsSearched, 2);
    expect(search.results.single.sure, 2);
    final example = search.results.single.examples.single;
    expect(example.sourceAnchor?.resolve(a), 0);
    expect(example.targetAnchor?.resolve(b), 0);
    final changed = _pack('g', 'grc', [('ἄλλος', 'ἄλλος', ''), ('λόγου', 'λόγος', '')]);
    expect(example.sourceAnchor?.resolve(changed), isNull);
  });

  test('reverse explicit links override generic links to a different edition', () {
    final a = _pack('g', 'grc', [('λόγος', 'λόγος', '1')], source: 'l');
    final b = Pack.open(
      (PackBuilder(_pack('l', 'la', []).info)
            ..passage('1')
            ..token('verbum', layers: {wordLinkLayer('grc'): '0'}))
          .build(),
    );
    expect(bilingualConcordance([(a, b)], 'λογος').single.rendering, 'verbum');
  });
}
