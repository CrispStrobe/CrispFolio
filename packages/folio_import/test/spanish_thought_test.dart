import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  final all = collections.singleWhere((c) => c.id == 'spanish-thought');

  test('38 volumes are pinned and name their page', () async {
    final works = await worksOf(all);
    expect(works, hasLength(38));
    expect({for (final w in works) w.id}, hasLength(works.length));
    expect(works.every((w) => w.language == 'es'), isTrue);
    expect(
      works.every(
        (w) => RegExp(
          r'^spanish-thought/[a-z0-9-]+\.xml\|[0-9a-f]{40}\|[0-9a-f]{64}$',
        ).hasMatch(w.place),
      ),
      isTrue,
    );
    final banquet = all.entry(works.singleWhere((w) => w.id.endsWith('.plato-banquete'))).info();
    expect(banquet.translator, 'Patricio de Azcárate');
    expect(banquet.licence.id, 'LicenseRef-Public-Domain');
    expect(banquet.attribution, contains('https://es.wikisource.org/wiki/'));
  });
}
