import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('normalizeShelfmark unifies common European manuscript and print reference forms', () {
    final bsbA = normalizeShelfmark('BSB Clm 13501');
    final bsbB = normalizeShelfmark('München, BSB, Clm. 13501');
    final bsbC = normalizeShelfmark('Munich, Clm 13501');
    expect(bsbA.kind, WitnessRefKind.manuscript);
    expect(bsbA.key, 'ms:bsb:clm:13501');
    expect(bsbB.key, bsbA.key);
    expect(bsbC.key, bsbA.key);

    final bnfA = normalizeShelfmark('BnF lat. 15880');
    final bnfB = normalizeShelfmark('Paris, BnF, MS lat. 15880');
    expect(bnfA.key, 'ms:bnf:lat:15880');
    expect(bnfB.key, bnfA.key);

    final onbA = normalizeShelfmark('ÖNB Cod. 4321');
    final onbB = normalizeShelfmark('Wien, ÖNB, Cod. 4321');
    expect(onbA.key, 'ms:onb:cod:4321');
    expect(onbB.key, onbA.key);

    final vatA = normalizeShelfmark('Vat. lat. 869');
    final vatB = normalizeShelfmark('BAV, Vat. lat. 869');
    expect(vatA.key, 'ms:bav:vatlat:869');
    expect(vatB.key, vatA.key);

    final printGw = normalizeShelfmark('GW 9073');
    final printGwColon = normalizeShelfmark('GW: 9073');
    expect(printGw.kind, WitnessRefKind.printReference);
    expect(printGw.key, 'print:gw:9073');
    expect(printGwColon.key, printGw.key);

    final pl = normalizeShelfmark('PL 188');
    expect(pl.kind, WitnessRefKind.printReference);
    expect(pl.key, 'print:pl:188');
  });

  test('reconcileWitnessRecords merges variants while preserving conflicting identifications', () {
    final reconciled = reconcileWitnessRecords([
      const WitnessClaim(
        authority: 'SCTA',
        reference: 'Paris, BnF, MS lat. 15880',
        workId: 'scotus-lectura-i',
        author: 'John Duns Scotus',
        folioRange: 'ff. 1r-84v',
        date: '14th c.',
        iiifManifest: 'https://gallica.bnf.fr/iiif/ark:/12148/btv1b1/manifest.json',
      ),
      const WitnessClaim(
        authority: 'DRCS',
        reference: 'BnF lat. 15880',
        workId: 'scotus-reportatio-i',
        author: 'Pseudo-Scotus',
        folioRange: 'ff. 1r-86r',
        date: '14th c.',
      ),
      const WitnessClaim(
        authority: 'GW',
        reference: 'GW 9073',
        workId: 'scotus-quodlibeta-1481',
        author: 'John Duns Scotus',
        date: '1481',
      ),
    ]);

    expect(reconciled, hasLength(2));

    final bnf = reconciled.singleWhere((w) => w.canonical.key == 'ms:bnf:lat:15880');
    expect(bnf.claims, hasLength(2));
    expect(bnf.referenceVariants, ['Paris, BnF, MS lat. 15880', 'BnF lat. 15880']);
    expect(bnf.manifests, ['https://gallica.bnf.fr/iiif/ark:/12148/btv1b1/manifest.json']);
    expect(bnf.hasConflicts, isTrue);
    expect(bnf.conflicts.map((c) => c.field), containsAll(['workId', 'author', 'folioRange']));
    expect(bnf.conflicts.map((c) => c.field), isNot(contains('date')));

    final workConflict = bnf.conflicts.singleWhere((c) => c.field == 'workId');
    expect(workConflict.valuesByAuthority, {
      'SCTA': 'scotus-lectura-i',
      'DRCS': 'scotus-reportatio-i',
    });

    final gw = reconciled.singleWhere((w) => w.canonical.key == 'print:gw:9073');
    expect(gw.hasConflicts, isFalse);
    expect(gw.canonical.kind, WitnessRefKind.printReference);
    expect(gw.toJson()['hasConflicts'], isFalse);
  });
}
