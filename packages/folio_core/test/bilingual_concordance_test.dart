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
}
