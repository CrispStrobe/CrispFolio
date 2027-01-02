/// The column of Migne in which [column] of the work with [id] is printed.
///
/// In many works the files of clement315 count the columns wrongly, some by one page, which has two, some by dozens. The Latin
/// beside them shows it: the numbers below are those of the Latin columns whose words render the Greek ones. The heads of the
/// scanned pages have been compared, too: about 70 in 100 can be read and show the number that is given here, 1 in 100 that of
/// the files. Where a whole work is off by one column only, both the Latin and the scanned pages have shown it.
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
pg12.exegetica-in-psalmos 1506-1515:+2 1516-:+4
pg20.antiquorum-martyriorum-collectio +32
pg20.constantini-oratio-ad-sanctorum-coetum +32
pg20.de-laudibus-constantini +32
pg20.de-martyribus-palaestinae +32
pg20.epistola-ad-constantiam +32
pg20.historia-ecclesiastica-1 +32
pg20.historia-ecclesiastica-2 +32
pg20.historia-ecclesiastica-3 +32
pg20.historia-ecclesiastica-4 +32
pg20.historia-ecclesiastica-5 +32
pg20.historia-ecclesiastica-6 +32
pg20.historia-ecclesiastica-7 +32
pg20.historia-ecclesiastica-8 +32
pg20.historia-ecclesiastica-9 +32
pg20.historia-ecclesiastica-10 +32
pg20.vita-constantini-1 +32
pg20.vita-constantini-2 +32
pg20.vita-constantini-3 +32
pg20.vita-constantini-4 +32
pg21.praeparatio-evangelica-1 +12
pg21.praeparatio-evangelica-2 +12
pg21.praeparatio-evangelica-3 +12
pg21.praeparatio-evangelica-4 +12
pg21.praeparatio-evangelica-5 +12
pg21.praeparatio-evangelica-6 +12
pg21.praeparatio-evangelica-7 +12
pg21.praeparatio-evangelica-8 -655:+12 656-:+16
pg21.praeparatio-evangelica-9 +12
pg21.praeparatio-evangelica-10 +12
pg21.praeparatio-evangelica-11 -867:+12 868-:+16
pg21.praeparatio-evangelica-12 +16
pg21.praeparatio-evangelica-13 -1147:+16 1148-:+20
pg21.praeparatio-evangelica-14 +20
pg21.praeparatio-evangelica-15 +20
pg25.de-decretis -439:+8
pg47.adversus-oppugnatores-iii 387-:-2
pg49.de-diabolo-tentatore -272:+2
pg49.de-poenitentia 345-:+2
pg50.de-proditione-judae +1
pg50.de-s-basso +1
pg50.de-s-droside +1
pg50.de-s-phoca +1
pg50.de-ss-bernice-et-prosdoce +1
pg50.de-terrae-motu +1
pg50.in-maccabaeos-iii +2
pg50.in-martyres -663:+2
pg50.in-martyres-aegyptios +1
pg50.in-omnes-sanctos +1
pg50.in-petrum-et-eliam +1
pg50.in-quatriduanum-lazarum +1
pg50.in-s-barlaam +1
pg50.in-s-julianum +1
pg50.non-esse-ad-gratiam-concionandum +1
pg50.spuria-de-fato-i +1
pg50.spuria-de-fato-ii +1
pg50.spuria-de-fato-iii +1
pg50.spuria-de-fato-iv +1
pg50.spuria-de-fato-v-vi +1
pg50.spuria-de-precatione-i +1
pg50.spuria-de-precatione-ii +1
pg50.spuria-homilia-mellontos +1
pg50.spuria-in-abraham +1
pg50.spuria-in-annuntiationem +1
pg50.spuria-in-conceptionem-joannis +1
pg50.spuria-in-joannem-prodromum +1
pg50.spuria-in-theclam +1
pg50.spuria-in-theophania +1
pg50.spuria-in-triduanam-resurrectionem +1
pg50.spuria-in-venerabilem-crucem -818:+2 819-:+1
pg51.de-angusta-porta-et-oratione-dominica -2
pg51.de-decem-millium-talentorum-debitore -2
pg51.in-illud-pater-si-possibile-est -2
pg51.in-paralyticum-demissum-per-tectum -2
pg52.epistolae 679-:+2
pg52.epistolae-ad-innocentium 539-:+4
pg52.post-reditum-a-priore-exsilio +4
pg52.sermo-antequam-iret-in-exsilium +2
pg52.sermo-cum-iret-in-exsilium +2
pg56.de-prophetiarum-obscuritate 245-:-2
pg56.homilia-inc-pasa-praxis-agathe 303-:-22
pg56.interpretatio-in-isaiam -2
pg56.spuria-p492 517-:-2
pg59.spuria-p758 +2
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
pg62.hom-in-ephesios-19 133-:+2
pg62.hom-in-ephesios-20 -136:+2
pg63.hom-in-hebraeos-02 -1
pg63.hom-in-hebraeos-03 -1
pg63.hom-in-hebraeos-04 -1
pg63.hom-in-hebraeos-05 -1
pg63.hom-in-hebraeos-06 -1
pg63.hom-in-hebraeos-07 -1
pg63.hom-in-hebraeos-08 -1
pg63.hom-in-hebraeos-09-18 -1
pg63.hom-in-hebraeos-19 -3
pg63.hom-in-hebraeos-20 -3
pg63.hom-in-hebraeos-21-24 -3
pg63.hom-in-hebraeos-25-26 -3
pg63.hom-in-hebraeos-27 -3
pg63.hom-in-hebraeos-28 -3
pg63.hom-in-hebraeos-29 -3
pg63.hom-in-hebraeos-30 -3
pg63.hom-in-hebraeos-31 -3
pg63.hom-in-hebraeos-32 -3
pg63.hom-in-hebraeos-33 -3
pg63.hom-in-hebraeos-34 -3
pg63.homiliae-xi-01 +2
pg63.homiliae-xi-02 +2
pg63.homiliae-xi-03-04 +2
pg63.homiliae-xi-05 +2
pg63.homiliae-xi-06 +2
pg63.homiliae-xi-07 +2
pg63.homiliae-xi-08-11 +2
pg63.other-p455 +2
pg63.other-p463 -554:+2 555-:+6
pg63.other-p811 +6
pg64.appendix-homilia-01 +6
pg64.appendix-homilia-02 +6
pg64.appendix-homilia-03 +6
pg64.appendix-homilia-04 +6
pg64.appendix-homilia-05 +6
pg64.appendix-homilia-06 +6
pg64.appendix-homilia-07 +6
pg64.appendix-homilia-08 +6
pg64.appendix-homilia-09 +6
pg64.fragmenta-in-vetus-testamentum -648:+8 649-799:+12
pg64.homilia-supplementaria-47 +2
pg64.homiliae-supplementariae-01 +2
pg64.homiliae-supplementariae-02-03 +2
pg64.homiliae-supplementariae-04-06 +2
pg64.homiliae-supplementariae-07-08 +2
pg64.homiliae-supplementariae-09 +2
pg64.homiliae-supplementariae-10 +2
pg64.testimonia-veterum +38
pg67.socrates-he-1 109-119:+4 120-:+8
pg67.socrates-he-2 +8
pg67.socrates-he-3 -447:+8
pg67.socrates-he-6 -691:+4
pg67.sozomenus-he-2 -1007:-10
pg67.sozomenus-he-3 -1071:+10
pg67.sozomenus-he-4 1155-1160:+2 1161-:+6
pg67.sozomenus-he-5 1239-1244:+2 1245-:+4
pg67.sozomenus-he-6 1303-1314:+2 1315-1326:+8 1327-1338:+12 1339-1358:+14 1359-1378:+24 1379-:+26
pg67.sozomenus-he-7 1471-:+2
pg67.sozomenus-he-8 1527-:+2
pg68.de-adoratione-01 -183:-17
pg68.de-adoratione-08 580-:-2
pg68.de-adoratione-09 -2
pg68.de-adoratione-10 -2
pg68.de-adoratione-11 -2
pg68.de-adoratione-12 -2
pg68.de-adoratione-13 -2
pg68.de-adoratione-14 -915:-2
pg69.explanatio-in-psalmos -816:+4 827-900:+2 1003-1028:+2 1029-1106:+4 1107-:+8
pg69.glaphyra-in-deuteronomium +4
pg69.glaphyra-in-exodum-1 +4
pg69.glaphyra-in-exodum-2 +4
pg69.glaphyra-in-exodum-3 +4
pg69.glaphyra-in-genesim-6 338-:+2
pg69.glaphyra-in-genesim-7 -367:+2 368-:+4
pg69.glaphyra-in-leviticum +4
pg69.glaphyra-in-numeros +4
pg69.in-regum-libros +4
pg72.in-lucam 521-815:-2
pg76.adversus-nestorium-4 203-:-2
pg76.adversus-nestorium-5 -215:-2
pg76.apologeticus-ad-theodosium 459-:-2
pg76.contra-julianum-1 -2
pg76.contra-julianum-2 -603:-2
pg77.homiliae-paschales 500-608:+4
pg77.theodotus-expositio-symboli +6
pg79.de-octo-vitiis -14
pg79.epistolae-1 -11
pg79.epistolae-2 -11
pg79.epistolae-3 -512:-11
pg81.in-abdiam -13
pg81.in-aggaeum -13
pg81.in-amos -13
pg81.in-canticum -13
pg81.in-danielem -13
pg81.in-ezechielem -13
pg81.in-habacuc -13
pg81.in-isaiam -13
pg81.in-jeremiam -13
pg81.in-joel -13
pg81.in-jonam -13
pg81.in-malachiam -13
pg81.in-michaeam -13
pg81.in-nahum -13
pg81.in-osee -13
pg81.in-sophoniam -13
pg81.in-xii-prophetas-praefatio -13
pg81.in-zachariam -13
pg82.de-divina-caritate -1504:-2
pg82.historia-ecclesiastica -1207:-33
pg82.historia-religiosa 1382-:-2
pg82.in-1-corinthios -319:-29 320-:-33
pg82.in-1-thessalonicenses -33
pg82.in-1-timotheum -33
pg82.in-2-corinthios -33
pg82.in-2-thessalonicenses -33
pg82.in-2-timotheum -33
pg82.in-colossenses -33
pg82.in-ephesios -33
pg82.in-galatas -33
pg82.in-hebraeos -33
pg82.in-philemonem -33
pg82.in-philippenses -33
pg82.in-romanos -29
pg82.in-titum -33
pg83.de-providentia -621:-5 622-:-29
pg83.eranistes -228:-9 229-:-5
pg83.graecarum-affectionum-curatio -919:-29
pg83.haereticarum-fabularum-compendium -5
pg85.ammonius-fragmenta -1479:-20 1480-1484:-16 1485-:-28
pg85.antipater-homiliae -28
pg85.basilius-miracula-theclae -624:-29 625-:-49
pg85.basilius-orationes -157:-9 158-:-29
pg85.basilius-vita-theclae -29
pg85.eudocia-de-cypriano -16
pg85.euthalius-acta -49
pg85.euthalius-epistolae-catholicae -49
pg85.euthalius-epistolae-pauli -49
pg85.gelasius-historia-nicaeni 1253-:-20
pg85.gennadius -28
pg86-2.de-persica-captivitate +4
pg86-2.eulogius-alexandrinus +4
pg86-2.eustratius-vita-eutychii 2312-2356:+4 2357-2368:+6 2369-:+4
pg86-2.eutychius-de-paschate +4
pg86-2.evagrius-historia-ecclesiastica -2655:+4 2656-2671:+8 2672-:+4
pg86-2.jobius-monachus +4
pg86-2.modestus-hierosol +4
pg86-2.petrus-laodicenus +4
pg86-2.symeon-stylita-junior +4
pg86-2.zacharias-hierosol-epistola +4
pg87-1.in-1-regnorum -1100:+60
pg87-1.in-genesin -427:-13
pg87-1.in-proverbia 1409-:+60
pg88.agathias-historiae -1406:-47 1407-1415:-49 1416-1622:-51 1623-:-55
pg88.climacus-ad-pastorem -23
pg88.climacus-scala-paradisi -958:-7 959-:-23
pg88.constantinus-cp-laudatio-martyrum -7
pg88.cosmas-topographia -7
pg88.disputatio-photini-et-pauli -7
pg88.dorotheus-doctrinae -1718:-55 1719-1778:-67 1779-1874:-87 1875-:-99
pg88.gregorius-antiochenus -99
pg91.ambigua -1052:-4 1120-:-2
pg91.expositio-fidei-latinorum -4
pg91.loci-communes 813-1010:-2 1011-:-4
pg91.opuscula-theologica-et-polemica -11
pg92.chronicon-paschale 221-296:-20 297-339:-40 613-833:-20 834-914:-10
pg92.pisida-contra-severum -1684:-56 1685-:-76
pg93.hesychius-de-temperantia +6
pg93.hesychius-fragmenta-in-psalmos 1298-:+6
pg93.hesychius-in-xii-prophetas +6
pg93.hesychius-martyrium-longini +6
pg93.hesychius-quaestiones +6
pg93.hesychius-sermones +6
pg93.leontius-sermo-in-symeonem +6
pg93.leontius-vita-joannis-eleemosynarii +6
pg93.leontius-vita-symeonis-sali +6
pg93.olympiodorus-in-ecclesiasten -500:+2
pg93.olympiodorus-in-job +2
pg94.contra-jacobitas +6
pg94.de-recta-sententia +4
pg94.fons-scientiae-1-dialectica 566-634:+4 635-:+12
pg94.fons-scientiae-2-de-haeresibus +12
pg94.orationes-de-imaginibus 1239-1311:+6 1387-1391:+2 1392-:+4
pg94.vita-joannis +7
pg95.adversus-constantinum-cabalinum 315-:+2
pg95.de-corpore-et-sanguine -407:+2
pg95.de-his-qui-in-fide-dormierunt -2
pg95.in-romanos 468-540:+2
pg97.theodorus-abucara-opuscula 1500-1519:+4 1520-1538:+8 1539-1593:+6 1594-:+4
pg102.epistolae 613-627:+4 628-636:+2 725-756:+2
pg103.bibliotheca-cod-60-119 219-261:-2 262-284:+2 336-343:+4
pg111.anonymus-de-papis +1
pg111.basilius-neopatrensis-prologus-in-prophetas +1
pg111.gregorius-presbyter-oratio-in-patres-nicaenos +1
pg111.nicephorus-vita-andreae-sali +1
pg111.nicolaus-mysticus-epistolae +1
pg111.opus-ad-praepositum-sacri-montis +1
pg111.vita-lucae-junioris +1
pg112.de-cerimoniis-i 728-791:+4
pg113.de-thematibus -99:-3
pg114.vita-jan-13 559-:+2
pg114.vita-jan-15 +2
pg115.vita-aug-19 -4
pg115.vita-mar-12 -5
pg115.vita-mar-16-a -5
pg116.miracula-demetrii -1212:+4
pg116.passiones-demetrii 1195-:+2
pg116.vita-dec-13 -480:+4
pg117.leo-diaconus-historiae 773-:+4
pg117.menologium-basilii-i +1
pg117.menologium-basilii-ii -231:+1
pg118.oecumenius-in-i-corinthios -719:+2
pg118.oecumenius-in-philippenses 1289-1304:+10 1305-:+14
pg118.oecumenius-in-romanos 602-:+2
pg119.oecumenius-in-hebraeos 396-447:+4 448-:+8
pg119.oecumenius-in-i-petri -515:-4
pg119.oecumenius-in-jacobi -476:+8 508-:+4
pg119.oecumenius-in-titum +4
''';
