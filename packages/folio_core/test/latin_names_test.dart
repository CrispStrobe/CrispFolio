import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('Vulgate names are lexical suggestions, with no case invented for Israël', () {
    for (final spelling in ['Israel', 'Israël', 'ISRAEL']) {
      final names = latinReadings(spelling).where((r) => r.pos == 'name');
      expect(names.single.lemma, 'Israël');
      expect(names.single.features, isEmpty);
    }
    expect(
      latinReadings('Iesum').any((r) => r.lemma == 'Jesus' && r.features.contains('Case=Acc')),
      isTrue,
    );
    expect(latinReadings('Moysen').any((r) => r.lemma == 'Moyses'), isTrue);
    expect(latinReadings('babylonis').any((r) => r.lemma == 'Babylon'), isTrue);
    expect(latinReadings('Iesu').where((r) => r.lemma == 'Jesus').length, greaterThanOrEqualTo(4));
    expect(latinReadings('XYZ').where((r) => r.pos == 'name'), isEmpty);
  });
}
