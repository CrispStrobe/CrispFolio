import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

Pack _pack(
  String id,
  String title,
  String lang,
  List<(String ref, String text)> passages, {
  String? edition,
}) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: title,
      edition: edition,
      language: lang,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'Test',
      source: 'test',
    ),
  );
  for (final (ref, text) in passages) {
    b.passage(ref);
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    for (var i = 0; i < words.length; i++) {
      b.token(words[i], after: i == words.length - 1 ? '' : ' ');
    }
  }
  return Pack.open(b.build());
}

void main() {
  group('STUDY-04: Diachronic Corpus Explorer', () {
    final p1050 = _pack('la1050', 'Anselm Monologion (1076)', 'la', [
      ('1.1', 'ratio deus veritas ratio fides veritas mens natura'),
    ]);
    final p1080 = _pack('la1080', 'Early Treatise (c. 1085)', 'la', [
      ('1.1', 'deus fides natura pax mens veritas gloria'),
    ]);
    // Gap in 1100..1199 intentionally!
    final p1260 = _pack('la1260', 'Aquinas Summa (1268)', 'la', [
      ('1.1', 'intellectus agens intellectus substantia intellectus actus potentia'),
    ]);
    final p1270 = _pack('la1270', 'Albertus De Anima (1270)', 'la', [
      ('1.1', 'intellectus potentia intellectus anima substantia intellectus'),
    ]);
    final undated = _pack('la_undated', 'Anonymous Fragment', 'la', [
      ('1.1', 'intellectus ratio deus'),
    ]);

    test(
      'bins dated works, preserves chronological gaps, isolates undated packs, and computes CI & contrast',
      () {
        final res = analyzeDiachronicCorpus(
          [p1050, p1080, p1260, p1270, undated],
          ['intellectus', 'deus'],
          binYears: 100,
          contrastSplitYear: 1200,
        );

        expect(res.includedPacks.length, 4);
        expect(res.undatedPacks.map((u) => u.packId), ['la_undated']);
        expect(res.gapBinCount, 1); // 1100..1199 gap!

        final intel = res.series.firstWhere((s) => s.query == 'intellectus');
        expect(intel.points.length, 3); // 1000..1099, 1100..1199 (gap), 1200..1299
        expect(intel.points[0].hits, 0);
        expect(intel.points[0].uncertainDateDocs, 1); // c. 1085 marked uncertain
        expect(intel.points[1].isGap, isTrue);
        expect(intel.points[1].documentCount, 0);
        expect(intel.points[2].hits, 6);
        expect(intel.points[2].documentCount, 2);
        expect(intel.points[2].ciHighPer10k, greaterThanOrEqualTo(intel.points[2].ratePer10k));
        expect(intel.points[2].sampleHits, isNotEmpty);
        expect(intel.undatedHits, 1);

        expect(intel.contrast, isNotNull);
        expect(intel.contrast!.earlyHits, 0);
        expect(intel.contrast!.lateHits, 6);
        expect(intel.contrast!.logLikelihood, greaterThan(5.0));
        expect(intel.contrast!.logRatio, greaterThan(1.0));

        expect(res.toCsv(), contains('is_gap'));
        expect(res.toSvg(), contains('<svg'));
      },
    );

    test('filters by language and date interval explicitly', () {
      final grc = _pack('grc1200', 'Byzantine Commentary (1220)', 'grc', [
        ('1.1', 'λόγος νοῦς ψυχή'),
      ]);
      final res = analyzeDiachronicCorpus(
        [p1050, p1260, grc],
        ['intellectus'],
        language: 'la',
        fromYear: 1200,
      );
      expect(res.includedPacks.map((p) => p.packId), ['la1260']);
      expect(res.excludedPackIds, containsAll(['la1050', 'grc1200']));
    });
  });

  group('STUDY-06: Independent Annotation, Blinded Review & Adjudication', () {
    final src = _pack('src', 'Source Edition', 'la', [
      ('1.1', 'in principio creavit deus caelum et terram'),
      ('1.2', 'terra autem erat inanis et vacua'),
    ]);
    final srcRevised = _pack('src', 'Source Edition Rev 2', 'la', [
      ('1.1', 'in principio fecit deus caelum et terram'),
      ('1.2', 'terra autem erat inanis et vacua'),
    ]);
    final tgt = _pack('tgt', 'Target Commentary', 'la', [
      ('2.1', 'in principio creavit deus caelum et terram'),
      ('2.2', 'terra autem erat inanis et vacua'),
    ]);

    test('buildBlindedReviewSet strips detector score/tier and stamps SHA-256 digests', () {
      final idx = ReuseIndex.build([src, tgt], recipe: const ReuseRecipe(mode: ReuseMode.verbatim));
      final matches = idx.scan(tgt);
      expect(matches, isNotEmpty);

      final blinded = buildBlindedReviewSet(matches, {'src': src, 'tgt': tgt}, seed: 11);
      final json = blinded.first.toJson(blinded: true);
      expect(json.containsKey('detector_score'), isFalse);
      expect(json.containsKey('detector_tier'), isFalse);
      expect((json['source_sha256'] as String).length, 64);
      expect(exportBlindedReviewJsonl(blinded, blinded: true), contains('span:'));
    });

    test(
      'mergeReviewerDecisions preserves disagreements, flags changed editions, computes κ/α/IoU, and exports held-out gold set',
      () {
        final srcSha = sha256Hex(src.bytes);
        final tgtSha = sha256Hex(tgt.bytes);

        final span1 = stableReuseSpanId(
          sourceId: 'src',
          sourceStart: 0,
          sourceEnd: 7,
          targetId: 'tgt',
          targetStart: 0,
          targetEnd: 7,
        );
        final span2 = stableReuseSpanId(
          sourceId: 'src',
          sourceStart: 7,
          sourceEnd: 13,
          targetId: 'tgt',
          targetStart: 7,
          targetEnd: 13,
        );
        final span3 = stableReuseSpanId(
          sourceId: 'src2',
          sourceStart: 0,
          sourceEnd: 5,
          targetId: 'tgt2',
          targetStart: 0,
          targetEnd: 5,
        );

        // Two offline reviewers: agree on span1 & span3, disagree on span2.
        final decisions = <ReviewerDecision>[
          ReviewerDecision(
            spanId: span1,
            reviewer: 'alice',
            verdict: 'confirmed',
            sourceId: 'src',
            sourceRef: '1.1',
            targetId: 'tgt',
            targetRef: '2.1',
            sourceStart: 0,
            sourceEnd: 7,
            targetStart: 0,
            targetEnd: 7,
            sourceSha256: srcSha,
            targetSha256: tgtSha,
            note: 'private alice note',
          ),
          ReviewerDecision(
            spanId: span1,
            reviewer: 'bob',
            verdict: 'confirmed',
            sourceId: 'src',
            sourceRef: '1.1',
            targetId: 'tgt',
            targetRef: '2.1',
            sourceStart: 0,
            sourceEnd: 6,
            targetStart: 0,
            targetEnd: 7,
            sourceSha256: srcSha,
            targetSha256: tgtSha,
          ),
          ReviewerDecision(
            spanId: span2,
            reviewer: 'alice',
            verdict: 'allusion',
            sourceId: 'src',
            sourceRef: '1.2',
            targetId: 'tgt',
            targetRef: '2.2',
            sourceSha256: srcSha,
            targetSha256: tgtSha,
          ),
          ReviewerDecision(
            spanId: span2,
            reviewer: 'bob',
            verdict: 'falsePositive',
            sourceId: 'src',
            sourceRef: '1.2',
            targetId: 'tgt',
            targetRef: '2.2',
            sourceSha256: srcSha,
            targetSha256: tgtSha,
          ),
          ReviewerDecision(
            spanId: span3,
            reviewer: 'alice',
            verdict: 'falsePositive',
            sourceId: 'src2',
            sourceRef: '3.1',
            targetId: 'tgt2',
            targetRef: '4.1',
          ),
          ReviewerDecision(
            spanId: span3,
            reviewer: 'bob',
            verdict: 'falsePositive',
            sourceId: 'src2',
            sourceRef: '3.1',
            targetId: 'tgt2',
            targetRef: '4.1',
          ),
        ];

        // Merge against a revised source pack -> must flag edition drift!
        final merged = mergeReviewerDecisions(
          decisions,
          currentPacks: {'src': srcRevised, 'tgt': tgt},
        );
        expect(merged.reviewers, ['alice', 'bob']);
        expect(merged.conflicts.length, 1);
        expect(merged.conflicts.single.spanId, span2);
        expect(merged.conflicts.single.votes.length, 2); // both original votes retained!
        expect(merged.driftWarnings, isNotEmpty);
        expect(merged.driftWarnings.first.reason, 'source_edition_changed_since_review');

        // Inter-annotator agreement metrics: 2/3 raw agreement, positive kappa/alpha, high span IoU.
        final iaa = computeInterAnnotatorAgreement(merged);
        expect(iaa.rawAgreement, closeTo(2 / 3, 1e-4));
        expect(iaa.cohensKappa, greaterThan(0.3));
        expect(iaa.fleissKappa, isNotNull);
        expect(iaa.krippendorffAlpha, isNotNull);
        expect(iaa.meanSpanIou, greaterThan(0.8));
        expect(iaa.toMarkdown(), contains('Inter-Annotator Agreement Report'));

        // Adjudicate conflict while retaining original votes, then export versioned gold set.
        final resolvedRecords = [
          for (final r in merged.records)
            r.spanId == span2
                ? r.resolve(verdict: 'allusion', adjudicator: 'chair', note: 'clear echo')
                : r,
        ];
        final adjudicated = AdjudicationMergeResult(
          records: resolvedRecords,
          reviewers: merged.reviewers,
          driftWarnings: const [],
        );
        final gold = buildAdjudicatedGoldSet(adjudicated, packsById: {'src': src, 'tgt': tgt});
        expect(gold.unresolvedCount, 0);
        expect(gold.entries.length, 3);
        // Private notes stripped from public gold export by default.
        final jsonStr = gold.toJson(includePrivateNotes: false).toString();
        expect(jsonStr, isNot(contains('private alice note')));
        expect(gold.toEvalCsv(), contains('src,1.1,tgt,2.1,confirmed'));
        expect(gold.toEvalCsv(), isNot(contains('falsePositive')));
      },
    );
  });
}
