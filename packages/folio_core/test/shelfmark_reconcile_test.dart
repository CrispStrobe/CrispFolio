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

  test(
    'SCH-06: normalizes SCTA, DRCS, PiK, and Steinschneider repositories/fonds and reconciles JSON/TSV exports',
    () {
      // Steinschneider Hebrew & Judaeo-Arabic shelfmark variants.
      expect(
        normalizeShelfmark('Parma, Biblioteca Palatina, De Rossi 138').key,
        normalizeShelfmark('De Rossi 138').key,
      );
      expect(
        normalizeShelfmark('Oxford, Bodleian, Neubauer 1236').key,
        normalizeShelfmark('Bodl. Neubauer 1236').key,
      );
      expect(
        normalizeShelfmark('München, BSB, Cod. hebr. 95').key,
        normalizeShelfmark('BSB Chm 95').key,
      );
      expect(
        normalizeShelfmark('Paris, BnF, héb. 682').key,
        normalizeShelfmark('BnF hébreu 682').key,
      );
      expect(
        normalizeShelfmark('BAV, Vat. ebr. 335').key,
        normalizeShelfmark('Vatican, BAV, Vat. ebr. 335').key,
      );

      // PiK / SCTA / DRCS repositories.
      expect(
        normalizeShelfmark('Berlin, SBB-PK, Ms. germ. qu. 191').key,
        normalizeShelfmark('Staatsbibliothek zu Berlin, Ms. germ. qu. 191').key,
      );
      expect(
        normalizeShelfmark('Troyes, Médiathèque 661').key,
        normalizeShelfmark('BM Troyes 661').key,
      );
      expect(
        normalizeShelfmark('Assisi, Biblioteca Comunale 137').key,
        normalizeShelfmark('Assisi, BC 137').key,
      );

      final sctaJson = '''
[
  {
    "authority": "SCTA",
    "shelfmark": "Troyes, Médiathèque 661",
    "sctaId": "bonaventure-sent-i",
    "author": "Bonaventure",
    "folios": "ff. 1r-140v",
    "century": "13th c."
  },
  {
    "authority": "PiK",
    "shelfmark": "Berlin, SBB-PK, Ms. germ. qu. 191",
    "workId": "eckhart-predigten",
    "author": "Meister Eckhart",
    "folios": "ff. 10r-88v"
  }
]
''';
      final drcsAndSteinschneiderTsv = '''
authority\tshelfmark\twork_id\tauthor\tfolio_range\tdate
DRCS\tBM Troyes 661\tbonaventure-sent-i\tBonaventure\tff. 1r-142r\t13th c.
Steinschneider\tBSB Chm 95\tmaimonides-guide\tMoses Maimonides\tff. 1r-110v\t14th c.
Steinschneider-Rev\tMünchen, BSB, Cod. hebr. 95\tmaimonides-guide\tMoses Maimonides\tff. 1r-110v\t1343
''';

      final claims = [
        ...parseCatalogueWitnessJson(sctaJson),
        ...parseCatalogueWitnessTsv(drcsAndSteinschneiderTsv),
      ];
      final report = reconcileCatalogueExports(claims);
      expect(report.totalClaims, 5);
      expect(report.uniqueWitnessCount, 3);
      expect(report.conflictCount, 2); // Troyes folioRange + BSB Chm 95 date
      expect(report.claimsByAuthority, {
        'SCTA': 1,
        'PiK': 1,
        'DRCS': 1,
        'Steinschneider': 1,
        'Steinschneider-Rev': 1,
      });

      final troyes = report.witnesses.singleWhere((w) => w.canonical.repository == 'Troyes');
      expect(troyes.hasConflicts, isTrue);
      expect(troyes.conflicts.single.field, 'folioRange');
      expect(troyes.conflicts.single.valuesByAuthority, {
        'SCTA': 'ff. 1r-140v',
        'DRCS': 'ff. 1r-142r',
      });

      final chm = report.witnesses.singleWhere((w) => w.canonical.key == 'ms:bsb:codhebr:95');
      expect(chm.hasConflicts, isTrue);
      expect(chm.conflicts.single.field, 'date');
    },
  );

  test(
    'SCH-06: normalizes Süleymaniye, Escorial, Geniza CUL T-S, NLR Firkovich, Marciana, ESTC/CCCM and exports TSV',
    () {
      expect(
        normalizeShelfmark('Istanbul, Süleymaniye, Ayasofya 2457').key,
        normalizeShelfmark('Ayasofya 2457').key,
      );
      expect(
        normalizeShelfmark('Cambridge, University Library, T-S Ar. 43.1').key,
        normalizeShelfmark('CUL T-S Ar. 43.1').key,
      );
      expect(
        normalizeShelfmark('El Escorial, RBME, Der. 632').key,
        normalizeShelfmark('Escorial Derenbourg 632').key,
      );
      expect(
        normalizeShelfmark('Venezia, Biblioteca Marciana, Marc. gr. 200').key,
        normalizeShelfmark('Marc. gr. 200').key,
      );
      expect(
        normalizeShelfmark('St. Petersburg, NLR, EVR I 12').key,
        normalizeShelfmark('Firkovich I 12').key,
      );
      expect(
        normalizeShelfmark('St. Petersburg, NLR, EVR I 12').key,
        isNot(normalizeShelfmark('St. Petersburg, NLR, EVR II 12').key),
      );
      expect(normalizeShelfmark('Clm 13501').key, 'ms:bsb:clm:13501');
      expect(normalizeShelfmark('C 1234').key, 'print:c:1234');
      expect(normalizeShelfmark('ESTC S111234').kind, WitnessRefKind.printReference);
      expect(normalizeShelfmark('CCCM 231').key, 'print:cccm:231');

      final report = reconcileCatalogueExports(const [
        WitnessClaim(
          authority: 'DARE',
          reference: 'Istanbul, Süleymaniye, Ayasofya 2457',
          workId: 'work:ibn-rushd/tahafut-al-tahafut',
          date: '13th c.',
        ),
        WitnessClaim(
          authority: 'OpenITI',
          reference: 'Ayasofya 2457',
          workId: 'work:ibn-rushd/tahafut-al-tahafut',
          date: '1289',
        ),
      ]);
      final tsv = exportReconciliationTsv(report);
      expect(tsv, startsWith('canonical_key\tkind\trepository\t'));
      expect(tsv, contains('ms:suleymaniye:ayasofya:2457'));
      expect(tsv, contains('\tyes\t'));
      expect(tsv, contains('date: DARE=13th c. vs OpenITI=1289'));

      final summary = summarizeReconciliation(report);
      expect(summary.totalClaims, 2);
      expect(summary.uniqueWitnesses, 1);
      expect(summary.reconciledMultiAuthorityWitnesses, 1);
      expect(summary.conflictingWitnesses, 1);
      expect(summary.totalConflicts, 1);
      expect(summary.repositories['Süleymaniye'], 1);

      final md = exportReconciliationMarkdown(report, conflictsOnly: true);
      expect(md, contains('# Shelfmark Reconciliation Report'));
      expect(md, contains('| `ms:suleymaniye:ayasofya:2457` |'));
      expect(md, contains('date: DARE=13th c. vs OpenITI=1289'));
    },
  );

  test(
    'SCH-06: normalizes Austrian manuscripta.at abbeys, Swiss e-codices, KBR/BAV/Bodl fonds, and EDIT16/SC/GCS/OCT series',
    () {
      expect(
        normalizeShelfmark('Klosterneuburg, Stiftsbibliothek, CCl 291').key,
        normalizeShelfmark('CCl 291').key,
      );
      expect(normalizeShelfmark('CCl 291').key, 'ms:klosterneuburg:ccl:291');
      expect(
        normalizeShelfmark('Melk, Stiftsbibliothek, Cod. 59').key,
        normalizeShelfmark('StiB Melk Cod. 59').key,
      );
      expect(normalizeShelfmark('Admont, Stiftsbibliothek, Cod. 367').key, 'ms:admont:cod:367');
      expect(
        normalizeShelfmark('Kremsmünster, Stiftsbibliothek, CC 14').repository,
        'Kremsmünster',
      );
      expect(
        normalizeShelfmark('Graz, Universitätsbibliothek, Ms. 756').key,
        normalizeShelfmark('UB Graz Ms. 756').key,
      );
      expect(
        normalizeShelfmark('Einsiedeln, Stiftsbibliothek, Cod. 121').key,
        'ms:einsiedeln:cod:121',
      );
      expect(normalizeShelfmark('Bruxelles, KBR, Ms. 9242').repository, 'KBR');
      expect(normalizeShelfmark('Vat. gr. 1209').key, 'ms:bav:vatgr:1209');
      expect(normalizeShelfmark('Pal. lat. 834').key, 'ms:bav:pallat:834');
      expect(normalizeShelfmark('Laud Misc. 636').key, 'ms:bodl:laud:636');
      expect(normalizeShelfmark('EDIT16 CNCE 12345').kind, WitnessRefKind.printReference);
      expect(normalizeShelfmark('SC 293').key, 'print:sc:293');
      expect(normalizeShelfmark('GCS 22').key, 'print:gcs:22');
      expect(normalizeShelfmark('OCT 1965').key, 'print:oct:1965');
      expect(
        normalizeShelfmark('Bernkastel-Kues, St.-Nikolaus-Hospital, Cod. Cus. 21').key,
        normalizeShelfmark('Cod. Cus. 21').key,
      );
      expect(normalizeShelfmark('Cod. Cus. 21').key, 'ms:kues:codcus:21');
      expect(
        normalizeShelfmark('Wolfenbüttel, Herzog August Bibliothek, Cod. Guelf. 331 Helmst.').key,
        normalizeShelfmark('HAB Cod. Guelf. 331 Helmst.').key,
      );
      expect(
        normalizeShelfmark('Erfurt, Universitätsbibliothek, Dep. Erf. CA 2° 181').key,
        normalizeShelfmark('Amplon. 2° 181').key,
      );
      expect(
        normalizeShelfmark(
          'Stuttgart, Württembergische Landesbibliothek, Cod. theol. 2° 283',
        ).repository,
        'WLB',
      );
      expect(
        normalizeShelfmark('Köln, Historisches Archiv der Stadt Köln, Best. 7004').repository,
        'HAStK',
      );
      expect(
        normalizeShelfmark('Firenze, Biblioteca Medicea Laurenziana, Plut. 85.9').key,
        normalizeShelfmark('Plut. 85.9').key,
      );
      expect(normalizeShelfmark('Plut. 85.9').key, 'ms:bml:plut:85.9');
      expect(normalizeShelfmark('Florence, BNCF, Conv. Soppr. J.IV.29').repository, 'BNCF');
      expect(
        normalizeShelfmark('Milano, Biblioteca Ambrosiana, Ambr. A 122 sup.').key,
        normalizeShelfmark('Ambros. A 122 sup.').key,
      );
      expect(normalizeShelfmark('Praha, Národní knihovna, IV.H.6').repository, 'Prague');
      expect(normalizeShelfmark('Kraków, Biblioteka Jagiellońska, Ms. 748').repository, 'BJ');
      expect(
        normalizeShelfmark('Madrid, Biblioteca Nacional de España, Ms. 4291').repository,
        'BNE',
      );
      expect(
        normalizeShelfmark('Utrecht, Universiteitsbibliotheek Utrecht, Ms. 32').repository,
        'UB Utrecht',
      );
      expect(normalizeShelfmark('BPL 144').key, 'ms:leiden:bpl:144');
    },
  );
}
