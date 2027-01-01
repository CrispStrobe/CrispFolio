import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('Dux copies have distinct downloadable editions of the same work', () {
    final offers = catalogue
        .where((entry) => entry.info().id.startsWith('maimonides-dux-'))
        .toList();
    expect(offers.map((entry) => entry.info().id).toSet().length, offers.length);
    expect(offers.map((entry) => entry.info().id), contains('maimonides-dux-munich-clm-7936b'));
    final printOffers = offers.where((entry) => entry.info().id.startsWith('maimonides-dux-1520-'));
    expect(printOffers.length, storeBuild ? 0 : 4);
    for (final entry in offers) {
      final info = entry.info();
      expect(
        ScholarlyIdentity.fromPackInfo(info).workId,
        'work:maimonides/guide-for-the-perplexed',
      );
      expect(info.licence.availableInCorpus(forStore: storeBuild), isTrue);
      expect(entry.madeSha256, matches(RegExp(r'^[a-f0-9]{64}$')));
      expect(entry.made!.path, endsWith('/packs/${info.id}.folio.gz'));
    }
    for (final entry in printOffers) {
      expect(entry.info().licence.nonCommercial, isTrue);
      expect(entry.info().licence.storeSafe, isFalse);
    }
  });
}
