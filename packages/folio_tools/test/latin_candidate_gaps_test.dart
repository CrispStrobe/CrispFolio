import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';
import '../../../tool/latin_candidate_gaps.dart';

void main() {
  test('a candidate must carry the complete feature set', () {
    final readings = [
      (lemma: 'test', form: 'test', pos: 'noun', features: 'Case=Nom|Number=Plur'),
      (lemma: 'test', form: 'test', pos: 'noun', features: 'Case=Acc|Number=Sing'),
    ];
    expect(coverageReason(readings, 'test', 'Case=Nom|Number=Sing'), 'ambiguous');
    expect(coverageReason(readings, 'test', 'Case=Nom|Gender=Fem'), 'absent:Gender');
    expect(coverageReason(readings, 'test', 'Case=Abl|Number=Sing'), 'conflict:Case');
    expect(coverageReason(readings, 'test', 'Case=Abl|Gender=Masc'), 'multiple');
    expect(coverageReason(readings, 'other', 'Case=Nom'), 'differentLemma');
    expect(coverageReason([], 'test', 'Case=Nom'), 'noReading');
  });

  test('explicit aspect can reconcile a tense without changing a candidate', () {
    final readings = latinReadings('creavit');
    expect(coverageReason(readings, 'creo', 'Tense=Perf'), 'strict');
    expect(coverageReason(readings, 'creo', 'Tense=Past|Aspect=Perf'), 'aspect');
    expect(coverageReason(readings, 'creo', 'Tense=Past'), 'conflict:Tense');
  });
}
