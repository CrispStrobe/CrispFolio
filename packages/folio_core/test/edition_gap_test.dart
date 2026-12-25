import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  group('MED-10 Edition-gap and digitisation dashboard', () {
    test('separates works, witnesses, and canvases without inflating scans into works', () {
      final works = [
        WorkAuthority(
          workId: 'work:marsilius-sent-2-3',
          preferredTitle: 'Quaestiones super quattuor libris Sententiarum II–III',
          language: 'la',
          editorialStatus: EditorialStatus.partialEdition,
        ),
        WorkAuthority(
          workId: 'work:anon-clm-13501',
          preferredTitle: 'Anonymous commentary on the four books of Sentences',
          language: 'la',
          editorialStatus: EditorialStatus.noModernEditionFound,
        ),
        WorkAuthority(
          workId: 'work:undigitised-treatise',
          preferredTitle: 'Tractatus de contemplacione (undigitised)',
          language: 'la',
          editorialStatus: EditorialStatus.verifiedUnedited,
        ),
      ];

      // 3 witnesses for the SAME work totalling 500 canvases -> must count 1 work, 3 witnesses, 500 canvases.
      final witnesses = [
        WitnessCoverageRecord(
          witnessId: 'wit:marsilius-ansbach',
          workId: 'work:marsilius-sent-2-3',
          shelfmark: 'Ansbach Ms. lat. 62',
          digitised: true,
          rightsStatus: RightsStatus.green,
          fullyTranscribed: false,
          canvasCount: 250,
          missingLeafRanges: const ['ff. 1r-3v'],
          contactState: HolderContactState.notNeeded,
        ),
        WitnessCoverageRecord(
          witnessId: 'wit:marsilius-paris',
          workId: 'work:marsilius-sent-2-3',
          shelfmark: 'BnF lat. 15880',
          digitised: true,
          rightsStatus: RightsStatus.amber,
          canvasCount: 150,
          contactState: HolderContactState.requested,
        ),
        WitnessCoverageRecord(
          witnessId: 'wit:marsilius-vienna',
          workId: 'work:marsilius-sent-2-3',
          shelfmark: 'ÖNB Cod. 4321',
          digitised: true,
          rightsStatus: RightsStatus.red,
          canvasCount: 100,
          contactState: HolderContactState.declined,
        ),
        WitnessCoverageRecord(
          witnessId: 'wit:clm-13501',
          workId: 'work:anon-clm-13501',
          shelfmark: 'BSB Clm 13501',
          digitised: true,
          rightsStatus: RightsStatus.green,
          fullyTranscribed: true,
          canvasCount: 400,
          contactState: HolderContactState.notNeeded,
        ),
      ];

      final graph = SourceNetworkGraph()
        ..addEdge(
          SourceCitationEdge(
            edgeId: 'e1',
            citingWorkId: 'work:marsilius-sent-2-3',
            citingLocus: 'II q. 1',
            citedWorkId: 'work:peter-lombard-sent',
            citedLocus: 'II d. 1',
            evidenceType: SourceEvidenceType.explicitCitation,
            evidenceUrl: 'https://www.digitale-sammlungen.de/de/details/bsb00106067',
            reviewStatus: SourceEdgeReviewStatus.verified,
          ),
        )
        ..addEdge(
          SourceCitationEdge(
            edgeId: 'e2',
            citingWorkId: 'work:marsilius-sent-2-3',
            citingLocus: 'II q. 2',
            citedWorkId: 'work:scotus-sent',
            citedLocus: 'II d. 2',
            evidenceType: SourceEvidenceType.possibleEcho,
          ),
        );

      final dashboard = EditionGapDashboard.build(
        works: works,
        witnesses: witnesses,
        sourceGraph: graph,
      );

      expect(dashboard.workCount, 3);
      expect(dashboard.witnessCount, 4);
      expect(dashboard.digitisedWitnessCount, 4);
      expect(dashboard.clearedWitnessCount, 2);
      expect(dashboard.pendingWitnessCount, 1);
      expect(dashboard.restrictedWitnessCount, 1);
      expect(dashboard.transcribedWitnessCount, 1);
      expect(dashboard.totalCanvases, 900);
      expect(dashboard.citationEvidenceCompleteness, closeTo(0.5, 1e-9));

      final marsilius = dashboard.byWork.firstWhere((w) => w.workId == 'work:marsilius-sent-2-3');
      expect(marsilius.knownWitnesses, 3);
      expect(marsilius.totalCanvases, 500);
      expect(marsilius.clearedWitnesses, 1);
      expect(marsilius.pendingWitnesses, 1);
      expect(marsilius.restrictedWitnesses, 1);
      expect(marsilius.readyForTranscription, isTrue);
      expect(marsilius.missingLeafRanges, ['Ansbach Ms. lat. 62: ff. 1r-3v']);
      expect(marsilius.contactStates[HolderContactState.requested], 1);
      expect(marsilius.contactStates[HolderContactState.declined], 1);
      expect(marsilius.citationEvidenceCompleteness, closeTo(0.5, 1e-9));

      expect(dashboard.undigitisedWorks.map((w) => w.workId), ['work:undigitised-treatise']);
      expect(dashboard.readyWorks.map((w) => w.workId), ['work:marsilius-sent-2-3']);
    });

    test(
      'parses curated witness records, groups multi-witness works, and preserves JSON round-trip',
      () {
        final records = <Map<String, Object?>>[
          {
            'id': 'bsb00106067',
            'author': 'Marsilius of Inghen',
            'title': 'Quaestiones super quattuor libris Sententiarum II–III',
            'shelfmark': 'Ansbach Ms. lat. 62',
            'editorial_status': 'partial_edition',
            'status': 'cleared',
            'manifest':
                'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00106067/manifest',
            'canvases': 433,
          },
          {
            'id': 'wit-marsilius-2',
            'author': 'Marsilius of Inghen',
            'title': 'Quaestiones super quattuor libris Sententiarum II–III',
            'shelfmark': 'Erfurt Amplon. F. 108',
            'editorial_status': 'partial_edition',
            'status': 'pending',
            'canvases': 0,
          },
          {
            'id': 'wit-restricted',
            'author': 'Johannes Tauler',
            'title': 'Predigten',
            'shelfmark': 'Private MS 1',
            'editorial_status': 'historical_print_only',
            'status': 'restricted',
            'canvases': 120,
          },
        ];

        final dash = EditionGapDashboard.fromCuratedRecords(records);
        expect(dash.workCount, 2);
        expect(dash.witnessCount, 3);
        expect(dash.digitisedWitnessCount, 2);
        expect(dash.clearedWitnessCount, 1);
        expect(dash.pendingWitnessCount, 1);
        expect(dash.restrictedWitnessCount, 1);
        expect(dash.totalCanvases, 553);

        final marsilius = dash.byWork.firstWhere((w) => w.knownWitnesses == 2);
        expect(marsilius.editorialStatus, EditorialStatus.partialEdition);
        expect(marsilius.totalCanvases, 433);

        final tauler = dash.byWork.firstWhere((w) => w.knownWitnesses == 1);
        expect(tauler.editorialStatus, EditorialStatus.historicalPrintOnly);

        // WitnessCoverageRecord JSON round-trip & duplicate/negative guards.
        final rec = WitnessCoverageRecord(
          witnessId: 'w1',
          workId: 'work:1',
          shelfmark: 'Clm 1',
          digitised: true,
          rightsStatus: RightsStatus.green,
          canvasCount: 42,
          missingLeafRanges: const ['f. 5r-5v'],
          contactState: HolderContactState.permissionGranted,
          holderNote: 'Cleared by BSB',
        );
        final roundTrip = WitnessCoverageRecord.fromJson(
          jsonDecode(jsonEncode(rec.toJson())) as Map<String, Object?>,
        );
        expect(roundTrip.witnessId, 'w1');
        expect(roundTrip.canvasCount, 42);
        expect(roundTrip.missingLeafRanges, ['f. 5r-5v']);
        expect(roundTrip.contactState, HolderContactState.permissionGranted);

        expect(
          () => WitnessCoverageRecord(
            witnessId: 'bad',
            workId: 'work:1',
            shelfmark: 'X',
            digitised: false,
            rightsStatus: RightsStatus.amber,
            canvasCount: -1,
          ),
          throwsFormatException,
        );

        expect(
          () => EditionGapDashboard.build(works: const [], witnesses: [rec, rec]),
          throwsFormatException,
        );
      },
    );
  });
}
