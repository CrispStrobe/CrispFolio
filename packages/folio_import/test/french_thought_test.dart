import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final all = collections.singleWhere((c) => c.id == 'french-thought');

  test('254 volumes are pinned and name their page', () async {
    final works = await worksOf(all);
    expect(works, hasLength(254));
    expect({for (final w in works) w.id}, hasLength(works.length));
    expect(works.every((w) => w.language == 'fr'), isTrue);
    expect(
      works.every(
        (w) => RegExp(
          r'^french-thought/[a-z0-9-]+\.xml\|[0-9a-f]{40}\|[0-9a-f]{64}$',
        ).hasMatch(w.place),
      ),
      isTrue,
    );
    final capital = all.entry(works.singleWhere((w) => w.id.endsWith('.marx-capital'))).info();
    expect(capital.translator, 'Joseph Roy');
    expect(capital.licence.id, 'LicenseRef-Public-Domain');
    expect(capital.attribution, contains('https://fr.wikisource.org/wiki/Livre:Marx_-_Le_Capital'));
  });
}
