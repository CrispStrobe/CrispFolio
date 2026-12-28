/// The column of Migne in which [column] of the work with [id] is printed.
///
/// In some works the files of clement315 count the columns wrongly, mostly by one page, which has two. The Latin beside them shows
/// it: its words stand beside the Greek ones that they render only if the numbers are moved. For the works below, the heads of
/// the scanned pages have been compared, too, and show the number that is given here.
int printedColumn(String id, int column) {
  for (final (from, to, off) in _corrections[id] ?? const <(int, int, int)>[]) {
    if (column >= from && column <= to) return column + off;
  }
  return column;
}

final _corrections = {
  for (final line in _wrong.trim().split('\n'))
    if (line.split(' ') case [final id, ...final parts])
      id: [
        for (final p in parts)
          if (_part.firstMatch(p) case final m?)
            (int.tryParse(m[1] ?? '') ?? 0, int.tryParse(m[2] ?? '') ?? 9999, int.parse(m[3]!)),
      ],
};
final _part = RegExp(r'^(?:(\d*)-(\d*):)?([+-]\d+)$');

/// The works, and how much has to be added to their columns: all of them, or those from one up to another as the files
/// count them.
const _wrong = '''
pg7.adversus-haereses-iii -2
pg12.exegetica-in-psalmos 1506-1514:+2 1516-:+4
pg47.adversus-oppugnatores-iii 389-:-2
pg49.de-diabolo-tentatore +2
pg51.de-angusta-porta-et-oratione-dominica -2
pg51.de-decem-millium-talentorum-debitore -2
pg51.in-illud-pater-si-possibile-est -2
pg51.in-paralyticum-demissum-per-tectum -2
pg52.epistolae 681-:+2
pg56.interpretatio-in-isaiam -2
pg60.hom-in-acta-01 -2
pg60.hom-in-acta-02 -2
pg60.hom-in-acta-03 -2
pg60.hom-in-acta-04 -2
pg60.hom-in-acta-05 -2
pg60.hom-in-acta-06 -2
pg60.hom-in-acta-07 -2
pg60.hom-in-acta-08 -2
pg60.hom-in-acta-09 -2
pg60.hom-in-acta-10 -2
pg60.hom-in-acta-11 -2
pg60.hom-in-acta-12 -2
pg60.hom-in-acta-13 -2
pg60.hom-in-acta-14 -2
pg60.hom-in-acta-15 -2
pg60.hom-in-acta-16 -2
pg60.hom-in-acta-17 -2
pg60.hom-in-acta-18 -2
pg60.hom-in-acta-19 -2
pg60.hom-in-acta-20 -2
pg60.hom-in-acta-21 -2
pg60.hom-in-acta-22 -2
pg60.hom-in-acta-23 -2
pg60.hom-in-acta-24 -2
pg60.hom-in-acta-25 -2
pg60.hom-in-acta-26 -2
pg60.hom-in-acta-27 -2
pg60.hom-in-acta-28 -2
pg60.hom-in-acta-29-33 -2
pg60.hom-in-acta-34 -2
pg60.hom-in-acta-35 -2
pg60.hom-in-acta-36 -2
pg60.hom-in-acta-37 -2
pg60.hom-in-acta-38 -2
pg60.hom-in-acta-39 -2
pg60.hom-in-acta-40 -2
pg60.hom-in-acta-41 -2
pg60.hom-in-acta-42-43 -2
pg60.hom-in-acta-44 -2
pg60.hom-in-acta-45-48 -2
pg60.hom-in-acta-49 -2
pg60.hom-in-acta-50 -2
pg60.hom-in-acta-51 -2
pg60.hom-in-acta-52 -2
pg60.hom-in-acta-53 -2
pg60.hom-in-acta-54 -2
pg60.hom-in-acta-55 -2
pg60.hom-in-romanos-21 -2
pg60.hom-in-romanos-22-24 -2
pg60.hom-in-romanos-25 -2
pg60.hom-in-romanos-26 -2
pg60.hom-in-romanos-27 -2
pg60.hom-in-romanos-28-30 -2
pg60.hom-in-romanos-31 -2
pg60.hom-in-romanos-32 -2
pg60.spuria-sermo-dominica-tyrophagi -2
pg64.fragmenta-in-vetus-testamentum -768:+4
pg67.socrates-he-6 -684:+4
pg67.sozomenus-he-4 1155-1159:+2
pg67.sozomenus-he-5 1248-:+4
pg67.sozomenus-he-6 1303-:+2
pg67.sozomenus-he-7 1474-:+2
pg67.sozomenus-he-8 1527-:+2
pg68.de-adoratione-08 582-:-2
pg68.de-adoratione-09 -2
pg68.de-adoratione-10 -2
pg68.de-adoratione-11 -2
pg68.de-adoratione-12 -2
pg68.de-adoratione-13 -2
pg68.de-adoratione-14 -915:-2
pg69.explanatio-in-psalmos -812:+4 827-898:+2 1003-1027:+2 1032-:+4
pg69.glaphyra-in-deuteronomium +4
pg69.glaphyra-in-exodum-1 +4
pg69.glaphyra-in-exodum-2 +4
pg69.glaphyra-in-exodum-3 +4
pg69.glaphyra-in-genesim-7 -366:+2 368-:+4
pg69.glaphyra-in-leviticum +4
pg69.glaphyra-in-numeros +4
pg69.in-regum-libros +4
pg72.in-lucam 526-814:-2
pg76.adversus-nestorium-5 -215:-2
pg76.apologeticus-ad-theodosium -2
pg76.contra-julianum-1 -2
pg76.contra-julianum-2 -599:-2
pg77.homiliae-paschales 500-604:+4
pg102.epistolae 630-634:+2 731-746:+2
pg103.bibliotheca-cod-60-119 219-259:-2 262-282:+2
pg114.vita-jan-13 +2
pg114.vita-jan-15 +2
pg116.passiones-demetrii 1195-:+2
pg116.vita-dec-13 -476:+4
pg117.leo-diaconus-historiae 812-:+4
pg118.oecumenius-in-i-corinthios -715:+2
pg118.oecumenius-in-philippenses 1279-:+2
pg118.oecumenius-in-romanos 602-:+2
pg119.oecumenius-in-hebraeos 396-:+4
pg119.oecumenius-in-titum +4
''';
