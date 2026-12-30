/// Titles under which our sources have the same work of an author: the first is that of the
/// texts which have a number for it, or the one to be shown if none has.
///
/// It is asked only for texts without a number. Each line was looked at, and
/// `folio_import/test/work_corpus_test.dart` tells when one leads nowhere.
const workTitles = <String, Map<String, List<String>>>{
  'Acta Joannis': {
    'Acta Joannis': ['Acts of John'],
  },
  'Acta Justini Et Septem Sodalium': {
    'Acta Justini et septem sodalium': ['The Martyrdom of Justin Martyr'],
  },
  'Acta Philippi': {
    'Acta Philippi': ['The Acts of Philip'],
  },
  'Acta Scillitanorum Martyrum': {
    'Acta Scillitanorum martyrum sive passio Sperati et sociorum': [
      'The Passion of the Scillitan Martyrs',
    ],
  },
  'Acta Thomae': {
    'Acta Thomae': ['Acts of Thomas'],
  },
  'Adamnan of Iona': {
    'Vita sancti Columbae': ['Vita S. Columbae'],
  },
  'Aelian': {
    'Varia Historia': ['Various History'],
  },
  'Al-Farabi': {
    'On the Intellect': ['De intellectu et intellecto'],
  },
  'Al-Ghazali': {
    'Kimiya-ye Saʿadat': ['The Alchemy of Happiness'],
  },
  'Albert the Great': {
    'Commentarius in Libros Sententiarum': ['Commentarii in I Sententiarum'],
    'Summa Theologica': ['Summa theologiae II'],
  },
  'Albinus': {
    'Introductio in Platonem': ["Introduction to Plato's Dialogues"],
  },
  'Alcuin': {
    'De rhetorica et virtutibus': ['Disputatio de Rhetorica'],
    'Propositiones ad acuendos iuvenes': ['Propositiones'],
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
    'Apologia Prophetae David Ad Theodosium Augustum': [
      'Apologia prophetae David',
    ],
    'De Benedictionibus Patriarcharum Liber Unus': [
      'De benedictionibus patriarcharum',
    ],
    'De Excessu Fratris Sui Satyri Libri Duo': [
      'De excessu fratris sui Satyri',
      'On the Decease of His Brother Satyrus',
    ],
    'De Fide Ad Gratianum Augustum Libri Quinque': [
      'De fide ad Gratianum',
      'Exposition of the Christian Faith',
    ],
    'De Helia et Ieiunio': ['De Elia et ieiunio'],
    'De Iacob': ['De Iacob et vita beata'],
    'De Incarnationis Dominicae Sacramento Liber Unus': [
      'De incarnationis dominicae sacramento',
    ],
    'De Institutione Virginis Et Sanctae Mariae Virginitate Perpetua': [
      'De institutione virginis',
    ],
    'De Joseph': ['De Ioseph patriarcha'],
    'De Mysteriis Liber Unus': ['De mysteriis', 'On the Mysteries'],
    'De Nabuthae': ['De Nabuthe Iezraelita'],
    'De Noe': ['De Noe et arca'],
    'De Officiis Ministrorum Libri Tres': [
      'De officiis ministrorum',
      'On the Duties of the Clergy',
    ],
    'De Sacramentis Liber Sex': ['De sacramentis'],
    'De Viduis Liber Unus': ['De viduis', 'Concerning Widows'],
    'De Virginibus Ad Marcellinam Sororem Sua Libri Tres': [
      'De virginibus',
      'Concerning Virgins',
    ],
    'De Virginitate Liber Unus': ['De virginitate'],
    'Epistolae Prima Classis': ['Epistulae I–LXIII'],
    'Epistolae Secunda Classis': ['Epistulae LXIV–XCI'],
    'Exhortatio Virginitatis Liber Unus': ['Exhortatio virginitatis'],
    'Explanatio Psalmorum XII': ['Enarrationes in XII psalmos Davidicos'],
    'Expositio Evangelii secundum Lucan': [
      'Expositio Evangelii secundum Lucam',
    ],
    'Expositio Psalmi CXVIII': ['Expositio in psalmum CXVIII'],
    'Hymni': ['Hymni Ambrosio attributi'],
    'De paenitentia': ['Concerning Repentance'],
    'De Spiritu sancto': ['On the Holy Spirit'],
  },
  'Ambrosiaster': {
    'Commentaria in Epistolam ad Colossenses': [
      'In Epistolam Beati Pauli Ad Colossenses',
    ],
    'Commentaria in Epistolam ad Corinthios Primam': [
      'In Epistolam Beati Pauli Ad Corinthios Primam',
    ],
    'Commentaria in Epistolam ad Corinthios Secundam': [
      'In Epistolam Beati Pauli Ad Corinthios Secundam',
    ],
    'Commentaria in Epistolam ad Ephesios': [
      'In Epistolam Beati Pauli Ad Ephesios',
    ],
    'Commentaria in Epistolam ad Galatas': [
      'In Epistolam Beati Pauli Ad Galatas',
    ],
    'Commentaria in Epistolam ad Philippenses': [
      'In Epistolam Beati Pauli Ad Philippenses',
    ],
    'Commentaria in Epistolam ad Romanos': [
      'In Epistolam Beati Pauli Ad Romanos',
    ],
    'Commentaria in Epistolam ad Thessalonicenses Primam': [
      'In Epistolam Beati Pauli Ad Thessalonicenses Primam',
    ],
    'Commentaria in Epistolam ad Thessalonicenses Secundam': [
      'In Epistolam Beati Pauli Ad Thessalonicenses Secundam',
    ],
    'Commentaria in Epistolam ad Timotheum Primam': [
      'In Epistolam Beati Pauli Ad Timotheum Primam',
    ],
    'Commentaria in Epistolam ad Timotheum Secundam': [
      'In Epistolam Beati Pauli Ad Timotheum Secundam',
    ],
    'Commentaria in Epistolam ad Titum': ['In Epistolam Beati Pauli Ad Titum'],
  },
  'Ammianus Marcellinus': {
    'Res Gestae': ['Ammianus'],
  },
  'Antisthenes': {
    'Declamationes': ['Ajax'],
    'Fragmenta varia': ['Odysseus'],
  },
  'Aphrahat': {
    'Demonstration 1: On Faith': ['Demonstration 1, Of Faith'],
    'Demonstration 5: On Wars': ['Demonstration 5, Of Wars'],
    'Demonstration 6: On the Bnay Qyama': ['Demonstration 6, Of Monks'],
    'Demonstration 8: On the Resurrection of the Dead': [
      'Demonstration 8, Of the Resurrection of the Dead',
    ],
    'Demonstration 10: On Shepherds': ['Demonstration 10, Of Pastors'],
    'Demonstration 17: On the Messiah, that he is the Son of God': [
      'Demonstration 17, Of Christ the Son of God',
    ],
    'Demonstration 21: On Persecution': ['Demonstration 21, Of Persecution'],
    'Demonstration 22: On Death and the Last Times': [
      'Demonstration 22, Of Death and the Latter Times',
    ],
  },
  'Apocalypsis Sedrach': {
    'Apocalypsis Sedrach': ['The Apocalypse of Sedrach'],
  },
  'Apophthegmata Patrum': {
    'Apophthegmata Patrum': ['The Sayings of the Fathers'],
  },
  'Apuleius': {
    'Apologia': ['Apology'],
  },
  'Archimedes': {
    'Dimensio circuli': ['On the Measurement of the Circle'],
  },
  'Aristeae Epistula': {
    'Aristeae epistula ad Philocratem': ['The Letter of Aristeas'],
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
    'Analytica posteriora': ['Posterior Analytics'],
    'Parts of Animals': ['Book of Animals II: Parts of Animals'],
    'Generation of Animals': ['Book of Animals III: Generation of Animals'],
    'Metaphysics': ['Metaphysics fragm.'],
    'Meteorologica': ['Meteorology 1–3'],
  },
  'Arnobius': {
    'Adversus Nationes': [
      'Arnobii adversus nationes Libri VII',
      'Disputationes adversus gentes',
      'Against the Heathen',
    ],
  },
  'Arnobius the Younger': {
    'Commentarii in Psalmos': ['Commentarii In Pslamos'],
  },
  'Athanasius of Alexandria': {
    'De Incarnatione Verbi': ['Oratio de incarnatione Verbi'],
    'Oratio quarta contra Arianos [Sp.]': ['Oratio IV contra Arianos'],
    'Vita S. Antonii': ['The Life of Anthony'],
  },
  'Athenaeus of Naucratis': {
    'Deipnosophistae': [
      'Lib. I-VI',
      'Lib. VII-XII',
      'Lib. XIII-XV. Summaria et Indices',
    ],
  },
  'Athenagoras': {
    'De Resurrectione': [
      'De resurrectione mortuorum',
      'The Resurrection of the Dead',
    ],
    'Legatio sive Supplicatio pro Christianis': [
      'Legatio pro Christianis',
      'A Plea for the Christians',
    ],
  },
  'Attar of Nishapur': {
    'Manteq al-Teyr': ['Bird-Parliament'],
  },
  'Augustine': {
    'Collatio Cum Maximino Arianorum Episcopum': [
      'Collatio cum Maximino episcopo Arianorum',
    ],
    'Confessiones': ['Confessions', 'The Confessions'],
    'Contra Cresconium': ['Contra Cresconium grammaticum Donatistam'],
    'Contra Duas Epistulas Pelegianorum': [
      'Contra duas epistolas Pelagianorum',
      'Against Two Letters of the Pelagians',
    ],
    'Contra epistulam fundamenti': [
      'Contra epistolam Manichaei quam vocant fundamenti',
      'Contra epistolam Manichaei',
      'Against the Epistle of Manichæus, Called Fundamental',
    ],
    'Contra Epistulam Parmeniani': ['Contra epistolam Parmeniani'],
    'Contra Faustum': [
      'Contra Faustum Manichaeum',
      'Reply to Faustus the Manichæan',
    ],
    'Contra Felicem': ['De actis cum Felice Manichaeo'],
    'Contra Fortunatum': [
      'Contra Fortunatum Manichaeum',
      'Acts or Disputation Against Fortunatus the Manichæan',
    ],
    'Contra Gaudentium Donatistarum Episcopum': ['Contra Gaudentium'],
    'Contra Iulianum opus imperfectum': [
      'Contra Secundam Juliani Responsionem',
    ],
    'Contra Maximinum Haereticum Arianorum Episcopum': [
      'Contra Maximinum episcopum Arianorum',
    ],
    'Contra Partem Donati Post Gesta': [
      'Ad Donatistas Post Collationem',
      'Post collationem ad Donatistas',
    ],
    'Contra Priscillianistas Et Origenistas Ad Orosium': [
      'Contra Priscillianistas et Origenistas',
    ],
    'Contra Secundinum': ['Contra Secundinum Manichaeum'],
    'De Baptismo': [
      'De baptismo contra Donatistas',
      'On Baptism, Against the Donatists',
    ],
    'De Catechizandis Rudibus': ['On the Catechising of the Uninstructed'],
    'De Cura pro Mortuis Gerenda ad Paulinum Episcopum': [
      'De cura pro mortuis gerenda',
      'On Care to Be Had for the Dead',
    ],
    'De diversis quaestionibus octoginta tribus': [
      'Eighty-Three Different Questions',
    ],
    'De Doctrina Christiana Libri Quatuor': [
      'De doctrina Christiana',
      'On Christian Doctrine',
    ],
    'De Genesi Ad Litteram Imperfectus Liber': [
      'Liber imperfectus de Genesi ad litteram',
    ],
    'De Genesi Contra Manichaeos Libri Duo': ['De Genesi contra Manichaeos'],
    'De Gratia Christi': [
      'De gratia Christi et de peccato originali',
      'On the Grace of Christ',
    ],
    'De gratia et libero arbitrio': [
      'De Gratia Et Libero Arbitrio Ad Valentinum',
      'On Grace and Free Will',
    ],
    'De Musica Libri Sex': ['De musica'],
    'De Natura et Origine Animae': [
      'De anima et eius origine',
      'On the Soul and its Origin',
    ],
    'De Peccatorum Meritis et Remissione et de Baptismo Parvulorum': [
      'De peccatorum meritis et remissione',
      'On the Merits and Forgiveness of Sins, and on the Baptism of Infants',
    ],
    'De praedestinatione sanctorum': [
      'De Praedestinatione Sanctorum. Admonitio Petita Ex Lovaniensium Editione',
      'On the Predestination of the Saints',
    ],
    'De Sermone Domini In Monte Secundum Matthaeum': [
      'De sermone Domini in monte',
      'Our Lord’s Sermon on the Mount',
    ],
    'De Spiritu et Littera': [
      'On the Spirit and the Letter; An Epistle to Marcellinus',
      'On the Spirit and the Letter',
    ],
    'Du Duabus Animabus': [
      'De duabus animabus',
      'On Two Souls, Against the Manichæans',
    ],
    'Epistolae Ad Galatas Expositionis Liber Unus': [
      'Expositio Epistolae ad Galatas',
    ],
    'Epistolae Ad Romanos Inchoata Expositio': [
      'Expositio inchoata Epistolae ad Romanos',
    ],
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
      'Ten Homilies on the First Epistle of John',
    ],
    'In Evangelium Joannis Tractatus CXXIV': [
      'In Evangelium Ioannis Tractatus',
      'In Iohannis evangelium tractatus CXXIV',
      'Tractates on the Gospel According to St. John',
    ],
    'Liber de Unico Baptismo': ['De unico baptismo contra Petilianum'],
    'Principia Dialecticae': ['de Dialectica'],
    'Quaestiones in Heptateuchum': ['Quaestionum in heptateuchum'],
    'Quaestionum Evangeliorum Libri Duo': ['Quaestiones Evangeliorum'],
    'Regula ad Servos Dei': ['Regula', 'Rule of St. Augustine'],
    'Retractationum': ['Retractationes', 'Retractionum'],
    'Sermo ad Caesariensis Ecclesiae Plebem': [
      'Sermo ad plebem ecclesiae Caesareensis',
    ],
    'Sermo de Rusticiano subdiacono': [
      'De Rusticiano Subdiacono A Donatistis Rebaptizato [Incertus]',
    ],
    'Sermones Ad Populum. Classis II. De Tempore': ['Sermones de tempore'],
    'Sermones Ad Populum. Classis III. De Sanctis': ['Sermones de sanctis'],
    'Sermones Ad Populum. Classis IIII. De Diversis': ['Sermones de diversis'],
    'Sermones. De Symbolo Ad Catechumenos': [
      'De symbolo ad catechumenos sermo I',
      'On the Creed: A Sermon to the Catechumens',
    ],
    'Sermones. De Urbis Excidio': ['De excidio urbis'],
    'Sermones. De Utilitate Jejuni Sermo': ['De utilitate ieiunii'],
    'Sermones. Sermo De Disciplina Christiana': ['De disciplina Christiana'],
    'Tractatus Adversus Judaeos': ['Adversus Iudaeos'],
    'De Fide et Symbolo': ['A Treatise on Faith and the Creed'],
    'Contra Mendacium': ['Against Lying'],
    'Contra Litteras Petiliani': [
      'Answer to the Letters of Petilian, the Donatist',
    ],
    'De Fide Rerum Quae Non Videntur': ['Concerning Faith of Things Not Seen'],
    'De Perfectione Iustitiae Hominis': [
      'Concerning Man’s Perfection in Righteousness',
    ],
    'De Natura Boni': ['Concerning the Nature of Good, Against the Manichæans'],
    'Enarrationes in Psalmos': ['Expositions on the Book of Psalms'],
    'Epistulae': [
      'Letters',
      'Two Letters to Valentinus and the Monks of Adrumetum',
    ],
    'De Sancta Virginitate': ['Of Holy Virginity'],
    'De Opere Monachorum': ['Of the Work of Monks'],
    'De Continentia': ['On Continence'],
    'De Mendacio': ['On Lying'],
    'De Nuptiis et Concupiscentia': ['On Marriage and Concupiscence'],
    'De Natura et Gratia': ['On Nature and Grace'],
    'De Peccato Originali': ['On Original Sin'],
    'De Patientia': ['On Patience'],
    'De Correptione Et Gratia': ['On Rebuke and Grace'],
    'De Dono Perseverantiae': ['On the Gift of Perseverance'],
    'De bono coniugali': ['On the Good of Marriage'],
    'De Bono Viduitatis': ['On the Good of Widowhood'],
    'De Trinitate': ['On the Holy Trinity'],
    'De Moribus Ecclesiae Catholicae et de Moribus Manichaeorum': [
      'On the Morals of the Catholic Church',
      'On the Morals of the Manichæans',
    ],
    'De Gestis Pelagii': ['On the Proceedings of Pelagius'],
    'De Utilitate Credendi': ['On the Profit of Believing'],
    'De civitate dei': ['The City of God'],
    'Enchiridion': ['The Enchiridion'],
    'De Consensu Evangelistarum': ['The Harmony of the Gospels'],
    'Soliloquiorum Libri Duo': ['Two Books of Soliloquies'],
    'Meditationum [Incertus]': ['Meditations [Incertus]'],
    'Soliloquiorum Animae Ad Deum [Incertus]': [
      'Soliloquies of the Soul to God [Incertus]',
    ],
    'Manuale [Incertus]': ['Manual [Incertus]'],
  },
  'Ausonius, Decimus Magnus': {
    'D. Magni Ausonii Opuscula': ['Opera quae exstant praefatunculae'],
  },
  'Bardaisan': {
    'Book of the Laws of the Countries: Dialogue on Fate of Bardaisan of Edessa':
        ['The Book of the Laws of the Countries'],
  },
  'Barnabae Epistula': {
    'The Epistle of Barnabas': ['Epistola catholica S. Barnabae'],
  },
  'Bartholomaeus Anglicus': {
    'De proprietatibus rerum': ['On the Properties of Things'],
  },
  'Basil of Caesarea': {
    'De legendis gentilium libris': ['Homilia XXII ad adolescentes'],
    'Epistulae': ['Epistolae I-CCCLXVI', 'Letters'],
    'De Spiritu sancto': ['On the Holy Spirit'],
    'Homiliae IX in Hexaemeron': ['The Hexæmeron'],
  },
  'Bede': {
    'Ecclesiastical History of the English Nation': [
      'Historia ecclesiastica gentis Anglorum',
      'Ecclesiastical History of England',
    ],
  },
  'Benedict of Nursia': {
    'Regula': ['Die Regel des hl. Benedikt'],
  },
  'Benedictus de Spinoza': {
    'Ethica': ['Ethics', 'Éthique'],
    'Tractatus de intellectus emendatione': [
      'On the Improvement of the Understanding',
    ],
  },
  'Blaise Pascal': {
    'Pensées': ['The Thoughts of Blaise Pascal'],
  },
  'Boethius': {
    'Analytica posteriora Aristotelis Latine versa': [
      'Posteriorum Analyticorum Aristotelis Libri Duo',
    ],
    'Analytica priora Aristotelis Latine versa': [
      'Priorum Analyticorum Aristotelis Libri Duo',
    ],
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
    'In Isagogen Porphyrii, editio prima': [
      "First Commentary on Porphyry's Isagoge",
      'In Prophyrium Dialogi A Victorino Translati',
    ],
    'In Isagogen Porphyrii, editio secunda': [
      "Second Commentary on Porphyry's Isagoge",
      'Commentarii In Porphyrium A Se Translatum',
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
    'Quomodo Substantiae in Eo Quod Sint Bonae Sint Cum Non Sint Substantialia Bona':
        [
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
    'Utrum Pater Et Filius Ac Spiritus Sanctus De Divinitate Substantialiter Praedicentur Liber':
        [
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
    'Lignum vitae': ['Der Lebensbaum'],
  },
  'Caesar': {
    'Civil War': ['De bello civili'],
    'De Bello Africo': ['African War'],
    'De Bello Alexandrino': ['Alexandrian War', 'Bellum Alexandrinum'],
    'De Bello Hispaniensi': ['Spanish War'],
    'Gallic War': ['De bello Gallico'],
  },
  'Calpurnius Siculus': {
    'Bucolica': ['Eclogues'],
  },
  'Cassiodorus': {
    'Chronicon': ['Chronicum Ad Theodorum Regem'],
    'Complexiones in Epistulas, Actus apostolorum et Apocalypsin': [
      'Complexiones In Epistollis Apostolorum',
    ],
    'Variae': [
      'Variarum Libri Duodecim',
      'Variae, Praefatio',
      'Cassiodori Senatoris Variae',
    ],
  },
  'Cato, Marcus Porcius': {
    'De agricultura': ['De Agri Cvltvra'],
  },
  'Cebes': {
    'Cebetis tabula': ['The Table of Cebes'],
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
    'Pro C. Rabirio Perduellionis Reo Ad Quirites': [
      'Pro Rabiro Perduellionis',
    ],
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
    'Panegyricus de quarto consulatu Honorii Augusti': [
      'De IV Consulatu Honorii',
    ],
    'Panegyricus de sexto consulatu Honorii Augusti': [
      'De VI Consulatu Honorii',
    ],
    'Panegyricus de tertio consulatu Honorii Augusti': [
      'De III Consulatu Honorii',
    ],
    'Panegyricus dictus Manlio Theodoro consuli': ['Manlio Theodoro'],
    'Panegyricus dictus Probino et Olybrio consulibus': [
      'Panegyricus Dictus Olybrio et Probino Consulibus',
      'Probino et Olybrio',
    ],
  },
  'Clement of Alexandria': {
    'Eclogae propheticae': [
      'Eclogae ex Scripturis propheticis',
      'Excerpts of Theodotus, or Selections from the Prophetic Scriptures',
    ],
    'Paedagogus': ['Paedagogus, libri I–III, and the hymns', 'The Instructor'],
    'Protrepticus': ['Protrepticus ad gentes', 'Exhortation to the Heathen'],
    'Stromata': [
      'Stromata, libri I–IV',
      'Stromata, libri V–VIII',
      'The Stromata, or Miscellanies',
    ],
    'Quis Dis Salvetur': ['Who Is the Rich Man That Shall Be Saved?'],
  },
  'Clement of Rome': {
    'The First Epistle of Clement to the Corinthians': [
      'First Epistle to the Corinthians',
    ],
    'The Second Epistle of Clement to the Corinthians': [
      'The Second Epistle of Clement, an Ancient Homily',
      'Second Epistle to the Corinthians',
    ],
    'Homiliae [Sp.]': ['The Clementine Homilies', 'Pseudo-Clementine Homilies'],
    'Epistulae de virginitate [Sp.]': ['Two Epistles Concerning Virginity'],
    'The Recognitions of Clement': ['Pseudo-Clementine Recognitions'],
  },
  'Columbanus': {
    'Epistulae': ['Epistolae Sex Ad Diversos'],
    'Instructiones': ['Instructiones Variae Vulgo Dictae Semones'],
    'Regula coenobialis': ['Regula Coenobialis [Ex Gallandii Biblioth]'],
  },
  'Columella, Lucius Junius Moderatus': {
    'Res Rustica': ['de Re Rustica'],
  },
  'Commodianus': {
    'Carmen Apologeticum': ['Carmen de Duobus Populis'],
    'Instructiones': ['The Instructions'],
  },
  'Constitutiones Apostolorum': {
    'Constitutiones apostolicae': ['Constitutions of the Holy Apostles'],
  },
  'Curtius Rufus': {
    'Historiarum Alexandri Magni': [
      'Historiae Alexandri Magni',
      'History of Alexander the Great',
    ],
  },
  'Cyprian': {
    'De exhortatione martyrii ad Fortunatum': [
      'De Exhortatione Martyrii',
      'Exhortation to Martyrdom, Addressed to Fortunatus',
    ],
    'De habitu virginum': [
      'De Disciplina et Habitu Virginum Liber',
      'On the Dress of Virgins',
    ],
    'De idolorum vanitate': [
      'Quod Idola Dii non sint',
      'On the Vanity of Idols',
    ],
    'De mortalitate': ['De Mortalite', 'On the Mortality'],
    'De oratione dominica': ['De Dominica Oratione', 'On the Lord’s Prayer'],
    'De unitate ecclesiae': [
      'De Unitate Ecclesiae Catholicae Liber',
      'On the Unity of the Church',
    ],
    'Epistulae': ['Epistolae', 'The Epistles'],
    'Testimonia adversus Iudaeos': [
      'Testimoniorum Libri Tres adversus Judaeos',
      'Testimonies Against the Jews',
    ],
    'Ad Demetrianum': ['An Address to Demetrianus'],
    'De Zelo et Livore': ['On Jealousy and Envy'],
    'De Bono Patientiae': ['On the Advantage of Patience'],
    'De Lapsis': ['On the Lapsed'],
    'De Opere et Eleemosynis': ['On Works and Alms'],
    'Sententiae Episcoporum': [
      'The Seventh Council of Carthage, Concerning the Baptism of Heretics',
    ],
  },
  'Cyril of Jerusalem': {
    'Catecheses mystagogicae I-V': ['Five Lectures on the Mysteries'],
    'Procatechesis': [
      'Procatechesis, or Prologue to the Catechetical Lectures',
    ],
    'Catecheses illuminandorum I-XVIII': ['The Catechetical Lectures'],
  },
  'David Hume': {
    'Dialogues Concerning Natural Religion': [
      'Dialogues sur la religion naturelle',
    ],
  },
  'Dexippus': {
    'In Aristotelis Categorias Commentarium': [
      'In Aristotelis Categorias dubitationes et solutiones',
    ],
  },
  'Didache': {
    'Didache': ['The Teaching of the Twelve Apostles'],
  },
  'Dio Chrysostom': {
    'Orationes': ['Discourses'],
  },
  'Dionysius Periegetes': {
    'Orbis Descriptio': ['Description of the World'],
  },
  'Domingo de Soto': {
    'De natura et gratia': [
      'De natura et gratia libri III, cum Apologia contra Catharinum',
    ],
  },
  'Egeria': {
    'S. Silviae Peregrinatio': ['Itinerarium', 'The Pilgrimage of Etheria'],
  },
  'Einhard': {
    'Vita Caroli Magni': ['Life of Charlemagne', 'Einhardi Vita Karoli Magni'],
  },
  'Ennodius': {
    'Panegyricus Theodorico Regi Dictus': ['Panegyricus Regi Theoderico'],
    'Epistulae': ['Epistolae'],
  },
  'Ephrem the Syrian': {
    'Nativity': ['Hymns on the Nativity'],
    'Nisibis': ['The Nisibene Hymns'],
  },
  'Epistula Ad Diognetum': {
    'Epistula ad Diognetum': ['Epistle to Diognetus', 'Epistola ad Diognetum'],
  },
  'Erasmus': {
    'The Praise of Folly': ['Éloge de la folie'],
  },
  'Eucherius of Lyon': {
    'De Laude Heremi': ['De laude eremi'],
    'Epistola paraenetica': ['Epistola Paraenetica Ad Valerianum Cognatum'],
    'Formulae spiritalis intelligentiae': [
      'Formulae Spiritalis Intellegentiae',
    ],
  },
  'Eugippius': {
    'Excerpta ex Operibus Augustini': ['Thesaurus ex S. Augustini operibus'],
    'Vita Sancti Severini': [
      'Life of Saint Severinus',
      'Vita S. Severini',
      'Eugippii Vita sancti Severini',
      'Eugippii Vita Severini',
    ],
  },
  'Eunapius': {
    'Vitae Sophistarum': ['Lives of the Philosophers and Sophists'],
  },
  'Eunomius': {
    'Liber apologeticus': ['The First Apology'],
  },
  'Epiphanius': {
    'Anacephalaeosis [Sp.]': ['Anacephalaeosis'],
  },
  'Eusebius of Caesarea': {
    'Epistola ad Carpianum and the Canones evangeliorum': [
      'To Carpianus, on the Gospel Canons',
    ],
    'Generalis elementaria introductio': ['Eclogae propheticae'],
    'Historia Ecclesiastica': ['Ecclesiastical History'],
    'Vita Constantini': ['De vita Constantini'],
  },
  'Eutropius': {
    'Breviarium historiae romanae': ['Breviary of Roman History'],
  },
  'Fakhr al-Dīn al-Rāzī': {
    'Mafātīḥ al-ghayb': ['Mafātīḥ al-ġayb'],
  },
  'Faustus of Riez': {
    'De gratia Dei et libero arbitrio': ['De Gratia Libri Duo'],
    'Epistulae': ['Epistulae.', 'Epistolae'],
  },
  'Florus, Lucius Annaeus': {
    'Epitome Rerum Romanorum': [
      'Epitome',
      'Epitome of Roman Wars',
      'Epitome of Roman History',
    ],
  },
  'Francis of Mayronis': {
    'In quatuor libros Sententiarum; quodlibeta; tractatus': [
      'Commentarium in quattuor libros Sententiarum',
    ],
  },
  'François de La Rochefoucauld': {
    'Réflexions ou sentences et maximes morales': [
      'Maximes et réflexions morales',
      'Reflections; or Sentences and Moral Maxims',
    ],
  },
  'Fredegarius': {
    'Chronicon': [
      'Chronicum Sive Appendix Ad Gregorii Turonensis Historiam Francorum',
      'Fredegarii et aliorum Chronica. Vitae sanctorum',
    ],
  },
  'Friedrich Nietzsche': {
    'Also sprach Zarathustra': [
      'Ainsi parlait Zarathoustra',
      'Thus Spake Zarathustra',
    ],
    'Beyond Good and Evil': ['Par delà le bien et le mal'],
  },
  'Frontinus': {
    'De Aquis': ['De aquaeductu urbis Romae'],
    'Strategemata': ['Stratagems'],
  },
  'Fulgentius of Ruspe': {
    'Ad Felicem Notarium De Trinitate Liber Unus': ['De Trinitate ad Felicem'],
    'Ad Monimum Libri Tres': ['Ad Monimum', 'Ad Monimum libri III'],
    'Ad Trasimundum Regem Vandalorum Libri Tres': ['Ad Trasimundum libri III'],
    'Contra Sermonem Fastidiosi Ariani Ad Victorem Liber Unus': [
      'Contra sermonem Fastidiosi Ariani',
    ],
    'De Fide Seu De Regula Verae Fidei Ad Petrum Liber Unus': [
      'De Fide ad Petrum',
    ],
    'De Incarnatione Filii Dei Et Vilium Animalium Auctore Ad Scarilam': [
      'De incarnatione Filii Dei ad Scarilam',
    ],
    'De Remissione Peccatorum Ad Euthymium Libri Duo': [
      'De Remissione Peccatorum',
    ],
    'De Veriate Praedestinationis Et Gratiae Dei': [
      'De veritate praedestinationis et gratiae Dei',
    ],
    'Epistolae In Unum Corpus Nunc Primum Collactae': ['Epistulae'],
    'Fidei Catholicae Instrumenta [Excerpta]': ['Contra Fabianum fragmenta'],
    'Pro Fide Catholica Adversus Pintam Episcopum Arianum Liber Unus': [
      'Contra Arianos',
    ],
  },
  'Gabriel Biel': {
    'Commentarius in Libros Sententiarum': ['Commentary on the Sentences'],
  },
  'Galen': {
    'In Hippocratis Aphorismos Commentarii VII': [
      'Commentary on Hippocrates’ Aphorisms',
      'Commentary on Hippocratic Aphorisms',
    ],
    'De crisibus': ['On Crises'],
    'De diebus decretoriis': ['On Critical Days'],
    'De elementis ex Hippocrate': ['On the Elements'],
    'De inaequali intemperie': ['On Unbalanced Temperament'],
    'De locis affectis': ['On Affected Parts'],
    'De methodo medendi': ['The Great Art'],
    'De pulsibus ad tirones': ['On the Pulse for Beginners'],
    'De simplicium medicamentorum temperamentis ac facultatibus I-VI': [
      'On Simple Medicines 1–5',
      'On Simple Medicines 6',
    ],
    'De temperamentis': ['On the Temperaments'],
    'De tremore, palpitatione, convulsione et rigore': ['On Tremor'],
    'De usu pulsuum': ['On the Use of Breathing'],
  },
  'Gaudentius of Brescia': {
    'Tractatus Vel Sermones Qui Exstant': ['Sermones'],
  },
  'Gellius, Aulus': {
    'Noctes Atticae, Capitula': ['Capitula'],
  },
  'Gildas': {
    'De Excidio Britanniae Liber Querolus': ['On the Ruin of Britain'],
  },
  'Gorgias': {
    'Defense of Palamedes': ['Testimonia'],
    'Encomium of Helen': ['Testimonium'],
  },
  'Grattius': {
    'Cynegetica': ['Cynegeticon'],
  },
  'Gregory of Nazianzus': {
    'Adversus Eunomianos': [
      'Oratio XXVII: Theologica I: Adversus Eunomianos',
      'Oration 27: The First Theological Oration, Against the Eunomians',
    ],
    'Christus Patiens [Dub.]': [
      'Christus Patiens; Tragoedia Christiana, Quae Inscribi Solet',
    ],
    'De Spiritu Sancto': [
      'Oratio XXXI: Theologica V: De Spiritu sancto',
      'Oration 31: The Fifth Theological Oration, On the Holy Spirit',
    ],
    'De Theologia': [
      'Oratio XXVIII: Theologica II: De theologia',
      'Oration 28: The Second Theological Oration, On Theology',
    ],
    'Oratio I: In sanctum Pascha et in tarditatem': [
      'Oration 1: On Easter and His Reluctance',
    ],
    'Oratio II: Apologetica': ['Oration 2: In Defence of His Flight to Pontus'],
    'Oratio III: Ad eos qui ipsum acciverant nec occurrerant': [
      'Oration 3: To Those Who Had Invited Him, and Not Come to Receive Him',
    ],
    'Oratio VII: In laudem Caesarii fratris': [
      'Oration 7: Panegyric on His Brother Cæsarius',
    ],
    'Oratio VIII: In laudem sororis Gorgoniae': [
      'Oration 8: On His Sister Gorgonia',
    ],
    'Oratio XII: Ad patrem, cum ei curam ecclesiae commisisset': [
      'Oration 12: To His Father, When He Had Entrusted to Him the Care of the Church of Nazianzus',
    ],
    'Oratio XVI: In patrem tacentem propter plagam grandinis': [
      'Oration 16: On His Father’s Silence, Because of the Plague of Hail',
    ],
    'Oratio XVIII: Funebris in patrem': [
      'Oration 18: On the Death of His Father',
    ],
    'Oratio XXI: In laudem Athanasii': ['Oration 21: On the Great Athanasius'],
    'Oratio XXXIII: Contra Arianos et de seipso': [
      'Oration 33: Against the Arians, and Concerning Himself',
    ],
    'Oratio XXXIV: In Aegyptiorum adventum': [
      'Oration 34: On the Arrival of the Egyptians',
    ],
    'Oratio XXXVII: In dictum Evangelii: Cum consummasset Jesus hos sermones': [
      'Oration 37: On the Words of the Gospel, “When Jesus Had Finished These Sayings”',
    ],
    'Oratio XXXVIII: In Theophania': [
      'Oration 38: On the Theophany, or Birthday of Christ',
    ],
    'Oratio XXXIX: In sancta Lumina': ['Oration 39: On the Holy Lights'],
    'Oratio XL: In sanctum Baptisma': ['Oration 40: On Holy Baptism'],
    'Oratio XLI: In Pentecosten': ['Oration 41: On Pentecost'],
    'Oratio XLII: Supremum vale': ['Oration 42: The Last Farewell'],
    'Oratio XLIII: Funebris in laudem Basilii Magni': [
      'Oration 43: Funeral Oration on the Great St. Basil',
    ],
    'Oratio XLV: In sanctum Pascha': [
      'Oration 45: The Second Oration on Easter',
    ],
    'Epistolae': ['Select Letters'],
  },
  'Gregory of Nyssa': {
    'Contra Eunomium': ['Against Eunomius'],
    'Contra Eunomium, liber XIIb: In secundum Eunomii librum': [
      'Answer to Eunomius’ Second Book',
    ],
    'Oratio funebris in Meletium episcopum': ['Funeral Oration on Meletius'],
    'Epistolae': ['Letters'],
    "Contra Eunomium: Gregory's letter to Peter of Sebaste and Peter's reply": [
      'Letters on the Books Against Eunomius, to Peter and From Him',
    ],
    'De infantibus praemature abreptis': ['On Infants’ Early Deaths'],
    'Ad Ablabium, quod non sint tres dii': ['On “Not Three Gods”'],
    'In diem luminum': ['On the Baptism of Christ'],
    'Ad Simplicium, de fide': ['On the Faith'],
    'Adversus Macedonianos, de Spiritu sancto': [
      'On the Holy Spirit, Against the Followers of Macedonius',
    ],
    'De hominis opificio': ['On the Making of Man'],
    'De anima et resurrectione': ['On the Soul and the Resurrection'],
    'De virginitate': ['On Virginity'],
    'Oratio catechetica magna': ['The Great Catechism'],
  },
  'Gregory of Tours': {
    'De gloria beatorum confessorum': ['Liber De Gloria Beatorum Confessorum'],
    'De miraculis S. Martini': [
      'De Miraculis Sancti Martini Episcopi',
      'De Virtutibus Sancti Martini Episcopi',
    ],
    'De vita patrum': ['Vitae Patrum'],
    'Historiae Ecclesiasticae Francorum Libri Decem': [
      'Historia Francorum',
      'Gregorii Turonensis Opera. Teil 1: Libri historiarum X',
    ],
  },
  'Gregory the Great': {
    'Dialogi': [
      'Dialogorum Libri IV De Vita Et Miraculis Patrum Italicorum',
      'Dialogues',
    ],
    'Expositio in psalmos paenitentiales': [
      'In Septem Pslamos Poenitentiales Expositio',
    ],
    'Expositio super Cantica canticorum': [
      'Super Cantica Canticorum Expositio',
    ],
    'Homiliae in Evangelia': ['Homiliarum In Evangelia Libri Duo'],
    'Homiliae in Ezechielem': ['Homiliarum In Ezechielem Prophetam Libri Duo'],
    'Regula pastoralis': [
      'Regulae Pastoralis Liber',
      'The Book of Pastoral Rule',
    ],
    'Registri Epistolarum': ['Register of Epistles'],
  },
  'Hafez': {
    'Divan': ['Poems from the Divan of Hafiz', 'The Dīvān', 'Der Diwan'],
  },
  'Heliodorus': {
    'Aethiopica': ['An Ethiopian Story'],
  },
  'Hermas': {
    'The Shepherd of Hermas': ['The Pastor of Hermas'],
  },
  'Herodian': {
    'Ab excessu divi Marci': ['History of the Roman Emperors'],
  },
  'Hilary of Poitiers': {
    'Hilarii epistola ad Abram filiam suam': ['Epistula ad Abram filiam'],
    'In Evangelium Matthaei Commentarius': ['Commentarius in Matthaeum'],
    'Liber ad Constantium Imperatorem': [
      'Ad Constantium Augustum liber secundus',
    ],
    'Liber contra Arianos vel Auxentium': [
      'Contra Arianos vel Auxentium Mediolanensem',
    ],
    'Liber contra Constantium': ['Contra Constantium imperatorem'],
    'Liber de Synodis seu Fide Orientalium': [
      'De synodis seu de fide orientalium',
      'On the Councils',
    ],
    'Oratio Synodi Sardicensis ad Constantium Imperatorem': [
      'Ad Constantium Augustum liber primus',
    ],
    'De Trinitate libri duodecim': ['On the Trinity'],
  },
  'Hincmar of Reims': {
    'De cavendis vitiis et virtutibus exercendis': [
      'Hinkmar von Reims, De cavendis vitiis et virtutibus exercendis',
    ],
  },
  'Hippolytus': {
    'Refutatio Omnium Haeresium': ['The Refutation of All Heresies'],
  },
  'Historia Augusta': {
    'Alexander Severus': ['Severus Alexander'],
    'Antoninus Caracalla': ['Caracalla'],
    'Antoninus Geta': ['Geta'],
    'Antoninus Heliogobalus': ['Elagabalus'],
    'Avidius Casius': ['Avidius Cassius'],
    'Carus et Carinus et Numerianus': [
      'Carus et al',
      'Carus, Carinus, Numerianus',
    ],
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
  'Historia monachorum': {
    'Historia monachorum in Aegypto': ['The Histories of the Monks of Egypt'],
  },
  'Horace': {
    'Carmina': ['Odes'],
    'Epodi': ['Epodes'],
    'Satires': ['Sermonum'],
  },
  'Ignatius of Antioch': {
    'Epistulae interpolatae et epistulae suppositiciae (recensio longior) [Sp.]':
        ['Epistolae interpolatae'],
    'Epistulae vii genuinae': ['Epistolae genuinae'],
  },
  'Immanuel Kant': {
    'Kritik der praktischen Vernunft': [
      'The Critique of Practical Reason',
      'Critique de la raison pratique',
    ],
    'Kritik der reinen Vernunft': [
      'The Critique of Pure Reason',
      'Critique de la raison pure',
    ],
    'Über Pädagogik': ['Traité de pédagogie'],
  },
  'Irenaeus, Saint, Bishop of Lyon': {
    'Libros quinque adversus haereses': [
      'Adversus haereses',
      'Adversus haereses, liber I',
      'Against Heresies',
    ],
  },
  'Isidore of Seville': {
    'Allegoriae sacrae Scripturae': ['Allegoriae Quaedam Sacrae Scripturae'],
    'De fide catholica contra Iudaeos': [
      'De Fide Catholica Ex Veteri Et Novo Testamento Contra Judeos',
    ],
    'De natura rerum': ['De Natura Rerum Ad Sisebestum Regem Liber'],
    'De ordine creaturarum': ['De Ordine Creaturarum Liber'],
    'De ortu et obitu patrum': [
      'De Ortu Et Obitu Patrum Qui In Scriptura Laudibus Efferuntur',
    ],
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
    'Sententiarum Libri Tres': ['Sententiae'],
  },
  'Jacobus de Voragine': {
    'Legenda aurea': ['La Légende dorée'],
  },
  'Jerome': {
    'Adversus Helvidium de Mariae virginitate perpetua': [
      'Liber de perpetua virginitate B. Mariae',
      'The Perpetual Virginity of Blessed Mary',
    ],
    'Adversus Iovinianum': [
      'Adversus Jovinianum libri duo',
      'Against Jovinianus',
    ],
    'Commentaria in Abacuc': ['Commentariorum In Abacuc Prophetam Libri Duo'],
    'Commentaria in Abdiam': ['Commentariorum In Abdiam Prophetam Liber Unus'],
    'Commentaria in Aggaeum': ['Commentariorum In Aggeum Prophetam Liber Unus'],
    'Commentaria in Amos': ['Commentariorum In Amos Prophetam Libri Tres'],
    'Commentaria in Danielem': [
      'Commentariorum In Danielem Prophetam Liber Unus',
    ],
    'Commentaria in Epistolam ad Ephesios': [
      'Commentariorum In Epistolam Beati Pauli Ad Ephesios Libri Tres',
    ],
    'Commentaria in Epistolam ad Galatas': [
      'Commentariorum In Epistolam Beati Pauli Ad Galatas Libri Tres',
    ],
    'Commentaria in Epistolam ad Philemonem': [
      'Commentariorum In Epistolam Beati Pauli Ad Philemonem Liber Unus',
    ],
    'Commentaria in Ezechielem': [
      'Commentariorum In Ezechielem Prophetam Libri Quatuordecim',
    ],
    'Commentaria in Ioelem': ['Commentariorum In Joelem Prophetam Liber Unus'],
    'Commentaria in Ionam': ['Commentariorum In Jonam Prophetam Liber Unus'],
    'Commentaria in Malachiam': [
      'Commentariorum In Malachiam Prophetam Liber Unus',
    ],
    'Commentaria in Matthaeum': [
      'Commentariorum In Evangelium Matthaei Libri Quattuor',
    ],
    'Commentaria in Michaeam': [
      'Commentariorum In Micheam Prophetam Libri Duo',
    ],
    'Commentaria in Naum': ['Commentariorum In Naum Prophetam Liber Unus'],
    'Commentaria in Osee': ['Commentariorum In Osee Prophetam Libri Tres'],
    'Commentaria in Sophoniam': [
      'Commentariorum In Sophoniam Prophetam Liber Unus',
    ],
    'Commentaria in Zachariam': [
      'Commentariorum In Zachariam Prophetam Libri Duo',
    ],
    'Commentariorum In Isaim Prophetam Libri Duodeviginti': [
      'Commentaria in Isaiam',
    ],
    'Contra Iohannem Hierosolymitanum': [
      'Liber contra Joan. Hierosolymitanum',
      'Contra Ioannem',
      'To Pammachius Against John of Jerusalem',
    ],
    'Contra Vigilantium': ['Liber contra Vigiliantium', 'Against Vigilantius'],
    'Epistolae': ['Epistulae I-X', 'Letters'],
    'In Hieremiam Prophetam Libri Sex': ['Commentaria in Ieremiam'],
    'Vita Malchi monachi': [
      'Life of Malchus',
      'The Life of Malchus, the Captive Monk',
    ],
    'Vita Sancti Pauli Eremitae': [
      'Life of Paul',
      'The Life of Paulus the First Hermit',
    ],
    'Dialogus adversus Pelagianos': ['Against the Pelagians'],
    'Dialogus contra Luciferianos': ['The Dialogue Against the Luciferians'],
    'Vita Sancti Hilarionis': ['The Life of St. Hilarion'],
  },
  'John Capreolus': {
    'Defensiones theologiae Thomae Aquinatis': [
      'Commentarius in libros Sententiarum',
    ],
  },
  'John Cassian': {
    'Collationes': ['Conlationes Patrum', 'The Conferences'],
    'De coenobiorum institutis': [
      'Institutiones',
      'The Institutes of the Cœnobia',
    ],
    'De incarnatione Christi': [
      'De Incarnatione Domini Contra Nestorum',
      'On the Incarnation of the Lord, Against Nestorius',
    ],
  },
  'John Chrysostom': {
    'Ad Theodorum lapsum': ['An Exhortation to Theodore After His Fall'],
    'Commentarius in Epistolam ad Galatas': ['Commentary on Galatians'],
    "Epistolae ad Innocentium papam, with Innocent's letters": [
      'Correspondence with Innocent, Bishop of Rome',
    ],
    'Homiliae in Epistolam ad Colossenses': ['Homilies on Colossians'],
    'Homiliae in Epistolam ad Ephesios': ['Homilies on Ephesians'],
    'Homiliae in Epistolam I ad Corinthios': ['Homilies on First Corinthians'],
    'Homiliae in Epistolam I ad Thessalonicenses': [
      'Homilies on First Thessalonians',
    ],
    'Homiliae in Epistolam I ad Timotheum': ['Homilies on First Timothy'],
    'Homiliae in Epistolam ad Philemonem': ['Homilies on Philemon'],
    'Homiliae in Epistolam ad Philippenses': ['Homilies on Philippians'],
    'Homiliae in Epistolam II ad Corinthios': [
      'Homilies on Second Corinthians',
    ],
    'Homiliae in Epistolam II ad Thessalonicenses': [
      'Homilies on Second Thessalonians',
    ],
    'Homiliae in Epistolam II ad Timotheum': ['Homilies on Second Timothy'],
    'Homiliae in Acta Apostolorum': ['Homilies on the Acts of the Apostles'],
    'Homiliae in Epistolam ad Hebraeos': [
      'Homilies on the Epistle to the Hebrews',
    ],
    'Homiliae in Epistolam ad Romanos': [
      'Homilies on the Epistle to the Romans',
    ],
    'Homiliae in Joannem': ['Homilies on the Gospel of John'],
    'Homiliae in Matthaeum': ['Homilies on the Gospel of Matthew'],
    'Homiliae in Epistolam ad Titum': ['Homilies on Titus'],
    'De capto Eutropio et de divitiarum vanitate': [
      'Homily After Eutropius Had Been Found Outside the Church',
    ],
    'Homilia in Eutropium eunuchum': ['Homily on Eutropius'],
    'In paralyticum demissum per tectum': [
      'Homily on the Paralytic Let Down Through the Roof',
    ],
    'Catechesis ad illuminandos': ['Instructions to Catechumens'],
    'Ad viduam juniorem': ['Letter to a Young Widow'],
    'De sacerdotio': ['On the Priesthood'],
    'Ad populum Antiochenum homiliae XXI': [
      'The Homilies on the Statues to the People of Antioch',
    ],
    'De diabolo tentatore homiliae III': [
      'Three Homilies Concerning the Power of Demons',
    ],
    'In illud: Si esurierit inimicus tuus': [
      'To Those Who Had Not Attended the Assembly',
    ],
  },
  'John Duns Scotus': {
    'Ordinatio': [
      'Commentary on the Sentences, books I–II',
      'Scriptum in I Sententiarum',
      'Scriptum super Sententias',
    ],
  },
  'John Locke': {
    'Second Treatise of Government': ['Du gouvernement civil'],
  },
  'John Stuart Mill': {
    'Utilitarianism': ['L’Utilitarisme'],
  },
  'John of Damascus': {
    'Vita Barlaam et Joasaph': [
      'Vita SS. Barlaam et Iosaphat',
      'Barlaam et Josaphat',
    ],
    'Fons scientiae (Pege gnoseos), pars III: Expositio fidei': [
      'An Exact Exposition of the Orthodox Faith',
    ],
  },
  'John the Deacon': {
    'Vita S. Gregorii Magni': ['Vita [Joanne Diacono]'],
  },
  'Jonas of Bobbio': {
    'Vita Columbani': ['Ionae Vitae sanctorum Columbani, Vedastis, Iohannis'],
  },
  'Joshua the Stylite': {
    'Chronicle of Ps.-Joshua the Stylite': ['The Chronicle'],
  },
  'Juan de Torquemada': {
    'Summa de Ecclesia': ['Svmmae Ecclesiasticae'],
  },
  'Julianus Pomerius': {
    'De vita contemplativa': ['De Vita Contemplativa Libri Tres'],
  },
  'Junillus': {
    'De Partibus Divinae Legis Liber Duo': [
      'Instituta regularia divinae legis',
    ],
  },
  'Justin Martyr': {
    'Apologia I': ['Apologia prima pro Christianis', 'The First Apology'],
    'Dialogue with Trypho': ['Dialogus cum Tryphone Judaeo'],
    'Apologia secunda': ['The Second Apology'],
  },
  'Justinian': {
    'Codex': ['Codex of Justinian'],
    'Digest': ['Digest of Justinian'],
  },
  'Justus of Urgell': {
    'In Cantica Canticorum Salomonis Explicatio Mystica': [
      'Explicatio in Cantica canticorum',
    ],
  },
  'Juvenal': {
    'Saturae': ['Satires'],
  },
  'Juvencus': {
    'Evangeliorum libri quattuor': ['Historia evangelica'],
  },
  'Karl Marx': {
    'Das Kapital': ['Le Capital'],
  },
  'Karl Marx and Friedrich Engels': {
    'Manifest der Kommunistischen Partei': [
      'The Communist Manifesto',
      'Le Manifeste communiste',
    ],
  },
  'Lactantius': {
    'Divinarum Institutionum': [
      'Divinarum Institutionum Liber I',
      'Divinae institutiones',
      'The Divine Institutes',
    ],
    'De Ira Dei': ['A Treatise on the Anger of God'],
    'De Mortibus Persecutorum': ['Of the Manner in Which the Persecutors Died'],
    'De Opificio Dei': ['On the Workmanship of God'],
    'Epitome Divinarum Institutionum': ['The Epitome of the Divine Institutes'],
    'De ave phoenice': ['The Phœnix'],
    'Carmen de Passione Domini': ['A Poem on the Passion of the Lord'],
    'Fragmenta': ['Fragments'],
  },
  'Leo the Great': {
    'Epistula ad Demetriadem': [
      'Epistola Ad Sacram Virginem Demetriadem Seu De Humilitate Tractatus [Attributus]',
    ],
    'Epistulae': ['Epistolae', 'Letters'],
    'Sermones': [
      'Sermones In Praecupuis Totius Anni Festivitatibus Ad Romanam Plebem Habiti',
      'Sermons',
    ],
  },
  'Libanius': {
    'Declamationes': [
      'Declamatio',
      'Declamationes I-XII',
      'Declamationes XIII-XXX',
      'Declamationes XXXI-LI',
    ],
    'Epistulae': ['Epistulae 1-839'],
    'Orationes': [
      'Oratio',
      'Orationes I-V',
      'Orationes XXVI-L',
      'Orationes LI-LXIV',
    ],
  },
  'Liber Enoch': {
    'Apocalypsis Enochi': ['The Book of Enoch'],
  },
  'Liberatus of Carthage': {
    'Breviarium causae Nestorianorum et Eutychianorum': ['Breviarium'],
  },
  'Liturgies': {
    'The Divine Liturgy of James': ['The Divine Liturgy of Saint James'],
    'The Divine Liturgy of Mark': ['The Divine Liturgy of Saint Mark'],
  },
  'Livy': {
    'Ab urbe condita': ['The Roman History'],
    'Periochae': ['Periocha'],
  },
  'Lucan': {
    'Civil War': ['Pharsalia'],
  },
  'Lucretius': {
    'De Rerum Natura': ['On the Nature of Things'],
  },
  'Ludwig Feuerbach': {
    'Das Wesen des Christentums': ['Essence du christianisme'],
  },
  'Marcus Aurelius': {
    'Ad Se Ipsum': ['Thoughts of Marcus Aurelius'],
  },
  'Marius Victorinus': {
    'Ad Iustinum contra duo principia Manichaeorum': [
      'Ad Justinum Manichaeum Contra Duo Principia Manichaeorum',
    ],
    'De generatione divini Verbi': [
      'De Generatione Divini Verbi. ad Candidum Arianum',
    ],
    'De homoousio recipiendo': [
      'VICTORINI DE ΟΜΟΟΥΣΙΩ (homoousio) RECIPIENDO.',
    ],
    'De physicis': ['De Physicis Liber'],
    'Hymni': ['De Trinitate Hymni'],
    'In Epistola Pauli ad Galatas': ['In epistulam Pauli ad Galatas'],
    'In Epistolam Pauli ad Ephesios': ['In epistulam Pauli ad Ephesios'],
    'In epistulam Pauli ad Philippenses': [
      'In Epistola Pauli ad Philippenses Liber Unicus',
    ],
  },
  'Martin Luther': {
    '95 Theses': [
      '95 Thesen',
      'Disputation on the Power and Efficacy of Indulgences',
    ],
  },
  'Martin of Braga': {
    'Inscriptiones in Basilicum et Refractorio': ['Versus'],
    'Opuscolum De Superbia': ['Item de Superbia'],
    'Opuscolum Formula De Honestae Vitae': [
      'De quattuor virtutibus cardinalibus',
      'Formula Vitae Honestae',
    ],
    'Opuscolum Pro Repellenda Jactantia': ['pro Repellenda Iactantia'],
    'Opusculum De Ira': ['De ira'],
    'Opusculum Exhortatio Humilitatis': ['Exhortatio Humilitatis'],
  },
  'Martyrium Perpetuae et Felicitatis': {
    'Passio Perpetuae et Felicitatis': [
      'The Passion of the Holy Martyrs Perpetua and Felicitas',
    ],
  },
  'Martyrium Ignatii': {
    'The Martyrdom of Ignatius': ['Martyrium S. Ignatii'],
  },
  'Martyrium Polycarpi': {
    'The Martyrdom of Polycarp': [
      'Ecclesiae Smyrnensis epistola de martyrio S. Polycarpi',
    ],
  },
  'Mary Wollstonecraft': {
    'A Vindication of the Rights of Woman': ['Défense des droits des femmes'],
  },
  'Maximus of Turin': {
    'Homiliae': ['Homiliae In Quatuor Classes Distributae'],
    'Sermones': ['Sermones In Tres Classes Distributi'],
  },
  'Methodius': {
    'De Libero Arbitrio': ['Concerning Free-Will'],
    'De Resurrectione': ['From the Discourse on the Resurrection'],
    'Sermo De Simeone Et Anna [Sp.]': ['Oration Concerning Simeon and Anna'],
    'Symposium Sive Convivium Decem Virginum': [
      'The Banquet of the Ten Virgins',
    ],
  },
  'Michel de Montaigne': {
    'Essais': ['Essays'],
  },
  'Minucius Felix': {
    'Octavius': ['The Octavius'],
  },
  'Muhammad Iqbal': {
    'Asrar-e Khodi': ['The Secrets of the Self'],
  },
  'Nemesianus': {
    'Eclogae': ['Eclogues'],
  },
  'Nemesius of Emesa': {
    'De natura hominis': ['On the Nature of Man'],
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
  'Nithard': {
    'Historiae': [
      'De dissensionibus filiorum Ludovici Pii',
      'Nithardi Historiarum libri IIII [Anhang: Angelberti rhythmus de pugna Fontanetica',
    ],
  },
  'Notker the Stammerer': {
    'De gestis B. Caroli Magni': [
      'Notker der Stammler, Taten Kaiser Karls des Großen',
    ],
  },
  'Novatian': {
    'De cibis Iudaicis': [
      "Epistola 'De Cibis Judaicis'",
      'On the Jewish Meats',
    ],
    'De Trinitate': ['Concerning the Trinity'],
  },
  'Onasander': {
    'Strategicus': ['Strategikos'],
  },
  'Optatus of Milevis': {
    'De schismate Donatistarum': ['S. Optati Milevitani libri VII'],
  },
  'Odes of Solomon': {
    'Odes of Solomon': ['The Odes of Solomon'],
  },
  'Oracula Sibyllina': {
    'Oracula': ['The Sibylline Oracles'],
  },
  'Origen': {
    'Commentarii In Evangelium Joannis': ['Commentaria in Joannem'],
    'Contra Celsum': ['Contra Celsum, libri I–VIII', 'Against Celsus'],
    'Epistula ad Africanum': [
      'Epistolae Africani et Origenis',
      'A Letter to Africanus',
    ],
    'Fragmenta In Lamentationes': ['Selecta in Threnos'],
    'Selecta in Judices': ['Selecta et homiliae in Judices'],
    'Selecta in Psalmos [Dub.]': ['Exegetica in Psalmos'],
    'De principiis': ['On First Principles'],
    'Commentaria in Matthaeum': ['Commentary on the Gospel of Matthew'],
  },
  'Omar Khayyam': {
    'Rubaiyat': ['The Quatrains', 'Rubaiyat of Omar Khayyam'],
  },
  'Orosius': {
    'Commenitorium Orosii ad Augustinum de Errore Priscillianistarum et Origenistarum':
        [
          'Ad Augustinum Consultatio',
          'Consultatio Sive Commonitorium Ad Sanctum Augustinum',
        ],
    'Liber Apologeticus': ['De arbitrii libertate'],
  },
  'Otto of Freising': {
    'Gesta Friderici I imperatoris': [
      'Ottonis et Rahewini Gesta Friderici I. imperatoris',
    ],
  },
  'Ovid': {
    'Epistulae': ['Heroides'],
  },
  'Pacian of Barcelona': {
    'Epistolae Tres Ad Sympronianum Novantianum': ['Epistolae'],
    'Paraenesis, sive Exhortatorius Libellus, ad Poenitentiam': [
      'Paraenesis ad poenitentiam',
    ],
  },
  'Palladius of Helenopolis': {
    'Historia Lausiaca': ['The Lausiac History', 'Lausiac history'],
  },
  'Paul the Deacon': {
    'Historia Langobardorum': ['De gestis Langobardorum'],
    'Historia Romana': ['Pauli Historia Romana'],
  },
  'Paulinus of Nola': {
    'Epistulae': ['Epistolae'],
    'Carmina': ['Poems', 'Poemata'],
  },
  'Peter Auriol': {
    'Commentarius in Libros Sententiarum': ['Commentarii in I Sententiarum'],
  },
  'Peter Lombard': {
    'Sententiae': ['Sententiarum libri quattuor', 'Sentences, Books I–II'],
  },
  'Peter of Palude': {
    'Commentarius in libros sententiarum': [
      'Scriptum in III Sententiarum',
      'Scriptum in IV Sententiarum',
    ],
  },
  'Petronius': {
    'Satyricon': ['Satiricon'],
  },
  'Petrus Gracilis': {
    'Commentarius in libros Sententiarum': ['In I Sententiarum'],
  },
  'Phaedrus': {
    'The Fables of Phaedrus': ['Fabulae'],
  },
  'Phalaridis Epistulae': {
    'Epistulae': ['Epistles'],
  },
  'Philastrius of Brescia': {
    'Diversarum hereseon liber': ['De haeresibus'],
  },
  'Philo of Alexandria': {
    'De Vita Contemplativa': [
      'About the Contemplative Life or the Fourth Book of the Treatise Concerning Virtues',
    ],
  },
  'Philostratus the Athenian': {
    'Vita Apollonii': ['Life of Apollonius of Tyana, Books 1–2'],
  },
  'Pliny, the Elder': {
    'Naturalis Historia': ['Natural History', 'Natural History, Preface'],
  },
  'Pliny, the Younger': {
    'Panegyricus': ['Panegyric to Trajan'],
  },
  'Plutarch': {
    'Agis and Cleomenes': ['Agis et Cleomenes', 'Agis', 'Cleomenes'],
    'Amatoriae Narrationes': ['Love Stories'],
    'Animine an corporis affectiones sint peiores': ['Affectiones peiores'],
    'Comparationis Aristophanis et Menandri compendium': [
      'Aristophanes and Menander',
    ],
    'De animae procreatione in Timaeo': [
      'On the Procreation of the Soul in the Timaeus',
    ],
    'De unius in republica dominatione, populari statu, et paucorum imperio': [
      'De monarchia',
    ],
    'Instituta Laconia': ['Instituta Laconica'],
    'Lacaenarum Apophthegmata': ['Sayings of Spartan Women'],
    'Platonicae quaestiones': ['Platonic Questions'],
    'Tiberius and Caius Gracchus': ['Tiberius et Gaius Gracchus'],
  },
  'Polybius': {
    'Histories': ['Histories, Extracts from Books 6–18'],
  },
  'Polycarp': {
    'Epistula ad Philippenses': [
      'Epistola ad Philippenses; Fragmenta',
      'Epistle to the Philippians',
    ],
  },
  'Pomponius Mela': {
    'De chorographia': ['Description of the World'],
  },
  'Pontius the Deacon': {
    'Vita Caecilii Cypriani': ['De vita et passione Cypriani'],
  },
  'Pope Innocent III': {
    'De contemptu mundi sive de miseria conditionis humanae': [
      'De Miseria Condicionis Humane',
      'The Mirror of Man’s Life',
    ],
  },
  'Primasius of Hadrumetum': {
    'Commentaria in Apocalypsim': [
      'Commentariorum Super Apocalypsim Beati Joannis Liber Quinque',
    ],
  },
  'Proba': {
    'Cento': ['Centones Virgiliani Ad Testimonium Veteris Et Novi Testamenti'],
  },
  'Procopius': {
    'De Bellis': ['History of the Wars'],
    'Historia Arcana': ['Secret History'],
  },
  'Prosper of Aquitaine': {
    'De Gratia Dei Et Libero Voluntatis Arbitrio': ['Epistola ad Rufinum'],
    'Expositio Psalmorum a C usque ad CL': [
      'Expositio Psalmorum A Centesimo Usque Ad CL',
    ],
    'Liber contra Collatorem': [
      'Pro Defensione Augustini Contra Cassiani Presbyteri Librum / Liber Contra Collatorem / S. PROSPERI AQUITANI DE GRATIA DEI ET LIBERO ARBITRIO a LIBER…',
      'Contra collatorem',
    ],
    'Liber Sententiarum': [
      'Sententiarum Ex Operibus Augustini Delibatarum Liber Unus',
      'Sententiae ex operibus S. Augustini',
    ],
    'Libri Duo De Vocatione Omnium Gentium [Incertus]': [
      'De Vocatione Omnium Gentium',
    ],
  },
  'Pseudo-Aristotle': {
    'Liber de causis': ['Discourse on the Pure Good'],
  },
  'Pseudo-Arrianus': {
    'Periplus maris Erythraei': [
      'Anonymi (Arriani, ut fertur) periplus maris Erythraei',
    ],
  },
  'Pseudo-Aurelius Victor': {
    'De viris illustribus': ['Lives of the Illustrious Romans'],
  },
  'Pseudo-Boethius': {
    'De disciplina scholarium': ['De Disciplina Scholarum'],
  },
  'Pseudo-Bonaventure': {
    'Meditationes vitae Christi': [
      'The Life of Christ',
      'Die Betrachtungen über das Leben Christi',
    ],
  },
  'Pseudo-Cyprian': {
    'Ad Vigilium de Iudaica Incredulitate': ['De Judaica Incredulitate'],
    'Ad Novatianum': ['A Treatise Against the Heretic Novatian'],
    'De Rebaptismate': ['A Treatise on Re-Baptism'],
    'De Disciplina et bono pudicitiae': [
      'Of the Discipline and Advantage of Chastity',
    ],
    'De Laude Martyrii': ['On the Glory of Martyrdom'],
    'De Spectaculis': ['On the Public Shows'],
  },
  'Pseudo-Dionysius': {
    'De caelesti hierarchia': [
      'The Celestial Hierarchy',
      'De angelica hierarchia',
    ],
    'De divinis nominibus': ['On the Divine Names'],
    'De mystica theologia': ['The Mystical Theology'],
    'Epistolae X': ['Epistolas', 'Epistulae'],
  },
  'Ptolemy': {
    'Tetrabiblos': ['The Four Books'],
  },
  'Quintilian': {
    'Declamatio Maior': ['Major Declamations'],
  },
  'Regino of Prüm': {
    'Chronicon': [
      'Reginonis abbatis Prumiensis Chronicon cum continuatione Treverensi',
    ],
  },
  'René Descartes': {
    'Principia': ['Selections from the Principles of Philosophy'],
  },
  'Rimbert': {
    'Vita S. Anscharii': [
      'Vita Anskarii auctore Rimberto [Anhang: Vita Rimberti]',
    ],
  },
  'Rufinus of Aquileia': {
    'Commentarium In Oseam': ['Commentarius in Oseam'],
    'Commentarius in Amos': ['Commentarius In Amos Prophetam'],
    'Commentarius in Ioel': ['Commentarium In Joel Prophetam'],
    'De benedictionibus patriarcharum': [
      'De Benedictionibus Patriarcharum Libri Duo',
    ],
    'Historia ecclesiastica': [
      'In Suam Et Eusebii Caesariensis Latinam Ab Eo Factam Historiam / Historia Ecclesiastica',
    ],
    'Historia monachorum': ['Historia Monachorum Seu Liber De Vitis Patrum'],
    'Libellus de fide': [
      'Libellus De Fide Seu Duodecim Anathematismi [Incertus]',
    ],
    'Liber de fide': ['Provinciae Palestinae Liber De Fide [Incertus]'],
  },
  'Ruotger of Cologne': {
    'Vita S. Brunonis': [
      'Ruotgers Lebensbeschreibung des Erzbischofs Bruno von Köln',
    ],
  },
  'Ruricius of Limoges': {
    'Epistulae': ['Epistolae'],
  },
  'Saadi': {
    'Bustan': ['The Bustan', 'Bostan'],
    'Golestan': ['The Gulistan'],
  },
  'Sallust': {
    'Catilinae Coniuratio': ['Bellum Catilinae'],
    'Invective Against Cicero': ['pseudo In Ciceronem'],
    'Speech of Lepidus': ['Histories Oratio Lepidi'],
    'Speech of Philippus': ['Histories Oratio Philippi'],
  },
  'Salonius': {
    'In Ecclesiasten Expositio Mystica': ['Expositio mystica in Ecclesiasten'],
    'In Parabolas Salomonis Expositio Mystica': [
      'Expositio mystica in Parabolas Salomonis',
    ],
  },
  'Salvian': {
    'De Gubernatione Dei': ['On the Government of God'],
    'Epistulae': ['Epistolae'],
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
    'Epistulae': ['Epistulae Morales', 'Letters', 'Letters to Lucilius'],
    'Hercules Oetaeus': ['Hercules'],
    'Quaestiones Naturales': ['Natural Questions'],
    'Troades': ['Troades Furens'],
  },
  'Simplicius': {
    'In Aristotelis Physicorum Libros Commentaria': [
      'In Physicorum Libros Quattuor Priores',
    ],
  },
  'Socrates Scholasticus': {
    'Ecclesiastical history': ['Historia ecclesiastica'],
  },
  'Solinus': {
    'Collectanea rerum memorabilium': ['Polyhistor'],
  },
  'Statius': {
    'Achilleis': ['Achilleid'],
    'Silvae': ['Silvae 1'],
    'Thebais': ['Thebaid', 'Thebaid, Books 1–5'],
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
    'Chronica': ['Chronicles', 'The Sacred History'],
    'Vita Sancti Martini': [
      'Life of St. Martin',
      'De vita beati Martini',
      'On the Life of St. Martin',
    ],
    'Dialogi': ['Dialogues'],
    'Epistolae': ['Letters'],
    'Epistolae [Dubiae]': ['The Doubtful Letters'],
  },
  'Tacitus, Cornelius': {
    'Dialogus': ['Dialogus de Oratoribus'],
    'Historiae': ['Histories'],
  },
  'Taio of Zaragoza': {
    'Sententiarum Libri Quinque': ['Sententiae'],
  },
  'Tatianus': {
    'Oratio ad Graecos': ['Oratio adversus Graecos', 'Address to the Greeks'],
  },
  'Terence': {
    'Adelphi': ['Adelphoe'],
    'Heautontimorumenos': ['Heauton Timorumenos'],
  },
  'Tertullian': {
    'Ad Martyras': ['Ad Martyres', 'To the Martyrs'],
    'Ad Nationes Libri Duo': ['ad Nationes', 'To the Nations'],
    'Adversus Hermogenem': ['Liber adversus Hermogenem', 'Against Hermogenes'],
    'Adversus Judaeos Liber': ['Adversus Iudaeos', 'An Answer to the Jews'],
    'Adversus Praxean': ['Adversus Praexean', 'Against Praxeas'],
    'Apologeticum': ['Apology'],
    'De Carnis Resurrectione': [
      'De Resurrectione Carnis',
      'On the Resurrection of the Flesh',
    ],
    'De Corona': ['Liber De Corona Militis', 'The Chaplet'],
    'De Cultu Feminarum': [
      'Tertulliani De Cultu Feminarum Libri Duo',
      'On the Apparel of Women',
    ],
    'De Exhortatione Castitatis Liber': [
      'De Exhortatione Castitatis',
      'On Exhortation to Chastity',
    ],
    'De idolatria': ['De idololatria', 'On Idolatry'],
    'De ieiunio adversus psychicos': ['de Ieiunio', 'On Fasting'],
    'De Monogamia': ['Liber de Monogamia', 'On Monogamy'],
    'De Praescriptionibus Hereticorum': [
      'De Praescriptione Haereticorum',
      'The Prescription Against Heretics',
    ],
    'De Anima': ['A Treatise on the Soul'],
    'Adversus Omnes Haereses': ['Against All Heresies'],
    'Adversus Valentinianos': ['Against the Valentinians'],
    'De Baptismo': ['On Baptism'],
    'De Fuga in Persecutione': ['On Flight in Persecution'],
    'De Pudicitia': ['On Modesty'],
    'De Patientia': ['On Patience'],
    'De Oratione': ['On Prayer'],
    'De Paenitentia': ['On Repentance'],
    'De Carne Christi': ['On the Flesh of Christ'],
    'De Pallio': ['On the Pallium'],
    'De Virginibus Velandis': ['On the Veiling of Virgins'],
    'Adversus Marcionem': ['The Five Books Against Marcion'],
    'De Spectaculis': ['The Shows'],
    'De Testimionio Animae': ['The Soul’s Testimony'],
    'ad Uxorem': ['To His Wife'],
    'Ad Scapulam': ['To Scapula'],
  },
  'Testamenta XII Patriarcharum': {
    'Testamenta duodecim patriarcharum': [
      'The Testaments of the Twelve Patriarchs',
    ],
  },
  'Thegan': {
    'Vita Hludowici Imperatoris': [
      'Thegan, Die Taten Kaiser Ludwigs. Astronomus, Das Leben Kaiser Ludwigs',
    ],
  },
  'Theocritus': {
    'Εἰδύλλια': ['Idylls'],
  },
  'Theodoret of Cyrus': {
    'De providentia orationes X': ['On Providence, Extracts'],
  },
  'Theophilus Antiochenus': {
    'Ad Autolycum libri III': ['To Autolycus'],
  },
  'Theophrastus': {
    'De signis tempestatum': ['De signis'],
  },
  'Thietmar of Merseburg': {
    'Chronicon': [
      'Die Chronik des Bischofs Thietmar von Merseburg und ihre Korveier Überarbeitung',
    ],
  },
  'Thomas Aquinas': {
    'Scriptum': ['Scriptum super libros Sententiarum'],
    'Summa Theologiae, Prima Pars': [
      'Summa Theologica, Prima Pars Quaestio',
      'Summa Theologica, Prima Pars',
    ],
  },
  'Thomas More': {
    'Utopia': ['L’Utopie'],
  },
  'Thomas of Edessa': {
    'De nativitate Domini': ['On the Birth of the Lord Jesus Christ'],
  },
  'Thomas à Kempis': {
    'De Imitatione Christi': [
      'De Imitatione Christi Liber Primus',
      "L'imitation de Jésus-Christ",
      'The Following of Christ, in Four Books',
      'The Imitation of Christ',
      'L’Imitation de Jésus-Christ',
    ],
  },
  'Valerian of Cimiez': {
    'Homiliae XX': ['Homiliae'],
  },
  'Valerius Maximus': {
    'Facta et Dicta Memorabilia': ['Memorable Deeds and Sayings'],
  },
  'Varro': {
    'De lingua Latina': ['Lingua Latina', 'Lingua Latina, Fragmenta'],
    'Res rusticae': [
      'de Re Rustica',
      'De Agri Cultura',
      'Res rusticae, Liber III',
    ],
  },
  'Vegetius': {
    'Epitoma rei militaris': ['Epitome of Military Science'],
  },
  'Velleius Paterculus': {
    'Historia Romana': ['Roman History'],
  },
  'Victor of Vita': {
    'Historia persecutionis Africanae provinciae': [
      'Victoris Vitensis Historia persecutionis Africanae provinciae sub Geiserico et Hunirico regibus Wandalorum',
      'History of the Vandal Persecution',
    ],
  },
  'Vigilius of Thapsus': {
    'Contra Arianos Dialogus Probo Judice Interlocutoribus': [
      'Dialogus contra Arianos, Sabellianos et Photinianos',
    ],
    'Contra Eutychetem': ['Contra Eutychetem Libri Quinqe'],
    'Contra Marivadum Arianum': [
      'Contra Marivadum Arianum Diaconum Libri Tres',
    ],
    'De Trinitate': ['De Trinitate Libri Duodecim'],
  },
  'Vincent of Lérins': {
    'Commonitorium': [
      'Commonitoria',
      'Commonitorium Primum [ex Editione Baluziana]',
      'The Commonitory',
    ],
  },
  'Virgil': {
    'Aeneid': ['Aeneis'],
    'Eclogues': ['Eclogae'],
    'Georgics': ['Georgica'],
  },
  'Vitruvius': {
    'On Architecture': ['De architectura'],
  },
  'Widukind of Corvey': {
    'Res gestae Saxonicae': [
      'Die Sachsengeschichte des Widukind von Korvei [Anhang: Die Schrift über die Herkunft der Schwaben]',
    ],
  },
  'Zosimus': {
    'Historia Nova': ['New History'],
  },
};

/// Texts that stand under the name of someone else in their source, by their ids: who wrote
/// them. Found by comparing the texts themselves; what is only doubtful is not here.
const textAuthors = <String, String>{
  'coptic.ap': 'Apophthegmata Patrum',
  'glaux.0071-001': 'Pseudo-Arrianus',
  'latin-library.gestarom': 'Gesta Romanorum',
  'latin-library.histbrit': 'Nennius',
  // The pseudepigrapha of OCP name nobody. Here are those that stand elsewhere, too.
  'ocp.apocalypse-ezra-tischendorf': 'Apocalypsis Esdrae',
  'ocp.apocalypse-sedrach-james': 'Apocalypsis Sedrach',
  'ocp.aristeas-thackeray': 'Aristeae Epistula',
  'ocp.pseudo-phocylides-bergk': 'Phocylides',
  'ocp.sibylline-oracles-geffcken': 'Oracula Sibyllina',
  // Migne prints these without an author.
  'pg1.constitutiones-apostolicae-i-ii': 'Constitutiones Apostolorum',
  'pg1.constitutiones-apostolicae-iii-v': 'Constitutiones Apostolorum',
  'pg1.constitutiones-apostolicae-vi-viii': 'Constitutiones Apostolorum',
  'pg2.barnabae-epistola': 'Barnabae Epistula',
  'pg2.clementina-homiliae-i-x': 'Clement of Rome',
  'pg2.clementina-homiliae-xi-xx': 'Clement of Rome',
  'pg2.epistola-ad-diognetum': 'Epistula Ad Diognetum',
  'pg2.testamenta-xii-patriarcharum': 'Testamenta XII Patriarcharum',
  'pg5.martyrium-ignatii': 'Martyrium Ignatii',
  'pg5.martyrium-polycarpi': 'Martyrium Polycarpi',
  'openmgh.bsb00000794':
      'Aurelius Symmachus', // not the translator, nor the pope
  // Once ascribed to Ambrose, and printed with his works.
  'stoa0022.stoa055a.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055b.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055c.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055d.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055e.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055f.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055g.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055h.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055i.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055j.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055k.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055l.opp-lat1': 'Ambrosiaster',
  'stoa0022.stoa055m.opp-lat1': 'Ambrosiaster',
  'tmp1272.tmp1272.opp-lat1':
      'John the Deacon', // his life of Gregory the Great
  'openiti-nihaya': 'Abū Ǧaʿfar al-Ṭūsī', // not Naṣīr al-Dīn
  'tmp1040.tmp1040.opp-lat1': 'Pseudo-Boethius',
  'syriac.490': 'Life of Rabbula',
  'bkv-scan.life-of-rabbula': 'Life of Rabbula',
  // The Digital Syriac Corpus has each ode by itself.
  'syriac.146': 'Odes of Solomon',
  'syriac.147': 'Odes of Solomon',
  'syriac.148': 'Odes of Solomon',
  'syriac.149': 'Odes of Solomon',
  'syriac.150': 'Odes of Solomon',
  'syriac.151': 'Odes of Solomon',
  'syriac.152': 'Odes of Solomon',
  'syriac.153': 'Odes of Solomon',
  'syriac.154': 'Odes of Solomon',
  'syriac.155': 'Odes of Solomon',
  'syriac.156': 'Odes of Solomon',
  'syriac.157': 'Odes of Solomon',
  'syriac.158': 'Odes of Solomon',
  'syriac.159': 'Odes of Solomon',
  'syriac.160': 'Odes of Solomon',
  'syriac.161': 'Odes of Solomon',
  'syriac.162': 'Odes of Solomon',
  'syriac.163': 'Odes of Solomon',
  'syriac.164': 'Odes of Solomon',
  'syriac.165': 'Odes of Solomon',
  'syriac.166': 'Odes of Solomon',
  'syriac.167': 'Odes of Solomon',
  'syriac.168': 'Odes of Solomon',
  'syriac.169': 'Odes of Solomon',
  'syriac.170': 'Odes of Solomon',
  'syriac.171': 'Odes of Solomon',
  'syriac.172': 'Odes of Solomon',
  'syriac.173': 'Odes of Solomon',
  'syriac.174': 'Odes of Solomon',
  'syriac.175': 'Odes of Solomon',
  'syriac.176': 'Odes of Solomon',
  'syriac.177': 'Odes of Solomon',
  'syriac.178': 'Odes of Solomon',
  'syriac.179': 'Odes of Solomon',
  'syriac.180': 'Odes of Solomon',
  'syriac.181': 'Odes of Solomon',
  'syriac.182': 'Odes of Solomon',
  'syriac.183': 'Odes of Solomon',
  'syriac.184': 'Odes of Solomon',
  'syriac.185': 'Odes of Solomon',
  // The same songs in two languages.
  'wikisource-de.edda': 'Edda',
  'wikisource-fr.edda': 'Edda',
};

/// Texts that have the number of another work, or the title of another one or of a
/// collection, by their ids: what they are. Found by comparing the texts themselves.
const textTitles = <String, String>{
  'pg1.constitutiones-apostolicae-i-ii': 'Constitutiones apostolicae',
  'pg1.constitutiones-apostolicae-iii-v': 'Constitutiones apostolicae',
  'pg1.constitutiones-apostolicae-vi-viii': 'Constitutiones apostolicae',
  'pg2.clementina-homiliae-i-x': 'Homiliae [Sp.]',
  'pg2.clementina-homiliae-xi-xx': 'Homiliae [Sp.]',
  'masnavi-1': 'Masnavi-ye Maʿnavi', // the first of its six books
  'persian-en.rumi-mesnevi-redhouse': 'Masnavi-ye Maʿnavi',
  'persian-en.rumi-masnavi-whinfield': 'Masnavi-ye Maʿnavi',
  'ocp.apocalypse-ezra-tischendorf': 'Apocalypsis Esdrae',
  'ocp.apocalypse-sedrach-james': 'Apocalypsis Sedrach',
  'ocp.aristeas-thackeray': 'Aristeae epistula ad Philocratem',
  'ocp.pseudo-phocylides-bergk': 'Sententiae',
  'ocp.sibylline-oracles-geffcken': 'Oracula',
  'glaux.0093-010a': 'De odoribus',
  'glaux.0093-010b': 'De signis tempestatum',
  'tmp754.tmp754.opp-lat1':
      'Epistola Ad Augustinum', // his letter among those of Augustine
  'stoa0040.stoa015b.opp-lat2':
      'Cantici Magnificat Expositio', // not the Commonitorium
  'stoa0040.stoa041.opp-lat2': 'Enchiridion', // not De Fide et Operibus
  // One number for two commentaries, and one for both Analytics.
  'stoa0058.stoa007.opp-lat2': 'In Isagogen Porphyrii, editio prima',
  'stoa0058.stoa007.opp-lat3': 'In Isagogen Porphyrii, editio secunda',
  'tlg0086.tlg001.apo.reader-eng': 'Analytica posteriora',
  'tlg0086.tlg001.apo.reader-grc': 'Analytica posteriora',
  'ogl.libanius-6': 'Declamationes XIII-XXX', // called Orationes
  // `Part I` is the first of the three here, but there are two second ones.
  'public-domain.pg17611': 'Summa Theologiae, Prima Pars',
  'public-domain.pg17897': 'Summa Theologiae, Prima Secundae',
  'public-domain.pg18755': 'Summa Theologiae, Secunda Secundae',
  'public-domain.pg19950': 'Summa Theologiae, Tertia Pars',
  'tlg0557.tlg003a.perseus-eng3': 'Fragments', // the Greek has another number
  'tlg0557.tlg003a.perseus-eng4': 'Fragments',
  // Doubtful ones, not the three about Martin.
  'migne-fathers.sulpicius-epistolae': 'Epistolae [Dubiae]',
  'scta.ferv7a': 'Commentaria in Summam contra Gentiles, Liber III',
};

/// Texts that hold several works, by their ids: the works with numbers or texts of
/// their own that are in them. Found by looking for the words of these in those.
const worksWithin = <String, List<String>>{
  'bonaventure.fr-berthaumier-v1': ['vetera-novis.lignum-vitae'],
  'bonaventure.fr-berthaumier-v3': ['vetera-novis.itinerarium-mentis-in-deum'],
  'bonaventure.la-opuscula-duo-1861': [
    'vetera-novis.bonaventure-breviloquium',
    'vetera-novis.itinerarium-mentis-in-deum',
  ],
  'bonaventure.la-quaracchi-t05': [
    'vetera-novis.bonaventure-breviloquium',
    'vetera-novis.itinerarium-mentis-in-deum',
    'vetera-novis.bonaventure-de-reductione-artium-ad-theologiam',
  ],
  'bonaventure.la-quaracchi-t08': ['vetera-novis.lignum-vitae'],
  'bonaventure.la-tria-opuscula-1911': [
    'vetera-novis.bonaventure-breviloquium',
    'vetera-novis.itinerarium-mentis-in-deum',
    'vetera-novis.bonaventure-de-reductione-artium-ad-theologiam',
  ],
  'diorisis.0086-001': ['vetera-novis.aristotelis-analytica-posteriora'],
  'early.pacian-of-barcelona-the-extant-works': [
    'tmp217.tmp217.opp-lat1',
    'tmp218.tmp218.opp-lat1',
    'tmp219.tmp219.opp-lat1',
  ],
  'early.patricius-the-confession-and-the-letter-to-coroticus': [
    'tmp872.tmp872.opp-lat1',
    'tmp873.tmp873.opp-lat1',
  ],
  'glaux.0086-001': ['vetera-novis.aristotelis-analytica-posteriora'],
  'lacus-curtius.suetonius-12caesars': [
    'phi1348.abo011',
    'phi1348.abo012',
    'phi1348.abo013',
    'phi1348.abo014',
    'phi1348.abo015',
    'phi1348.abo016',
    'phi1348.abo017',
    'phi1348.abo018',
    'phi1348.abo019',
    'phi1348.abo020',
    'phi1348.abo021',
    'phi1348.abo022',
  ],
  'latin-library.appvergcomp': [
    'latin-library.appverg-aetna',
    'phi0692.phi001',
    'phi0692.phi002',
    'phi0692.phi003',
    'phi0692.phi005',
    'phi0692.phi006',
    'phi0692.phi007',
    'phi0692.phi008',
    'phi0692.phi009',
    'phi0692.phi011',
    'phi0692.phi012',
    'phi0692.phi013',
  ],
  'latin-library.sall-ep': [
    'lacus-curtius.sallust-pseudo-epistula-ad-caesarem',
    'lacus-curtius.sallust-pseudo-oratio-ad-caesarem',
  ],
  'latin-library.sen-sen-consolatione': [
    'stoa0255.stoa006',
    'stoa0255.stoa007',
    'stoa0255.stoa008',
  ],
  'medieval-ocr.ia-bub-gb-35vga2n2lokc': ['stoa0058.stoa001'],
  'medieval-ocr.ia-deconsolationeph00boet-0': [
    'stoa0058.stoa001',
    'tmp1040.tmp1040.opp-lat1',
  ],
  'migne-latin.augustinus-de-gratia-christi-et-de-peccato-originali': [
    'stoa0040.stoa056c',
  ],
  'ogl.commentaria-04-1': ['tlg2034.tlg006', 'tlg2034.tlg007'],
  'ogl.commentaria-04-2': [
    'tlg2036.tlg001',
    'tlg4016.tlg001',
    'tlg4016.tlg002',
    'tlg4016.tlg003',
    'tlg4016.tlg004',
    'tlg4016.tlg005',
  ],
  'ogl.commentaria-05-1-3': [
    'tlg2001.tlg038',
    'tlg2001.tlg039',
    'tlg2001.tlg040',
  ],
  'ogl.commentaria-05-4-6': [
    'tlg2001.tlg041',
    'tlg2001.tlg043',
    'tlg2001.tlg044',
  ],
  'ogl.commentaria-06-1-2': ['tlg4017.tlg001', 'tlg4018.tlg001'],
  'ogl.commentaria-12-1-2': [
    'tlg4019.tlg001',
    'tlg4019.tlg002',
    'tlg4019.tlg003',
  ],
  'ogl.commentaria-13-1-2': ['tlg4015.tlg001', 'tlg4015.tlg002'],
  'ogl.commentaria-13-3': ['tlg4015.tlg004', 'tlg9004.tlg001'],
  'ogl.commentaria-14-1': [
    'tlg4015.tlg005',
    'tlg4015.tlg006',
    'tlg4015.tlg007',
  ],
  'ogl.commentaria-18-1-2': [
    'tlg4020.tlg001',
    'tlg4020.tlg002',
    'tlg4021.tlg001',
    'tlg4021.tlg002',
    'tlg9019.tlg001',
  ],
  'ogl.commentaria-19': ['tlg0615.tlg001', 'tlg4033.tlg003'],
  'ogl.commentaria-22-1': [
    'tlg4034.tlg002',
    'tlg4034.tlg003',
    'tlg4034.tlg004',
    'tlg4034.tlg005',
    'tlg4034.tlg006',
  ],
  'ogl.commentaria-23': ['tlg4030.tlg001', 'tlg4027.tlg001', 'tlg2001.tlg042'],
  'ogl.fragmentevorsokratiker-1': [
    'tlg0267.tlg002',
    'tlg0267.tlg003',
    'tlg0521.tlg008',
    'tlg0620.tlg002',
    'tlg0626.tlg002',
    'tlg1319.tlg002',
    'tlg1342.tlg002',
    'tlg1562.tlg002',
    'tlg1596.tlg002',
  ],
  'ogl.fragmentevorsokratiker-2': [
    'tlg0020.tlg006',
    'tlg0319.tlg004',
    'tlg0579.tlg010',
    'tlg0593.tlg001',
    'tlg0593.tlg002',
    'tlg0630.tlg002',
    'tlg1134.tlg001',
    'tlg1147.tlg003',
    'tlg1304.tlg002',
    'tlg1309.tlg001',
    'tlg1347.tlg004',
    'tlg1390.tlg004',
    'tlg1434.tlg004',
    'tlg1634.tlg002',
    'tlg2691.tlg002',
  ],
  'ogl.gregorynazianzus-1899': [
    'tlg2022.tlg007',
    'tlg2022.tlg008',
    'tlg2022.tlg009',
    'tlg2022.tlg010',
    'tlg2022.tlg011',
  ],
  'ogl.kinkel-epicorum': ['tlg0020.tlg006', 'tlg0242.tlg003', 'tlg2691.tlg002'],
  'ogl.libanius-9': ['tlg2200.tlg008'],
  'ogl.meineke-fcg4': ['tlg0541.tlg042'],
  'ogl.nauck-tragicorvm-graecorvm-fragmenta': [
    'tlg0006.tlg020',
    'tlg0301.tlg001',
  ],
  'ogl.philo-1': [
    'tlg0018.tlg001',
    'tlg0018.tlg002',
    'tlg0018.tlg003',
    'tlg0018.tlg004',
    'tlg0018.tlg005',
  ],
  'ogl.philo-2': [
    'tlg0018.tlg006',
    'tlg0018.tlg007',
    'tlg0018.tlg008',
    'tlg0018.tlg009',
    'tlg0018.tlg010',
    'tlg0018.tlg011',
    'tlg0018.tlg012',
    'tlg0018.tlg013',
    'tlg0018.tlg014',
  ],
  'ogl.philo-3': [
    'tlg0018.tlg015',
    'tlg0018.tlg016',
    'tlg0018.tlg017',
    'tlg0018.tlg018',
    'tlg0018.tlg019',
  ],
  'ogl.philo-4': [
    'tlg0018.tlg020',
    'tlg0018.tlg021',
    'tlg0018.tlg022',
    'tlg0018.tlg023',
  ],
  'ogl.philo-6': [
    'tlg0018.tlg027',
    'tlg0018.tlg028',
    'tlg0018.tlg029',
    'tlg0018.tlg030',
    'tlg0018.tlg031',
  ],
  'ogl.philoomnia-5-2': [
    'tlg0018.tlg024',
    'tlg0018.tlg025',
    'tlg0018.tlg026',
    'tlg0018.tlg027',
    'tlg0018.tlg028',
  ],
  'ogl.philoopera1896-4-6': [
    'tlg0018.tlg020',
    'tlg0018.tlg021',
    'tlg0018.tlg022',
    'tlg0018.tlg023',
    'tlg0018.tlg024',
    'tlg0018.tlg025',
    'tlg0018.tlg026',
    'tlg0018.tlg027',
    'tlg0018.tlg028',
    'tlg0018.tlg029',
    'tlg0018.tlg030',
    'tlg0018.tlg031',
  ],
  'ogl.poetae-lyrici-graeci-1-pindari-carmina': [
    'tlg0033.tlg001',
    'tlg0033.tlg002',
    'tlg0033.tlg003',
    'tlg0033.tlg004',
  ],
  'ogl.poetae-lyrici-graeci-3': [
    'tlg0009.tlg002',
    'tlg0199.tlg009',
    'tlg0237.tlg004',
    'tlg0261.tlg003',
    'tlg0265.tlg003',
    'tlg1274.tlg002',
    'tlg1355.tlg002',
    'tlg1833.tlg001',
  ],
  'ogl.poetaelyrici-2': [
    'tlg0002.tlg001',
    'tlg0003.tlg002',
    'tlg0059.tlg039',
    'tlg0127.tlg001',
    'tlg0239.tlg003',
    'tlg0245.tlg002',
    'tlg0258.tlg001',
    'tlg0267.tlg003',
    'tlg0288.tlg003',
    'tlg0336.tlg003',
    'tlg0679.tlg001',
    'tlg1567.tlg001',
    'tlg1604.tlg001',
    'tlg1604.tlg002',
    'tlg2622.tlg001',
  ],
  'ogl.stoicorumveterum-1': ['tlg1193.tlg001', 'tlg1269.tlg002'],
  'ogl.stoicorumveterum-2': ['tlg1264.tlg001'],
  'ogl.stoicorumveterum-3': [
    'tlg1146.tlg001',
    'tlg1264.tlg002',
    'tlg1264.tlg003',
    'tlg1264.tlg004',
    'tlg1320.tlg001',
  ],
  'ogl.the-fragments-of-sophocles-1': ['tlg0011.tlg008'],
  'openmgh.bsb00000356': ['tmp1382.tmp1382.opp-lat1'],
  'openmgh.bsb00000701': ['latin-library.ottofreising-epistola'],
  'openmgh.bsb00000705': ['migne-fathers.willibaldus-vita-bonifatii'],
  'openmgh.bsb00000712': ['migne-carolingian.astronomus-vita-ludovici'],
  'openmgh.bsb00000729': ['stoa0221a.stoa002'],
  'openmgh.bsb00000736': [
    'migne-carolingian.hrotsvitha-carmen-de-gestis-oddonis',
    'migne-carolingian.hrotsvitha-comoediae',
    'migne-carolingian.hrotsvitha-gesta-gangolfi',
    'migne-carolingian.hrotsvitha-maria',
    'migne-carolingian.hrotsvitha-primordia',
    'migne-carolingian.hrotsvitha-theophilus',
  ],
  'openmgh.bsb00000743': [
    'migne-carolingian.liutprandus-antapodosis',
    'migne-carolingian.liutprandus-de-ottone',
    'migne-carolingian.liutprandus-legatio',
  ],
  'openmgh.bsb00000749': [
    'migne-fathers.gesta-dagoberti',
    'migne-fathers.gesta-regum-francorum',
    'tmp1234.tmp1234.opp-lat1',
  ],
  'openmgh.bsb00000750': [
    'migne-carolingian.alcuinus-vita-vedasti',
    'migne-carolingian.hincmarus-vita-remigii',
    'migne-carolingian.lupus-vita-maximini',
    'stoa0117.stoa004',
    'tmp1134.tmp1134.opp-lat1',
    'tmp1207.tmp1207.opp-lat1',
    'tmp1362.tmp1362.opp-lat1',
  ],
  'openmgh.bsb00000751': [
    'migne-carolingian.alcuinus-vita-richarii',
    'migne-carolingian.walafridus-vita-galli',
    'migne-fathers.audoenus-vita-eligii',
    'migne-fathers.jonas-vita-columbani',
  ],
  'openmgh.bsb00000752': ['migne-fathers.julianus-toletanus-historia-pauli'],
  'openmgh.bsb00000754': [
    'migne-carolingian.alcuinus-vita-willibrordi',
    'tmp1220.tmp1220.opp-lat1',
  ],
  'openmgh.bsb00000758': [
    'migne-carolingian.hincmarus-annales',
    'migne-carolingian.prudentius-annales',
  ],
  'openmgh.bsb00000759': [
    'latin-library.annalesregnifrancorum',
    'migne-carolingian.annales-laurissenses-et-einhardi',
  ],
  'openmgh.bsb00000764': [
    'latin-library.annalesvedastini',
    'latin-library.xanten',
  ],
  'openmgh.bsb00000785': [
    'stoa0249a.stoa004',
    'stoa0249a.stoa002',
    'stoa0249a.stoa003',
  ],
  'openmgh.bsb00000786': ['stoa0221a.stoa002'],
  'openmgh.bsb00000788': ['stoa0292p.stoa001', 'stoa0292p.stoa002'],
  'openmgh.bsb00000790': [
    'latin-library.fortunat',
    'latin-library.venantius',
    'migne-fathers.venantius-miscellanea',
    'migne-fathers.venantius-vita-martini',
    'stoa0171.stoa003',
    'tmp1363.tmp1363.opp-lat1',
    'tmp992.tmp992.opp-lat1',
  ],
  'openmgh.bsb00000791': ['tmp1220.tmp1220.opp-lat1'],
  'openmgh.bsb00000792': ['latin-library.iordanes1', 'latin-library.iordanes2'],
  'openmgh.bsb00000793': [
    'latin-library.aus-sept-sent',
    'phi0692.phi012',
    'stoa0045.stoa001',
    'stoa0045.stoa002',
    'stoa0045.stoa003',
    'stoa0045.stoa004',
    'stoa0045.stoa005',
    'stoa0045.stoa006',
    'stoa0045.stoa007',
    'stoa0045.stoa008',
    'stoa0045.stoa009',
    'stoa0045.stoa010',
    'stoa0045.stoa011',
    'stoa0045.stoa012',
    'stoa0045.stoa013',
    'stoa0045.stoa014',
    'stoa0045.stoa015',
    'stoa0045.stoa016',
    'stoa0045.stoa017',
    'stoa0045.stoa018',
    'stoa0045.stoa019',
    'stoa0045.stoa021',
    'stoa0045.stoa022',
    'stoa0045.stoa025',
    'stoa0045.stoa026',
    'stoa0045.stoa027',
    'stoa0045.stoa028',
  ],
  'openmgh.bsb00000794': ['stoa0271.stoa002'],
  'openmgh.bsb00000795': [
    'stoa0193.stoa013',
    'tmp1131.tmp1131.opp-lat1',
    'tmp949.tmp949.opp-lat1',
    'tmp950.tmp950.opp-lat1',
    'tmp951.tmp951.opp-lat1',
    'tmp952.tmp952.opp-lat1',
    'tmp953.tmp953.opp-lat1',
    'tmp954.tmp954.opp-lat1',
    'tmp956.tmp956.opp-lat1',
    'tmp957.tmp957.opp-lat1',
    'tmp958.tmp958.opp-lat1',
    'tmp959.tmp959.opp-lat1',
    'tmp960.tmp960.opp-lat1',
    'tmp962.tmp962.opp-lat1',
    'tmp963.tmp963.opp-lat1',
    'tmp964.tmp964.opp-lat1',
    'tmp965.tmp965.opp-lat1',
    'tmp966.tmp966.opp-lat1',
    'tmp967.tmp967.opp-lat1',
  ],
  'openmgh.bsb00000796': [
    'stoa0114a.stoa001',
    'stoa0114a.stoa002',
    'stoa0114a.stoa003',
    'stoa0114a.stoa004',
    'stoa0114a.stoa005',
    'stoa0114a.stoa006',
    'stoa0114a.stoa007',
    'stoa0114a.stoa008',
    'stoa0114a.stoa011',
    'stoa0114a.stoa012',
    'stoa0114a.stoa013',
    'stoa0114a.stoa014',
    'stoa0114a.stoa015',
    'tmp1256.tmp1256.opp-lat1',
  ],
  'openmgh.bsb00000797': [
    'stoa0089a.stoa002',
    'stoa0121g.stoa003',
    'stoa0245a.stoa001',
    'stoa0261.stoa001',
    'stoa0261.stoa002',
  ],
  'openmgh.bsb00000799': [
    'stoa0089.stoa001',
    'stoa0089.stoa002',
    'stoa0089.stoa003',
    'stoa0089.stoa004',
    'stoa0089.stoa005',
    'stoa0089.stoa006',
    'stoa0089.stoa007',
    'stoa0089.stoa008',
    'stoa0089.stoa009',
    'stoa0089.stoa010',
    'stoa0089.stoa011',
    'stoa0089.stoa012',
    'stoa0089.stoa013',
    'stoa0089.stoa014',
    'tmp985.tmp985.opp-lat1',
  ],
  'openmgh.bsb00000824': [
    'latin-library.cassiodorus-orationes',
    'tmp1259.tmp1259.opp-lat1',
    'tmp1260.tmp1260.opp-lat1',
    'tmp1261.tmp1261.opp-lat1',
    'tmp1263.tmp1263.opp-lat1',
  ],
  'openmgh.bsb00000826': [
    'stoa0110b.stoa004',
    'tmp1397.tmp1397.opp-lat1',
    'tmp982.tmp982.opp-lat1',
    'tmp985.tmp985.opp-lat1',
  ],
  'openmgh.bsb00000827': [
    'migne-fathers.aldhelmus-de-laudibus-virginitatis',
    'migne-fathers.aldhelmus-epistolae',
  ],
  'openmgh.bsb00000858': [
    'latin-library.andreasbergoma',
    'latin-library.erchempert',
    'latin-library.origo',
    'latin-library.pauldeacon-hist',
  ],
  'openmgh.bsb00000945': ['latin-library.angilbert'],
  'openmgh.bsb00050862': [
    'stoa0143.stoa002',
    'tmp1198.tmp1198.opp-lat1',
    'tmp1199.tmp1199.opp-lat1',
    'tmp1203.tmp1203.opp-lat1',
    'tmp1204.tmp1204.opp-lat1',
  ],
  'pg12.selecta-in-regum': ['tlg2042.tlg013'],
  'pg13.commentaria-in-matthaeum': ['tlg2042.tlg029', 'tlg2042.tlg030'],
  'pg13.homiliae-in-jeremiam': ['tlg2042.tlg009', 'tlg2042.tlg021'],
  'pg13.selecta-in-jeremiam': ['tlg2042.tlg010'],
  'pg14.commentaria-in-joannem': ['tlg2042.tlg079'],
  'pg17.supplementum-exegetica-vetus-testamentum': [
    'tlg2042.tlg014',
    'tlg2042.tlg061',
    'tlg2042.tlg066',
    'tlg2042.tlg067',
    'tlg2042.tlg068',
    'tlg2042.tlg069',
    'tlg2042.tlg070',
    'tlg2042.tlg071',
    'tlg2042.tlg072',
    'tlg2042.tlg073',
    'tlg2042.tlg074',
    'tlg2042.tlg075',
    'tlg2042.tlg076',
  ],
  'pg8.paedagogus': ['tlg0555.tlg003'],
  'phi0914.phi001.perseus-lat2': ['latin-library.livy-liv-per2'],
  'philosophy-translations.pg10661': ['tlg0557.tlg001', 'tlg0557.tlg002'],
  'philosophy-translations.pg64576': [
    'stoa0255.stoa012',
    'stoa0255.stoa009',
    'stoa0255.stoa010',
    'stoa0255.stoa007',
    'stoa0255.stoa014',
    'stoa0255.stoa011',
    'stoa0255.stoa013',
    'stoa0255.stoa004',
    'stoa0255.stoa006',
    'stoa0255.stoa008',
    'latin-library.sen-sen-clem',
  ],
  'philosophy-translations.schleiermacher-1-1': [
    'tlg0059.tlg012',
    'tlg0059.tlg020',
    'tlg0059.tlg022',
    'tlg0059.tlg019',
  ],
  'philosophy-translations.schleiermacher-1-2': [
    'tlg0059.tlg018',
    'tlg0059.tlg001',
    'tlg0059.tlg009',
    'tlg0059.tlg002',
    'tlg0059.tlg003',
    'tlg0059.tlg027',
    'tlg0059.tlg026',
    'tlg0059.tlg015',
    'tlg0059.tlg033',
    'tlg0059.tlg014',
  ],
  'philosophy-translations.schleiermacher-2-1': [
    'tlg0059.tlg023',
    'tlg0059.tlg006',
    'tlg0059.tlg024',
    'tlg0059.tlg021',
  ],
  'philosophy-translations.schleiermacher-2-2': [
    'tlg0059.tlg005',
    'tlg0059.tlg007',
    'tlg0059.tlg008',
    'tlg0059.tlg011',
  ],
  'philosophy-translations.schleiermacher-2-3': [
    'tlg0059.tlg004',
    'tlg0059.tlg010',
    'tlg0059.tlg017',
    'tlg0059.tlg016',
    'tlg0059.tlg013',
    'tlg0059.tlg028',
    'tlg0059.tlg025',
    'tlg0059.tlg029',
  ],
  'public-domain.pg13316': [
    'stoa0058.stoa025',
    'stoa0058.stoa028',
    'stoa0058.stoa003',
    'stoa0058.stoa006',
    'stoa0058.stoa023',
    'stoa0058.stoa001',
  ],
  'scta.taca84': [
    'vetera-novis.summa-theologiae-prima-pars',
    'vetera-novis.summa-theologiae-prima-secundae',
    'vetera-novis.summa-theologiae-secunda-secundae',
    'vetera-novis.summa-theologiae-tertia-pars',
  ],
  'stoa0040.stoa046.opp-lat2': ['stoa0040.stoa056c'],
  'stoa0104p.stoa003.opp-lat2': [
    'stoa0104p.stoa021',
    'latin-library.tertullian-tertullian-deiudicio',
    'latin-library.tertullian-tertullian-genesis',
    'latin-library.tertullian-tertullian-propheta',
  ],
  'stoa0149b.stoa008.opp-lat1': ['stoa0149b.stoa015', 'stoa0149b.stoa016'],
  'tlg0086.tlg001.1st1k-grc1': [
    'vetera-novis.aristotelis-analytica-posteriora',
  ],
  'tlg0086.tlg001.1st1k-grc2': [
    'vetera-novis.aristotelis-analytica-posteriora',
  ],
  'tlg0086.tlg918.reader-eng': ['tlg0086.tlg018', 'tlg0086.tlg037'],
  'tlg0086.tlg918.reader-grc': ['tlg0086.tlg018', 'tlg0086.tlg037'],
  'tlg0358.tlg001.1st1k-grc1': ['tlg0358.tlg005'],
  'tlg0555.tlg002.1st1k-grc1': ['tlg0555.tlg003'],
  'tlg2042.tlg005.1st1k-grc1': ['tlg2042.tlg079'],
  'tlg2042.tlg019.1st1k-grc1': ['tlg2042.tlg084'],
  'tlg4090.tlg001.1st1k-grc1': [
    'pg71.in-oseam',
    'pg71.in-joelem',
    'pg71.in-amos',
    'pg71.in-abdiam',
    'pg71.in-jonam',
    'pg71.in-michaeam',
    'pg71.in-nahum',
    'pg71.in-habacuc',
    'pg71.in-sophoniam',
    'pg71.in-aggaeum',
    'pg72.in-zachariam',
    'pg72.in-malachiam',
  ],
  'tmp976.tmp976.opp-lat1': [
    'stoa0238.stoa003',
    'stoa0238.stoa004',
    'stoa0238.stoa005',
    'stoa0238.stoa006',
  ],
  // Four books of Galen in one: the kinds and causes of diseases, and of symptoms.
  'alcorpus-galen-accidenti.la': [
    'tlg0057.tlg041',
    'tlg0057.tlg042',
    'tlg0057.tlg043',
    'tlg0057.tlg044',
  ],
  'tlg0732.tlg011.1st1k-grc1': ['alcorpus-alex-int.la'],
  'tlg0732.tlg012.1st1k-grc1': [
    'alcorpus-alex-augm.la',
    'alcorpus-alex-sens.la',
  ],
};

/// Where in these texts the works begin, as `tool/places_in_volumes.dart` finds it or somebody
/// has looked it up.
const placesWithin = <String, Map<String, String>>{
  'bonaventure.fr-berthaumier-v1': {'vetera-novis.lignum-vitae': '2934'},
  'bonaventure.fr-berthaumier-v3': {
    'vetera-novis.itinerarium-mentis-in-deum': '705',
  },
  'bonaventure.la-opuscula-duo-1861': {
    'vetera-novis.bonaventure-breviloquium': '76',
    'vetera-novis.itinerarium-mentis-in-deum': '1398',
  },
  'bonaventure.la-quaracchi-t05': {
    'vetera-novis.bonaventure-breviloquium': '7429',
    'vetera-novis.itinerarium-mentis-in-deum': '10290',
    'vetera-novis.bonaventure-de-reductione-artium-ad-theologiam': '10874',
  },
  'bonaventure.la-quaracchi-t08': {'vetera-novis.lignum-vitae': '4755'},
  'bonaventure.la-tria-opuscula-1911': {
    'vetera-novis.bonaventure-breviloquium': '72',
    'vetera-novis.itinerarium-mentis-in-deum': '1784',
    'vetera-novis.bonaventure-de-reductione-artium-ad-theologiam': '2196',
  },
  'diorisis.0086-001': {
    'vetera-novis.aristotelis-analytica-posteriora': 'AHys.Α',
  },
  'early.pacian-of-barcelona-the-extant-works': {
    'tmp217.tmp217.opp-lat1': '1.0',
    'tmp218.tmp218.opp-lat1': '4.0',
    'tmp219.tmp219.opp-lat1': '5.0',
  },
  'early.patricius-the-confession-and-the-letter-to-coroticus': {
    'tmp872.tmp872.opp-lat1': '1.1',
    'tmp873.tmp873.opp-lat1': '2.1',
  },
  'glaux.0086-001': {
    'vetera-novis.aristotelis-analytica-posteriora': 'posteriora.1.1',
  },
  'lacus-curtius.suetonius-12caesars': {
    'phi1348.abo011': 'Julius.1.1',
    'phi1348.abo012': 'Augustus.1.1',
    'phi1348.abo013': 'Tiberius.1.1',
    'phi1348.abo014': 'Caligula.1.1',
    'phi1348.abo015': 'Claudius.1.1',
    'phi1348.abo016': 'Nero.1.1',
    'phi1348.abo017': 'Galba.1.1',
    'phi1348.abo018': 'Otho.1.1',
    'phi1348.abo019': 'Vitellius.1.1',
    'phi1348.abo020': 'Vespasian.1.1',
    'phi1348.abo021': 'Titus.1.1',
    'phi1348.abo022': 'Domitian.1.1',
  },
  'latin-library.appvergcomp': {
    'latin-library.appverg-aetna': '600',
    'phi0692.phi001': '1',
    'phi0692.phi002': '104',
    'phi0692.phi003': '185',
    'phi0692.phi005': '1248',
    'phi0692.phi006': '1287',
    'phi0692.phi007': '2.35',
    'phi0692.phi008': '2.577',
    'phi0692.phi009': '2.626',
    'phi0692.phi011': '16.51',
    'phi0692.phi012': '16.174',
    'phi0692.phi013': '16.201',
  },
  'latin-library.sall-ep': {
    'lacus-curtius.sallust-pseudo-epistula-ad-caesarem': '1.1',
    'lacus-curtius.sallust-pseudo-oratio-ad-caesarem': '2.1',
  },
  'latin-library.sen-sen-consolatione': {
    'stoa0255.stoa006': '3.1.1',
    'stoa0255.stoa007': '2.1.1',
    'stoa0255.stoa008': '1.1.50',
  },
  'medieval-ocr.ia-bub-gb-35vga2n2lokc': {'stoa0058.stoa001': '480'},
  'medieval-ocr.ia-deconsolationeph00boet-0': {
    'stoa0058.stoa001': '55',
    'tmp1040.tmp1040.opp-lat1': '40',
  },
  'migne-latin.augustinus-de-gratia-christi-et-de-peccato-originali': {
    'stoa0040.stoa056c': '2.1.1',
  },
  'ogl.commentaria-04-1': {
    'tlg2034.tlg006': 'tlg2034-tlg006.1.head1',
    'tlg2034.tlg007': 'tlg2034-tlg007.3.head1',
  },
  'ogl.commentaria-04-2': {
    'tlg2036.tlg001': 'http://data.perseus.org/catalog/urn:cts:greekLit:tlg2036.tlg001.opp-grc1.head1',
    'tlg4016.tlg001': 'cts:greekLit:tlg4016.tlg001.head1',
    'tlg4016.tlg002': 'cts:greekLit:tlg4016.tlg002.head1',
    'tlg4016.tlg003': 'cts:greekLit:tlg4016.tlg003.head1',
    'tlg4016.tlg004': 'cts:greekLit:tlg4016.tlg004.head1',
    'tlg4016.tlg005': 'cts:greekLit:tlg4016.tlg004.1.head1',
  },
  'ogl.commentaria-05-1-3': {
    'tlg2001.tlg038': 'tlg2001-tlg038.head1',
    'tlg2001.tlg039': 'tlg2001-tlg039.head1',
    'tlg2001.tlg040': 'tlg2001-tlg040.head1',
  },
  'ogl.commentaria-05-4-6': {
    'tlg2001.tlg041': 'tlg2001-tlg041.1.head1',
    'tlg2001.tlg043': '1.head1',
  },
  'ogl.commentaria-06-1-2': {
    'tlg4017.tlg001': 'tlg4017-tlg001.1.head1',
    'tlg4018.tlg001': 'tlg4018-tlg001.1.head1',
  },
  'ogl.commentaria-12-1-2': {
    'tlg4019.tlg001': 'tlg4019-tlg001.head1',
    'tlg4019.tlg002': 'tlg4019-tlg001.2.head1',
    'tlg4019.tlg003': 'tlg4019-tlg003.head1',
  },
  'ogl.commentaria-13-1-2': {
    'tlg4015.tlg001': 'tlg4015-tlg001.1.head1',
    'tlg4015.tlg002': 'tlg4015-tlg002.head1',
  },
  'ogl.commentaria-13-3': {
    'tlg4015.tlg004': 'tlg4015-tlg003.1.head1',
    'tlg9004.tlg001': '3.head1',
  },
  'ogl.commentaria-14-1': {
    'tlg4015.tlg005': 'tlg4015-tlg005.1.head1',
    'tlg4015.tlg006': 'tlg4015-tlg005.tlg4015-tlg005.head1',
    'tlg4015.tlg007': 'tlg4015-tlg005.tlg4015-tlg005.head2',
  },
  'ogl.commentaria-18-1-2': {
    'tlg4020.tlg001': 'tlg4020-tlg001.1.head1',
    'tlg4020.tlg002': 'tlg4020-tlg001.tlg4020-tlg002.1.head1',
    'tlg4021.tlg001': 'tlg4021-tlg002.1.head1',
    'tlg4021.tlg002': 'tlg4021-tlg002.2.head1',
    'tlg9019.tlg001': 'tlg9019-tlg001.1.head1',
  },
  'ogl.commentaria-19': {
    'tlg0615.tlg001': 'tlg0615-tlg001.1.head1',
    'tlg4033.tlg003': 'tlg4033-tlg003.head1',
  },
  'ogl.commentaria-22-1': {
    'tlg4034.tlg002': 'http://data.perseus.org/catalog/urn:cts:greekLit:tlg4034.tlg002.opp-grc1.1.head1',
    'tlg4034.tlg003': 'tlg4034-tlg003.head1',
    'tlg4034.tlg004': 'tlg4034-tlg003.4.head1',
    'tlg4034.tlg005': 'tlg4034-tlg003.6.head1',
    'tlg4034.tlg006': 'tlg4034-tlg006.head1',
  },
  'ogl.commentaria-23': {
    'tlg4030.tlg001': 'http://data.perseus.org/catalog/urn:cts:greekLit:tlg4030.tlg001.opp-grc1.1.head1',
    'tlg4027.tlg001': 'VOLUMINIS_XXIII.2.head1',
    'tlg2001.tlg042': 'VOLUMINIS_XXIII.VOLUMINIS_XXIII.3.head1',
  },
  'ogl.fragmentevorsokratiker-1': {
    'tlg0267.tlg002': 'VOL..11.head1',
    'tlg0267.tlg003': 'VOL..11.head1',
    'tlg0521.tlg008': 'VOL..13.head1',
    'tlg0620.tlg002': 'VOL..35.head1',
    'tlg0626.tlg002': 'VOL..12.head1',
    'tlg1319.tlg002': 'VOL..50.head2',
    'tlg1342.tlg002': 'VOL..21.head1',
    'tlg1562.tlg002': 'VOL..18.head1',
    'tlg1596.tlg002': 'VOL..32.head1',
  },
  'ogl.fragmentevorsokratiker-2': {
    'tlg0020.tlg006': 'vol..4.head2',
    'tlg0319.tlg004': 'vol..19.head1',
    'tlg0579.tlg010': 'vol..head1',
    'tlg0593.tlg001': 'vol..14.p66',
    'tlg0593.tlg002': 'vol..14.p76',
    'tlg0630.tlg002': 'vol..7.head3',
    'tlg1134.tlg001': 'vol..20.head1',
    'tlg1147.tlg003': 'vol..18.head1',
    'tlg1304.tlg002': 'vol..2.head1',
    'tlg1309.tlg001': 'vol..21.head1',
    'tlg1347.tlg004': 'vol..3.head3',
    'tlg1390.tlg004': 'vol..9.head1',
    'tlg1434.tlg004': 'vol..17.head1',
    'tlg1634.tlg002': 'vol..15.head1',
    'tlg2691.tlg002': 'vol..2.head2',
  },
  'ogl.gregorynazianzus-1899': {
    'tlg2022.tlg007': 'vol..1.head1',
    'tlg2022.tlg008': 'vol..2.head1',
    'tlg2022.tlg009': 'vol..3.head1',
    'tlg2022.tlg010': 'vol..4.head1',
    'tlg2022.tlg011': 'vol..5.head1',
  },
  'ogl.kinkel-epicorum': {
    'tlg0020.tlg006': 'vol._i.5.head2',
    'tlg0242.tlg003': 'vol._i.25.head1',
    'tlg2691.tlg002': 'vol._i.42.head1',
  },
  'ogl.libanius-9': {'tlg2200.tlg008': 'VOL._IX.2.head1'},
  'ogl.meineke-fcg4': {'tlg0541.tlg042': 'vol._iv.6.head1'},
  'ogl.nauck-tragicorvm-graecorvm-fragmenta': {
    'tlg0006.tlg020': 'vol..7.head1',
    'tlg0301.tlg001': 'vol..60.head1',
  },
  'ogl.philo-1': {
    'tlg0018.tlg001': 'vol._i.1.head1',
    'tlg0018.tlg002': 'vol._i.2.head1',
    'tlg0018.tlg003': 'vol._i.5.head1',
    'tlg0018.tlg004': 'vol._i.6.head1',
    'tlg0018.tlg005': 'vol._i.7.head1',
  },
  'ogl.philo-2': {
    'tlg0018.tlg006': 'vol._ii.1.head1',
    'tlg0018.tlg007': 'vol._ii.2.head1',
    'tlg0018.tlg008': 'vol._ii.2.head3',
    'tlg0018.tlg009': 'vol._ii.3.head1',
    'tlg0018.tlg010': 'vol._ii.4.head1',
    'tlg0018.tlg011': 'vol._ii.5.head1',
    'tlg0018.tlg012': 'vol._ii.6.head1',
    'tlg0018.tlg013': 'vol._ii.7.head1',
    'tlg0018.tlg014': 'vol._ii.8.head1',
  },
  'ogl.philo-3': {
    'tlg0018.tlg015': 'vol._iii.1.head2',
    'tlg0018.tlg016': 'vol._iii.2.head1',
    'tlg0018.tlg017': 'vol._iii.3.head1',
    'tlg0018.tlg018': 'vol._iii.4.head1',
    'tlg0018.tlg019': 'vol._iii.5.head1',
  },
  'ogl.philo-4': {
    'tlg0018.tlg020': 'VOL._IV..1.head1',
    'tlg0018.tlg021': 'VOL._IV..2.head1',
    'tlg0018.tlg022': 'VOL._IV..3.head1',
    'tlg0018.tlg023': 'VOL._IV..5.head1',
  },
  'ogl.philo-6': {
    'tlg0018.tlg027': '1.head1',
    'tlg0018.tlg028': '2.head1',
    'tlg0018.tlg029': '3.head1',
    'tlg0018.tlg030': '4.head1',
    'tlg0018.tlg031': '5.head1',
  },
  'ogl.philoomnia-5-2': {
    'tlg0018.tlg024': 'vol._v.1.head2',
    'tlg0018.tlg025': 'vol._v.11.head1',
    'tlg0018.tlg026': 'vol._v.14.head1',
    'tlg0018.tlg027': 'vol._v.17.head1',
    'tlg0018.tlg028': 'vol._v.18.head1',
  },
  'ogl.philoopera1896-4-6': {
    'tlg0018.tlg020': 'vol._iv.1.head1',
    'tlg0018.tlg021': 'vol._iv.2.head1',
    'tlg0018.tlg022': 'vol._iv.3.head1',
    'tlg0018.tlg023': 'vol._iv.5.head1',
    'tlg0018.tlg024': 'vol._v.6.head1',
    'tlg0018.tlg025': '10.head1',
    'tlg0018.tlg026': '11.head1',
    'tlg0018.tlg027': 'vol._vi.12.head1',
    'tlg0018.tlg028': 'vol._vi.13.head1',
    'tlg0018.tlg029': 'vol._vi.14.head1',
    'tlg0018.tlg030': 'vol._vi.15.head1',
    'tlg0018.tlg031': 'vol._vi.16.head1',
  },
  'ogl.poetae-lyrici-graeci-1-pindari-carmina': {
    'tlg0033.tlg001': 'vol._i.1.head3',
    'tlg0033.tlg002': 'vol._i.1.head6',
    'tlg0033.tlg003': 'vol._i.1.head8',
    'tlg0033.tlg004': 'vol._i.1.head10',
  },
  'ogl.poetae-lyrici-graeci-3': {
    'tlg0009.tlg002': 'vol._iii..6.head2',
    'tlg0199.tlg009': 'vol._iii..37.head1',
    'tlg0237.tlg004': 'vol._iii..19.head2',
    'tlg0261.tlg003': 'vol._iii..26.head1',
    'tlg0265.tlg003': 'vol._iii..27.head1',
    'tlg1274.tlg002': 'vol._iii..13.head1',
    'tlg1355.tlg002': 'vol._iii..7.head2',
    'tlg1833.tlg001': 'vol._iii..31.head1',
  },
  'ogl.poetaelyrici-2': {
    'tlg0002.tlg001': 'vol_ii.14.head1',
    'tlg0003.tlg002': 'vol_ii.27.head1',
    'tlg0059.tlg039': 'vol_ii.35.head1',
    'tlg0127.tlg001': 'vol_ii.37.head1',
    'tlg0239.tlg003': 'vol_ii.34.head1',
    'tlg0245.tlg002': 'vol_ii.10.head1',
    'tlg0258.tlg001': 'vol_ii.16.head1',
    'tlg0267.tlg003': 'vol_ii.13.head1',
    'tlg0288.tlg003': 'vol_ii.5.head1',
    'tlg0336.tlg003': 'vol_ii.49.head1',
    'tlg0679.tlg001': 'vol_ii.61.head1',
    'tlg1567.tlg001': 'vol_ii.38.head1',
    'tlg1604.tlg001': 'vol_ii.11.head1',
    'tlg1604.tlg002': 'vol_ii.11.head1',
    'tlg2622.tlg001': 'vol_ii.51.head1',
  },
  'ogl.stoicorumveterum-1': {
    'tlg1193.tlg001': 'vol.ii.1.head1',
    'tlg1269.tlg002': 'vol.ii.5.head1',
  },
  'ogl.stoicorumveterum-2': {'tlg1264.tlg001': 'vol._ii.1.head1'},
  'ogl.stoicorumveterum-3': {
    'tlg1146.tlg001': 'vol._iii.3.head2',
    'tlg1264.tlg002': 'vol._iii.1.head1',
    'tlg1264.tlg003': 'vol._iii.p2',
    'tlg1264.tlg004': 'vol._iii.p13',
    'tlg1320.tlg001': 'vol._iii.2.head2',
  },
  'openmgh.bsb00000701': {'latin-library.ottofreising-epistola': '1'},
  'openmgh.bsb00000705': {'migne-fathers.willibaldus-vita-bonifatii': '1'},
  'openmgh.bsb00000712': {'migne-carolingian.astronomus-vita-ludovici': '280'},
  'openmgh.bsb00000729': {'stoa0221a.stoa002': '57'},
  'openmgh.bsb00000736': {
    'migne-carolingian.hrotsvitha-carmen-de-gestis-oddonis': '201',
    'migne-carolingian.hrotsvitha-comoediae': '109',
    'migne-carolingian.hrotsvitha-gesta-gangolfi': '35',
    'migne-carolingian.hrotsvitha-maria': '6',
    'migne-carolingian.hrotsvitha-primordia': '229',
    'migne-carolingian.hrotsvitha-theophilus': '63',
  },
  'openmgh.bsb00000743': {
    'migne-carolingian.liutprandus-antapodosis': '3.2',
    'migne-carolingian.liutprandus-de-ottone': '159',
    'migne-carolingian.liutprandus-legatio': '175.2',
  },
  'openmgh.bsb00000749': {
    'migne-fathers.gesta-dagoberti': '401',
    'tmp1234.tmp1234.opp-lat1': '364',
  },
  'openmgh.bsb00000750': {
    'migne-carolingian.alcuinus-vita-vedasti': '414',
    'migne-carolingian.hincmarus-vita-remigii': '250',
    'migne-carolingian.lupus-vita-maximini': '74',
    'stoa0117.stoa004': '32',
    'tmp1134.tmp1134.opp-lat1': '457',
    'tmp1207.tmp1207.opp-lat1': '581',
    'tmp1362.tmp1362.opp-lat1': '630',
  },
  'openmgh.bsb00000751': {
    'migne-carolingian.alcuinus-vita-richarii': '389',
    'migne-carolingian.walafridus-vita-galli': '280.3',
    'migne-fathers.audoenus-vita-eligii': '663',
    'migne-fathers.jonas-vita-columbani': '61',
  },
  'openmgh.bsb00000752': {
    'migne-fathers.julianus-toletanus-historia-pauli': '501',
  },
  'openmgh.bsb00000754': {'tmp1220.tmp1220.opp-lat1': '372'},
  'openmgh.bsb00000758': {
    'migne-carolingian.hincmarus-annales': '55',
    'migne-carolingian.prudentius-annales': '11.2',
  },
  'openmgh.bsb00000759': {
    'latin-library.annalesregnifrancorum': '4',
    'migne-carolingian.annales-laurissenses-et-einhardi': '1',
  },
  'openmgh.bsb00000764': {
    'latin-library.annalesvedastini': '40',
    'latin-library.xanten': '1',
  },
  'openmgh.bsb00000785': {
    'stoa0249a.stoa002': '1',
    'stoa0249a.stoa003': '108.2',
  },
  'openmgh.bsb00000786': {'stoa0221a.stoa002': '3.2'},
  'openmgh.bsb00000788': {'stoa0292p.stoa001': '59', 'stoa0292p.stoa002': '63'},
  'openmgh.bsb00000790': {
    'latin-library.fortunat': '34',
    'migne-fathers.venantius-miscellanea': '1',
    'migne-fathers.venantius-vita-martini': '293',
    'stoa0171.stoa003': '59.2',
    'tmp1363.tmp1363.opp-lat1': '69.3',
    'tmp992.tmp992.opp-lat1': '19',
  },
  'openmgh.bsb00000791': {'tmp1220.tmp1220.opp-lat1': '11.2'},
  'openmgh.bsb00000792': {
    'latin-library.iordanes1': '53',
    'latin-library.iordanes2': '1',
  },
  'openmgh.bsb00000793': {
    'latin-library.aus-sept-sent': '246.2',
    'phi0692.phi012': '149.2',
    'stoa0045.stoa001': '125',
    'stoa0045.stoa002': '112',
    'stoa0045.stoa003': '140',
    'stoa0045.stoa004': '55.3',
    'stoa0045.stoa005': '121.2',
    'stoa0045.stoa006': '34.2',
    'stoa0045.stoa008': '3.3',
    'stoa0045.stoa009': '32.2',
    'stoa0045.stoa010': '194.2',
    'stoa0045.stoa011': '157',
    'stoa0045.stoa012': '72',
    'stoa0045.stoa013': '40',
    'stoa0045.stoa014': '19.3',
    'stoa0045.stoa015': '127.3',
    'stoa0045.stoa016': '36',
    'stoa0045.stoa017': '119.2',
    'stoa0045.stoa018': '104',
    'stoa0045.stoa019': '82.2',
    'stoa0045.stoa021': '98',
    'stoa0045.stoa022': '41',
    'stoa0045.stoa025': '1',
    'stoa0045.stoa026': '17.4',
    'stoa0045.stoa027': '30.2',
    'stoa0045.stoa028': '132.2',
  },
  'openmgh.bsb00000794': {'stoa0271.stoa002': '1'},
  'openmgh.bsb00000795': {
    'stoa0193.stoa013': '194.2',
    'tmp1131.tmp1131.opp-lat1': '165',
    'tmp949.tmp949.opp-lat1': '12.2',
    'tmp950.tmp950.opp-lat1': '108.2',
    'tmp958.tmp958.opp-lat1': '106.3',
    'tmp963.tmp963.opp-lat1': '201',
    'tmp965.tmp965.opp-lat1': '6.2',
    'tmp966.tmp966.opp-lat1': '161',
    'tmp967.tmp967.opp-lat1': '113',
  },
  'openmgh.bsb00000796': {
    'stoa0114a.stoa001': '18',
    'stoa0114a.stoa002': '109',
    'stoa0114a.stoa005': '185',
    'stoa0114a.stoa006': '203',
    'stoa0114a.stoa007': '310',
    'stoa0114a.stoa008': '8',
    'stoa0114a.stoa011': '300',
    'stoa0114a.stoa012': '48',
    'stoa0114a.stoa013': '131',
    'stoa0114a.stoa014': '12',
    'stoa0114a.stoa015': '84',
    'tmp1256.tmp1256.opp-lat1': 'LIX',
  },
  'openmgh.bsb00000797': {
    'stoa0089a.stoa002': '53',
    'stoa0121g.stoa003': '265',
    'stoa0245a.stoa001': '299',
    'stoa0261.stoa001': '173',
    'stoa0261.stoa002': '126',
  },
  'openmgh.bsb00000799': {
    'stoa0089.stoa001': '285',
    'stoa0089.stoa002': '54',
    'stoa0089.stoa003': '259',
    'stoa0089.stoa004': '189',
    'stoa0089.stoa005': '347',
    'stoa0089.stoa006': '125',
    'stoa0089.stoa007': '119',
    'stoa0089.stoa008': '74',
    'stoa0089.stoa009': '15',
    'stoa0089.stoa010': '140',
    'stoa0089.stoa011': '150',
    'stoa0089.stoa012': '234',
    'stoa0089.stoa013': '175',
    'stoa0089.stoa014': '3',
    'tmp985.tmp985.opp-lat1': '411.5',
  },
  'openmgh.bsb00000824': {
    'latin-library.cassiodorus-orationes': '457',
    'tmp1259.tmp1259.opp-lat1': '419',
    'tmp1260.tmp1260.opp-lat1': '420',
    'tmp1261.tmp1261.opp-lat1': '422',
    'tmp1263.tmp1263.opp-lat1': '425',
  },
  'openmgh.bsb00000826': {
    'stoa0110b.stoa004': '114',
    'tmp1397.tmp1397.opp-lat1': '287',
    'tmp982.tmp982.opp-lat1': '23',
    'tmp985.tmp985.opp-lat1': '19',
  },
  'openmgh.bsb00000827': {
    'migne-fathers.aldhelmus-de-laudibus-virginitatis': '226',
    'migne-fathers.aldhelmus-epistolae': '475',
  },
  'openmgh.bsb00000858': {
    'latin-library.andreasbergoma': '220',
    'latin-library.erchempert': '231',
    'latin-library.origo': '2',
    'latin-library.pauldeacon-hist': '47.2',
  },
  'openmgh.bsb00000945': {'latin-library.angilbert': '52'},
  'openmgh.bsb00050862': {
    'stoa0143.stoa002': '135.2',
    'tmp1198.tmp1198.opp-lat1': '37.2',
    'tmp1199.tmp1199.opp-lat1': '297.2',
    'tmp1203.tmp1203.opp-lat1': '211.2',
  },
  'pg12.selecta-in-regum': {'tlg2042.tlg013': '1013.1'},
  'pg13.commentaria-in-matthaeum': {
    'tlg2042.tlg029': '836.1',
    'tlg2042.tlg030': '973.1',
  },
  'pg13.homiliae-in-jeremiam': {
    'tlg2042.tlg009': '256.1',
    'tlg2042.tlg021': '376.1',
  },
  'pg13.selecta-in-jeremiam': {'tlg2042.tlg010': '568.1'},
  'pg14.commentaria-in-joannem': {'tlg2042.tlg079': '524.1'},
  'pg17.supplementum-exegetica-vetus-testamentum': {
    'tlg2042.tlg014': '41.1',
    'tlg2042.tlg061': '288.1',
    'tlg2042.tlg066': '12.1',
    'tlg2042.tlg067': '16.1',
    'tlg2042.tlg068': '17.1',
    'tlg2042.tlg069': '21.1',
    'tlg2042.tlg070': '24.1',
    'tlg2042.tlg071': '36.1',
    'tlg2042.tlg072': '37.1',
    'tlg2042.tlg073': '57.1',
    'tlg2042.tlg074': '105.1',
    'tlg2042.tlg075': '161.1',
    'tlg2042.tlg076': '253.1',
  },
  'pg8.paedagogus': {'tlg0555.tlg003': '681.1'},
  'phi0914.phi001.perseus-lat2': {'latin-library.livy-liv-per2': '1.17s.head1'},
  'philosophy-translations.pg10661': {
    'tlg0557.tlg001': 'front.8',
    'tlg0557.tlg002': 'front.233',
  },
  'philosophy-translations.pg64576': {
    'stoa0255.stoa012': '1.1',
    'stoa0255.stoa009': '2.1',
    'stoa0255.stoa010': '3.1.1',
    'stoa0255.stoa007': '6.1',
    'stoa0255.stoa014': '7.1',
    'stoa0255.stoa011': '8.1',
    'stoa0255.stoa013': '9.1',
    'stoa0255.stoa004': '10.1',
    'stoa0255.stoa006': '11.1',
    'stoa0255.stoa008': '12.1',
    'latin-library.sen-sen-clem': '13.1',
  },
  'philosophy-translations.schleiermacher-1-1': {
    'tlg0059.tlg012': '32',
    'tlg0059.tlg020': '894',
    'tlg0059.tlg022': '1036',
    'tlg0059.tlg019': '1382',
  },
  'philosophy-translations.schleiermacher-1-2': {
    'tlg0059.tlg018': '27',
    'tlg0059.tlg001': '180',
    'tlg0059.tlg009': '474',
    'tlg0059.tlg002': '783',
    'tlg0059.tlg003': '953',
    'tlg0059.tlg027': '1110',
    'tlg0059.tlg026': '1343',
    'tlg0059.tlg015': '1660',
    'tlg0059.tlg033': '1852',
    'tlg0059.tlg014': '2078',
  },
  'philosophy-translations.schleiermacher-2-1': {
    'tlg0059.tlg023': '17',
    'tlg0059.tlg006': '1540',
    'tlg0059.tlg024': '2955',
    'tlg0059.tlg021': '3697',
  },
  'philosophy-translations.schleiermacher-2-2': {
    'tlg0059.tlg005': '26',
    'tlg0059.tlg007': '1047',
    'tlg0059.tlg008': '2471',
    'tlg0059.tlg011': '3645',
  },
  'philosophy-translations.schleiermacher-2-3': {
    'tlg0059.tlg004': '27',
    'tlg0059.tlg010': '406',
    'tlg0059.tlg017': '1799',
    'tlg0059.tlg016': '1988',
    'tlg0059.tlg013': '2043',
    'tlg0059.tlg028': '3110',
    'tlg0059.tlg025': '3232',
    'tlg0059.tlg029': '3714',
  },
  'public-domain.pg13316': {
    'stoa0058.stoa025': '74',
    'stoa0058.stoa028': '150',
    'stoa0058.stoa003': '169',
    'stoa0058.stoa006': '211',
    'stoa0058.stoa023': '244',
    'stoa0058.stoa001': '357',
  },
  'scta.taca84': {
    'vetera-novis.summa-theologiae-prima-pars': 'TAca84-d1e41-Hd1e99',
    'vetera-novis.summa-theologiae-prima-secundae': 'd51.h1',
    'vetera-novis.summa-theologiae-secunda-secundae': 'TAca84-d1e1272-d1e132',
    'vetera-novis.summa-theologiae-tertia-pars': 'TAca84-d1e2260-Hd1e97',
  },
  'stoa0040.stoa046.opp-lat2': {'stoa0040.stoa056c': 'p60'},
  'stoa0104p.stoa003.opp-lat2': {
    'stoa0104p.stoa021': '4.ab1',
    'latin-library.tertullian-tertullian-deiudicio': '6.ab1',
    'latin-library.tertullian-tertullian-genesis': 'head1',
    'latin-library.tertullian-tertullian-propheta': '3.ab1',
  },
  'stoa0149b.stoa008.opp-lat1': {
    'stoa0149b.stoa015': '1.head1',
    'stoa0149b.stoa016': '2.1.ab1',
  },
  'tlg0086.tlg001.1st1k-grc1': {
    'vetera-novis.aristotelis-analytica-posteriora': 'posteriora.1.1.head1',
  },
  'tlg0086.tlg001.1st1k-grc2': {
    'vetera-novis.aristotelis-analytica-posteriora': '2.1.1.head1',
  },
  'tlg0086.tlg918.reader-eng': {
    'tlg0086.tlg018': '467b',
    'tlg0086.tlg037': '470b',
  },
  'tlg0086.tlg918.reader-grc': {
    'tlg0086.tlg018': '467b',
    'tlg0086.tlg037': '470b',
  },
  'tlg0358.tlg001.1st1k-grc1': {'tlg0358.tlg005': '3.head1'},
  'tlg0555.tlg002.1st1k-grc1': {'tlg0555.tlg003': '3.12.head1'},
  'tlg2042.tlg005.1st1k-grc1': {'tlg2042.tlg079': '19.head1'},
  'tlg2042.tlg019.1st1k-grc1': {'tlg2042.tlg084': '2.10.1.head1'},
  'tlg4090.tlg001.1st1k-grc1': {
    'pg71.in-oseam': 'hosea.praefatio.head1',
    'pg71.in-joelem': 'joel.1.head1',
    'pg71.in-amos': 'amos.1.head1',
    'pg71.in-abdiam': 'obadiah.1.head1',
    'pg71.in-jonam': 'jonah.1.head1',
    'pg71.in-michaeam': 'micah.1.head1',
    'pg71.in-nahum': 'nahum.1.head1',
    'pg71.in-habacuc': 'habakkuk.1.head1',
    'pg71.in-sophoniam': 'zephaniah.1.head1',
    'pg71.in-aggaeum': 'haggai.1.head1',
    'pg72.in-zachariam': 'zechariah.1.head1',
    'pg72.in-malachiam': 'malachi.1.head1',
  },
  'tmp976.tmp976.opp-lat1': {
    'stoa0238.stoa003': 'head1',
    'stoa0238.stoa004': 'ab2',
    'stoa0238.stoa005': 'p22',
    'stoa0238.stoa006': 'p24',
  },
  'tlg0732.tlg011.1st1k-grc1': {'alcorpus-alex-int.la': '1.head1'},
  'tlg0732.tlg012.1st1k-grc1': {
    'alcorpus-alex-augm.la': '1.5.head1',
    'alcorpus-alex-sens.la': '3.3.head1',
  },
};

/// Texts that are the same as one under another name: the work that they are, too.
const alsoWorks = <String, List<String>>{
  'fathers.acta-pauli-acts-of-paul-and-thecla': ['tlg0388.tlg004'],
  'fathers.gregory-of-nazianzus-oration-29-the-third-theological-oration': [
    'tlg2022.tlg009',
  ],
  'fathers.gregory-of-nazianzus-oration-30-the-fourth-theological-oration': [
    'tlg2022.tlg010',
  ],
  'fathers.testamentum-abrahae-testament-of-abraham': [
    'tlg1701.tlg001',
    'tlg1701.tlg002',
  ],
  'latin-library.adso': ['stoa0040.stoa033b'],
  'latin-library.perp': ['tlg2016.tlg001'],
  'latin-library.sulpicia': ['phi0660.phi003'],
  'latin-library.tertullian-tertullian-adsenatorem': ['stoa0104p.stoa021'],
  'migne-fathers.fulgentius-de-fide-ad-petrum': ['stoa0040.stoa041b'],
  'ogl.athenaeuskaibel-1': ['tlg0008.tlg001'],
  'ogl.athenaeuskaibel-2': ['tlg0008.tlg001'],
  'ogl.athenaeuskaibel-3': ['tlg0008.tlg001'],
  'ogl.commentaria-07': ['tlg4013.tlg001'],
  'ogl.commentaria-08': ['tlg4013.tlg003'],
  'ogl.commentaria-10': ['tlg4013.tlg004'],
  'ogl.commentaria-11': ['tlg4013.tlg005'],
  'ogl.commentaria-15': ['tlg4015.tlg008'],
  'ogl.commentaria-16-17': ['tlg4015.tlg009'],
  'ogl.commentaria-20': ['tlg4031.tlg002'],
  'philosophy-translations.schleiermacher-3-1': ['tlg0059.tlg030'],
  'scta.augch8': ['stoa0040.stoa041b'],
  'scta.y7898a': ['stoa0040.stoa065b'],
  'stoa0040.stoa033b.opp-lat1': ['latin-library.adso'],
  'stoa0040.stoa041b.opp-lat1': ['scta.augch8'],
  'stoa0040.stoa065b.opp-lat1': ['scta.y7898a'],
  'stoa0040a.stoa037e.opp-lat1': ['scta.augustine83quest'],
  'stoa0104p.stoa021.opp-lat1': [
    'latin-library.tertullian-tertullian-adsenatorem',
  ],
  'tmp0.tmp0.opp-lat1': ['tlg2016.tlg001'],
  'tmp1434.tmp1434.opp-lat1': ['latin-library.martinbraga-exhortatio'],
  // The book on plants of Nicolaus of Damascus stands in Greek, from the Latin, among the works of Aristotle.
  'alcorpus-nico-plan.ar': ['tlg0086.tlg039'],
  'alcorpus-nico-plan.la': ['tlg0086.tlg039'],
  'ocp.testament-abraham-a-james': ['tlg1701.tlg001'],
  'ocp.testament-abraham-b-james': ['tlg1701.tlg002'],
};

/// Of both, those that have the name of an editor instead of the author in our sources,
/// or none, or the title of a series. They stand under the works alone.
const underWorksAlone = <String>{
  'early.pacian-of-barcelona-the-extant-works',
  'early.patricius-the-confession-and-the-letter-to-coroticus',
  'fathers.acta-pauli-acts-of-paul-and-thecla',
  'fathers.gregory-of-nazianzus-oration-29-the-third-theological-oration',
  'fathers.gregory-of-nazianzus-oration-30-the-fourth-theological-oration',
  'fathers.testamentum-abrahae-testament-of-abraham',
  'latin-library.appvergcomp',
  'latin-library.perp',
  'ogl.athenaeuskaibel-1',
  'ogl.athenaeuskaibel-2',
  'ogl.athenaeuskaibel-3',
  'ogl.commentaria-04-1',
  'ogl.commentaria-05-1-3',
  'ogl.commentaria-05-4-6',
  'ogl.commentaria-06-1-2',
  'ogl.commentaria-07',
  'ogl.commentaria-08',
  'ogl.commentaria-10',
  'ogl.commentaria-11',
  'ogl.commentaria-12-1-2',
  'ogl.commentaria-13-1-2',
  'ogl.commentaria-13-3',
  'ogl.commentaria-15',
  'ogl.commentaria-16-17',
  'ogl.commentaria-18-1-2',
  'ogl.commentaria-20',
  'ogl.poetae-lyrici-graeci-1-pindari-carmina',
  'philosophy-translations.schleiermacher-3-1',
  'ocp.testament-abraham-a-james',
  'ocp.testament-abraham-b-james',
};
