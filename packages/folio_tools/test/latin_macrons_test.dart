import 'package:test/test.dart';
import '../../../tool/latin_macrons.dart' show MarkCounts;

void main() {
  test('extra marks have their own denominator and preserve case', () {
    final counts = MarkCounts()
      ..observe('Amo', 0, true, 'Āmo', 'Āmō')
      ..observe('Amo', 2, true, 'Āmo', 'Āmō')
      ..observe('amo', 0, false, 'amo', 'āmo')
      ..observe('amo', 2, true, 'amo', 'amo');
    expect(counts.toJson(), {
      'observations': 4,
      'long': 3,
      'shared': 1,
      'sharedHits': 1,
      'added': 2,
      'addedHits': 1,
    });
  });
  test('rejects disappearing shared marks and wrong base vowels', () {
    final counts = MarkCounts();
    expect(() => counts.observe('a', 0, true, 'ā', 'a'), throwsStateError);
    expect(() => counts.observe('a', 0, true, 'a', 'ē'), throwsStateError);
    expect(counts.toJson, throwsStateError);
  });
}
