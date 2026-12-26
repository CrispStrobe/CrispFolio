/// Titles under which our sources have the same work of an author: the first is that of the
/// texts which have a number for it, or the one to be shown if none has.
///
/// It is asked only for texts without a number. Each line was looked at, and
/// `folio_import/test/work_corpus_test.dart` tells when one leads nowhere.
const workTitles = <String, Map<String, List<String>>>{
  'Albinus': {
    'Introductio in Platonem': ["Introduction to Plato's Dialogues"],
  },
  'Alcuin': {
    'De rhetorica et virtutibus': ['Disputatio de Rhetorica'],
  },
  'Alexander of Aphrodisias': {
    'In Aristotelis Meteorologicorum Libros Commentaria': [
      'In Aristotelis metereologicorum libros commentarium',
    ],
    'In Aristotelis Sophisticos Elenchos Commentarius [Sp.]': [
      'Quod fertur in Aristotelis sophisticos elenchos commentarium',
    ],
  },
  'Ambrose': {
    'Apologia Prophetae David Ad Theodosium Augustum': ['Apologia prophetae David'],
    'De Benedictionibus Patriarcharum Liber Unus': ['De benedictionibus patriarcharum'],
    'De Excessu Fratris Sui Satyri Libri Duo': ['De excessu fratris sui Satyri'],
    'De Fide Ad Gratianum Augustum Libri Quinque': ['De fide ad Gratianum'],
    'De Helia et Ieiunio': ['De Elia et ieiunio'],
    'De Iacob': ['De Iacob et vita beata'],
    'De Incarnationis Dominicae Sacramento Liber Unus': ['De incarnationis dominicae sacramento'],
    'De Institutione Virginis Et Sanctae Mariae Virginitate Perpetua': ['De institutione virginis'],
    'De Joseph': ['De Ioseph patriarcha'],
    'De Mysteriis Liber Unus': ['De mysteriis'],
    'De Nabuthae': ['De Nabuthe Iezraelita'],
    'De Noe': ['De Noe et arca'],
    'De Officiis Ministrorum Libri Tres': ['De officiis ministrorum'],
    'De Sacramentis Liber Sex': ['De sacramentis'],
    'De Viduis Liber Unus': ['De viduis'],
    'De Virginibus Ad Marcellinam Sororem Sua Libri Tres': ['De virginibus'],
    'De Virginitate Liber Unus': ['De virginitate'],
    'Epistolae Prima Classis': ['Epistulae I–LXIII'],
    'Epistolae Secunda Classis': ['Epistulae LXIV–XCI'],
    'Exhortatio Virginitatis Liber Unus': ['Exhortatio virginitatis'],
    'Explanatio Psalmorum XII': ['Enarrationes in XII psalmos Davidicos'],
    'Expositio Evangelii secundum Lucan': ['Expositio Evangelii secundum Lucam'],
    'Expositio Psalmi CXVIII': ['Expositio in psalmum CXVIII'],
    'Hymni': ['Hymni Ambrosio attributi'],
  },
  'Ammianus Marcellinus': {
    'Res Gestae': ['Ammianus'],
  },
  'Antisthenes': {
    'Declamationes': ['Ajax'],
    'Fragmenta varia': ['Odysseus'],
  },
  'Apuleius': {
    'Apologia': ['Apology'],
  },
  'Aristotle': {
    'Athenian Constitution': ['The Athenian Constitution'],
    'De Interpretatione': ['Peri hermeneias'],
    'De Mirabilibus Auscultationibus': ['de Mirabilibus'],
    'Nicomachean Ethics': ['N. Ethica'],
    'Physics': ['Physica', 'De Physica'],
    'Politics': ['Politics: A Treatise on Government'],
    'Rhetoric': ['Ars rhetorica'],
    'Ventorum Situs': ['Ventorum situs et cognomina'],
  },
  'Athanasius of Alexandria': {
    'De Incarnatione Verbi': ['Oratio de incarnatione Verbi'],
    'Oratio quarta contra Arianos [Sp.]': ['Oratio IV contra Arianos'],
  },
  'Athenagoras': {
    'De Resurrectione': ['De resurrectione mortuorum'],
    'Legatio sive Supplicatio pro Christianis': ['Legatio pro Christianis'],
  },
  'Augustine': {
    'Collatio Cum Maximino Arianorum Episcopum': ['Collatio cum Maximino episcopo Arianorum'],
    'Confessiones': ['Confessions'],
    'Contra Cresconium': ['Contra Cresconium grammaticum Donatistam'],
    'Contra Duas Epistulas Pelegianorum': ['Contra duas epistolas Pelagianorum'],
    'Contra epistulam fundamenti': [
      'Contra epistolam Manichaei quam vocant fundamenti',
      'Contra epistolam Manichaei',
    ],
    'Contra Epistulam Parmeniani': ['Contra epistolam Parmeniani'],
    'Contra Faustum': ['Contra Faustum Manichaeum'],
    'Contra Felicem': ['De actis cum Felice Manichaeo'],
    'Contra Fortunatum': ['Contra Fortunatum Manichaeum'],
    'Contra Gaudentium Donatistarum Episcopum': ['Contra Gaudentium'],
    'Contra Iulianum opus imperfectum': ['Contra Secundam Juliani Responsionem'],
    'Contra Maximinum Haereticum Arianorum Episcopum': ['Contra Maximinum episcopum Arianorum'],
    'Contra Partem Donati Post Gesta': [
      'Ad Donatistas Post Collationem',
      'Post collationem ad Donatistas',
    ],
    'Contra Priscillianistas Et Origenistas Ad Orosium': ['Contra Priscillianistas et Origenistas'],
    'Contra Secundinum': ['Contra Secundinum Manichaeum'],
    'De Baptismo': ['De baptismo contra Donatistas'],
    'De Catechizandis Rudibus': [
      'Augustinus, de Catechizandis Rudibus',
      'On the Catechising of the Uninstructed',
    ],
    'De Cura pro Mortuis Gerenda ad Paulinum Episcopum': ['De cura pro mortuis gerenda'],
    'De diversis quaestionibus octoginta tribus': ['Eighty-Three Different Questions'],
    'De Doctrina Christiana Libri Quatuor': ['De doctrina Christiana'],
    'De Genesi Ad Litteram Imperfectus Liber': ['Liber imperfectus de Genesi ad litteram'],
    'De Genesi Contra Manichaeos Libri Duo': ['De Genesi contra Manichaeos'],
    'De Gratia Christi': ['De gratia Christi et de peccato originali'],
    'De gratia et libero arbitrio': ['De Gratia Et Libero Arbitrio Ad Valentinum'],
    'De Musica Libri Sex': ['De musica'],
    'De Natura et Origine Animae': ['De anima et eius origine'],
    'De Peccatorum Meritis et Remissione et de Baptismo Parvulorum': [
      'De peccatorum meritis et remissione',
    ],
    'De praedestinatione sanctorum': [
      'De Praedestinatione Sanctorum. Admonitio Petita Ex Lovaniensium Editione',
    ],
    'De Sermone Domini In Monte Secundum Matthaeum': ['De sermone Domini in monte'],
    'De Spiritu et Littera': ['On the Spirit and the Letter; An Epistle to Marcellinus'],
    'Du Duabus Animabus': ['De duabus animabus'],
    'Enchiridion': ['De Fide. Spe Et Charitate'],
    'Epistolae Ad Galatas Expositionis Liber Unus': ['Expositio Epistolae ad Galatas'],
    'Epistolae Ad Romanos Inchoata Expositio': ['Expositio inchoata Epistolae ad Romanos'],
    'Epistula ad Catholicos de Secta Donatistarum': [
      'Epistola ad Catholicos sive De unitate ecclesiae',
    ],
    'Expositio Quarumdam Propositionum Ex Epistola Ad Romanos': [
      'Expositio quarundam propositionum ex epistola ad Romanos',
    ],
    'Gesta cum Emerito Donatistarum Episcopum': ['De gestis cum Emerito'],
    'In Epistolam Joannis Ad Parthos Tractatus Decem': [
      'In epistolam Ioannis ad Parthos',
      'In epistolam Iohannis ad Parthos tractatus X',
    ],
    'In Evangelium Joannis Tractatus CXXIV': [
      'In Evangelium Ioannis Tractatus',
      'In Iohannis evangelium tractatus CXXIV',
    ],
    'Liber de Unico Baptismo': ['De unico baptismo contra Petilianum'],
    'Principia Dialecticae': ['de Dialectica'],
    'Quaestionum Evangeliorum Libri Duo': ['Quaestiones Evangeliorum'],
    'Regula ad Servos Dei': ['Regula', 'Rule of St. Augustine'],
    'Retractationum': ['Retractationes', 'Retractionum'],
    'Sermo ad Caesariensis Ecclesiae Plebem': ['Sermo ad plebem ecclesiae Caesareensis'],
    'Sermo de Rusticiano subdiacono': [
      'De Rusticiano Subdiacono A Donatistis Rebaptizato [Incertus]',
    ],
    'Sermones Ad Populum. Classis II. De Tempore': ['Sermones de tempore'],
    'Sermones Ad Populum. Classis III. De Sanctis': ['Sermones de sanctis'],
    'Sermones Ad Populum. Classis IIII. De Diversis': ['Sermones de diversis'],
    'Sermones. De Symbolo Ad Catechumenos': ['De symbolo ad catechumenos sermo I'],
    'Sermones. De Urbis Excidio': ['De excidio urbis'],
    'Sermones. De Utilitate Jejuni Sermo': ['De utilitate ieiunii'],
    'Sermones. Sermo De Disciplina Christiana': ['De disciplina Christiana'],
    'Tractatus Adversus Judaeos': ['Adversus Iudaeos'],
  },
  'Basil of Caesarea': {
    'De legendis gentilium libris': ['Homilia XXII ad adolescentes'],
    'Epistulae': ['Epistolae I-CCCLXVI'],
  },
  'Bede': {
    'Ecclesiastical History of the English Nation': ['Bede'],
  },
  'Benedict of Nursia': {
    'Regula': ['Die Regel des hl. Benedikt'],
  },
  'Boethius': {
    'Analytica posteriora Aristotelis Latine versa': [
      'Posteriorum Analyticorum Aristotelis Libri Duo',
    ],
    'Analytica priora Aristotelis Latine versa': ['Priorum Analyticorum Aristotelis Libri Duo'],
    'De Arithmetica Libri Duo': ['De institutione arithmetica'],
    'De consolatione philosophiae': [
      'Consolatio philosophiae',
      'The Consolation of Philosophy',
      "Chaucer's Translation of Boethius's De Consolatione Philosophiae",
    ],
    'De Fide Catholica': ['On the Catholic Faith'],
    'De hypotheticis syllogismis': ['De Syllogismo Hypothetico Libri Duo'],
    'De musica': ['De institutione musica'],
    'De topicis differentiis': ['De Differentiis Topicis Libri Quatuor'],
    'Elenchi sophistici Aristotelis Latine versi': [
      'Elencorum Sophisticorum Aristotelis Libri Duo Severino Boetio Interprete',
    ],
    'In Librum Aristotelis De Interpretatione Libri Duo': [
      'In librum De interpretatione, editio prima',
    ],
    'In librum De interpretatione, editio secunda': [
      'AN MANL. SEV. BOETII IN LIBRUM ARISTOTELIS DE INTERPRETATIONE. LIBRI SEX. EDITIO SECUNDA, SEU MAJORA COMMENTARIA.',
    ],
    'In Topica Ciceronis': ['In Topica Ciceronis Commentariorum Libri Sex'],
    'Liber De Persona et Duabus Naturis Contra Eutychen Et Nestorium': [
      'De persona et duabus naturis contra Eutychen et Nestorium',
      'Against Eutyches and Nestorius',
    ],
    'Quomodo Substantiae in Eo Quod Sint Bonae Sint Cum Non Sint Substantialia Bona': [
      'Quomodo substantiae bonae sint',
      'How Substances Can Be Good in Virtue of Their Existence Without Being Absolute Goods',
    ],
    'Quomodo Trinitas Unus Deus Ac Non Tres Dii': [
      'De Trinitate',
      'The Trinity Is One God, Not Three Gods',
    ],
    'Topica Aristotelis Latine versa': [
      'Topicorum Aristotelis Libri Octo Severino Boethio Interprete',
    ],
    'Utrum Pater Et Filius Ac Spiritus Sanctus De Divinitate Substantialiter Praedicentur Liber': [
      'Utrum Pater et Filius et Spiritus sanctus de divinitate substantialiter praedicentur',
      'Whether Father, Son, and Holy Spirit May Be Substantially Predicated of the Divinity',
    ],
  },
  'Bonaventure': {
    'Commentaria in quatuor libros Sententiarum': [
      'Commentarius in secundum librum Sententiarum',
      'Commentarius in quattuor libros Sententiarum — reconstruction',
      'Bonaventure Commentary',
    ],
  },
  'Caesar': {
    'African War': ['Incerti Avctoris De Bello Africo Liber'],
    'Alexandrian War': ['Incerti Avctoris De Bello Alexandrino Liber'],
    'Civil War': ['C. Ivli Caesaris Commentariorvm De Bello Civili'],
    'Gallic War': ['C. Ivli Caesaris Commentariorvm De Bello Gallico Liber Primus'],
    'Spanish War': ['Incerti Avctoris De Bello Hispaniensi Liber'],
  },
  'Cassiodorus': {
    'Variae': ['Variarum Libri Duodecim'],
  },
  'Cato, Marcus Porcius': {
    'De agricultura': ['De Agri Cvltvra'],
  },
  'Censorinus': {
    'De die natali': ['de Die Natali Liber'],
  },
  'Cicero': {
    'Against Vatinius': ['In Vatinium'],
    'Cum Populo Gratias Egit': ['Post Reditum ad Quirites'],
    'Cum Senatui Gratias Egit': ['Post Reditum in Senatu'],
    'De Divinatione': ['De Divinatione Liber Prior'],
    'De Domo Sua Ad Pontifices': ['De Domo Sva'],
    'de Finibus Bonorum et Malorum': ['de Finibus'],
    'De Haruspicum Responso In P. Clodium': ['Oratio De Harvspicvm Responso'],
    'De Imperio Cn. Pompei Ad Quirites': ['De Imperio Cn. Pompei'],
    'De Republica': ['de Re Publica'],
    'Divinatio in Q. Caecilium': ['In Caecilium Oratio'],
    'In C. Verrem': ['In Verrem'],
    'In L. Calpurnium Pisonem': ['In Pisonem'],
    'Letters to Atticus': ['ad Atticum'],
    'Letters to Brutus': ['ad Brutum'],
    'Letters to his brother Quintus': ['ad Quintum Fratrem'],
    'Letters to his Friends': ['ad Familiares'],
    'On Oratory': ['de Oratore'],
    'Orator': ['Orator ad M. Brutum'],
    'Paradoxa Stoicorum': ['Paradoxa'],
    'Partitiones Oratoriae': ['de Partitione'],
    'Philippicae': ['Philippic'],
    'Pro A. Caecina': ['Pro A. Caecina Oratio'],
    'Pro A. Cluentio': ['Pro A. Clventio Oratio'],
    'Pro Archia Poeta': ['Pro Archia'],
    'Pro C. Rabirio Perduellionis Reo Ad Quirites': ['Pro Rabiro Perduellionis'],
    'Pro C. Rabirio Postumo': ['Pro Rabiro Postumo'],
    'Pro Cn. Plancio': ['Pro Plancio'],
    'Pro Fonteio': ['Pro Pro M. Fonteio'],
    'Pro L. Cornelio Balbo': ['Pro L. Cornelio Balbo Oratio'],
    'Pro L. Murena': ['pro Murena'],
    'Pro M. Caelio': ['Pro M. Caelio Oratio'],
    'Pro M. Marcello': ['pro Marcello'],
    'Pro M. Scauro': ['Pro Scauro'],
    'Pro P. Quinctio': ['Pro Quinctio'],
    'Pro P. Sestio': ['Pro Sestio'],
    'Pro P. Sulla': ['Pro Sulla'],
    'Pro Q. Ligario': ['pro Ligario'],
    'Pro Q. Roscio Comoedo': ['Pro Roscio Comodeo'],
    'Pro S. Roscio Amerino': ['Pro Sex. Roscio Amerino'],
    'Pro T. Annio Milone': ['pro Milone'],
    'Tusculanae Disputationes': ['Tusculan Disputations'],
  },
  'Claudian': {
    'Epithalamium de nuptiis Honorii Augusti': ['Epithalamium'],
    'Fescinnina de nuptiis Honorii Augusti': ['Fescennina'],
    'In Rufinum': ['In Rufinum I'],
    'Panegyricus de quarto consulatu Honorii Augusti': ['De IV Consulatu Honorii'],
    'Panegyricus de sexto consulatu Honorii Augusti': ['De VI Consulatu Honorii', 'Cons'],
    'Panegyricus de tertio consulatu Honorii Augusti': ['De III Consulatu Honorii'],
    'Panegyricus dictus Manlio Theodoro consuli': ['Manlio Theodoro'],
    'Panegyricus dictus Probino et Olybrio consulibus': [
      'Panegyricus Dictus Olybrio et Probino Consulibus',
      'Probino et Olybrio',
    ],
  },
  'Clement of Alexandria': {
    'Eclogae propheticae': ['Eclogae ex Scripturis propheticis'],
    'Paedagogus': ['Paedagogus, libri I–III, and the hymns'],
    'Protrepticus': ['Protrepticus ad gentes'],
    'Stromata': ['Stromata, libri I–IV', 'Stromata, libri V–VIII'],
  },
  'Columella, Lucius Junius Moderatus': {
    'Res Rustica': ['de Re Rustica'],
  },
  'Commodianus': {
    'Carmen Apologeticum': ['Carmen de Duobus Populis'],
  },
  'Curtius Rufus': {
    'Historiarum Alexandri Magni': ['Historiae Alexandri Magni'],
  },
  'Dexippus': {
    'In Aristotelis Categorias Commentarium': [
      'In Aristotelis Categorias dubitationes et solutiones',
    ],
  },
  'Domingo de Soto': {
    'De natura et gratia': ['De natura et gratia libri III, cum Apologia contra Catharinum'],
  },
  'Ennodius, Magnus Felix': {
    'Panegyricus Theodorico Regi Dictus': ['Panegyricus Regi Theoderico'],
  },
  'Eucherius of Lyon': {
    'De Laude Heremi': ['De laude eremi'],
  },
  'Eugippius': {
    'Vita Sancti Severini': ['Life of Saint Severinus'],
  },
  'Eusebius of Caesarea': {
    'Generalis elementaria introductio': ['Eclogae propheticae'],
    'Historia Ecclesiastica': ['Ecclesiastical History'],
    'Vita Constantini': ['De vita Constantini'],
  },
  'Eutropius': {
    'Breviarium historiae romanae': ['Eutropius'],
  },
  'Florus, Lucius Annaeus': {
    'Epitome Rerum Romanorum': ['Epitome', 'Epitome of Roman Wars'],
  },
  'Francis of Mayronis': {
    'In quatuor libros Sententiarum; quodlibeta; tractatus': [
      'Commentarium in quattuor libros Sententiarum',
    ],
  },
  'Fredegarius': {
    'Chronicon': ['Chronicum Sive Appendix Ad Gregorii Turonensis Historiam Francorum'],
  },
  'Frontinus': {
    'De Aquis': ['De aquaeductu urbis Romae'],
  },
  'Fulgentius of Ruspe': {
    'Ad Felicem Notarium De Trinitate Liber Unus': ['De Trinitate ad Felicem'],
    'Ad Monimum Libri Tres': ['Ad Monimum', 'Ad Monimum libri III'],
    'Ad Trasimundum Regem Vandalorum Libri Tres': ['Ad Trasimundum libri III'],
    'Contra Sermonem Fastidiosi Ariani Ad Victorem Liber Unus': [
      'Contra sermonem Fastidiosi Ariani',
    ],
    'De Fide Seu De Regula Verae Fidei Ad Petrum Liber Unus': ['De Fide ad Petrum'],
    'De Incarnatione Filii Dei Et Vilium Animalium Auctore Ad Scarilam': [
      'De incarnatione Filii Dei ad Scarilam',
    ],
    'De Remissione Peccatorum Ad Euthymium Libri Duo': ['De Remissione Peccatorum'],
    'De Veriate Praedestinationis Et Gratiae Dei': ['De veritate praedestinationis et gratiae Dei'],
    'Epistolae In Unum Corpus Nunc Primum Collactae': ['Epistulae'],
    'Fidei Catholicae Instrumenta [Excerpta]': ['Contra Fabianum fragmenta'],
    'Pro Fide Catholica Adversus Pintam Episcopum Arianum Liber Unus': ['Contra Arianos'],
  },
  'Gellius, Aulus': {
    'Noctes Atticae': ['Auli Gellii Noctes Atticae'],
  },
  'Gorgias': {
    'Testimonia': ['Defense of Palamedes'],
    'Testimonium': ['Encomium of Helen'],
  },
  'Grattius': {
    'Cynegetica': ['Cynegeticon'],
  },
  'Gregory of Nazianzus': {
    'Adversus Eunomianos': ['Oratio XXVII: Theologica I: Adversus Eunomianos'],
    'Christus Patiens [Dub.]': ['Christus Patiens; Tragoedia Christiana, Quae Inscribi Solet'],
    'De Spiritu Sancto': ['Oratio XXXI: Theologica V: De Spiritu sancto'],
    'De Theologia': ['Oratio XXVIII: Theologica II: De theologia'],
  },
  'Gregory of Tours': {
    'Historiae Ecclesiasticae Francorum Libri Decem': ['Gregorytours'],
  },
  'Gregory the Great': {
    'Dialogi': ['Dialogorum Libri IV De Vita Et Miraculis Patrum Italicorum'],
    'Expositio in psalmos paenitentiales': ['In Septem Pslamos Poenitentiales Expositio'],
    'Expositio super Cantica canticorum': ['Super Cantica Canticorum Expositio'],
    'Homiliae in Evangelia': ['Homiliarum In Evangelia Libri Duo'],
    'Homiliae in Ezechielem': ['Homiliarum In Ezechielem Prophetam Libri Duo'],
    'Regula pastoralis': ['Regulae Pastoralis Liber'],
  },
  'Hilary of Poitiers': {
    'Hilarii epistola ad Abram filiam suam': ['Epistula ad Abram filiam'],
    'In Evangelium Matthaei Commentarius': ['Commentarius in Matthaeum'],
    'Liber ad Constantium Imperatorem': ['Ad Constantium Augustum liber secundus'],
    'Liber contra Arianos vel Auxentium': ['Contra Arianos vel Auxentium Mediolanensem'],
    'Liber contra Constantium': ['Contra Constantium imperatorem'],
    'Liber de Synodis seu Fide Orientalium': ['De synodis seu de fide orientalium'],
    'Oratio Synodi Sardicensis ad Constantium Imperatorem': [
      'Ad Constantium Augustum liber primus',
    ],
  },
  'Historia Augusta': {
    'Alexander Severus': ['Severus Alexander'],
    'Antoninus Caracalla': ['Caracalla'],
    'Antoninus Geta': ['Geta'],
    'Antoninus Heliogobalus': ['Elagabalus'],
    'Avidius Casius': ['Avidius Cassius'],
    'Carus et Carinus et Numerianus': ['Carus et al', 'Carus, Carinus, Numerianus'],
    'Clodinus Albinus': ['Clodius Albinus'],
    'Commodus Antoninus': ['Commodus'],
    'De Vita Hadriani': ['Hadrian'],
    'Diadumenus Antoninus': ['Diadumenianus', 'Diadumenus'],
    'Divus Aurelianus': ['Aurelian'],
    'Divus Claudius': ['Claudius'],
    'Firmus Saturninus, Proculus et Bonosus': ['Firmus et al', 'Tyrants'],
    'Gallieni Duo': ['The Two Gallieni'],
    'Gordiani Tres': ['The Three Gordians'],
    'Helius': ['Aelius'],
    'Marcus Antoninus Philosophus': ['Marcus Aurelius'],
    'Maximini Duo': ['Maximini'],
    'Opilius Macrinus': ['Macrinus'],
    'Pescennius Niger': ['Pescenius Niger'],
    'Severus': ['Septimius Severus', 'Septimus Severus'],
    'Tyranni Triginta': ['The Thirty Tyrants', 'Tyranni XXX'],
    'Valeriani Duo': ['The Two Valerians'],
    'Verus': ['L. Verus', 'Lucius Verus'],
  },
  'Horace': {
    'Carmina': ['Odes'],
    'Epodi': ['Epodes'],
    'Satires': ['Sermonum'],
  },
  'Ignatius of Antioch': {
    'Epistulae interpolatae et epistulae suppositiciae (recensio longior) [Sp.]': [
      'Epistolae interpolatae',
    ],
    'Epistulae vii genuinae': ['Epistolae genuinae'],
  },
  'Irenaeus, Saint, Bishop of Lyon': {
    'Libros quinque adversus haereses': ['Adversus haereses', 'Adversus haereses, liber I'],
  },
  'Isidore of Seville': {
    'Allegoriae sacrae Scripturae': ['Allegoriae Quaedam Sacrae Scripturae'],
    'De fide catholica contra Iudaeos': [
      'De Fide Catholica Ex Veteri Et Novo Testamento Contra Judeos',
    ],
    'De natura rerum': ['De Natura Rerum Ad Sisebestum Regem Liber'],
    'De ordine creaturarum': ['De Ordine Creaturarum Liber'],
    'De ortu et obitu patrum': ['De Ortu Et Obitu Patrum Qui In Scriptura Laudibus Efferuntur'],
    'De viris illustribus': ['De Viris Illustribus Liber'],
    'Differentiae': ['Differentiarum Sive De Proprietate Sermonum Libri Duo'],
    'Epistolae': ['Epistulae'],
    'Etymologiarum Libri Viginti': ['Etymologiae'],
    'Historia de regibus Gothorum, Vandalorum et Suevorum': [
      'Historia De Regibus Gothorum. Wandalorum Et Suevorum',
    ],
    'In Libros Veteris Ac Novi Testamenti Proemia': [
      'Prooemia in libros Veteris ac Novi Testamenti',
    ],
    'Quaestiones in Vetus Testamentum': [
      'Mysticorum Expositiones Sacramentorum Seu Quaestiones In Vetus Testamentum',
    ],
    'Sententiarum Libri Tres': ['Sentientiae'],
  },
  'Jerome': {
    'Adversus Helvidium de Mariae virginitate perpetua': [
      'Liber de perpetua virginitate B. Mariae',
    ],
    'Adversus Iovinianum': ['Adversus Jovinianum libri duo'],
    'Commentaria in Abacuc': ['Commentariorum In Abacuc Prophetam Libri Duo'],
    'Commentaria in Abdiam': ['Commentariorum In Abdiam Prophetam Liber Unus'],
    'Commentaria in Aggaeum': ['Commentariorum In Aggeum Prophetam Liber Unus'],
    'Commentaria in Amos': ['Commentariorum In Amos Prophetam Libri Tres'],
    'Commentaria in Danielem': ['Commentariorum In Danielem Prophetam Liber Unus'],
    'Commentaria in Epistolam ad Ephesios': [
      'Commentariorum In Epistolam Beati Pauli Ad Ephesios Libri Tres',
    ],
    'Commentaria in Epistolam ad Galatas': [
      'Commentariorum In Epistolam Beati Pauli Ad Galatas Libri Tres',
    ],
    'Commentaria in Epistolam ad Philemonem': [
      'Commentariorum In Epistolam Beati Pauli Ad Philemonem Liber Unus',
    ],
    'Commentaria in Ezechielem': ['Commentariorum In Ezechielem Prophetam Libri Quatuordecim'],
    'Commentaria in Ioelem': ['Commentariorum In Joelem Prophetam Liber Unus'],
    'Commentaria in Ionam': ['Commentariorum In Jonam Prophetam Liber Unus'],
    'Commentaria in Malachiam': ['Commentariorum In Malachiam Prophetam Liber Unus'],
    'Commentaria in Matthaeum': ['Commentariorum In Evangelium Matthaei Libri Quattuor'],
    'Commentaria in Michaeam': ['Commentariorum In Micheam Prophetam Libri Duo'],
    'Commentaria in Naum': ['Commentariorum In Naum Prophetam Liber Unus'],
    'Commentaria in Osee': ['Commentariorum In Osee Prophetam Libri Tres'],
    'Commentaria in Sophoniam': ['Commentariorum In Sophoniam Prophetam Liber Unus'],
    'Commentaria in Zachariam': ['Commentariorum In Zachariam Prophetam Libri Duo'],
    'Commentariorum In Isaim Prophetam Libri Duodeviginti': ['Commentaria in Isaiam'],
    'Contra Iohannem Hierosolymitanum': ['Liber contra Joan. Hierosolymitanum', 'Contra Ioannem'],
    'Contra Vigilantium': ['Liber contra Vigiliantium'],
    'In Hieremiam Prophetam Libri Sex': ['Commentaria in Ieremiam'],
    'Vita Malchi monachi': ['Life of Malchus'],
    'Vita Sancti Pauli Eremitae': ['Life of Paul'],
  },
  'Justin Martyr': {
    'Apologia I': ['Apologia prima pro Christianis'],
    'Dialogue with Trypho': ['Dialogus cum Tryphone Judaeo'],
  },
  'Justinian': {
    'Codex': ['Codex of Justinian'],
    'Digest': ['Digest of Justinian'],
  },
  'Juvenal': {
    'Saturae': ['Satires'],
  },
  'Lactantius': {
    'Divinarum Institutionum': ['Divinarum Institutionum Liber I'],
  },
  'Leo the Great': {
    'Epistula ad Demetriadem': [
      'Epistola Ad Sacram Virginem Demetriadem Seu De Humilitate Tractatus [Attributus]',
    ],
    'Epistulae': ['Epistolae'],
    'Sermones': ['Sermones In Praecupuis Totius Anni Festivitatibus Ad Romanam Plebem Habiti'],
  },
  'Libanius': {
    'Epistulae': ['Epistulae 1-839'],
  },
  'Livy': {
    'Ab urbe condita': ['Liv'],
    'Periochae': ['Periocha'],
  },
  'Lucan': {
    'Civil War': ['Lucan'],
  },
  'Lucretius': {
    'De Rerum Natura': ['On the Nature of Things'],
  },
  'Marcus Aurelius': {
    'Ad Se Ipsum': ['Thoughts of Marcus Aurelius'],
  },
  'Marius Victorinus': {
    'Ad Iustinum contra duo principia Manichaeorum': [
      'Ad Justinum Manichaeum Contra Duo Principia Manichaeorum',
    ],
    'De generatione divini Verbi': ['De Generatione Divini Verbi. ad Candidum Arianum'],
    'De homoousio recipiendo': ['VICTORINI DE ΟΜΟΟΥΣΙΩ (homoousio) RECIPIENDO.'],
    'De physicis': ['De Physicis Liber'],
    'Hymni': ['De Trinitate Hymni'],
    'In Epistola Pauli ad Galatas': ['In epistulam Pauli ad Galatas'],
    'In Epistolam Pauli ad Ephesios': ['In epistulam Pauli ad Ephesios'],
    'In epistulam Pauli ad Philippenses': ['In Epistola Pauli ad Philippenses Liber Unicus'],
  },
  'Martial': {
    'Epigrammata': ['Mart'],
  },
  'Martin of Braga': {
    'Inscriptiones in Basilicum et Refractorio': ['Versus'],
    'Opuscolum De Superbia': ['Item de Superbia'],
    'Opuscolum Formula De Honestae Vitae': ['Formula Vitae Honestae'],
    'Opuscolum Pro Repellenda Jactantia': ['pro Repellenda Iactantia'],
    'Opusculum De Ira': ['Ira'],
    'Opusculum Exhortatio Humilitatis': ['Exhortatio Humilitatis'],
  },
  'Nemesianus': {
    'Ecloga': ['Eclogues'],
  },
  'Nepos, Cornelius': {
    'Agesilaus': ['Life of Agesilaus'],
    'Alcibiades': ['Life of Alcibiades'],
    'Aristides': ['Life of Aristides'],
    'Atticus': ['Life of Atticus'],
    'Cato': ['Life of Cato'],
    'Chabrias': ['Life of Chabrias'],
    'Cimon': ['Life of Cimon'],
    'Conon': ['Life of Conon'],
    'Datames': ['Life of Datames'],
    'De Regibus': ['On Kings'],
    'Dion': ['Life of Dion'],
    'Epaminondas': ['Life of Epaminondas'],
    'Eumenes': ['Life of Eumenes'],
    'Hamilcar': ['Life of Hamilcar'],
    'Hannibal': ['Life of Hannibal'],
    'Iphicrates': ['Life of Iphicrates'],
    'Lysander': ['Life of Lysander'],
    'Miltiades': ['Life of Miltiades'],
    'Pausanias': ['Life of Pausanias'],
    'Pelopidas': ['Life of Pelopidas'],
    'Phocion': ['Life of Phocion'],
    'Themistocles': ['Life of Themistocles'],
    'Thrasybulus': ['Life of Thrasybulus'],
    'Timoleon': ['Life of Timoleon'],
    'Timotheus': ['Life of Timotheus'],
  },
  'Onasander': {
    'Strategicus': ['Strategikos'],
  },
  'Origen': {
    'Commentarii In Evangelium Joannis': ['Commentaria in Joannem'],
    'Contra Celsum': ['Contra Celsum, libri I–VIII'],
    'Epistula ad Africanum': ['Epistolae Africani et Origenis'],
    'Fragmenta In Lamentationes': ['Selecta in Threnos'],
    'Selecta in Judices': ['Selecta et homiliae in Judices'],
    'Selecta in Psalmos [Dub.]': ['Exegetica in Psalmos'],
  },
  'Orosius': {
    'Commenitorium Orosii ad Augustinum de Errore Priscillianistarum et Origenistarum': [
      'Ad Augustinum Consultatio',
      'Consultatio Sive Commonitorium Ad Sanctum Augustinum',
    ],
    'Historiae Adversum Paganos': ['Orosius'],
  },
  'Ovid': {
    'Epistulae': ['Heroides'],
    'Tristia': ['Ovid: Tristia'],
  },
  'Paulinus of Nola': {
    'Carmina': ['Poems'],
  },
  'Peter Lombard': {
    'Sententiae': ['Sentences, Books I–II'],
  },
  'Petronius': {
    'Satyricon': ['Satiricon'],
  },
  'Pliny, the Elder': {
    'Naturalis Historia': ['Natural History', 'Natural History, Preface'],
  },
  'Pliny, the Younger': {
    'Epistulae': ['Ep'],
  },
  'Plutarch': {
    'Agis and Cleomenes': ['Agis et Cleomenes', 'Agis', 'Cleomenes'],
    'Amatoriae Narrationes': ['Love Stories'],
    'Animine an corporis affectiones sint peiores': ['Affectiones peiores'],
    'Comparationis Aristophanis et Menandri compendium': ['Aristophanes and Menander'],
    'De animae procreatione in Timaeo': ['On the Procreation of the Soul in the Timaeus'],
    'De unius in republica dominatione, populari statu, et paucorum imperio': ['De monarchia'],
    'Instituta Laconia': ['Instituta Laconica'],
    'Lacaenarum Apophthegmata': ['Sayings of Spartan Women'],
    'Platonicae quaestiones': ['Platonic Questions'],
    'Tiberius and Caius Gracchus': ['Tiberius et Gaius Gracchus'],
  },
  'Polycarp': {
    'Epistula ad Philippenses': ['Epistola ad Philippenses; Fragmenta'],
  },
  'Proba': {
    'Cento': ['Centones Virgiliani Ad Testimonium Veteris Et Novi Testamenti'],
  },
  'Prosper of Aquitaine': {
    'De Gratia Dei Et Libero Voluntatis Arbitrio': ['Epistola ad Rufinum'],
    'Liber contra Collatorem': [
      'Pro Defensione Augustini Contra Cassiani Presbyteri Librum / Liber Contra Collatorem / S. PROSPERI AQUITANI DE GRATIA DEI ET LIBERO ARBITRIO a LIBER…',
    ],
    'Liber Sententiarum': ['Sententiarum Ex Operibus Augustini Delibatarum Liber Unus'],
    'Libri Duo De Vocatione Omnium Gentium [Incertus]': ['De Vocatione Omnium Gentium'],
  },
  'Prudentius': {
    'Liber Peristephanon': ['Prud'],
  },
  'Pseudo-Cyprian': {
    'Ad Vigilium de Iudaica Incredulitate': ['De Judaica Incredulitate'],
  },
  'Pseudo-Dionysius': {
    'De caelesti hierarchia': ['The Celestial Hierarchy', 'De angelica hierarchia'],
    'De divinis nominibus': ['On the Divine Names'],
    'De mystica theologia': ['The Mystical Theology'],
    'Epistolae X': ['Epistolas'],
  },
  'Rufinus of Aquileia': {
    'Commentarium In Oseam': ['Commentarius in Oseam'],
    'Commentarius in Amos': ['Commentarius In Amos Prophetam'],
    'Commentarius in Ioel': ['Commentarium In Joel Prophetam'],
    'De benedictionibus patriarcharum': ['De Benedictionibus Patriarcharum Libri Duo'],
    'Historia ecclesiastica': [
      'In Suam Et Eusebii Caesariensis Latinam Ab Eo Factam Historiam / Historia Ecclesiastica',
    ],
    'Historia monachorum': ['Historia Monachorum Seu Liber De Vitis Patrum'],
    'Libellus de fide': ['Libellus De Fide Seu Duodecim Anathematismi [Incertus]'],
    'Liber de fide': ['Provinciae Palestinae Liber De Fide [Incertus]'],
  },
  'Sallust': {
    'Catilinae Coniuratio': ['Bellum Catilinae'],
    'Invective Against Cicero': ['pseudo In Ciceronem'],
    'Speech of Lepidus': ['Histories Oratio Lepidi'],
    'Speech of Philippus': ['Histories Oratio Philippi'],
  },
  'Sedulius': {
    'Hymnus II.': ['A solis ortus cardine'],
  },
  'Seneca': {
    'De Beneficiis': ['On Benefits'],
    'De Brevitate Vitae': ['On the Brevity of Life'],
    'De Clementia': ['On Clemency'],
    'De Ira': ['On Anger'],
    'De Otio': ['On Leisure'],
    'De Providentia': ['On Providence'],
    'De Tranquillitate Animi': ['On Tranquility of the Mind'],
    'De Vita Beata': ['On the Good Life'],
    'Epistulae': ['Epistulae Morales', 'Letters'],
    'Hercules Oetaeus': ['Hercules'],
  },
  'Seneca the Elder': {
    'Controversiae': ['Contr'],
  },
  'Sidonius Apollinaris': {
    'Epistulae': ['Epistularum'],
  },
  'Silius Italicus, Tiberius Catius': {
    'Punica': ['Silius'],
  },
  'Simplicius': {
    'In Aristotelis Physicorum Libros Commentaria': ['In Physicorum Libros Quattuor Priores'],
  },
  'Statius': {
    'Achilleis': ['Achilleid'],
    'Silvae': ['Silvae 1'],
    'Thebais': ['Thebaid'],
  },
  'Suetonius': {
    'Caligula': ['suet.cal'],
    'de Poetis Terence': ['Life of Terence'],
    'de Poetis Vergil': ['Life of Vergil'],
    'Divus Titus': ['Life of Titus'],
    'Divus Vespasianus': ['Life of Vespasian'],
    'Domitianus': ['Domitian'],
    'Galba': ['Life of Galba'],
    'Nero': ['Life of Nero'],
    'Otho': ['Life of Otho'],
    'Tiberius': ['Life of Tiberius'],
    'Vitellius': ['Life of Vitellius'],
  },
  'Sulpicius Severus': {
    'Chronica': ['Chronicles'],
    'Vita Sancti Martini': ['Life of St. Martin'],
  },
  'Tacitus, Cornelius': {
    'Dialogus': ['Dialogus de Oratoribus'],
    'Historiae': ['Histories'],
  },
  'Tatianus': {
    'Oratio ad Graecos': ['Oratio adversus Graecos'],
  },
  'Terence': {
    'Adelphi': ['Adelphoe'],
    'Heautontimorumenos': ['Heauton Timorumenos'],
  },
  'Tertullian': {
    'Ad Martyras': ['Ad Martyres'],
    'Ad Nationes Libri Duo': ['ad Nationes'],
    'Adversus Hermogenem': ['Liber adversus Hermogenem'],
    'Adversus Judaeos Liber': ['Adversus Iudaeos'],
    'Adversus Praxean': ['Adversus Praexean'],
    'Apologeticum': ['Apology'],
    'De Carnis Resurrectione': ['De Resurrectione Carnis'],
    'De Corona': ['Liber De Corona Militis'],
    'De Cultu Feminarum': ['Tertulliani De Cultu Feminarum Libri Duo'],
    'De Exhortatione Castitatis Liber': ['De Exhortatione Castitatis'],
    'De idolatria': ['tertullian.idololatria'],
    'De ieiunio adversus psychicos': ['de Ieiunio'],
    'De Monogamia': ['Liber de Monogamia'],
    'De Oratione': ['Oratione'],
    'De Praescriptionibus Hereticorum': ['De Praescriptione Haereticorum'],
    'De Pudicitia': ['Pudicitia'],
  },
  'Thomas Aquinas': {
    'De ente et essentia': ['St. Thomas Aquinas De Ente et Essentia'],
    'Scriptum': ['Scriptum super libros Sententiarum'],
    'Summa Theologiae, Prima Pars': ['Summa Theologica, Prima Pars Quaestio'],
  },
  'Thomas à Kempis': {
    'De Imitatione Christi': [
      'De Imitatione Christi Liber Primus',
      "L'imitation de Jésus-Christ",
      'The Following of Christ, in Four Books',
      'The Imitation of Christ',
    ],
  },
  'Varro': {
    'De lingua Latina': ['Lingua Latina', 'Lingua Latina, Fragmenta'],
    'Res rusticae': ['de Re Rustica', 'De Agri Cultura', 'Res rusticae, Liber III'],
  },
  'Virgil': {
    'Aeneid': ['P. Vergili Maronis Aeneidos'],
    'Eclogues': ['P. Vergili Maronis Ecloga Prima'],
    'Georgics': ['P. Vergili Maronis Georgicon'],
  },
  'Vitruvius': {
    'On Architecture': ['De architectura'],
  },
};

/// Texts that have the number of another work, or the title of another one or of a
/// collection, by their ids: what they are. Found by comparing the texts themselves.
const textTitles = <String, String>{
  'glaux.0093-010a': 'De odoribus',
  'glaux.0093-010b': 'De signis tempestatum',
  'tmp754.tmp754.opp-lat1': 'Epistola Ad Augustinum', // his letter among those of Augustine
  'stoa0040.stoa015b.opp-lat2': 'Cantici Magnificat Expositio', // not the Commonitorium
  'stoa0040.stoa041.opp-lat2': 'Enchiridion', // not De Fide et Operibus
};
