import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('numbered derivations require exact evidence on both sides', () {
    const key = LearningKey('grc', 'ἀγάπη', 'G0026');
    final link = key.lexicalLinks.singleWhere((l) => l.entryId == 'G0026');
    expect(link.relatedId, 'G0025');
    expect(link.related, 'ἀγαπάω');
    expect(link.source, endsWith('strongsgreek.xml#L266'));
    expect(link.toJson()['entry_id'], 'G0026');
    const base = LearningKey('grc', 'ἀγαπάω', 'G0025');
    expect(base.lexicalLinks, contains(link));
    expect(const LearningKey('grc', 'α\u0313γα\u0301πη', 'G0026').lexicalLinks, contains(link));
    for (final other in const [
      LearningKey('grc', 'ἀγάπη'),
      LearningKey('grc', 'ἀγάπη', 'reviewed:sense'),
      LearningKey('grc', 'ἀγάπη', 'G0025'),
      LearningKey('grc', 'ἀγάπη', 'G26'),
      LearningKey('grc', 'αγαπη', 'G0026'),
      LearningKey('el', 'ἀγάπη', 'G0026'),
    ]) {
      expect(other.lexicalLinks, isNot(contains(link)));
    }
    final profile = LearningProfile()..declare(key, true);
    expect(profile.status(base), LearningStatus.unknown);
  });
}
