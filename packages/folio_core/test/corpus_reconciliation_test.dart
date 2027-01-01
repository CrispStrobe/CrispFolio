import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'CAT-11 checks text, annotation, and metadata licences independently and blocks discovery-only leads',
    () {
      final held = [
        const CorpusHeldRecord(
          id: 'openiti-ghazali-munqidh',
          inventory: 'openiti_coverage',
          author: 'al-Ghazali',
          title: 'al-Munqidh min al-dalal',
          language: 'ar',
          sourceId: '0505Ghazali.Munqidh.Shamela0009246-ara1',
          sha256: 'aaaa1111',
          licence: 'CC-BY-NC-SA-4.0',
        ),
        const CorpusHeldRecord(
          id: 'hf-ibn-rushd-fasl',
          inventory: 'arabico_latin_round4',
          author: 'Ibn Rushd',
          title: 'Faṣl al-maqāl',
          language: 'ar',
          sourceId: '0595IbnRushdHafid.FaslMaqal.Shamela0001-ara1',
          licence: 'LicenseRef-Public-Domain',
        ),
      ];

      final candidates = [
        // 1. Exact OpenITI source ID overlap (CC BY-NC-SA -> Tier B only)
        const CorpusCandidateRecord(
          id: 'cand-exact',
          sourceName: 'OpenITI-2025',
          sourceId: '0505Ghazali.Munqidh.Shamela0009246-ara1',
          author: 'al-Ghazali',
          title: 'al-Munqidh min al-dalal',
          language: 'ar',
          rights: CorpusRightsAudit(
            textLicence: 'CC-BY-NC-SA-4.0',
            annotationLicence: 'CC-BY-SA-4.0',
            metadataLicence: 'CC0-1.0',
            attribution: 'OpenITI',
            sourceVersion: '2025.1.9',
          ),
        ),
        // 2. Normalized work overlap (distinct OpenITI witness of same work, PD text + CC-BY-SA annotation => Tier B!)
        const CorpusCandidateRecord(
          id: 'cand-norm-ann-tierb',
          sourceName: 'OpenITI-2025',
          sourceId: '0595IbnRushdHafid.FaslMaqal.JK000999-ara1',
          author: 'Averroes',
          title: 'Fasl al-maqal',
          language: 'ar',
          rights: CorpusRightsAudit(
            textLicence: 'LicenseRef-Public-Domain',
            annotationLicence: 'CC-BY-SA-4.0',
            metadataLicence: 'CC0-1.0',
            attribution: 'Independent scan + CC-BY-SA morph',
            sourceVersion: 'v2026',
          ),
        ),
        // 3. Discovery-only reference (kashshaf.com) — MUST NOT be treated as ingestion grant
        const CorpusCandidateRecord(
          id: 'cand-kashshaf-ref',
          sourceName: 'kashshaf.com/corpus',
          sourceId: '0339Farabi.AraAhlMadina.Shamela001-ara1',
          author: 'al-Farabi',
          title: 'Ara ahl al-madina al-fadila',
          language: 'ar',
          url: 'https://www.kashshaf.com/corpus',
          rights: CorpusRightsAudit(
            textLicence: 'CC-BY-NC-SA-4.0',
            annotationLicence: 'CC-BY-SA-4.0',
            metadataLicence: 'CC-BY-4.0',
            attribution: 'Kashshaf discovery index',
            sourceVersion: '2026-12',
            discoveryReferenceOnly: true,
          ),
        ),
        // 4. Author died in 1198 CE, but modern edition licence is unverified -> MUST be rightsBlocked
        const CorpusCandidateRecord(
          id: 'cand-death-only-blocked',
          sourceName: 'modern-print-unverified',
          author: 'Ibn Rushd',
          title: 'Bidayat al-mujtahid',
          language: 'ar',
          rights: CorpusRightsAudit(
            textLicence: null,
            annotationLicence: null,
            metadataLicence: 'CC0-1.0',
            attribution: 'Unknown modern typesetter',
            sourceVersion: 'n/a',
            authorDeathYear: 1198,
            hasIndependentEditionClearance: false,
          ),
        ),
        // 5. Independently cleared Tier A new candidate
        const CorpusCandidateRecord(
          id: 'cand-new-tiera',
          sourceName: 'Tafsir-Center',
          sourceId: 'tafsir-center:qurtubi-01',
          author: 'al-Qurtubi',
          title: 'al-Jami li-ahkam al-Quran',
          language: 'ar',
          completeness: CorpusCompleteness.complete,
          rights: CorpusRightsAudit(
            textLicence: 'CC-BY-4.0',
            annotationLicence: null,
            metadataLicence: 'CC0-1.0',
            attribution: 'Tafsir Center',
            sourceVersion: '2026-01',
            sha256: 'deadbeef',
          ),
        ),
      ];

      final openReport = reconcileCorpusManifest(candidates, held, forStore: false);
      expect(openReport.exactOverlaps, 1);
      expect(openReport.normalizedOverlaps, 1);
      expect(openReport.newCandidates, 1);
      expect(openReport.discoveryReferences, 1);
      expect(openReport.rightsBlocked, 1);
      expect(openReport.tierAEligible, 1);
      expect(openReport.tierBOnly, 2);

      // CC-BY-SA annotation on PD text forces effectiveTier == CorpusTier.b!
      final normEntry = openReport.entries.firstWhere(
        (e) => e.candidate.id == 'cand-norm-ann-tierb',
      );
      expect(normEntry.status, ReconciliationStatus.normalizedOverlap);
      expect(normEntry.effectiveTier, CorpusTier.b);
      expect(normEntry.matchedHeldIds, contains('hf-ibn-rushd-fasl'));

      // Author death year alone never clears modern edition rights.
      final blocked = openReport.entries.firstWhere(
        (e) => e.candidate.id == 'cand-death-only-blocked',
      );
      expect(blocked.status, ReconciliationStatus.rightsBlocked);
      expect(
        blocked.reasons.join(' '),
        contains('does not resolve edition or transcription rights'),
      );

      // Store build rejects all Tier B candidates (including CC-BY-SA annotation & CC-BY-NC-SA OpenITI).
      final storeReport = reconcileCorpusManifest(candidates, held, forStore: true);
      expect(storeReport.newCandidates, 1);
      expect(storeReport.rightsBlocked, 3);
      expect(storeReport.discoveryReferences, 1);
      expect(storeReport.tierBOnly, 0);

      // Formula-safe TSV export.
      final tsv = openReport.exportTsv();
      expect(tsv, contains('cand-new-tiera'));
      expect(tsv, contains('discoveryReferenceOnly'));
    },
  );
}
