import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test(
    'STUDY-11 ranks per query, ignores unjudged rows and retains direction and zero overlap',
    () {
      final digests = {
        for (final id in ['z-source', 'a-target', 'a-source', 'z-target', 'extra'])
          id: List.filled(64, 'a').join(),
      };
      Map<String, Object?> pair(String source, String target, {int? start}) => {
        'source_id': source,
        'source_ref': '1',
        'target_id': target,
        'target_ref': '1',
        if (start != null) ...{
          'source_start': start,
          'source_end': start + 2,
          'target_start': start,
          'target_end': start + 2,
        },
      };
      final one = pair('z-source', 'a-target', start: 0);
      final two = pair('a-source', 'z-target', start: 0);
      final negative = pair('extra', 'z-target');
      final ranking = SavedReuseRanking.parse(
        jsonEncode({
          'kind': 'crispfolio-reuse-ranking',
          'schema_version': 1,
          'mode': 'all',
          'directed': true,
          'pack_sha256': digests,
          'missing_vector_indexes': ['extra'],
          'candidates': [
            {...one, 'tier': 'paraphrase'}, // semantic-only, correct despite ID sort order
            {...pair('a-source', 'z-target', start: 4), 'tier': 'verbatim'},
            negative,
            pair('extra', 'a-target'),
          ],
        }),
      );
      Map<String, Object?> judgment(Map<String, Object?> p, String id, String verdict) => {
        ...p,
        'span_id': id,
        'split': 'test',
        'verdict': verdict,
        'votes': <Object?>[],
      };
      final gold = jsonEncode({
        'schema_version': '1.0.0',
        'pack_sha256': digests,
        'pack_licences': {for (final id in digests.keys) id: 'CC0-1.0'},
        'entries': [
          judgment(one, '1', 'confirmed'),
          judgment(two, '2', 'confirmed'),
          judgment(negative, '3', 'falsePositive'),
        ],
      });
      final result = evaluateSavedReuseRanking(ranking, gold, globalBudget: 1);
      expect(result['recall_at_k'], {'at_1': 1, 'at_5': 1, 'at_10': 1});
      expect(result['mrr'], 1);
      expect(result['mean_span_iou'], 0.5);
      expect(result['span_overlap_scored'], 2);
      expect(result['unjudged_rows'], 1);
      expect(result['false_positives'], 1);
      expect(result['precision'], closeTo(2 / 3, 1e-9));
      expect(result['complete'], isFalse);
      expect((result['global_review_budget'] as Map)['recall'], 0.5);
      final missing = SavedReuseRanking.parse(
        jsonEncode({
          ...ranking.toJson(),
          'candidates': [pair('z-source', 'a-target')],
        }),
      );
      final noOffsets = evaluateSavedReuseRanking(missing, gold);
      expect(noOffsets['mean_span_iou'], isNull);
      expect(noOffsets['span_overlap_scored'], 0);
      final wrongDirection = SavedReuseRanking.parse(
        jsonEncode({
          ...ranking.toJson(),
          'candidates': [pair('a-target', 'z-source', start: 0)],
        }),
      );
      expect(evaluateSavedReuseRanking(wrongDirection, gold)['true_positives'], 0);
      // Rename IDs so their lexical ordering reverses, in both pinned inputs.
      // A ranking must retain its directed source and target after the rename.
      String rename(String json) => json
          .replaceAll('z-source', '0-source')
          .replaceAll('a-target', 'z-renamed-target');
      final renamed = evaluateSavedReuseRanking(
        SavedReuseRanking.parse(rename(jsonEncode(ranking.toJson()))),
        rename(gold),
        globalBudget: 1,
      );
      expect(renamed['recall_at_k'], result['recall_at_k']);
      expect(renamed['mrr'], result['mrr']);
      expect(renamed['mean_span_iou'], result['mean_span_iou']);
    },
  );
}
