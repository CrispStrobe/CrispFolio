import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('Aristotle exceptions have edition-specific rights and preserve other variants', () async {
    final collection = collections.firstWhere((c) => c.id == 'aristotle');
    final works = await worksOf(collection);
    expect(works, hasLength(96));
    final plant = works.singleWhere((w) => w.id == 'tlg0086.tlg039.reader-grc');
    expect(collection.entry(plant).info().licence.corpusTier, CorpusTier.b);
    expect(collection.entry(plant).info().licence.id, 'CC-BY-SA-4.0');
    expect(works.where((w) => w.id == 'tlg0547.tlg001.reader-grc'), isEmpty);
    expect(works.where((w) => w.id == 'tlg0547.tlg001.reader-eng'), hasLength(1));
    expect(works.where((w) => w.language == 'de'), hasLength(3));
  });
}
