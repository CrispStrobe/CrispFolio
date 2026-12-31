import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String language, Map<String, String> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Held-out fixture',
      source: 'fixture',
      references: 'numbers',
    ),
  );
  for (final MapEntry(:key, :value) in passages.entries) {
    b.passage(key);
    final words = value.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
  }
  return Pack.open(b.build());
}

void main() {
  test(
    'SCH-05: runQuotationBenchmark measures multi-tradition precision/recall, folds diacritics, rejects short distractors, and keeps hits unreviewed',
    () {
      final laSrc = _pack('la-src', 'la', const {
        '1': 'In principio creavit Deus caelum et terram.',
        '2': 'Omnes homines natura scire desiderant.',
      });
      final laComm = _pack('la-comm', 'la', const {
        'q1': 'Dicit Scriptura in principio creavit Deus caelum et terram hic.',
        'q2': 'Negativum: in principio dixit magister aliud verbum.',
      });

      final heSrc = _pack('he-src', 'hbo', const {
        '1': 'בְּרֵאשִׁית בָּרָא אֱלֹהִים אֵת הַשָּׁמַיִם וְאֵת הָאָרֶץ',
      });
      final heComm = _pack('he-comm', 'he', const {
        'c1': 'כמו שכתוב בראשית ברא אלהים את השמים ואת הארץ ודרשו.',
        'c2': 'הערה בראשית דברי המחבר על דבר אחר.',
      });

      final arSrc = _pack('ar-src', 'ar', const {
        '1': 'قُلْ هُوَ اللَّهُ أَحَدٌ اللَّهُ الصَّمَدُ',
      });
      final arComm = _pack('ar-comm', 'ar', const {
        't1': 'استدل بقوله قل هو الله أحد الله الصمد في التوحيد.',
      });

      final panels = [
        QuotationBenchmarkPanel(
          name: 'latin',
          language: 'la',
          citing: laComm,
          source: laSrc,
          gold: const [
            QuotationGold(
              citingEditionId: 'la-comm',
              citingRef: 'q1',
              sourceEditionId: 'la-src',
              sourceRef: '1',
              citingStart: 2,
              citingEnd: 9,
              sourceStart: 0,
              sourceEnd: 7,
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'hebrew',
          language: 'hbo',
          citing: heComm,
          source: heSrc,
          gold: const [
            QuotationGold(
              citingEditionId: 'he-comm',
              citingRef: 'c1',
              sourceEditionId: 'he-src',
              sourceRef: '1',
              citingStart: 2,
              citingEnd: 9,
              sourceStart: 0,
              sourceEnd: 7,
            ),
          ],
        ),
        QuotationBenchmarkPanel(
          name: 'arabic',
          language: 'ar',
          citing: arComm,
          source: arSrc,
          gold: const [
            QuotationGold(
              citingEditionId: 'ar-comm',
              citingRef: 't1',
              sourceEditionId: 'ar-src',
              sourceRef: '1',
              citingStart: 2,
              citingEnd: 8,
              sourceStart: 0,
              sourceEnd: 6,
            ),
          ],
        ),
      ];

      final report = runQuotationBenchmark(panels, minSharedTokens: 4);
      expect(report.panels, hasLength(3));
      expect(report.aggregate.truePositives, 3);
      expect(report.aggregate.falsePositives, 0);
      expect(report.aggregate.falseNegatives, 0);
      expect(report.aggregate.precision, 1.0);
      expect(report.aggregate.recall, 1.0);
      expect(report.aggregate.f1, 1.0);
      expect(report.aggregate.spanAccuracy, 1.0);
      expect(report.aggregate.unreviewedCount, 3);

      // Every auto-detected hit remains tagged as unreviewed candidate.
      for (final panel in report.panels) {
        for (final hit in panel.candidates) {
          expect(hit.status, QuotationReviewStatus.candidate);
          expect(hit.evidenceKind, ParallelEvidenceKind.candidateParallel);
        }
      }

      // Lowering minSharedTokens to 2 picks up the Latin 2-token distractor ("in principio") as FP.
      final loose = runQuotationBenchmark(panels, minSharedTokens: 2);
      expect(loose.aggregate.falsePositives, greaterThanOrEqualTo(1));
      expect(loose.aggregate.precision, lessThan(1.0));
    },
  );
}
