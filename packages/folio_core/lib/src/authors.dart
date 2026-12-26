import 'fold.dart';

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
const _names = <String, List<String>>{
  'Albert the Great': ['Albertus Magnus', 'Albert der Große', 'Albert der Grosse'],
  'Nicholas of Cusa': [
    'Nicholas of Cusa (Nicolaus Cusanus)',
    'Nicolaus Cusanus',
    'Nikolaus von Kues',
  ],
  'Pseudo-Dionysius': [
    'Dionysius Areopagita',
    'Dionysius the Areopagite',
    'Pseudo-Dionysius Areopagita',
  ],
  'Alcuin': ['Alcuinus'],
  'Al-Ghazali': ['Ghazali', 'Abu Hamid al-Ghazali'],
  'Ambrose': ['Ambrosius', 'Sanctus Ambrosius', 'Ambrosius Mediolanensis', 'Ambrose of Milan'],
  'Ammianus Marcellinus': ['Ammian'],
  'Aristotle': ['Aristoteles', 'Aristoteles et Corpus Aristotelicum'],
  'Athanasius of Alexandria': ['Athanasius', 'Athanasius Alexandrinus'],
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
  'Boethius': ['Boethius. Severinus', 'Anicius Manlius Severinus Boethius'],
  'Caesar': ['Julius Caesar', 'Gaius Julius Caesar'],
  'Cicero': ['Marcus Tullius Cicero', 'Cicero, Marcus Tullius', 'M. Tullius Cicero'],
  'Clement of Alexandria': ['Clemens Alexandrinus'],
  'Cyril of Alexandria': ['Cyrillus Alexandrinus'],
  'Cyril of Jerusalem': ['Cyrillus Hierosolymitanus'],
  'Eusebius of Caesarea': ['Eusebius Caesariensis'],
  'Friedrich Wilhelm Joseph Schelling': ['Schelling'],
  // Not `Fulgentius` alone: that may be the author of the Mythologies.
  'Fulgentius of Ruspe': ['Fulgentius Ruspensis', 'Fulgentius Ruspensis Episcopus'],
  'Galen': ['Galenus'],
  'Georg Wilhelm Friedrich Hegel': ['Hegel'],
  'Gregory of Nazianzus': ['Gregorius Nazianzenus'],
  'Gregory of Nyssa': ['Gregorius Nyssenus'],
  'Gregory the Great': ['Gregorius Magnus', 'Gregorius I Magnus'],
  'Hesiod': ['Hesiodus'],
  'Hilary of Poitiers': ['Hilarius Pictaviensis', 'Hilary, Saint, Bishop of Poitiers'],
  'Hippocrates': ['Hippocrates et Corpus Hippocraticum'],
  'Homer': ['Homerus'],
  'Immanuel Kant': ['Kant'],
  'Isidore of Seville': ['Isidorus Hispalensis'],
  'Jerome': ['Hieronymus', 'Hieronymus Stridonensis', 'Jerome, Saint', 'St. Jerome'],
  'Johann Gottlieb Fichte': ['Fichte'],
  'John Chrysostom': ['Joannes Chrysostomus', 'Johannes Chrysostomus', 'Chrysostom'],
  'John of Damascus': ['Joannes Damascenus', 'Johannes Damascenus'],
  'Justin Martyr': ['Justinus Martyr'],
  'Leo the Great': ['SS Leo I. Magnus', 'Leo Magnus'],
  'Livy': ['Titus Livius', 'Titus Livius (Livy)'],
  'Lucian of Samosata': ['Lucian', 'Lucianus'],
  'Marcus Aurelius': ['Marcus Aurelius Antoninus Imperator'],
  'Marius Victorinus': ['Victorinus, Marius', 'Victorinus Afrus'],
  'Origen': ['Origenes'],
  'Philo of Alexandria': ['Philo', 'Philo Alexandrinus', 'Philo Judaeus'],
  'Plato': ['Platon'],
  'Plutarch': ['Plutarchus'],
  'Prudentius': ['Aurelius Prudentius'],
  'Rabanus Maurus': ['Hrabanus Maurus'],
  'Remigius of Auxerre': ['Remigius Antissiodorensis'],
  'Rufinus of Aquileia': ['Rufinus Aquileiensis'],
  'Seneca': ['Lucius Annaeus Seneca', 'Seneca, Lucius Annaeus', 'Seneca Minor'],
  'Theodoret of Cyrus': ['Theodoretus Cyrrhensis', 'Theodoretus', 'Theodoret'],
  'Thomas Aquinas': ['Aquinas', 'Thomas von Aquin', 'Thomas de Aquino'],
  'Virgil': ['Vergil', 'Vergilius', 'P. Vergilius Maro (Virgil)', 'Publius Vergilius Maro'],
};

final _known = {
  for (final MapEntry(key: name, value: others) in _names.entries)
    for (final other in [name, ...others]) plainName(other): name,
};

/// The name under which [author] stands in lists, for one that has many.
String knownAuthor(String author) => _known[plainName(author)] ?? author.trim();
