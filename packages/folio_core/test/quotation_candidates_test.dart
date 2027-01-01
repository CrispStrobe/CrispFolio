import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(String id, String lang, List<(String ref, String text)> passages) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: lang,
      licence: Licence.parse('CC-BY-4.0'),
      attribution: 'Ed. $id',
      source: 'test',
      references: 'numbers',
    ),
  );
  for (final (ref, text) in passages) {
    b.passage(ref);
    final words = text.split(' ');
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
  }
  return Pack.open(b.build());
}

void main() {
  test(
    'extractQuotationCandidates detects verbatim & folded spans with candidate review status',
    () {
      final source = _pack('vulgate-la', 'la', [
        ('JHN.1.1', 'In principio erat verbum et verbum erat apud Deum.'),
        ('GEN.1.1', 'In principio creavit Deus caelum et terram.'),
      ]);
      final citing = _pack('aquinas-la', 'la', [
        ('1.1', 'Ut dicit Ioannes in principio erat verbum et verbum erat apud Deum in hoc loco.'),
        ('1.2', 'Hic non est citatio sed quaestio de ente et essentia.'),
        ('1.3', 'Nam in principio creavit Deus caelum et terram ut patet.'),
      ]);

      final candidates = extractQuotationCandidates(citing, source, minSharedTokens: 4);
      expect(candidates, hasLength(2));

      final john = candidates.firstWhere((c) => c.sourceRef == 'JHN.1.1');
      expect(john.citingRef, '1.1');
      expect(john.citingStart, 3);
      expect(john.citingEnd, 12);
      expect(john.sourceStart, 0);
      expect(john.sourceEnd, 9);
      expect(john.sharedTokens, 9);
      expect(john.status, QuotationReviewStatus.candidate);
      expect(john.evidenceKind, ParallelEvidenceKind.candidateParallel);
      expect(john.sourceLicence, 'CC-BY-4.0');
      expect(john.sourceAttribution, 'Ed. vulgate-la');

      final gen = candidates.firstWhere((c) => c.sourceRef == 'GEN.1.1');
      expect(gen.citingRef, '1.3');
      expect(gen.sharedTokens, 7);
      expect(gen.toJson()['status'], 'candidate');
    },
  );

  test('evaluateQuotationCandidates computes precision, recall, F1 and honours rejected status', () {
    final source = _pack('src-ar', 'ar', [
      ('1', 'الْعَقْلُ الْفَعَّالُ يُخْرِجُ الْمَعْقُولَاتِ مِنَ الْقُوَّةِ إِلَى الْفِعْلِ'),
    ]);
    final citing = _pack('cit-ar', 'ar', [
      ('1', 'قال الفيلسوف العقل الفعال يخرج المعقولات من القوة الى الفعل حقا'),
      ('2', 'وهذا العقل الفعال يخرج المعقولات صدفة'),
    ]);

    final raw = extractQuotationCandidates(citing, source, minSharedTokens: 4);
    expect(raw, hasLength(2));

    final gold = [
      const QuotationGold(
        citingEditionId: 'cit-ar',
        citingRef: '1',
        sourceEditionId: 'src-ar',
        sourceRef: '1',
        citingStart: 2,
        citingEnd: 10,
        sourceStart: 0,
        sourceEnd: 8,
      ),
    ];

    // Before review: 1 TP, 1 FP -> precision 0.5, recall 1.0, spanAccuracy 1.0.
    final before = evaluateQuotationCandidates(raw, gold);
    expect(before.truePositives, 1);
    expect(before.falsePositives, 1);
    expect(before.falseNegatives, 0);
    expect(before.precision, closeTo(0.5, 1e-6));
    expect(before.recall, closeTo(1.0, 1e-6));
    expect(before.spanAccuracy, closeTo(1.0, 1e-6));
    expect(before.unreviewedCount, 2);

    // After marking the true hit verified and the coincidence rejected: precision 1.0, unreviewed 0.
    final reviewed = [
      for (final c in raw)
        c.citingRef == '1'
            ? c.copyWith(
                status: QuotationReviewStatus.verified,
                evidenceKind: ParallelEvidenceKind.documentedDependence,
              )
            : c.copyWith(status: QuotationReviewStatus.rejected),
    ];
    final after = evaluateQuotationCandidates(reviewed, gold);
    expect(after.truePositives, 1);
    expect(after.falsePositives, 0);
    expect(after.precision, closeTo(1.0, 1e-6));
    expect(after.recall, closeTo(1.0, 1e-6));
    expect(after.f1, closeTo(1.0, 1e-6));
    expect(after.unreviewedCount, 0);

    // Single-passage interactive lookup matches full-pack extraction for passage 0.
    final single = extractPassageQuotationCandidates(citing, 0, source, minSharedTokens: 4);
    expect(single.length, 1);
    expect(single.first.pairKey, raw.first.pairKey);
    expect(single.first.citingStart, raw.first.citingStart);
    expect(single.first.citingEnd, raw.first.citingEnd);
    expect(single.first.sourceStart, raw.first.sourceStart);
    expect(single.first.sourceEnd, raw.first.sourceEnd);
    expect(single.first.status, QuotationReviewStatus.candidate);
  });

  test('extractPassageQuotationCandidates preserves reviewed quote annotations vs candidates', () {
    final source = _pack('lombard-sent', 'la', [
      ('1.1', 'omnis doctrina vel rerum est vel signorum'),
      ('1.2', 'res autem per signa discuntur in sapientia'),
    ]);
    final b = PackBuilder(
      PackInfo(
        id: 'aquinas-comm',
        title: 'Aquinas Commentary',
        language: 'la',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test',
        source: 'test',
        references: 'numbers',
      ),
    );
    b.passage('1');
    final words = [
      'Respondeo',
      'quod',
      'omnis',
      'doctrina',
      'vel',
      'rerum',
      'est',
      'vel',
      'signorum',
      'et',
      'res',
      'autem',
      'per',
      'signa',
      'discuntur',
    ];
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i + 1 < words.length ? ' ' : '');
    }
    b.annotations.add(
      Annotation('quote', 2, 9, const {
        'source': 'lombard-sent',
        'ref': '1.1',
        'status': 'reviewed',
        'attribution': 'Peter Lombard, Sententiae',
        'licence': 'CC0-1.0',
      }),
    );
    final citing = Pack.open(b.build());

    final explicit = explicitPassageQuotations(citing, 0);
    expect(explicit, hasLength(1));
    expect(explicit.first.status, QuotationReviewStatus.verified);
    expect(explicit.first.citingExcerpt, 'omnis doctrina vel rerum est vel signorum');

    final hits = extractPassageQuotationCandidates(citing, 0, source, minSharedTokens: 4);
    expect(hits, hasLength(2));
    // Reviewed quotation sorts ahead of unreviewed lexical candidate.
    expect(hits[0].sourceRef, '1.1');
    expect(hits[0].status, QuotationReviewStatus.verified);
    expect(hits[0].confidence, 1.0);
    expect(hits[1].sourceRef, '1.2');
    expect(hits[1].status, QuotationReviewStatus.candidate);

    final summary = summarizeQuotationCandidates(hits);
    expect(summary.totalCandidates, 2);
    expect(summary.verifiedCount, 1);
    expect(summary.unreviewedCount, 1);
    expect(summary.uniqueSourcePassages, 2);

    final md = exportQuotationCandidatesMarkdown(hits);
    expect(md, contains('# Quotation Candidates Report'));
    expect(md, contains('Verified: **1**'));
    expect(md, contains('| Citing | Source | Tokens | Status | Citing Excerpt | Source Excerpt |'));
    expect(md, contains('omnis doctrina vel rerum est vel signorum'));
  });
}
