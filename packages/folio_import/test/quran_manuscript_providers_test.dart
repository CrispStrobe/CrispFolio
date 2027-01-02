import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  test(
    'parses BnF Gallica, QDL/BL, CUDL, and Corpus Coranicum URLs with correct licence tiers',
    () {
      final gallica = parseQuranManuscriptUri('https://gallica.bnf.fr/ark:/12148/btv1b8415207g');
      expect(gallica, isNotNull);
      expect(gallica!.provider, QuranManuscriptProvider.bnfGallica);
      expect(gallica.scopedId, 'gallica:btv1b8415207g');
      expect(
        gallica.manifestUrl.toString(),
        'https://gallica.bnf.fr/iiif/ark:/12148/btv1b8415207g/manifest.json',
      );
      expect(gallica.tier, CorpusTier.a);
      expect(gallica.storeSafe, isTrue);

      final qdl = parseQuranManuscriptUri(
        'https://www.qdl.qa/en/archive/81055/vdc_100023514755.0x000001',
      );
      expect(qdl, isNotNull);
      expect(qdl!.provider, QuranManuscriptProvider.qdlBl);
      expect(qdl.licenceId, 'LicenseRef-OGL-UK-3.0');
      expect(qdl.tier, CorpusTier.a);
      expect(qdl.storeSafe, isTrue);

      final cudl = parseQuranManuscriptUri('https://cudl.lib.cam.ac.uk/view/MS-ADD-01125');
      expect(cudl, isNotNull);
      expect(cudl!.provider, QuranManuscriptProvider.cudl);
      expect(cudl.manifestUrl.toString(), 'https://cudl.lib.cam.ac.uk/iiif/MS-ADD-01125');
      expect(cudl.tier, CorpusTier.b);
      expect(cudl.storeSafe, isFalse);

      final cc = parseQuranManuscriptUri('https://corpuscoranicum.de/en/manuscripts/150');
      expect(cc, isNotNull);
      expect(cc!.provider, QuranManuscriptProvider.corpusCoranicum);
      expect(cc.tier, CorpusTier.a);
      expect(cc.manifestUrl, isNull);
    },
  );

  test('store-build filter excludes Tier B CUDL manuscripts while keeping Tier A codices', () {
    final storeSafe = landmarkQuranCodicesFor(forStore: true);
    final openAll = landmarkQuranCodicesFor(forStore: false);
    expect(
      storeSafe.map((c) => c.id),
      containsAll(['bnf-arabe-328a', 'bl-or-2165', 'cc-sanaa-palimpsest']),
    );
    expect(storeSafe.map((c) => c.id), isNot(contains('cudl-ms-add-01125')));
    expect(openAll.map((c) => c.id), contains('cudl-ms-add-01125'));
  });
}
