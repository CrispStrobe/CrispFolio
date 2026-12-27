import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_import/src/hq_etext.dart';
import 'package:folio_import/src/loader.dart';
import 'package:test/test.dart';

const revision = '367369bf22532f512d5437ff9c759f08babc27b6';

void main() {
  test('reviewed bilingual groups survive filtering and preserve edition IDs', () async {
    final collection = collections.singleWhere((c) => c.id == 'alcorpus');
    final works = await worksOf(collection);
    final texts = [for (final w in works) CorpusText.of(collection, w)];
    final corpus = corpusOf(texts);
    final installed = Corpus.of(texts, (t) => factsOf(t.info), once: true);
    final latin = <String>{};
    var paired = 0;
    for (final source in texts.where((t) => t.language == 'ar')) {
      final linked = worksWith(works, source.id).toList();
      final translations = linked.where((w) => w.language == 'la').toList();
      if (translations.isEmpty) continue;
      paired++;
      for (final translation in translations) {
        expect(latin.add(translation.id), isTrue);
        expect(translation.author, source.info.author);
        expect(worksWith(works, translation.id).map((w) => w.id), contains(source.id));
        for (final shelf in [corpus, installed]) {
          final group = shelf.workOf(source.facts)!;
          expect(group.variants.map((t) => t.id), contains(translation.id));
        }
      }
    }
    expect(paired, 51);
    expect(latin, hasLength(56));
    expect(worksWith(works, 'alcorpus-alhaz-conf.ar'), hasLength(2));
    expect(worksWith(works, 'alcorpus-algorismi-algebra.ar'), hasLength(3));
    expect(worksWith(works, 'alcorpus-gazali-maqasid.ar'), hasLength(2));
    expect(worksWith(works, 'alcorpus-galen-tact.ar'), hasLength(1));
    final arabic = works.where((w) => w.language == 'ar');
    expect(worksWith(arabic, 'alcorpus-kindi-int-dg.la').single.id, 'alcorpus-kindi-int.ar');
    final kindi = worksWith(works, 'alcorpus-kindi-int.ar');
    expect(worksWith(kindi, 'Intellect Gundisalvi').single.id, 'alcorpus-kindi-int-dg.la');
  });

  test('all 209 reader entries have verified Tier B release pins', () async {
    final collection = collections.singleWhere((c) => c.id == 'alcorpus');
    final works = await worksOf(collection);
    expect(works, hasLength(209));
    expect(works.map((w) => w.id).toSet(), hasLength(209));
    expect(works.where((w) => w.language == 'ar'), hasLength(53));
    expect(works.where((w) => w.language == 'la'), hasLength(156));
    for (final work in works) {
      final entry = entryOf(collection.entry(work).ticket);
      final info = entry.info();
      expect(info.licence.corpusTier, CorpusTier.b);
      expect(info.licence.storeSafe, isFalse);
      expect(info.licence.openCorpus, isTrue);
      expect(info.source, 'https://doi.org/10.5281/zenodo.21065898');
      expect(info.attribution, contains('University of Würzburg'));
      final fields = work.place.split('|');
      expect(fields, hasLength(3));
      expect(fields[2], revision);
      await expectLater(
        entry.build((uri, {range}) async {
          expect(uri.host, 'huggingface.co');
          expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/${fields[0]}');
          return utf8.encode('changed');
        }),
        throwsFormatException,
      );
    }
  });

  test('verified TEI imports both languages without changing source spelling', () async {
    for (final (language, text) in [('ar', 'قَالَ الْحَكِيمُ'), ('la', 'Philosophus dixit.')]) {
      final bytes = utf8.encode('<TEI><text><body><p>$text</p></body></text></TEI>');
      final path = 'authors/a/works/w/s/$language-tei.xml';
      final place = '$path|${sha256.convert(bytes)}';
      final info = PackInfo(
        id: 'test-alcorpus-$language',
        title: 'Test',
        language: language,
        licence: Licence.parse('CC-BY-SA-4.0'),
        attribution: 'Test',
        source: 'https://example.org',
      );
      final result = await importHqEtext(
        info,
        place,
        Loader((uri, {range}) async {
          expect(uri.path, '/datasets/cstr/crispfolio-sources/resolve/$revision/$path');
          return bytes;
        }),
        revision,
      );
      final pack = Pack.open(result.pack.build());
      expect(pack.passageCount, 1);
      expect(pack.passageText(0), text);
      await expectLater(
        importHqEtext(info, place, Loader((_, {range}) async => utf8.encode('changed')), revision),
        throwsFormatException,
      );
    }
  });
}
