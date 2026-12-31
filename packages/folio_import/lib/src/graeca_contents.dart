import 'package:folio_core/folio_core.dart';

/// The works that the volumes of the Patrologia Graeca hold, by the ids of those volumes, to find the Latin of a
/// work beside its Greek. [listed] are the texts that are parts of a volume by their editions, `PG 86, 2415–2886`;
/// for the volumes that only exist as a whole it is told here.
Map<String, List<WorkWithin>> worksInGraeca(Iterable<({String id, String? edition})> listed) {
  final out = <String, List<(int column, WorkWithin)>>{};
  void add(String volume, int column, WorkWithin work) =>
      (out['migne-graeca.$volume'] ??= []).add((column, work));

  for (final text in listed) {
    if (!text.id.startsWith('pg')) continue;
    // `pg86-1.leontius-…` is in the first part of the volume, and `PG 86, 1185–1268` stands in both.
    final volume = _volume.firstMatch(text.id)?[1]?.replaceFirst('-', '.');
    final column = int.tryParse(_column.firstMatch(text.edition ?? '')?[1] ?? '');
    if (volume == null || column == null) continue;
    final place = 'PG ${volume.split('.').first}, $column';
    // Its Greek is there by itself.
    add(
      '$volume.la',
      column,
      WorkWithin(work: text.id, place: place, language: 'grc', translator: _translatorOf(text.id)),
    );
  }
  for (final MapEntry(key: volume, value: lines) in _contents.entries) {
    for (final line in lines.trim().split('\n')) {
      final [column, author, title, ...rest] = line.split(' | ');
      final work = WorkWithin(
        author: author,
        title: title,
        place: 'PG ${'$volume'.split('.').first}, $column',
        translator: rest.firstOrNull,
        language: 'grc',
      );
      for (final language in const ['', '.grc']) {
        add('$volume$language', int.parse(column), work);
      }
    }
  }
  return {
    for (final MapEntry(:key, :value) in out.entries)
      key: [for (final (_, work) in value..sort((a, b) => a.$1.compareTo(b.$1))) work],
  };
}

final _volume = RegExp(r'^pg(\d+(?:-\d)?)\.');
final _column = RegExp(r'^PG \d+(?:\.\d)?, (\d+)');

