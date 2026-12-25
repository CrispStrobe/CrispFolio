import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

PackInfo _info(
  String id,
  String title, {
  String? author,
  String language = 'grc',
  String references = 'plain',
}) => PackInfo(
  id: id,
  title: title,
  author: author,
  language: language,
  licence: Licence.parse('CC0-1.0'),
  attribution: 'test',
  source: 'test',
  references: references,
);

void main() {
  test('authorGroupOf normalises classical authors, Bible, and Quran', () {
    expect(
      authorGroupOf(_info('luther', 'Lutherbibel', language: 'de', references: 'bible')),
      'Bible',
    );
    expect(authorGroupOf(_info('quran-ar', 'Al-Quran', language: 'ar')), "Qur'an");
    expect(authorGroupOf(_info('p1', 'Symposium', author: 'Platon')), 'Plato');
    expect(authorGroupOf(_info('p2', 'Symposium', author: 'Plato')), 'Plato');
    expect(authorGroupOf(_info('a1', 'Confessiones', author: 'Aurelius Augustinus')), 'Augustine');
    expect(authorGroupOf(_info('g1', 'al-Munqidh', author: 'al-Ghazali')), 'Al-Ghazali');
  });

  test(
    'isSameWork and isParallelCandidate match same-work editions and reject unrelated works',
    () {
      final platoGrc = _info(
        'tlg0059.tlg009.plato-grc',
        'Symposium',
        author: 'Plato',
        language: 'grc',
      );
      final platoLoeb = _info(
        'tlg0059.tlg009.plato-eng',
        'Symposium',
        author: 'Plato',
        language: 'en',
      );
      final platoJowett = _info(
        'tlg0059.tlg009.plato-jowett',
        'Symposium',
        author: 'Plato',
        language: 'en',
      );
      final platoMach = _info(
        'tlg0059.tlg009.plato-grc-de-machine',
        'Symposium (machine translation)',
        author: 'Plato',
        language: 'de',
      );
      final kant = _info('kant-krv', 'Kritik der reinen Vernunft', author: 'Kant', language: 'de');
      final augustine = _info('aug-conf', 'Confessiones', author: 'Augustine', language: 'la');
      final munqidh = _info(
        'munqidh',
        'al-Munqidh min al-dalal',
        author: 'Al-Ghazali',
        language: 'ar',
      );
      final munqidhDe = _info(
        'munqidh-de-machine',
        'al-Munqidh min al-dalal',
        author: 'Al-Ghazali',
        language: 'de',
      );

      expect(isSameWork(platoGrc, platoLoeb), isTrue);
      expect(isSameWork(platoGrc, platoJowett), isTrue);
      expect(isSameWork(platoGrc, platoMach), isTrue);
      expect(isSameWork(munqidh, munqidhDe), isTrue);

      // Unrelated works must NEVER be treated as the same work or offered for alignment!
      expect(isSameWork(platoGrc, kant), isFalse);
      expect(isParallelCandidate(platoGrc, kant), isFalse);
      expect(isParallelCandidate(augustine, kant), isFalse);
      expect(isParallelCandidate(munqidh, platoGrc), isFalse);
      expect(isParallelCandidate(munqidh, kant), isFalse);

      // Two unattributed ad-hoc user imports can still be paired for matching.
      final rawLa = _info('la', 'Title of la', language: 'la');
      final rawDe = _info('de', 'Title of de', language: 'de');
      expect(isParallelCandidate(rawLa, rawDe), isTrue);
    },
  );

  test('groupByAuthorAndWork builds Author -> Work -> Language/Variant hierarchy', () {
    final items = [
      _info('tlg0059.tlg009.plato-eng', 'Symposium', author: 'Plato', language: 'en'),
      _info('tlg0059.tlg009.plato-grc', 'Symposium', author: 'Plato', language: 'grc'),
      _info('luther', 'Lutherbibel', language: 'de', references: 'bible'),
      _info('sblgnt', 'SBLGNT', language: 'grc', references: 'bible'),
      _info('kant-krv', 'Kritik der reinen Vernunft', author: 'Immanuel Kant', language: 'de'),
    ];
    final grouped = groupByAuthorAndWork(items, (i) => i, unattributedAuthor: 'Other');
    expect(grouped.map((g) => g.author).toList(), ['Bible', 'Immanuel Kant', 'Plato']);
    // Bible variants sorted with original Greek before German translation.
    expect(grouped[0].works.single.variants.map((v) => v.id).toList(), ['sblgnt', 'luther']);
    // Plato Symposium variants sorted with Greek before English Loeb.
    expect(grouped[2].works.single.variants.map((v) => v.id).toList(), [
      'tlg0059.tlg009.plato-grc',
      'tlg0059.tlg009.plato-eng',
    ]);
  });
}
