import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String lang, String references, String ref, {String? author}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      author: author,
      language: lang,
      references: references,
      attribution: 'Test',
      source: 'test',
      licence: Licence.parse('CC0-1.0'),
    ),
  );
  b
    ..passage(ref)
    ..token('text', after: '');
  return Pack.open(b.build());
}

void main() {
  test('PARITY-03: topicsForPassage matches exact edition, sibling Bible, and Quran refs', () {
    // Exact edition match: wlc GEN.1.1 -> Creation dossier.
    final wlc = _pack('wlc', 'hbo', 'bible', 'GEN.1.1');
    final wlcTopics = topicsForPassage(wlc, 0);
    expect(wlcTopics, hasLength(1));
    expect(wlcTopics.single.dossier.id, 'creation');
    expect(wlcTopics.single.matchedAnchor.relation, ThemeRelationKind.sharedTopic);
    expect(wlcTopics.single.relatedAnchors.map((a) => a.edition), ['sblgnt', 'pickthall']);

    // Sibling Bible edition match by canonical verseCode: KJV Gen 1:1 -> Creation dossier.
    final kjv = _pack('kjv', 'en', 'bible', 'GEN.1.1');
    final kjvTopics = topicsForPassage(kjv, 0);
    expect(kjvTopics, hasLength(1));
    expect(kjvTopics.single.dossier.id, 'creation');

    // Sibling Quran edition match: tanzil 21.30 -> Creation dossier.
    final quran = _pack('tanzil', 'ar', 'numbers', '21.30', author: quranAuthor);
    final quranTopics = topicsForPassage(quran, 0);
    expect(quranTopics, hasLength(1));
    expect(quranTopics.single.dossier.id, 'creation');
    expect(quranTopics.single.relatedAnchors.map((a) => a.edition), ['wlc', 'sblgnt']);

    // Unanchored passage returns empty list.
    final unrelated = _pack('kjv', 'en', 'bible', 'GEN.1.2');
    expect(topicsForPassage(unrelated, 0), isEmpty);
  });
}