/// The main works of the volumes: the column, the author, the title, and who translated it where the volume says so.
/// The titles are those of Migne, the authors are spelled as in the other collections, and the translators, whom Migne
/// calls `Franciscus Turrianus` or `Petrus Possinus`, as in their own languages. A volume is a number, or with its part
/// a text.
const _contents = <Object, String>{
  10: '''
51 | Julius Africanus | Epistolae et Chronographia
583 | Hippolytus | Fragmenta in Vetus et Novum Testamentum
787 | Hippolytus | Demonstratio adversus Judaeos | Francisco Torres
803 | Hippolytus | Contra haeresin Noeti | Francisco Torres
829 | Hippolytus | Contra Beronem et Heliconem | Anastasius Bibliothecarius
983 | Gregorius Thaumaturgus | Expositio fidei | Rufinus of Aquileia
987 | Gregorius Thaumaturgus | Metaphrasis in Ecclesiasten Salomonis | Jacques de Billy
1019 | Gregorius Thaumaturgus | Epistola canonica
1049 | Gregorius Thaumaturgus | In Origenem oratio panegyrica | Jacques Sirmond
1237 | Dionysius Alexandrinus | Fragmenta et epistolae''',
  15: '''
143 | Origen | Hexapla''',
  16: '''
11 | Origen | Hexapla''',
  '16.2': '''
1279 | Origen | Hexapla''',
  '16.3': '''
2400 | Origen | Hexapla
3009 | Hippolytus | Refutatio Omnium Haeresium (= Philosophumena)''',
  18: '''
27 | Methodius | Symposium Sive Convivium Decem Virginum
239 | Methodius | De Libero Arbitrio
265 | Methodius | De Resurrectione
331 | Methodius | De Creatis
347 | Methodius | Sermo De Simeone Et Anna [Sp.]
411 | Alexander of Lycopolis | De placitis Manichaeorum
451 | Peter of Alexandria | Acta sincera | Anastasius Bibliothecarius
467 | Peter of Alexandria | Epistola canonica
547 | Alexander of Alexandria | Epistolae de Ariana haeresi
613 | Eustathius of Antioch | De engastrimytho contra Origenem | Leo Allatius
703 | Eustathius of Antioch | Commentarius in Hexaemeron
1069 | Titus of Bostra | Adversus Manichaeos | Francisco Torres
1301 | Marcellus of Ankara | Fragmenta
1307 | Theodore of Heraclea | Fragmenta in Isaiam''',
  19: '''
101 | Eusebius of Caesarea | Chronica
599 | Samuel Aniensis | Summarium temporum | Hovhannes Zohrabian, Angelo Mai
1001 | Hipparchus | In Arati et Eudoxi phaenomena commentariorum libri iii | Denis Pétau
1168 | Theodorus Gaza | De mensibus | Jean Perrelle
1217 | Maximus Confessor | Computus ecclesiasticus | Denis Pétau''',
  23: '''
66 | Eusebius of Caesarea | Commentaria in Psalmos''',
  24: '''
89 | Eusebius of Caesarea | Commentaria in Hesaiam
529 | Eusebius of Caesarea | Commentarii in Lucam
609 | Eusebius of Caesarea | De Theophania
693 | Eusebius of Caesarea | De solemnitate paschali
707 | Eusebius of Caesarea | Contra Marcellum
825 | Eusebius of Caesarea | De Ecclesiastica Theologia
1047 | Eusebius of Caesarea | Opuscula XIV''',
  34: '''
229 | Macarius of Egypt | Apophthegmata
405 | Macarius of Egypt | Epistolae
449 | Macarius of Egypt | Homiliae spirituales | Jean Pic
821 | Macarius of Egypt | Opuscula ascetica | Pierre Poussines
991 | Palladius of Helenopolis | Historia Lausiaca | Gentien Hervet''',
  39: '''
35 | Amphilochius of Iconium | Orationes et homiliae
269 | Didymus the Blind | De Trinitate
1033 | Didymus the Blind | De Spiritu Sancto | Jerome
1085 | Didymus the Blind | Contra Manichaeos | François Combefis
1155 | Didymus the Blind | Expositio in Psalmos
1621 | Didymus the Blind | Fragmenta in Proverbia
1645 | Didymus the Blind | Fragmenta in Joannem
1653 | Didymus the Blind | Fragmenta in Acta Apostolorum
1679 | Didymus the Blind | Fragmenta in Epistolam II ad Corinthios
1749 | Didymus the Blind | Enarratio in Epistolas Catholicas''',
  40: '''
27 | Philo of Carpasia | Enarratio in Canticum canticorum
163 | Asterius of Amasea | Homiliae
503 | Nemesius of Emesa | De natura hominis | Nicasius Ellebodius
869 | Horsiesius | Doctrina de institutione monachorum
899 | Serapion of Thmuis | Adversus Manichaeos | Francisco Torres
945 | Pachomius | Regula | Jerome
977 | Antony the Great | Epistolae VII | Valerius de Sarasio
999 | Antony the Great | Epistolae XX | Abraham Ecchellensis
1065 | Antony the Great | Regula et documenta | Abraham Ecchellensis
1105 | Isaiah of Scetis | Orationes XXIX | Pietro Francesco Zini
1219 | Evagrius Ponticus | Capita practica''',
  65: '''
15 | Severian of Gabala | Orationes
33 | Theophilus of Alexandria | Edicta et canones
53 | Theophilus of Alexandria | Epistolae paschales | Jerome
75 | Apophthegmata Patrum | Apophthegmata Patrum
441 | Historia monachorum | Historia monachorum in Aegypto
459 | Philostorgius | Historia ecclesiastica | Henri de Valois
679 | Proclus of Constantinople | Orationes
851 | Proclus of Constantinople | Epistolae
905 | Mark the Hermit | Opuscula
1167 | Diadochus of Photice | Capita centum de perfectione spirituali''',
  66: '''
123 | Theodore of Mopsuestia | Commentarius in XII prophetas
633 | Theodore of Mopsuestia | Fragmenta in Vetus Testamentum
701 | Theodore of Mopsuestia | Fragmenta in Novum Testamentum
969 | Theodore of Mopsuestia | Fragmenta dogmatica
1053 | Synesius of Cyrene | De regno | Denis Pétau
1111 | Synesius of Cyrene | Dion | Denis Pétau
1167 | Synesius of Cyrene | Calvitii encomium | Denis Pétau
1209 | Synesius of Cyrene | De providentia | Denis Pétau
1281 | Synesius of Cyrene | De insomniis | Denis Pétau
1321 | Synesius of Cyrene | Epistolae | Denis Pétau
1561 | Synesius of Cyrene | Homiliae et catastases | Denis Pétau
1587 | Synesius of Cyrene | Hymni | Denis Pétau
1617 | Arsenius the Great | Doctrina et exhortatio''',
  105: '''
15 | Nicetas David | Orationes
487 | Nicetas David | Vita S. Ignatii
587 | Nicetas Byzantinus | Capita syllogistica et refutationes
849 | Theognostus Monachus | Encomium in omnes sanctos et libellus ad Nicolaum papam
925 | Joseph the Hymnographer | Mariale''',
  106: '''
15 | Josephus Christianus | Libellus memorialis
181 | Nicephorus philosophus | Vita S. Antonii Cauleae
207 | Andreas of Caesarea | Commentarius in Apocalypsin | Theodor Peltanus
493 | Arethas | Commentarius in Apocalypsin
811 | Joannes Geometra | Sermo in annuntiationem
853 | Joannes Geometra | Hymni in Deiparam
1005 | Cosmas Vestitor | Oratio in SS. Joachimum et Annam''',
  107: '''
3 | Leo VI the Wise | Orationes | François Combefis and others
669 | Leo VI the Wise | Tactica
1129 | Leo VI the Wise | Oracula''',
  108: '''
63 | Theophanes Confessor | Chronographia | Jacques Goar
1037 | Leo Grammaticus | Chronographia
1187 | Anastasius Bibliothecarius | Historia ecclesiastica | Anastasius Bibliothecarius''',
  109: '''
15 | Theophanes Continuatus | Chronographia | François Combefis
525 | Joannes Cameniata | De excidio Thessalonicensi | François Combefis
639 | Demetrius Cydones | Monodia occisorum Thessalonicae | François Combefis
663 | Symeon Magister | Annales | François Combefis
823 | Georgius Monachus | Vitae recentiorum imperatorum | François Combefis
991 | Josephus Genesius | De rebus Constantinopolitanis''',
  110: '''
41 | Georgius Monachus | Chronicon''',
  121: '''
23 | Georgius Cedrenus | Compendium historiarum | Wilhelm Xylander''',
  122: '''
11 | Georgius Cedrenus | Compendium historiarum | Wilhelm Xylander
367 | Joannes Scylitzes | Breviarium historicum
537 | Michael Psellus | Expositio in Canticum canticorum
687 | Michael Psellus | De omnifaria doctrina
819 | Michael Psellus | De operatione daemonum | Pierre Morel
925 | Michael Psellus | Synopsis legum
1077 | Michael Psellus | In psychogoniam Platonicam
1115 | Michael Psellus | In oracula Chaldaica
1161 | Michael Psellus | Epistolae
1187 | Michael Psellus | De antiquitatibus Constantinopolitanis''',
  123: '''
139 | Theophylactus | Enarratio in Evangelium Matthaei | Johannes Oecolampadius, Philippus Montanus
487 | Theophylactus | Enarratio in Evangelium Marci | Johannes Oecolampadius, Philippus Montanus
686 | Theophylactus | Enarratio in Evangelium Lucae | Johannes Oecolampadius, Philippus Montanus
1127 | Theophylactus | Enarratio in Evangelium Joannis | Johannes Oecolampadius, Philippus Montanus''',
  124: '''
11 | Theophylactus | Enarratio in Evangelium Joannis | Johannes Oecolampadius, Philippus Montanus
335 | Theophylactus | Expositio in Epistolas S. Pauli''',
  125: '''
11 | Theophylactus | Expositio in Epistolas S. Pauli
495 | Theophylactus | Expositio in Acta Apostolorum | Laurentius Sifanus
1133 | Theophylactus | Expositio in Epistolas Catholicas''',
  126: '''
69 | Theophylactus | Expositio in Epistolas Catholicas
105 | Theophylactus | Oratio in adorationem crucis | Jakob Gretser
129 | Theophylactus | Oratio in praesentationem Deiparae | Bonifacio Finetti
151 | Theophylactus | Martyrium SS. XV martyrum | Bonifacio Finetti
221 | Theophylactus | De iis quorum Latini incusantur
253 | Theophylactus | Institutio regia
307 | Theophylactus | Epistolae | Bonifacio Finetti and others
563 | Theophylactus | Expositio in prophetas minores | Johannes Lonicer and others
1193 | Theophylactus | Vita S. Clementis Bulgarorum archiepiscopi''',
  127: '''
39 | Nicephorus Bryennius | Commentarii | Pierre Poussines
219 | Constantinus Manasses | Compendium chronicum | Johannes Leunclavius
475 | Lucas of Grottaferrata | Vita S. Bartholomaei junioris
513 | Nicon | Fragmenta
543 | Nicetas Serronius | Commentarii in orationes S. Gregorii
561 | Jacobus Monachus | Orationes in Deiparam
709 | Philippus Solitarius | Dioptra | Jakob Pontanus
911 | Petrus Chrysolanus | Oratio de Spiritu Sancto | Federico Mezio
992 | Irene Ducaena | Typicum
1129 | Elias Ecdicus | Anthologium gnomicum''',
  128: '''
41 | Euthymius Zigabenus | Commentarius in Psalterium | Filippo Sauli''',
  129: '''
107 | Euthymius Zigabenus | Commentarius in quatuor Evangelia | Johannes Hentenius''',
  130: '''
33 | Euthymius Zigabenus | Panoplia dogmatica | Pietro Francesco Zini''',
  131: '''
19 | Euthymius Zigabenus | Disputatio de fide cum philosopho Saraceno
40 | Euthymius Zigabenus | Confutatio Massalianorum
79 | Anna Comnena | Alexias | Pierre Poussines
1243 | Euthymius Zigabenus | In adorationem zonae Deiparae''',
  132: '''
135 | Theophanes Cerameus | Homiliae | Francesco Scorso
1086 | Nilus Doxapatrius | Notitia patriarchatuum
1117 | Joannes Antiochenus | De disciplina monastica
1156 | Isaac Armenus | Orationes adversus Armenios''',
  133: '''
64 | Alexius Aristenus | Synopsis canonum
119 | Theorianus | Disputationes cum Armeniorum catholico | Johannes Leunclavius and others
309 | Joannes Cinnamus | Historiae | Cornelius Tollius
797 | Andronicus Comnenus | Dialogus contra Judaeos
928 | Joannes Phocas | Descriptio Terrae Sanctae
1101 | Theodorus Prodromus | Epigrammata
1229 | Theodorus Prodromus | Expositio canonum in festa Dominicalia
1239 | Theodorus Prodromus | Epistolae | Pietro Lazzeri and others
1291 | Theodorus Prodromus | Scripta miscellanea''',
  134: '''
39 | Joannes Zonaras | Epitome historiarum | Hieronymus Wolf''',
  135: '''
11 | Joannes Zonaras | Epitome historiarum | Hieronymus Wolf
413 | Joannes Zonaras | Canon in Deiparam et orationes
439 | Isaac II Angelus | Novellae constitutiones
495 | Neophytus Presbyter | De calamitatibus Cypri
509 | Nicolaus of Methone | De corpore et sanguine Domini
519 | Eustathius of Thessalonica | Opuscula''',
  136: '''
11 | Eustathius of Thessalonica | Opuscula
504 | Eustathius of Thessalonica | Interpretatio hymni pentecostalis Damasceni
765 | Antonius Melissa | Loci communes | Conrad Gessner, Jean Ribit''',
  137: '''
35 | Theodorus Balsamon | Commentaria in canones''',
  138: '''
11 | Theodorus Balsamon | Commentaria in canones
1013 | Theodorus Balsamon | Meditata sive responsa''',
  139: '''
12 | Isidorus of Thessalonica | Sermones in Deiparam
169 | Nicetas of Maroneia | De processione Spiritus Sancti dialogi | Joseph Hergenröther
223 | Joel | Chronographia compendiaria | Leo Allatius
323 | Nicetas Choniates | Historia | Hieronymus Wolf
1101 | Nicetas Choniates | Thesaurus orthodoxae fidei | Pierre Morel and others''',
  140: '''
11 | Nicetas Choniates | Thesaurus orthodoxae fidei
323 | Michael Choniates | Orationes et epistolae
387 | Theodorus of Alania | Sermo epistolaris
417 | Theodorus of Andida | De divinae liturgiae symbolis
487 | Pantaleon diaconus CP | Contra errores Graecorum
592 | Manuel Charitopulus | Solutiones quaestionum
621 | Germanus II of Constantinople | Homiliae et epistolae
763 | Theodorus Ducas Lascaris | De nominibus divinis
969 | Georgius Acropolites | Annales | Leo Allatius
1259 | Theodorus Ducas Lascaris | De naturali communione | Claude Aubery
1399 | Nicephorus Chumnus | Orationes et epistolae''',
  141: '''
15 | Joannes Beccus | De unione Ecclesiarum
395 | Joannes Beccus | Animadversiones adversus Camaterum
613 | Joannes Beccus | Epigraphae
725 | Joannes Beccus | Refutatio libri Photii | Joseph Hergenröther
863 | Joannes Beccus | Orationes et epistolae
1031 | Constantinus Meliteniotes | De ecclesiastica unione et de processione Spiritus Sancti
1275 | Georgius Metochites | Refutatio trium capitum Maximi Planudis
1307 | Georgius Metochites | Refutatio Manuelis Cretensis''',
  142: '''
19 | Gregory II, of Cyprus, Patriarch of Constantinople | De vita sua
233 | Gregory II, of Cyprus, Patriarch of Constantinople | De processione Spiritus Sancti
345 | Gregory II, of Cyprus, Patriarch of Constantinople | Orationes laudatoriae
445 | Gregory II, of Cyprus, Patriarch of Constantinople | Proverbia
471 | Athanasius I of Constantinople | Epistolae et canones
533 | Nicephorus Blemmydes | De processione Spiritus Sancti
611 | Nicephorus Blemmydes | Oratio qualem oporteat esse regem
691 | Nicephorus Blemmydes | Epitome logica | Johann Wegelin
1023 | Nicephorus Blemmydes | Epitome physica | Johann Wegelin
1321 | Nicephorus Blemmydes | Expositio in Psalmos''',
  143: '''
11 | Ephraem Chronographus | Caesares
381 | Theoleptus of Philadelphia | De abscondita in Christo operatione
443 | Georgius Pachymeres | De Michaele et Andronico Palaeologis | Pierre Poussines
1219 | Symeon Seth | Specimen sapientiae Indorum veterum | Pierre Poussines''',
  144: '''
15 | Georgius Pachymeres | De Michaele et Andronico Palaeologis | Pierre Poussines
923 | Georgius Pachymeres | De processione Spiritus Sancti
947 | Theodorus Metochites | Miscellanea
959 | Matthaeus Blastares | Syntagma alphabeticum | William Beveridge''',
  145: '''
11 | Matthaeus Blastares | Syntagma alphabeticum | William Beveridge
215 | Thomas Magister | Laudatio S. Gregorii Theologi
353 | Thomas Magister | Orationes et epistolae
447 | Thomas Magister | De regis officiis
559 | Nicephorus Callistus | Historia ecclesiastica | Johannes Lange''',
  146: '''
11 | Nicephorus Callistus | Historia ecclesiastica | Johannes Lange''',
  147: '''
11 | Nicephorus Callistus | Historia ecclesiastica | Johannes Lange
449 | Nicephorus Callistus | Catalogus patriarcharum Constantinopolitanorum
539 | Nicephorus Callistus | Sermo in Mariam Magdalenam
601 | Nicephorus Callistus | De excidio Hierosolymitano
635 | Callistus and Ignatius Xanthopuli | Methodus et regula vitae monasticae
817 | Callistus and Ignatius Xanthopuli | De quieta conversatione
835 | Callistus Cataphygiota | De unione cum Deo et vita contemplativa
945 | Nicephorus the Hesychast | De sobrietate et cordis custodia
985 | Maximus Planudes | Orationes
1113 | Maximus Planudes | Interpretatio Augustini De Trinitate''',
  148: '''
119 | Nicephorus Gregoras | Historia Byzantina | Hieronymus Wolf, Jean Boivin and others''',
  149: '''
11 | Nicephorus Gregoras | Historia Byzantina
503 | Nicephorus Gregoras | Martyrium S. Codrati
529 | Nicephorus Gregoras | Explanatio in Synesii De insomniis
683 | Nilus Cabasilas | De causis dissensionum in Ecclesia et de papae primatu
883 | Theodorus Meliteniotes | In quatuor Evangelia
987 | Theodorus Meliteniotes | De astronomia
1009 | Georgius Lapithes | Versus politici''',
  150: '''
19 | Constantinus Harmenopulus | De opinionibus haereticorum
45 | Constantinus Harmenopulus | Epitome canonum
173 | Macarius Chrysocephalus | Oratio in exaltationem crucis
253 | Joannes Calecas | Homilia in adorationem crucis
287 | Theophanes of Nicaea | Epistolae | Gonzalo Ponce de León
367 | Nicolaus Cabasilas | Liturgiae expositio | Gentien Hervet
493 | Nicolaus Cabasilas | De vita in Christo
728 | Nicolaus Cabasilas | Contra feneratores
753 | Nicolaus Cabasilas | Oratio in S. Theodoram
909 | Gregorius Palamas | Theophanes
995 | Gregorius Palamas | Vita S. Petri Athonitae | Conrad Janninck
1044 | Gregorius Palamas | Ad Xenam monialem
1089 | Gregorius Palamas | Decalogus Christianae legis
1121 | Gregorius Palamas | Capita physica, theologica, moralia et practica
1239 | Gregorius Sinaita | Capita per acrostichidem
1313 | Gregorius Sinaita | De quietudine et orationis modis''',
  151: '''
11 | Gregorius Palamas | Homiliae
679 | Synodi Constantinopolitanae | Tomi synodici tres in causa Palamitarum
1191 | Gregorius Acindynus | De essentia et operatione
1255 | Barlaam of Calabria | Epistolae
1341 | Barlaam of Calabria | Ethica secundum Stoicos''',
  152: '''
17 | Manuel Calecas | Contra Graecorum errores | Ambrogio Traversari
283 | Manuel Calecas | De essentia et operatione | François Combefis
429 | Manuel Calecas | De principiis fidei catholicae | François Combefis
663 | Joannes Cyparissiotes | Palamiticarum transgressionum liber | François Combefis
741 | Joannes Cyparissiotes | Expositio materiaria | Francisco Torres
997 | Matthaeus Cantacuzenus | Commentarius in Canticum canticorum | Vincenzo Riccardi''',
  153: '''
42 | Joannes VI Cantacuzenus | Historiae | Jakob Pontanus''',
  154: '''
15 | Joannes VI Cantacuzenus | Historiae | Jakob Pontanus
371 | Joannes VI Cantacuzenus | Contra sectam Mahometicam
693 | Joannes VI Cantacuzenus | Contra Barlaam et Acindynum
720 | Philotheus Coccinus | Sermones et ordo sacri ministerii
837 | Demetrius Cydones | Adversus Gregorium Palamam | Pietro Arcudio
864 | Demetrius Cydones | De processione Spiritus Sancti | Pietro Arcudio
961 | Demetrius Cydones | Orationes deliberativae
1035 | Demetrius Cydones | Translatio Richardi contra Mahometem | Bartolomeo Piceno da Montearduo
1169 | Demetrius Cydones | De contemnenda morte
1217 | Maximus Chrysoberga | De processione Spiritus Sancti''',
  155: '''
33 | Symeon of Thessalonica | Dialogus contra haereses
176 | Symeon of Thessalonica | De sacramentis
253 | Symeon of Thessalonica | De sacra liturgia
361 | Symeon of Thessalonica | De sacris ordinationibus
469 | Symeon of Thessalonica | De poenitentia
536 | Symeon of Thessalonica | De sacra precatione
669 | Symeon of Thessalonica | De ordine sepulturae
697 | Symeon of Thessalonica | Expositio de divino templo
752 | Symeon of Thessalonica | Expositio symboli
829 | Symeon of Thessalonica | Responsa ad Gabrielem Pentapolitanum
953 | Symeon of Thessalonica | De sacerdotio''',
  156: '''
23 | Manuel Chrysoloras | Epistolae
61 | Joannes Cananus | De bello Constantinopolitano | Leo Allatius
91 | Manuel II Palaeologus | Orationes et preces | Giovanni Matteo Cariofilo and others
125 | Manuel II Palaeologus | Dialogi cum Persa
181 | Manuel II Palaeologus | Oratio funebris in fratrem Theodorum
313 | Manuel II Palaeologus | Praecepta educationis regiae
385 | Manuel II Palaeologus | Orationes ethico-politicae
587 | Joannes Anagnostes | De extremo Thessalonicensi excidio | Leo Allatius
637 | Georgius Phrantzes | Chronicon majus | Jakob Pontanus
1023 | Georgius Phrantzes | Chronicon minus''',
  157: '''
25 | Georgius Codinus | De officiis | Jakob Gretser
435 | Georgius Codinus | De originibus Constantinopolitanis
636 | Georgius Codinus | De annis ab orbe condito
749 | Ducas | Historia Byzantina | Ismaël Boulliau''',
  158: '''
27 | Michael Glycas | Annales | Johannes Leunclavius
647 | Michael Glycas | In divinae Scripturae dubia
971 | Joannes Diaconus of Adrianople | De processione Spiritus Sancti
991 | Joannes Argyropulus | De processione Spiritus Sancti | Leo Allatius
1052 | Joseph II of Constantinople | Confessio fidei''',
  159: '''
15 | Laonicus Chalcocondyles | De origine ac rebus gestis Turcorum | Conrad Clauser
579 | Joannes Leunclavius | Annales sultanorum Othmanidarum | Johannes Leunclavius
959 | Joannes Plusiadenus | De differentiis inter Graecos et Latinos | Leo Allatius
1109 | Gennadius Scholarius | Expositio pro synodo Florentina''',
  160: '''
13 | Gregorius Mammas | Responsio ad Marcum Ephesium | Joseph Hergenröther
111 | Gregorius Mammas | Apologia contra Ephesii confessionem
319 | Gennadius Scholarius | De via salutis humanae
333 | Gennadius Scholarius | De recta et vera fide Christianorum
352 | Gennadius Scholarius | De sacramentali corpore Christi
385 | Gennadius Scholarius | Orationes ad synodum Florentinam
567 | Gennadius Scholarius | De Deo in Trinitate uno
821 | Georgius Gemistus Pletho | De rebus Peloponnesiacis | Willem Canter
865 | Georgius Gemistus Pletho | De virtutibus | Adolph Occo
889 | Georgius Gemistus Pletho | De Platonicae atque Aristotelicae philosophiae differentia
957 | Georgius Gemistus Pletho | De legibus
1021 | Matthaeus Camariotes | Synopsis rhetorica
1060 | Matthaeus Camariotes | De Constantinopoli capta
1080 | Marcus Eugenicus | De consecratione et epistolae
1106 | Gennadius Scholarius | De providentia et praedestinatione''',
  161: '''
11 | Gennadius Scholarius | Responsio ad syllogismos Marci Ephesini
137 | Bessarion | Refutatio Marci Ephesini
243 | Bessarion | Apologia inscriptionum Vecci
309 | Bessarion | Refutatio syllogismorum Maximi Planudis
321 | Bessarion | De processione Spiritus Sancti ad Alexium Lascarin | Bessarion
449 | Bessarion | Epistola generalis ad Graecos | Bessarion
493 | Bessarion | De sacramento Eucharistiae
543 | Bessarion | Oratio dogmatica pro unione | Bessarion
647 | Bessarion | Orationes ad principes Italiae
769 | George of Trebizond | De processione Spiritus Sancti | Leo Allatius
867 | George of Trebizond | In illud Evangelii Sic eum volo manere
883 | George of Trebizond | Martyrium Andreae Chii
915 | Constantinus Lascaris | De scriptoribus Graecis patria Siculis et Calabris
997 | Theodorus Gaza | De origine Turcarum''',
};

