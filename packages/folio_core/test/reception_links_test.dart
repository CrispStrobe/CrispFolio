import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('all pilotReceptionLinks reference valid canonical SCH-04 work IDs and have citations', () {
    final graph = ReceptionGraph();
    expect(graph.links.length, greaterThanOrEqualTo(24));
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
          'rec-aristotle-metaphysics-scg',
          'rec-shifa-isharat',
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
          sourceWorkId: 'work:asvaghosa/buddhacarita',
          targetWorkId: 'work:al-ghazali/ihya-ulum-al-din',
          relation: ReceptionRelationKind.reception,
          status: ReceptionReviewStatus.candidate,
          sourceLanguage: 'sa',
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
        'rec-guide-summa-theologiae',
      ]),
    );

    // Reviewed filter excludes unreviewed candidate links.
    expect(graph.forWork('work:asvaghosa/buddhacarita', onlyReviewed: false), hasLength(1));
    expect(graph.forWork('work:asvaghosa/buddhacarita', onlyReviewed: true), isEmpty);

    final rt = ReceptionGraph.fromJson(graph.toJson());
    expect(rt.links, hasLength(graph.links.length));
    expect(
      rt.forWork('work:asvaghosa/buddhacarita').single.status,
      ReceptionReviewStatus.candidate,
    );
  });

  test(
    'SCH-10 × SCH-03: 42+ reviewed links and traceTerminology maps concepts across reception hops',
    () {
      final graph = ReceptionGraph();
      expect(graph.links.length, greaterThanOrEqualTo(42));

      // Aristotle De anima → al-Fārābī On the Intellect → Maimonides Guide → Ibn Tibbon Hebrew → Latin → French
      final bridge = graph.traceTerminology(
        'work:aristotle/de-anima',
        TerminologyConcordance(),
        conceptQuery: 'active intellect',
      );
      expect(bridge.languages, containsAll(['grc', 'ar', 'jrb', 'he', 'la', 'fr']));
      expect(bridge.concepts, hasLength(1));
      final forms = bridge.concepts.single.formsByLanguage;
      expect(forms['grc'], contains('νοῦς ποιητικός'));
      expect(forms['ar'], contains('العقل الفعّال'));
      expect(forms['jrb'], contains('אלעקל אלפעאל'));
      expect(forms['he'], contains('השכל הפועל'));
      expect(forms['la'], contains('intellectus agens'));
      expect(forms['fr'], contains('intellect agent'));
    },
  );
}
