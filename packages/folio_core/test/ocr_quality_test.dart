import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  OcrModelProvenance permissiveModel() => OcrModelProvenance(
    modelId: 'crispembed-trocr-medieval-la-v1',
    engine: 'crispembed',
    codeLicenceUri: 'https://opensource.org/licenses/MIT',
    weightsLicenceUri: 'https://creativecommons.org/licenses/by/4.0/',
    trainingDataLicenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
    evaluatedAt: '2026-12-25',
  );

  group('MED-11 Early-print and handwriting OCR/HTR quality benchmarks', () {
    test('computes exact diplomatic and expanded CER/WER separately per source and category', () {
      final metrics = computeOcrErrorMetrics('ſcientia et ꝑfectio', 'ſcientia et perfectio');
      // Replacing 'ꝑ' with 'per' = 1 sub + 2 ins = 3 character edits over 19 chars; 1 word edit over 3 words.
      expect(metrics.characterEdits, 3);
      expect(metrics.referenceCharacters, 19);
      expect(metrics.cer, closeTo(3 / 19, 1e-9));
      expect(metrics.wordEdits, 1);
      expect(metrics.referenceWords, 3);
      expect(metrics.wer, closeTo(1 / 3, 1e-9));

      final report = OcrQualityReport.evaluate(
        model: permissiveModel(),
        requirePermissiveModel: true,
        samples: [
          OcrPageSample(
            sourceId: 'bsb00038569',
            shelfmark: 'BSB 2 Inc.c.a. 3864 d-1/2',
            folio: '12r',
            category: OcrSourceCategory.blackletterEarlyPrint,
            diplomaticGroundTruth: 'In principio erat verbum',
            diplomaticHypothesis: 'In principio erat verbvm',
            groundTruthTier: OcrVerificationTier.scholarlyVerified,
            expandedGroundTruth: 'In principio erat verbum',
            expandedHypothesis: 'In principio erat verbum',
          ),
          OcrPageSample(
            sourceId: 'bsb00106067',
            shelfmark: 'Ansbach Ms. lat. 62',
            folio: '7r',
            category: OcrSourceCategory.bastardaCursive,
            diplomaticGroundTruth: 'ſcientia ꝑfectio',
            diplomaticHypothesis: 'fcientia ꝑfectio',
            groundTruthTier: OcrVerificationTier.humanProofread,
            expandedGroundTruth: 'scientia perfectio',
            expandedHypothesis: 'fcientia perfectio',
          ),
        ],
      );

      expect(report.model.productionPermissive, isTrue);
      expect(report.pages, hasLength(2));
      expect(report.byCategory.keys, {
        OcrSourceCategory.blackletterEarlyPrint,
        OcrSourceCategory.bastardaCursive,
      });
      expect(report.bySource['bsb00038569']!.characterEdits, 1);
      expect(report.bySource['bsb00106067']!.characterEdits, 1);
      expect(report.overallDiplomatic.characterEdits, 2);
      expect(report.overallExpanded!.characterEdits, 1);

      final json = report.toJson();
      expect(json['pageCount'], 2);
      expect((json['byCategory']! as Map).keys, contains('blackletter_early_print'));
      expect((json['byCategory']! as Map).keys, contains('bastarda_cursive'));
    });

    test(
      'fails closed on non-held-out pages, draft ground truth, or NC/SA/unknown model weights',
      () {
        // Automatic draft cannot serve as ground truth.
        expect(
          () => OcrQualityReport.evaluate(
            model: permissiveModel(),
            samples: [
              OcrPageSample(
                sourceId: 'bsb00106067',
                shelfmark: 'Ansbach Ms. lat. 62',
                folio: '8r',
                category: OcrSourceCategory.bastardaCursive,
                diplomaticGroundTruth: 'abc',
                diplomaticHypothesis: 'abc',
                groundTruthTier: OcrVerificationTier.automaticDraft,
              ),
            ],
          ),
          throwsFormatException,
        );

        // Training-set (non-held-out) sample rejected.
        expect(
          () => OcrQualityReport.evaluate(
            model: permissiveModel(),
            samples: [
              OcrPageSample(
                sourceId: 'bsb00106067',
                shelfmark: 'Ansbach Ms. lat. 62',
                folio: '8r',
                category: OcrSourceCategory.bastardaCursive,
                diplomaticGroundTruth: 'abc',
                diplomaticHypothesis: 'abc',
                groundTruthTier: OcrVerificationTier.scholarlyVerified,
                heldOut: false,
              ),
            ],
          ),
          throwsFormatException,
        );

        // Non-commercial weights rejected when requirePermissiveModel is true.
        final ncModel = OcrModelProvenance(
          modelId: 'restricted-htr',
          engine: 'external',
          codeLicenceUri: 'https://opensource.org/licenses/MIT',
          weightsLicenceUri: 'https://creativecommons.org/licenses/by-nc/4.0/',
          trainingDataLicenceUri: 'https://creativecommons.org/publicdomain/zero/1.0/',
          evaluatedAt: '2026-12-25',
        );
        expect(ncModel.productionPermissive, isFalse);
        expect(
          () => OcrQualityReport.evaluate(
            model: ncModel,
            samples: const [],
            requirePermissiveModel: true,
          ),
          throwsFormatException,
        );
      },
    );
  });
}
