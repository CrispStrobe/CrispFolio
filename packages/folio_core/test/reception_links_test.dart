import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('all pilotReceptionLinks reference valid canonical SCH-04 work IDs and have citations', () {
    final graph = ReceptionGraph();
    expect(graph.links.length, greaterThanOrEqualTo(12));
    expect(graph.links.map((l) => l.id).toSet().length, graph.links.length);

    for (final l in graph.links) {
      expect(
        lookupScholarlyWork(l.sourceWorkId),
        isNotNull,
        reason: 'Unknown sourceWorkId ${l.sourceWorkId} on ${l.id}',
      );
      expect(
        lookupScholarlyWork(l.targetWorkId),
        isNotNull,
        reason: 'Unknown targetWorkId ${l.targetWorkId} on ${l.id}',
      );
      expect(l.evidence, isNotEmpty, reason: 'Missing evidence on ${l.id}');
      expect(l.citation, isNotEmpty, reason: 'Missing citation on ${l.id}');
      expect(l.status, ReceptionReviewStatus.reviewed);
    }
  });

  test(
    'traceFrom follows multi-hop Aristotelian -> Avicenna -> Ghazali -> Averroes chain safely',
    () {
      final graph = ReceptionGraph();
      final chain = graph.traceFrom('work:aristotle/metaphysics', maxDepth: 4, onlyReviewed: true);
      final ids = chain.map((l) => l.id).toSet();
      expect(
        ids,
        containsAll([
          'rec-aristotle-metaphysics-shifa',
          'rec-shifa-de-ente',
          'rec-shifa-tahafut-ghazali',
          'rec-tahafut-ghazali-rushd',
        ]),
      );
    },
  );

  test('lookup resolves multilingual titles and JSON round-trip preserves review status', () {
    final graph = ReceptionGraph(
      links: [
        ...pilotReceptionLinks,
        const ReceptionLink(
          id: 'rec-candidate-test',
          sourceWorkId: 'work:plato/republic',
          targetWorkId: 'work:al-ghazali/ihya-ulum-al-din',
          relation: ReceptionRelationKind.reception,
          status: ReceptionReviewStatus.candidate,
          sourceLanguage: 'grc',
          targetLanguage: 'ar',
          evidence: 'Unreviewed thematic parallel',
        ),
      ],
    );

    final guide = graph.lookup('מורה נבוכים', onlyReviewed: true);
    expect(guide.work?.id, 'work:maimonides/guide-for-the-perplexed');
    expect(graph.lookup('Dux neutrorum').work?.id, 'work:maimonides/guide-for-the-perplexed');
    expect(
      guide.links.map((l) => l.id),
      containsAll([
        'rec-guide-ibn-tibbon',
        'rec-guide-dux-neutrorum',
        'rec-guide-summa-contra-gentiles',
      ]),
    );

    // Reviewed filter excludes unreviewed candidate links.
    expect(graph.forWork('work:plato/republic', onlyReviewed: false), hasLength(1));
    expect(graph.forWork('work:plato/republic', onlyReviewed: true), isEmpty);

    final rt = ReceptionGraph.fromJson(graph.toJson());
    expect(rt.links, hasLength(graph.links.length));
    expect(rt.forWork('work:plato/republic').single.status, ReceptionReviewStatus.candidate);
  });
}
