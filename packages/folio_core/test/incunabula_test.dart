import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  group('MED-03 bibliographic catalogue link-outs', () {
    test('normalises and builds GW, ISTC, VD16, VD17, VD18, BSB-Ink, and USTC URLs', () {
      expect(
        gwLinkOut('m32587').toString(),
        'https://www.gesamtkatalogderwiegendrucke.de/docs/M32587.htm',
      );
      expect(
        gwLinkOut('9123').toString(),
        'https://www.gesamtkatalogderwiegendrucke.de/docs/GW09123.htm',
      );
      expect(istcLinkOut('IP00496000').toString(), 'https://data.cerl.org/istc/ip00496000');
      expect(vd16LinkOut('VD16 n 1549').toString(), 'https://gateway-bayern.de/VD16%20N%201549');
      expect(
        vd17LinkOut('23:234567x').toString(),
        'https://kxp.k10plus.de/DB=1.28/CMD?ACT=SRCHA&IKT=8079&TRM=%2723%3A234567X%27',
      );
      expect(
        vd18LinkOut('10234567').toString(),
        'https://kxp.k10plus.de/DB=1.65/CMD?ACT=SRCHA&IKT=8079&TRM=%27VD18+10234567%27',
      );
      expect(
        bsbInkLinkOut('p-387').toString(),
        'https://inkunabeln.digitale-sammlungen.de/Ausgabe/P-387.html',
      );
      expect(ustcLinkOut('747892').toString(), 'https://www.ustc.ac.uk/editions/747892');

      expect(() => gwLinkOut('bad'), throwsFormatException);
      expect(() => istcLinkOut('12345'), throwsFormatException);
      expect(() => vd16LinkOut('12345'), throwsFormatException);
      expect(() => bsbInkLinkOut('387'), throwsFormatException);
    });
  });

  group('MED-03 EditionCrosswalk: same edition in two copies', () {
    test('tracks one incunable edition across two distinct holdings with independent rights', () {
      final cw = EditionCrosswalk();
      final lombard1500 = EditionRecord(
        editionId: 'ed:lombard-sent-1500-basel-kesler',
        workId: 'work:peter-lombard-sententiae',
        title: 'Sententiarum libri quattuor',
        author: 'Peter Lombard',
        printer: 'Nikolaus Keßler',
        place: 'Basel',
        imprint: const ImprintRange(yearFrom: 1500, yearTo: 1500),
        extent: '2°',
        catalogueIds: {
          BibliographicCatalogue.gw: 'M32587',
          BibliographicCatalogue.istc: 'ip00496000',
          BibliographicCatalogue.bsbInk: 'P-387',
        },
        provenanceSources: ['Colophon inspection', 'BSB CC0 metadata bsb00038569'],
      );
      cw.addEdition(lombard1500);

      // Copy 1: Munich BSB holding, explicitly PDM images (`green`), complete.
      cw.addCopy(
        PhysicalCopyRecord(
          copyId: 'copy:bsb-bsb00038569',
          editionId: lombard1500.editionId,
          repository: 'Bayerische Staatsbibliothek München',
          shelfmark: '2 Inc.c.a. 3880',
          digitalSourceId: 'bsb:bsb00038569',
          manifestUrl:
              'https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00038569/manifest',
          recordUrl: 'https://www.digitale-sammlungen.de/de/details/bsb00038569',
          foliation: '289 scans',
          handwrittenAdditions: ['16th-century rubrication and occasional marginal glosses'],
          imageRightsStatus: RightsStatus.green,
        ),
      );

      // Copy 2: Second holding of the SAME edition, missing leaves, amber rights.
      cw.addCopy(
        PhysicalCopyRecord(
          copyId: 'copy:sbb-inc-example',
          editionId: lombard1500.editionId,
          repository: 'Staatsbibliothek zu Berlin',
          shelfmark: 'Inc. 1500-example',
          foliation: '285 leaves (imperfect)',
          missingLeaves: ['a1', 'z8'],
          handwrittenAdditions: ['Early owner note on pastedown'],
          provenance: 'Former monastic library binding',
          imageRightsStatus: RightsStatus.amber,
        ),
      );

      // Lookup by GW / ISTC / BSB-Ink resolves to the single shared edition.
      expect(
        cw.findByCatalogueId(BibliographicCatalogue.gw, 'm32587')?.editionId,
        lombard1500.editionId,
      );
      expect(
        cw.findByCatalogueId(BibliographicCatalogue.istc, 'IP00496000')?.editionId,
        lombard1500.editionId,
      );
      expect(
        lombard1500.linkOuts[BibliographicCatalogue.gw].toString(),
        contains('/docs/M32587.htm'),
      );

      // Both copies belong to one edition, but only Copy 1 is rights-cleared.
      expect(cw.copiesOf(lombard1500.editionId), hasLength(2));
      expect(cw.clearedCopiesOf(lombard1500.editionId).map((c) => c.copyId), [
        'copy:bsb-bsb00038569',
      ]);

      // Counts never conflate 2 copies with 2 editions or 2 works.
      expect(cw.counts, (
        workCount: 1,
        editionCount: 1,
        copyCount: 2,
        digitisedCopyCount: 1,
        clearedCopyCount: 1,
      ));

      // Rejects conflicting edition ID reusing the same GW/ISTC ID, unknown edition, or duplicate copy.
      expect(
        () => cw.addEdition(
          EditionRecord(
            editionId: 'ed:conflicting',
            workId: 'work:other',
            title: 'Other',
            author: 'Other',
            catalogueIds: {BibliographicCatalogue.gw: 'M32587'},
          ),
        ),
        throwsFormatException,
      );
      expect(
        () => cw.addCopy(
          PhysicalCopyRecord(
            copyId: 'copy:orphan',
            editionId: 'ed:does-not-exist',
            repository: 'Test',
            shelfmark: 'Ms 1',
          ),
        ),
        throwsFormatException,
      );

      // JSON round-trip preserves editions, copies, missing leaves, and rights.
      final decoded = EditionCrosswalk.fromJson(
        jsonDecode(jsonEncode(cw.toJson())) as Map<String, Object?>,
      );
      expect(decoded.counts, cw.counts);
      expect(decoded.copiesOf(lombard1500.editionId)[1].missingLeaves, ['a1', 'z8']);
    });
  });
}
