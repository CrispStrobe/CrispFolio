import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  group('MED-07/MED-08 Source network graph', () {
    test('round-trips all 8 SourceEvidenceType wire names and rejects unknown values', () {
      expect(SourceEvidenceType.values, hasLength(8));
      for (final t in SourceEvidenceType.values) {
        expect(SourceEvidenceType.fromWireName(t.wireName), t);
        expect(SourceEvidenceType.fromWireName(t.name), t);
      }
      expect(() => SourceEvidenceType.fromWireName('unverified_guess'), throwsFormatException);
    });

    test(
      'distinguishes direct sources, intermediary chains, owned copies, reception, and rejected',
      () {
        final graph = SourceNetworkGraph();

        // 1. Direct verified explicit citation: Cusanus -> Eckhart (Opus tripartitum).
        graph.addEdge(
          SourceCitationEdge(
            edgeId: 'cusa-apologia-eckhart-1',
            citingWorkId: 'work:cusanus-apologia-doctae-ignorantiae',
            citingLocus: 'p. 24-25',
            citedWorkId: 'work:eckhart-opus-tripartitum',
            citedLocus: 'Prologus generalis',
            evidenceType: SourceEvidenceType.explicitCitation,
            witnessId: 'ms:cod-cus-21',
            folio: 'f. 12r',
            handId: 'hand:nicolaus-cusanus',
            matchingText: 'Magister Eckhardus in prologo operis tripartiti',
            matchingTextCleared: true,
            evidenceUrl: 'https://www.digitale-sammlungen.de/de/details/bsb00001234',
            confidence: SourceConfidence.high,
            reviewStatus: SourceEdgeReviewStatus.verified,
            note: 'Explicit defence of Eckhart in Apologia doctae ignorantiae.',
          ),
        );

        // 2. Direct verified textual parallel: Eckhart -> Proclus (Elementatio theologica).
        graph.addEdge(
          SourceCitationEdge(
            edgeId: 'eckhart-proclus-1',
            citingWorkId: 'work:eckhart-in-iohannem',
            citingLocus: 'n. 195',
            citedWorkId: 'work:proclus-elementatio-theologica',
            citedLocus: 'prop. 15',
            evidenceType: SourceEvidenceType.verifiedTextualParallel,
            evidenceUrl: 'https://example.org/open-evidence/proclus-prop-15',
            confidence: SourceConfidence.high,
            reviewStatus: SourceEdgeReviewStatus.verified,
          ),
        );

        // 3. Intermediary transmission: Cusanus -> Augustine via Aldobrandinus de Tuscanella.
        graph.addEdge(
          SourceCitationEdge(
            edgeId: 'cusa-sermo-aldobrandinus-1',
            citingWorkId: 'work:cusanus-sermo-22',
            citingLocus: 'n. 14',
            citedWorkId: 'work:augustinus-sermones',
            citedLocus: 'serm. 117',
            evidenceType: SourceEvidenceType.intermediarySource,
            intermediaryWorkId: 'work:aldobrandinus-sermones',
            evidenceUrl: 'https://example.org/open-evidence/cusa-aldobrandinus',
            confidence: SourceConfidence.medium,
            reviewStatus: SourceEdgeReviewStatus.verified,
          ),
        );

        // 4. Owned copy (must NEVER appear in directSourcesOf).
        graph.addEdge(
          SourceCitationEdge(
            edgeId: 'cusa-owned-cod-cus-21',
            citingWorkId: 'work:cusanus-apologia-doctae-ignorantiae',
            citingLocus: 'library',
            citedWorkId: 'work:eckhart-opus-tripartitum',
            citedLocus: 'codex',
            evidenceType: SourceEvidenceType.ownedCopy,
            witnessId: 'ms:cod-cus-21',
            evidenceUrl: 'https://example.org/cod-cus-21-catalogue',
            confidence: SourceConfidence.high,
            reviewStatus: SourceEdgeReviewStatus.verified,
          ),
        );

        // 5. Annotated copy edge (marginalia).
        graph.addEdge(
          SourceCitationEdge(
            edgeId: 'cusa-annot-cod-cus-21',
            citingWorkId: 'work:cusanus-apologia-doctae-ignorantiae',
            citingLocus: 'margin',
            citedWorkId: 'work:eckhart-opus-tripartitum',
            citedLocus: 'f. 12r',
            evidenceType: SourceEvidenceType.annotatedCopy,
            witnessId: 'ms:cod-cus-21',
            folio: 'f. 12r',
            handId: 'hand:nicolaus-cusanus',
            evidenceUrl: 'https://example.org/cod-cus-21-f12r',
            confidence: SourceConfidence.high,
            reviewStatus: SourceEdgeReviewStatus.verified,
          ),
        );

        // 6. Later reception (must NEVER appear in directSourcesOf).
        graph.addEdge(
          SourceCitationEdge(
            edgeId: 'lefèvre-reception-cusa',
            citingWorkId: 'work:cusanus-apologia-doctae-ignorantiae',
            citingLocus: '1514 Paris ed.',
            citedWorkId: 'work:lefevre-etaples-preface',
            citedLocus: 'prologus',
            evidenceType: SourceEvidenceType.reception,
            evidenceUrl: 'https://example.org/paris-1514',
            confidence: SourceConfidence.high,
            reviewStatus: SourceEdgeReviewStatus.verified,
          ),
        );

        // 7. Possible echo without URL (provisional, excluded from directSourcesOf).
        graph.addEdge(
          SourceCitationEdge(
            edgeId: 'cusa-echo-tauler',
            citingWorkId: 'work:cusanus-apologia-doctae-ignorantiae',
            citingLocus: 'p. 30',
            citedWorkId: 'work:tauler-predigten',
            citedLocus: 'pred. 15',
            evidenceType: SourceEvidenceType.possibleEcho,
            confidence: SourceConfidence.low,
            reviewStatus: SourceEdgeReviewStatus.provisional,
          ),
        );

        // 8. Rejected hypothesis (explicitCitation with rejected status must be excluded).
        graph.addEdge(
          SourceCitationEdge(
            edgeId: 'cusa-rejected-1',
            citingWorkId: 'work:cusanus-apologia-doctae-ignorantiae',
            citingLocus: 'p. 40',
            citedWorkId: 'work:pseudo-source',
            citedLocus: 'c. 1',
            evidenceType: SourceEvidenceType.explicitCitation,
            confidence: SourceConfidence.uncertain,
            reviewStatus: SourceEdgeReviewStatus.rejected,
          ),
        );

        // Annotated hand note for Cod. Cus. 21.
        graph.addAnnotation(
          AnnotatedHandNote(
            witnessId: 'ms:cod-cus-21',
            handId: 'hand:nicolaus-cusanus',
            folio: 'f. 12r',
            citedWorkId: 'work:eckhart-opus-tripartitum',
            evidenceUrl: 'https://example.org/cod-cus-21-f12r',
            note: 'Autograph marginal nota bene in Cusanus hand.',
          ),
        );

        // Edition comparison note: Paris 1514 vs Basel 1565 Opera.
        graph.addComparison(
          EditionComparisonNote(
            baseEditionId: 'ed:cusanus-paris-1514',
            comparedEditionId: 'ed:cusanus-basel-1565',
            workId: 'work:cusanus-apologia-doctae-ignorantiae',
            ocrQuality: 'cer:0.04',
            missingSections: const ['epistula-dedicatoria'],
            evidenceUrl: 'https://www.digitale-sammlungen.de/de/details/bsb00009999',
            note: 'Basel 1565 reprints Paris 1514 with heavier ligature noise in OCR.',
          ),
        );

        final direct = graph.directSourcesOf('work:cusanus-apologia-doctae-ignorantiae');
        expect(direct.map((e) => e.edgeId), ['cusa-apologia-eckhart-1']);

        final intermediaries = graph.intermediarySourcesOf('work:cusanus-sermo-22');
        expect(intermediaries.single.intermediaryWorkId, 'work:aldobrandinus-sermones');

        final incomingEckhart = graph.incomingTo(
          'work:eckhart-opus-tripartitum',
          verifiedOnly: true,
        );
        expect(incomingEckhart, hasLength(3));

        final codCusNotes = graph.annotationsInWitness(
          'ms:cod-cus-21',
          handId: 'hand:nicolaus-cusanus',
        );
        expect(codCusNotes, hasLength(1));
        expect(codCusNotes.single.folio, 'f. 12r');

        // 6 of 8 total edges have evidenceUrl -> 0.75.
        final summary = graph.summary;
        expect(summary.totalEdges, 8);
        expect(summary.verifiedEdges, 6);
        expect(summary.directSourceEdges, 2);
        expect(summary.intermediaryEdges, 1);
        expect(summary.annotatedCopyEdges, 1);
        expect(summary.receptionEdges, 1);
        expect(summary.rejectedEdges, 1);
        expect(summary.evidenceCompleteness, closeTo(6 / 8, 1e-9));

        // JSON round-trip preserves edges, annotations, and edition comparisons.
        final encoded = jsonEncode(graph.toJson());
        final decoded = SourceNetworkGraph.fromJson(jsonDecode(encoded) as Map<String, Object?>);
        expect(decoded.edges, hasLength(8));
        expect(decoded.annotations, hasLength(1));
        expect(decoded.comparisons, hasLength(1));
        expect(decoded.comparisons.single.missingSections, ['epistula-dedicatoria']);
        expect(
          decoded.directSourcesOf('work:cusanus-apologia-doctae-ignorantiae').single.matchingText,
          'Magister Eckhardus in prologo operis tripartiti',
        );
      },
    );

    test(
      'fails closed on uncleared matchingText, evidence-less verified edge, or missing intermediary',
      () {
        // Uncleared matchingText must throw (blocks copying proprietary apparatus).
        expect(
          () => SourceCitationEdge(
            edgeId: 'bad-uncleared',
            citingWorkId: 'work:a',
            citingLocus: '1',
            citedWorkId: 'work:b',
            citedLocus: '2',
            evidenceType: SourceEvidenceType.explicitCitation,
            matchingText: 'Proprietary apparatus quote',
            matchingTextCleared: false,
            evidenceUrl: 'https://example.org/ev',
            reviewStatus: SourceEdgeReviewStatus.verified,
          ),
          throwsFormatException,
        );

        // Verified edge without evidenceUrl must throw.
        expect(
          () => SourceCitationEdge(
            edgeId: 'bad-no-url',
            citingWorkId: 'work:a',
            citingLocus: '1',
            citedWorkId: 'work:b',
            citedLocus: '2',
            evidenceType: SourceEvidenceType.explicitCitation,
            reviewStatus: SourceEdgeReviewStatus.verified,
          ),
          throwsFormatException,
        );

        // Intermediary edge without intermediaryWorkId must throw.
        expect(
          () => SourceCitationEdge(
            edgeId: 'bad-no-intermediary',
            citingWorkId: 'work:a',
            citingLocus: '1',
            citedWorkId: 'work:b',
            citedLocus: '2',
            evidenceType: SourceEvidenceType.intermediarySource,
            evidenceUrl: 'https://example.org/ev',
            reviewStatus: SourceEdgeReviewStatus.verified,
          ),
          throwsFormatException,
        );

        // Duplicate edgeId rejected.
        final graph = SourceNetworkGraph();
        final edge = SourceCitationEdge(
          edgeId: 'dup-1',
          citingWorkId: 'work:a',
          citingLocus: '1',
          citedWorkId: 'work:b',
          citedLocus: '2',
          evidenceType: SourceEvidenceType.possibleEcho,
        );
        graph.addEdge(edge);
        expect(() => graph.addEdge(edge), throwsFormatException);

        // AnnotatedHandNote without evidenceUrl rejected.
        expect(
          () => AnnotatedHandNote(
            witnessId: 'ms:cod-cus-21',
            handId: 'hand:cusa',
            folio: 'f. 1r',
            evidenceUrl: '',
          ),
          throwsFormatException,
        );
      },
    );
  });
}
