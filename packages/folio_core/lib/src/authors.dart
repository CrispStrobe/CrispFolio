import 'fold.dart';
import 'work_titles.dart';

/// Letters and digits of [name] without accents, capitals and signs, with `i`
/// for `j` and `u` for `v`: `Joannes` and `Ioannes`, `al-Ghazālī` and `Al Ghazali`
/// come out the same.
String plainName(String name) {
  final known = _plain[name];
  if (known != null) return known;
  // Lists of all texts ask for the same names again and again. It must not grow
  // for ever, though, when somebody types.
  if (_plain.length > 60000) _plain.clear();
  return _plain[name] = fold(name, 'la').replaceAll(_sign, ' ').trim();
}

final _plain = <String, String>{};
final _sign = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

/// Names under which our sources have the same author. Collections write them in
/// Latin or English, with or without a title. Where the ids of the texts have a
/// number for the author, `Corpus` finds other names by itself.
///
/// Each was looked at. Names that look alike are often two people: Simplicius the
/// pope, Gorgias of Athens, Eutropius the bishop. So nothing is joined by likeness.
const _names = <String, List<String>>{
  'Abbo of Fleury': ['Abbo Floriacensis'],
  'Abbo of Saint-Germain': ['Abbo Sangermanensis'],
  'Adamnan of Iona': ['Adamnanus Hiiensis', 'Adamnan, Saint'],
  'Aesop': ['Aesopus et Aesopica'],
  'Aimoin of Fleury': ['Aimoinus Floriacensis'],
  'Al-Ghazali': ['Ghazali', 'Abu Hamid al-Ghazali'],
  'Albert the Great': ['Albertus Magnus', 'Albert der Große', 'Albert der Grosse'],
  'Alcuin': ['Alcuinus'],
  'Aldhelm': ['Aldhelmus Schireburnensis'],
  'Alexander of Aphrodisias': ['Alexander Aphrodisiensis'],
  'Amalarius of Metz': ['Amalarius Metensis', 'Amalarius Fortunatus Trevirensis'],
  'Ambrose': ['Ambrosius', 'Sanctus Ambrosius', 'Ambrosius Mediolanensis', 'Ambrose of Milan'],
  'Ammianus Marcellinus': ['Ammian'],
  'Amulo of Lyon': ['Amulo Lugdunensis'],
  'Angelomus of Luxeuil': ['Angelomus Luxovensis'],
  'Anonymous': ['Anonymus', 'Anonymi', 'Auctor Incertus', 'Incertus'],
  'Aristotle': ['Aristoteles', 'Aristoteles et Corpus Aristotelicum'],
  'Aristoxenus': ['Aristoxenus Tarentinus'],
  'Arnobius': ['Arnobius of Sicca'],
  'Arnobius the Younger': ['Arnobius Iunior'],
  'Arrian': ['Arrianus Nicomedensis'],
  'Athanasius of Alexandria': ['Athanasius', 'Athanasius Alexandrinus'],
  'Athenaeus of Naucratis': ['Athenaeus Naucratita'],
  'Atto of Vercelli': ['Atto Vercellensis'],
  'August Meineke': ['Augustus Meineke'],
  'August Nauck': ['Avgvstvs Navck'],
  'Augustine': [
    'Augustinus',
    'Aurelius Augustinus',
    'Augustine of Hippo',
    'Augustinus Hipponensis',
    'Augustine, Saint',
  ],
  'Basil of Caesarea': [
    'Basilius',
    'Basilius Caesariensis',
    'Basil, Saint, Bishop of Caesarea',
    'Basil the Great',
  ],
  'Bede': ['Beda', 'Beda Venerabilis', 'Bede the Venerable'],
  'Benedict of Aniane': ['Benedictus Anianensis'],
  'Benedict of Nursia': ['Benedictus Nursinus'],
  'Benedictus de Spinoza': ['Spinoza'],
  'Boethius': ['Boethius. Severinus', 'Anicius Manlius Severinus Boethius'],
  'Bonaventure': ['Bonaventura', 'Bonaventura de Balneoregio'],
  'Boniface of Mainz': ['Bonifacius Moguntinus'],
  'Braulio of Zaragoza': ['Braulio Caesaraugustanus', 'Braulio Caesaraugustiani Episcopus'],
  // Of the wars after the Civil War nobody knows the author; they stand with Caesar's.
  'Caesar': ['Julius Caesar', 'Gaius Julius Caesar', 'Pseudo-Caesar'],
  'Caesarius of Arles': ['Caesarius Arelatensis', 'Caesarius Arelatensis Episcopus'],
  'Cassiodorus': ['Cassiodorus Vivariensis Abbas', 'Cassiodorus Vivariensis'],
  'Christian of Stavelot': ['Christianus Stabulensis', 'Christianus Druthmarus'],
  'Chromatius of Aquileia': ['Chromatius Aquileiensis'],
  'Cicero': [
    'Marcus Tullius Cicero',
    'Cicero, Marcus Tullius',
    'M. Tullius Cicero',
    'Marcus Tulius Cicero',
  ],
  'Claudianus Mamertus': ['Mamertus Claudianus'],
  'Clement of Alexandria': ['Clemens Alexandrinus'],
  'Clement of Rome': ['Clemens Romanus', 'Clemens Romanus (Clement of Rome)'],
  'Columbanus': ['Columbanus Hibernus'],
  'Critias': ['Critias Atheniensis'],
  'Curtius Rufus': ['Curtius', 'Curtius Rufus, Quintus'],
  'Cyprian': ['Cyprian Saint, Bishop of Carthage', 'Cyprianus Carthaginensis'],
  'Cyril of Alexandria': ['Cyrillus Alexandrinus'],
  'Cyril of Jerusalem': ['Cyrillus Hierosolymitanus'],
  'Defensor of Ligugé': ['Defensor Locociagensis'],
  'Dracontius': ['Dracontius Blossius Aemilius'],
  'Dungal': ['Dungalus Reclusus'],
  'Durand of Saint-Pourçain': ['Durandus of St. Pourcain'],
  'Egeria': ['Itinera Hierosolymitana / Egragia'],
  'Einhard': ['Einhardus', 'Eginhardus'],
  'Ennodius': ['Ennodius Ticinensis', 'Ennodius, Magnus Felix'],
  'Eucherius of Lyon': [
    'Eucherius',
    'Eucherius Lugdonensis Episcopus',
    'Eucherius Lugdunensis',
    'Eucherius of Lyon, Saint',
  ],
  'Eunapius': ['Eunapius Sardianus'],
  'Euphorion': ['Euphorion Chalcidensis'],
  'Eusebius of Caesarea': ['Eusebius Caesariensis'],
  'Facundus of Hermiane': ['Facundus Hermianensis'],
  'Faustus of Riez': ['Faustus Rhegiensis'],
  'Feofan Prokopovych': ['Theophanes Prokopovic'],
  'Flodoard of Reims': ['Flodoardus Remensis'],
  'Freculf of Lisieux': ['Freculphus Lexoviensis', 'Freculphus Lexovensis'],
  'Fredegarius': ['Fredegarius Scholasticus'],
  'Friedrich Wilhelm Joseph Schelling': ['Schelling'],
  'Fronto': ['M. Cornelius Fronto', 'Marcus Cornelius Fronto'],
  // Not `Fulgentius` alone: that may be the author of the Mythologies.
  'Fulgentius of Ruspe': ['Fulgentius Ruspensis', 'Fulgentius Ruspensis Episcopus'],
  'Galen': ['Galenus'],
  'Gaudentius of Brescia': ['Gaudentius Brixiensis', 'Gaudentius Brixiae Episcopus'],
  'Gelasius I': ['SS Gelasius I'],
  'Georg Wilhelm Friedrich Hegel': ['Hegel'],
  'Gorgias': ['Gorgias of Leontini'],
  'Gottfried Kinkel': ['Godofredus Kinkel'],
  'Gregory of Nazianzus': ['Gregorius Nazianzenus'],
  'Gregory of Nyssa': ['Gregorius Nyssenus'],
  'Gregory of Tours': ['Gregorius Turonensis Episcopus', 'Gregorius Turonensis'],
  'Gregory the Great': ['Gregorius Magnus', 'Gregorius I Magnus', 'SS Gregorius I Magnus'],
  'Grimlaicus': ['Grimlaicus presbyter'],
  'Hans von Arnim': ['Hans Friedrich August von Arnim'],
  'Hecataeus of Abderita': ['Hecataeus Abderita'],
  'Heiric of Auxerre': ['Hericus Antissiodorensis'],
  'Hermann Diels': ['Hermannus Diels', 'Hermann Alexander Diels'],
  'Hesiod': ['Hesiodus'],
  'Heterius of Osma': ['Heterius Uxamensis'],
  'Hilary of Poitiers': ['Hilarius Pictaviensis', 'Hilary, Saint, Bishop of Poitiers'],
  'Hippocrates': ['Hippocrates et Corpus Hippocraticum'],
  'Historia Augusta': ['Scriptores Historiae Augustae'],
  'Homer': ['Homerus'],
  'Hrotsvitha': ['Hrotsvitha Gandeshemensis', 'Hrothsuita Gandersheimensis'],
  'Hucbald': ['Hucbaldus S. Amandi', 'Hucbald of Saint-Amand'],
  'Hugh of Saint-Victor': ['Hugh of St. Victor'],
  'Ignatius of Antioch': ['Ignatius Antiochenus'],
  'Ildefonsus of Toledo': ['Hildefonsus Toletanus'],
  'Immanuel Kant': ['Kant'],
  'Isidore of Seville': ['Isidorus Hispalensis', 'Isidorus Hispaliensis'],
  'Jerome': ['Hieronymus', 'Hieronymus Stridonensis', 'Jerome, Saint', 'St. Jerome'],
  'Johann Gottlieb Fichte': ['Fichte'],
  'John Cassian': ['Joannes Cassianus', 'Cassian, John', 'Cassianus Ioannes'],
  'John Chrysostom': ['Joannes Chrysostomus', 'Johannes Chrysostomus', 'Chrysostom'],
  'John Malalas': ['Joannes Malalas', 'Joannes Malala'],
  'John of Bassolis': ['John Bassolis'],
  'John of Damascus': ['Joannes Damascenus', 'Johannes Damascenus', 'John of Damascus, Saint'],
  'John of Salerno': ['Joannes Italus'],
  'John the Deacon': ['Johannes Hymmonides'],
  'Jonas of Bobbio': ['Jonas Bobiensis'],
  'Joseph Addison': ['Addison', 'Josephus Addison'],
  'Julian of Toledo': ['Julianus Toletanus'],
  'Julianus Pomerius': ['Iulianus Pomerius'],
  'Junillus': ['Junilius Africanus Episcopus'],
  'Justin Martyr': ['Justinus Martyr'],
  'Justinian': ['Justinian I', 'Justinianus Imperator'],
  'Justus of Urgell': ['Justus Urgellensis', 'Justus Urgellensis Episcopus'],
  'Juvencus': ['Vettius Aquilinus Juvencus', 'Juvencus, Caius Vettius Aquilinus'],
  'Leo the Great': ['SS Leo I. Magnus', 'Leo Magnus'],
  'Liberatus of Carthage': ['Liberatus Carthaginensis', 'Liberatus Carthaginensis Diaconus'],
  'Liutprand of Cremona': ['Liutprandus Cremonensis'],
  'Livy': ['Titus Livius', 'Titus Livius (Livy)'],
  'Lucian of Samosata': ['Lucian', 'Lucianus'],
  'Marcus Aurelius': ['Marcus Aurelius Antoninus Imperator'],
  'Marius Victorinus': ['Victorinus, Marius', 'Victorinus Afrus'],
  'Martin Luther': ['Luther'],
  'Martin of Braga': ['Martinus Dumiensis Episcopus Bracarensis'],
  'Maximus of Turin': ['Maximus Taurinensis', 'Maximus Taurinensis Episcopus'],
  'Michael of Ephesus': ['Michael Ephesius'],
  'Minucius Felix': ['M. Minucius Felix', 'Minucius Felix, Marcus'],
  'Monumenta Vetera Ad Arianorum Doctrinam Pertinentia': [
    'Monumenta Vetera Ad Arianorum Doctrinam',
  ],
  'Nicetas Stethatos': ['Nicetas Pectoratus', 'Nicetas Pectoratus (Stethatos)'],
  'Nicholas of Cusa': [
    'Nicholas of Cusa (Nicolaus Cusanus)',
    'Nicolaus Cusanus',
    'Nikolaus von Kues',
    'Cusanus',
  ],
  'Nithard': ['Nithardus', 'Nithardus S. Richarii'],
  'Notker the Stammerer': ['Notkerus Balbulus'],
  'Novatian': ['Novatianus'],
  'Optatus of Milevis': ['Optatus Milevitanus', 'Optatus, Saint, Bishop of Mileve'],
  'Origen': ['Origenes'],
  'Orosius': ['Orosius, Paulus', 'Paulus Orosius'],
  'Pacian of Barcelona': ['Pacianus Barcilonensis', 'Pacianus'],
  'Paul the Deacon': ['Paulus Vinfridus', 'Paulus Diaconus'],
  'Paulinus of Nola': ['Paulinus of Nola, Saint', 'Paulinus Nolanus'],
  'Paulinus of Pella': ['Paulinus Pellaeus'],
  'Peter Abelard': ['Petrus Abaelardus'],
  'Peter Auriol': ['Peter Aureoli'],
  'Peter Chrysologus': ['Petrus Chrysologus'],
  'Philastrius of Brescia': [
    'Philastrius Brixiensis',
    'Philastrius Episcopus',
    'Philastrius, Saint, Bishop of Brescia',
  ],
  'Philip Melanchthon': ['Melanchthon'],
  'Philo of Alexandria': ['Philo', 'Philo Alexandrinus', 'Philo Judaeus'],
  'Philo of Byblos': ['Philo Byblius'],
  'Phoebadius of Agen': ['Phoebadius Aginnensis'],
  'Plato': ['Platon'],
  'Plutarch': ['Plutarchus'],
  'Polycarp': ['Polycarpus Smyrnaeus'],
  'Pontius the Deacon': ['Pontius Diaconus', 'Sanctus Pontius / Pontius Diaconus'],
  'Possidius': ['Possidius Calamensis'],
  'Primasius of Hadrumetum': ['Primasius Adrumetanus', 'Primasius Adrumetanus Episcopus'],
  'Proba': ['Valeria Faltonia Proba'],
  'Prosper of Aquitaine': [
    'Prosperus Aquitanus',
    'St. Prosperus of Aquitaine',
    'Prosper Tiro Aquitanus',
  ],
  'Pseudo-Augustine': ['Augustinus (pseudo)', 'Pseudo-Augustinus'],
  'Pseudo-Dionysius': [
    'Dionysius Areopagita',
    'Dionysius the Areopagite',
    'Pseudo-Dionysius Areopagita',
    'Pseudo-Dionysius the Areopagite',
  ],
  'Prudentius': ['Aurelius Prudentius'],
  'Rabanus Maurus': ['Hrabanus Maurus'],
  'Ratherius of Verona': ['Ratherius Veronensis'],
  'Regino of Prüm': ['Regino Prumiensis'],
  'Remigius of Auxerre': ['Remigius Antissiodorensis'],
  'Rimbert': ['Rembertus Hamburgensis'],
  'Rufinus of Aquileia': ['Rufinus Aquileiensis'],
  'René Descartes': ['Descartes'],
  'Ruotger of Cologne': ['Ruotgerus Coloniensis'],
  'Ruricius of Limoges': [
    'Ruricius',
    'Ruricius Lemovicensis Episcopus',
    'Ruricius I, Bishop of Limoges',
  ],
  'Salonius': ['Salonius Viennensis', 'Salonius Viennensis Episcopus'],
  'Salvian': [
    'Salvianus Massiliensis',
    'Salvianus Massiliensis Episcopus',
    'Salvian, of Marseilles',
  ],
  'Sedulius': ['Coelius Sedulius'],
  'Seneca': ['Lucius Annaeus Seneca', 'Seneca, Lucius Annaeus', 'Seneca Minor'],
  'Sidonius Apollinaris': ['Sidonius', 'Sidonius Apollinaris Episcopus'],
  'Simplicius': ['Simplicius of Cilicia'],
  'Smaragdus of Saint-Mihiel': ['Smaragdus'],
  'Statius': ['Statius, P. Papinius (Publius Papinius)'],
  'Strabo': ['Strabo Amasensis'],
  'Sulpicius Severus': ['Severus, Sulpicius'],
  'Taio of Zaragoza': ['Taio Caesaraugustanus', 'Taio Caesaraugustianus Episcopus'],
  'Theodor Bergk': ['Theodorus Bergk'],
  'Theodor Kock': ['Theodorus Kock'],
  'Theodoret of Cyrus': ['Theodoretus Cyrrhensis', 'Theodoretus', 'Theodoret'],
  'Theodulf of Orléans': ['Theodulfus Aurelianensis', 'Theodulfus'],
  'Thietmar of Merseburg': ['Thietmarus Merseburgensis'],
  'Thomas Aquinas': ['Aquinas', 'Thomas von Aquin', 'Thomas de Aquino'],
  'Tyconius': ['Tichonius', 'Tichonius Afer'],
  'Valerian of Cimiez': ['Valerianus Cemeliensis', 'Valerianus Cemeliensis Episcopus'],
  'Various authors': ['AA VV', 'AA VV (Auctores Varii)', 'Auctores Varii'],
  'Varro': ['M. Terentius Varro'],
  'Venantius Fortunatus': ['Venantius Fortunatus Episcopus'],
  'Vigilius of Thapsus': ['Vigilius Tapsensis'],
  'Vincent of Lérins': ['Vincentius Lirinensis'],
  'Virgil': ['Vergil', 'Vergilius', 'P. Vergilius Maro (Virgil)', 'Publius Vergilius Maro'],
  'Vitruvius': ['Vitruvius Pollio'],
  'Walafrid Strabo': ['Walafridus Strabo'],
  'Widukind of Corvey': ['Widukindus Corbeiensis'],
};

final _known = {
  for (final MapEntry(key: name, value: others) in _names.entries)
    for (final other in [name, ...others]) plainName(other): name,
};

/// The name under which [author] stands in lists, for one that has many.
String knownAuthor(String author) => _known[plainName(author)] ?? author.trim();

final _knownTitles = {
  for (final MapEntry(key: author, value: works) in workTitles.entries)
    author: {
      for (final MapEntry(key: title, value: others) in works.entries)
        for (final other in [title, ...others]) plainName(other): title,
    },
};

/// The title under which a work of [author] stands in lists, for one that has many.
String knownTitle(String author, String title) => _knownTitles[author]?[plainName(title)] ?? title;

/// Alternate names for lookup only. Matching a spelling does not establish
/// that two works have the same author.
Iterable<String> authorAliases(String author) => _names[knownAuthor(author)] ?? const [];