/// Who translated the works that Migne has by themselves into Latin, by the beginnings of their ids: only where the
/// volume says so, at the head of a work or on its title page. The longer beginnings come first.
const _translators = {
  'pg1.clemens-epistula-ii-ad-corinthios': 'Jean-Baptiste Cotelier',
  'pg3.': 'Balthasar Cordier',
  'pg4.scholia-in-ecclesiasticam-hierarchiam': 'Pierre Lanssel',
  'pg4.scholia-in-divina-nomina': 'Pierre Lanssel',
  'pg4.scholia-in-mysticam-theologiam': 'Pierre Lanssel',
  'pg4.pachymeres-paraphrasis-in-epistolas': 'Godefroid Tilmann',
  'pg4.scholia-in-epistolas': 'Balthasar Cordier',
  'pg4.vitae-dionysii': 'Pierre Lanssel and others',
  'pg6.athenagoras-legatio': 'Conrad Gessner',
  'pg7.adversus-haereses': unknownTranslator,
  'pg8.protrepticus-ad-gentes': 'John Potter',
  'pg8.paedagogus': 'Gentien Hervet',
  'pg8.stromata': 'Gentien Hervet',
  'pg9.stromata': 'Gentien Hervet',
  'pg11.de-principiis': 'Rufinus of Aquileia',
  'pg12.homiliae-in-': 'Rufinus of Aquileia',
  'pg12.selecta-et-homiliae-in-judices': 'Rufinus of Aquileia',
  'pg13.in-canticum-canticorum': 'Jerome, Rufinus of Aquileia',
  'pg13.homiliae-in-jeremiam': 'Jerome and others',
  'pg13.homiliae-in-ezechielem': 'Jerome',
  'pg13.homiliae-in-lucam': 'Jerome',
  'pg14.commentaria-in-joannem': 'Ambrogio Ferrari',
  'pg20.historia-ecclesiastica': 'Henri de Valois',
  'pg20.vita-constantini': 'Henri de Valois',
  'pg20.constantini-oratio': 'Henri de Valois',
  'pg20.de-laudibus-constantini': 'Henri de Valois',
  'pg22.demonstratio-evangelica': 'Bernardino Donato',
  'pg30.eunomii-apologia': 'Jakob Fabricius',
  'pg37.carmina': 'Jacques de Billy, Armand-Benjamin Caillau and others',
  'pg38.christus-patiens': 'Claude Roillet',
  'pg38.caesarius-dialogi': 'Johannes Leunclavius',
  'pg45.de-pythonissa': 'Fronton du Duc',
  'pg45.ad-ablabium': 'Laurentius Sifanus',
  'pg45.ad-simplicium': 'Laurentius Sifanus',
  'pg45.ad-graecos': 'Fédéric Morel',
  'pg45.de-anima': 'Fédéric Morel',
  'pg45.epistola-canonica': 'Gentien Hervet',
  'pg45.epistolae-ad-petrum': 'Jakob Gretser',
  'pg45.antirrheticus': 'Lorenzo Alessandro Zaccagni',
  'pg45.ad-theophilum': 'Fronton du Duc',
  'pg46.de-infantibus': 'Laurentius Sifanus',
  'pg46.ad-harmonium': 'Laurentius Sifanus',
  'pg46.de-perfectione': 'Pietro Francesco Zini',
  'pg46.de-instituto-christiano': 'Fédéric Morel',
  'pg46.adversus-eos-qui-castigationes': 'Gentien Hervet',
  'pg46.de-virginitate': 'Pietro Galesini',
  'pg46.adversus-eos-qui-differunt': 'Gentien Hervet',
  'pg46.contra-usurarios': 'Jakob Gretser',
  'pg46.de-beneficentia': 'Pietro Francesco Zini',
  'pg46.in-illud-quatenus': 'Pietro Francesco Zini',
  'pg46.contra-fornicarios': 'Gentien Hervet',
  'pg46.de-mortuis': 'Pietro Francesco Zini',
  'pg46.in-suam-ordinationem': 'Fronton du Duc',
  'pg46.in-diem-luminum': 'Laurentius Sifanus',
  'pg46.in-ascensionem-christi': 'Pietro Francesco Zini',
  'pg46.de-spiritu-sancto': 'Lorenzo Alessandro Zaccagni',
  'pg46.in-sanctum-stephanum-ii': 'Lorenzo Alessandro Zaccagni',
  'pg46.in-sanctum-stephanum-i': 'Laurentius Sifanus',
  'pg46.de-sancto-theodoro': 'Laurentius Sifanus',
  'pg46.in-xl-martyres-ii': 'Jakob Gretser',
  'pg46.in-xl-martyres-i': 'Laurentius Sifanus',
  'pg46.in-basilium-fratrem': 'Laurentius Sifanus',
  'pg46.de-vita-ephraem': 'Gerardus Vossius',
  'pg46.in-meletium': 'Laurentius Sifanus',
  'pg46.in-pulcheriam': 'Laurentius Sifanus',
  'pg46.in-flacillam': 'Laurentius Sifanus',
  'pg46.de-vita-gregorii-thaumaturgi': 'Laurentius Sifanus',
  'pg46.vita-macrinae': 'Pietro Francesco Zini',
  'pg46.epistolae': 'Johannes Leunclavius and others',
  'pg46.in-diem-natalem-christi': 'Pietro Francesco Zini',
  'pg46.in-occursum-domini': 'Laurentius Sifanus',
  'pg64.meletius-de-natura-hominis': 'Nicolaus Petreius',
  'pg67.socrates-he': 'Henri de Valois',
  'pg67.sozomenus': 'Henri de Valois',
  'pg78.epistolae-1': 'Jacques de Billy',
  'pg78.epistolae-5': 'Andreas Schott',
  'pg87-2.in-isaiam': 'Jean Courtier',
  'pg91.thalassius-de-caritate': 'Johannes Oecolampadius',
  'pg93.leontius-vita-joannis-eleemosynarii': 'Anastasius Bibliothecarius',
  'pg96.vita-barlaam-et-joasaph': 'Jacques de Billy',
  'pg100.stephanus-vita-stephani-junioris': 'Jacques Loppin',
  'pg100.procopius-encomium-marci': 'Giovanni Francesco Albani',
  'pg100.vita-methodii': 'Leo Allatius',
  'pg103.bibliotheca': 'Andreas Schott',
  'pg104.photius-bibliotheca': 'Andreas Schott',
  'pg114.vita-jan-05': 'Guilielmus Gratius',
  'pg114.vita-jan-26': 'Otto Zylius',
  'pg114.vita-feb-14': 'Gentien Hervet',
  'pg115.vita-sep-23': 'Petrus Pantinus',
  'pg116.miracula-demetrii': 'Cornelius Byeus',
};

String? _translatorOf(String id) =>
    _translators.entries.where((t) => id.startsWith(t.key)).firstOrNull?.value;

/// The beginnings of ids above that none of [ids] has, for the tests.
List<String> unusedTranslators(Iterable<String> ids) => [
  for (final key in _translators.keys)
    if (!ids.any((id) => _translatorOf(id) == _translators[key] && id.startsWith(key))) key,
];
