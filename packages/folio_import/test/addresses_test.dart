import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

/// The addresses that [entry] asks for first, without a network.
Future<List<Uri>> _asked(CatalogueEntry entry) async {
  final asked = <Uri>[];
  try {
    await entry.build((address, {range}) async {
      asked.add(address);
      throw const FormatException('not here');
    });
  } on Object {
    // Nothing can be made of nothing.
  }
  return asked;
}

void main() {
  // `raw` encodes its path. The STEPBible lexicons could not be downloaded for a
  // day, because theirs was encoded before.
  test('no address is encoded twice', () async {
    final addresses = [
      for (final e in catalogue)
        if (e.canBuild) ...await _asked(e),
      for (final c in collections)
        for (final (i, w) in (await worksOf(c)).indexed)
          if (i % 50 == 0) ...await _asked(c.entry(w)),
      for (final e in catalogue) ?e.made,
    ];
    expect(addresses.length, greaterThan(200));
    expect([
      for (final a in addresses)
        if ('$a'.contains('%25') || !a.isScheme('https')) '$a',
    ], isEmpty);
  });
}
