import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test('Weiss is a downloadable German edition of the same Guide work', () {
    final german = catalogue.singleWhere((entry) => entry.info().id == 'maimonides-guide-weiss');
    expect(german.info().language, 'de');
    expect(german.info().translator, 'Adolf Weiss');
    expect(german.info().licence.storeSafe, isTrue);
    expect(
      ScholarlyIdentity.fromPackInfo(german.info()).workId,
      'work:maimonides/guide-for-the-perplexed',
    );
    expect(german.madeSha256, matches(RegExp(r'^[a-f0-9]{64}$')));
    final latin = catalogue.firstWhere((entry) => entry.info().title == 'Dux neutrorum');
    final editions = [german.info(), latin.info()];
    final work = Corpus.of(editions, factsOf).workOf(factsOf(german.info()))!;
    expect(work.variants.map((info) => info.id), unorderedEquals(editions.map((info) => info.id)));
    expect(isParallelCandidate(german.info(), latin.info()), isTrue);
  });

  test('Dux copies have distinct downloadable editions of the same work', () {
    final offers = catalogue
        .where((entry) => entry.info().id.startsWith('maimonides-dux-'))
        .toList();
    expect(offers.map((entry) => entry.info().id).toSet().length, offers.length);
    expect(offers.map((entry) => entry.info().id), contains('maimonides-dux-munich-clm-7936b'));
    final printOffers = offers.where((entry) => entry.info().id.startsWith('maimonides-dux-1520-'));
    expect(
      printOffers.map((entry) => entry.info().id),
      unorderedEquals(
        storeBuild
            ? const <String>[]
            : const [
                'maimonides-dux-1520-bamberg',
                'maimonides-dux-1520-munich',
                'maimonides-dux-1520-munich-layout-repaired',
                'maimonides-dux-1520-regensburg',
                'maimonides-dux-1520-paris',
              ],
      ),
    );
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
