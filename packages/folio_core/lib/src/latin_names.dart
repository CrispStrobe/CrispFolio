import 'fold.dart';

/// Frequent Vulgate names. Preserve alternative spellings and avoid assigning
/// a syntactic case to an indeclinable name from spelling alone.
typedef LatinNameReading = ({String lemma, String form, String features, String pos});

final _names = _index();

Map<String, List<LatinNameReading>> _index() {
  final out = <String, List<LatinNameReading>>{};
  void add(String form, String lemma, [String cases = '', String number = 'Sing', String? gender]) {
    final key = fold(form, 'la');
    for (final c in cases.split(' ')) {
      (out[key] ??= []).add((
        lemma: lemma,
        form: form,
        pos: 'name',
        features: c.isEmpty
            ? ''
            : ['Case=$c', 'Number=$number', if (gender != null) 'Gender=$gender'].join('|'),
      ));
    }
  }

  for (final name in const [
    'Israël',
    'Jerusalem',
    'Juda',
    'Saul',
    'Jacob',
    'Aaron',
    'Joseph',
    'Josue',
    'Abraham',
    'Isaac',
    'David',
    'Samuel',
    'Benjamin',
    'Sion',
    'Ephraim',
    'Manasses',
    'Ruben',
    'Levi',
    'Gad',
    'Dan',
    'Asher',
    'Naphthali',
    'Esau',
    'Abel',
    'Noë',
    'Sem',
    'Cham',
    'Lot',
    'Satan',
    'Salomon',
    'Bethlehem',
    'Bethleem',
    'Chanaan',
    'Sinai',
    'Jericho',
    'Moab',
    'Edom',
    'Madian',
    'Sichem',
    'Bethel',
    'Hebron',
    'Galaad',
    'Rama',
    'Baal',
    'Nabuchodonosor',
    'Ezechiel',
    'Daniel',
    'Michael',
    // Spellings in the Clementine text, including indeclinable forms
    // beside names that sometimes take Latin or Greek case endings.
    'Joab', 'Jonathan', 'Ammon', 'Absalom', 'Jeroboam', 'Achab', 'Josaphat',
    'Joas', 'Job', 'Abner', 'Basan', 'Sadoc', 'Jehu', 'Abimelech', 'Nephthali',
    'Asa', 'Joram', 'Abram', 'Gabaa', 'Semei', 'Zabulon', 'Roboam', 'Asaph',
    'Joakim', 'Aser', 'Eleazar', 'Aman', 'Adam', 'Balaam', 'Nathan', 'Core',
    'Caleb', 'Assur', 'Issachar', 'Caath', 'Amalec', 'Seir', 'Hesebon', 'Achaz',
    'Isai', 'Merari', 'Nun', 'Emath', 'Gabaon', 'Geth', 'Hiram', 'Silo',
    'Esther', 'Johanan', 'Rachel', 'Sehon', 'Heli', 'Bersabee', 'Laban',
    'Abiathar', 'Sellum', 'Judith', 'Balac', 'Ramoth', 'Samson', 'Jezrahel',
    'Philisthiim', 'Simeon', 'Gedeon',
    'Ismahel', 'Ismaël', 'Phinees', 'Baasa', 'Hai', 'Baruch', 'Saphan', 'Jabes',
    'Amnon', 'Zorobabel', 'Nabat', 'Benadad', 'Booz', 'Abisai', 'Ælam', 'Arnon',
    'Joachaz', 'Saba', 'Lachis', 'Mosollam', 'Cades', 'Maacha', 'Thamar', 'Machir',
    'Og', 'Maspha', 'Accaron', 'Cis', 'Achis', 'Jezabel', 'Amos', 'Heber', 'Phares',
    'Ithamar', 'Nabal', 'Adarezer', 'Naboth', 'Raguel', 'Nadab', 'Nathanaël',
    'Achitophel', 'Ahicam', 'Nachor', 'Eliab', 'Joatham', 'Obededom', 'Amri',
    'Hazaël', 'Sennacherib', 'Cain', 'Tharsis', 'Gerson', 'Horeb', 'Asor', 'Jephte',
    'Joël', 'Baltassar', 'Henoch', 'Eliezer', 'Aminadab', 'Obed', 'Michol', 'Ner',
    'Abigail', 'Bel', 'Noëmi', 'Achitob', 'Achimelech', 'Micha', 'Amon', 'Eliasib',
    'Capharnaum', 'Sarai', 'Naaman',
    // Bare forms attested in the Clementine text. Where the source
    // also has oblique forms, those are recorded separately below.
    'Setim', 'Abia', 'Masphath', 'Elcana', 'Cariathiarim', 'Thersa',
    'Susan', 'Idithun', 'Oziel', 'Aroër', 'Jerimoth', 'Jephone',
    'Anathoth', 'Osee', 'Nabuzardan', 'Hur', 'Elisama', 'Achior',
    'Abdenago', 'Jehiel', 'Misach', 'Sidrach', 'Siceleg', 'Jerobaal',
    'Achimaas', 'Miphiboseth', 'Jonadab', 'Asaël', 'Eliphaz', 'Heman',
    'Hesron', 'Astaroth', 'Caree', 'Jair', 'Dagon', 'Ephron', 'Raphaim',
    'Josedec', 'Rechab', 'Bethoron', 'Belial', 'Eglon', 'Hanan', 'Isboseth',
    'Remmon', 'Salathiel', 'Gog', 'Moholi', 'Barac', 'Amram', 'Hermon',
    'Eliacim', 'Rohob', 'Moloch', 'Zechri', 'Jether', 'Adad', 'Ruth',
    'Abiu', 'Pharan', 'Gersom', 'Soba', 'Thare', 'Gazer', 'Haran',
    'Abinadab', 'Giezi', 'Jahiel', 'Sobal', 'Bethsabee', 'Bethsan',
    'Berzellai', 'Arphaxad', 'Mageddo', 'Seth', 'Beelzebub', 'Dibon',
    'Phacee', 'Lamech', 'Japheth', 'Cadesbarne',
    'Ela', 'Sur', 'Zara', 'Jemini', 'Salmana', 'Joachin', 'Mambre', 'Cenez',
    'Her', 'Jazer', 'Dabir', 'Zebee', 'Baana', 'Siba', 'Cedron', 'Chusai',
    'Hanani', 'Rasin', 'Samma', 'Zambri', 'Salmanasar', 'Galgal',
    'Segor', 'Melchisedech', 'Theman', 'Gessen', 'Elisabeth', 'Eliel',
    'Ammiud', 'Dathan', 'Abiron', 'Agag', 'Cariath', 'Ennom', 'Ziph',
    'Jesse', 'Thabor', 'Elioënai', 'Jeroham', 'Eliu', 'Naas', 'Machmas',
    'Sanaballat',
    'Raphaël', 'Gabriel', 'Jobab', 'Hemor', 'Sela', 'Charmi', 'Enac', 'Enacim',
    'Saraa', 'Gaal', 'Ceilam', 'Jerameel', 'Hanon', 'Ethai', 'Ethan', 'Sesac',
    'Reblatha', 'Ozi', 'Phassur', 'Emmer', 'Ornan', 'Chamos', 'Sebeon', 'Rahuel',
    'Jehus', 'Thamna', 'Jared', 'Edrai',
    'Topheth', 'Bani', 'Chusi', 'Soccoth', 'Gera', 'Isaar', 'Musi', 'Nahasson',
    'Enan', 'Modin', 'Salphaad', 'Ophir', 'Rabbath', 'Bosor', 'Rahab', 'Maresa', 'Vasthi',
  ]) {
    add(name, name);
  }
  add('Maria', 'Maria', 'Nom Abl Voc', 'Sing', 'Fem');
  add('Mariæ', 'Maria', 'Gen Dat', 'Sing', 'Fem');
  add('Mariam', 'Maria', 'Acc', 'Sing', 'Fem');
  // Magdalene is the spelling in both Maria Magdalene (John 20:1)
  // and Mariæ Magdalene (Mark 16:9). WORDS indexes the name as Magdalena.
  add('Magdalene', 'Magdalena', 'Nom Dat');

  // Record oblique forms individually where a full paradigm would
  // introduce unattested names. Galgalis follows in or de in the text.
  for (final stem in ['Cyr', 'Menela']) {
    final lemma = '${stem}us';
    add(lemma, lemma, 'Nom');
    add('${stem}i', lemma, 'Gen');
    add('${stem}o', lemma, 'Dat Abl');
    add('${stem}um', lemma, 'Acc');
  }
  add('Jason', 'Jason', 'Nom');
  add('Jasonis', 'Jason', 'Gen');
  add('Jasonem', 'Jason', 'Acc');
  add('Jasoni', 'Jason', 'Dat');
  add('Jasone', 'Jason', 'Abl');
  for (final stem in ['Semei', 'Maasi']) {
    final lemma = '${stem}as';
    add(lemma, lemma, 'Nom');
    add('${stem}a', lemma);
    add('$stemæ', lemma, 'Gen Dat');
    add('${stem}am', lemma, 'Acc');
  }
  add('Satanas', 'Satanas', 'Nom', 'Sing', 'Masc');
  add('Satanæ', 'Satanas', 'Gen Dat', 'Sing', 'Masc');
  add('Satana', 'Satanas', 'Abl Voc', 'Sing', 'Masc');
  add('Satanam', 'Satanas', 'Acc', 'Sing', 'Masc');
  add('Antiochia', 'Antiochia', 'Nom Abl Voc', 'Sing', 'Fem');
  add('Antiochiæ', 'Antiochia', 'Gen Dat Loc', 'Sing', 'Fem');
  add('Antiochiam', 'Antiochia', 'Acc', 'Sing', 'Fem');
  add('Neriæ', 'Nerias', 'Gen Dat');
  add('Cedronem', 'Cedron', 'Acc');
  add('Galgalis', 'Galgala', 'Abl', 'Plur');
  add('Romeliæ', 'Romelias', 'Gen');
  add('Athalia', 'Athalia', 'Nom');
  add('Athaliæ', 'Athalia', 'Gen');
  add('Nehemias', 'Nehemias', 'Nom');
  add('Nehemiæ', 'Nehemias', 'Gen');
  add('Nehemia', 'Nehemias', 'Abl');
  // The plural designation for the temple servants in Ezra and Nehemiah.
  add('Nathinæi', 'Nathinæi', 'Nom', 'Plur');
  add('Nathinæis', 'Nathinæi', 'Dat Abl', 'Plur');
  add('Nathinæos', 'Nathinæi', 'Acc', 'Plur');
  add('Nathinæorum', 'Nathinæi', 'Gen', 'Plur');

  add('Baalim', 'Baal');
  add('Euphraten', 'Euphrates', 'Acc');
  add('Joppe', 'Joppe');
  add('Joppen', 'Joppe', 'Acc');
  add('Levites', 'Levita', 'Nom');
  add('Sodoma', 'Sodoma');
  add('Sodomam', 'Sodoma', 'Acc');
  add('Sodomæ', 'Sodoma', 'Gen Dat');
  add('Gomorrhæorum', 'Gomorrha', 'Gen', 'Plur');
  add('Sodomorum', 'Sodoma', 'Gen', 'Plur');
  add('Sodomis', 'Sodoma', 'Dat Abl Loc', 'Plur');
  add('Moabitarum', 'Moabita', 'Gen', 'Plur');
  add('Moabitas', 'Moabita', 'Acc', 'Plur');
  add('Moabitæ', 'Moabita', 'Nom Voc', 'Plur');
  add('Moabitæ', 'Moabita', 'Gen Dat');
  // A Hebrew spelling alone need not indicate the case. In particular
  // Manasse occurs as a subject, as a dependent of caput, and after prepositions.
  add('Manasse', 'Manasses');
  add('Manassen', 'Manasses', 'Acc');
  add('Israëli', 'Israël', 'Dat');
  add('Israëlem', 'Israël', 'Acc');
  add('Israëlis', 'Israël', 'Gen');
  add('Ismahelis', 'Ismahel', 'Gen');
  add('Ismaëlis', 'Ismaël', 'Gen');
  add('Ismaëlem', 'Ismaël', 'Acc');
  // Keep the uninflected forms above case-neutral, even where an
  // author elsewhere uses third-declension endings for the same name.
  for (final name in ['Samuel', 'Daniel']) {
    add('${name}is', name, 'Gen');
    add('${name}i', name, 'Dat');
    add('${name}em', name, 'Acc');
    add('${name}e', name, 'Abl');
  }
  add('Rachelis', 'Rachel', 'Gen');
  add('Racheli', 'Rachel', 'Dat');
  add('Michas', 'Michas', 'Nom');
  add('Micham', 'Michas', 'Acc');
  add('Michæ', 'Michas', 'Gen Dat');
  add('Michæ', 'Micha', 'Gen Dat');
  add('Barachias', 'Barachias', 'Nom');
  add('Barachia', 'Barachias');
  add('Barachiæ', 'Barachias', 'Gen Dat');
  add('Barachian', 'Barachias', 'Acc');
  add('Sarviæ', 'Sarvia', 'Gen Dat');
  add('Davidi', 'David', 'Dat');
  add('Abrahæ', 'Abraham', 'Gen Dat');
  add('Ninive', 'Ninive');
  add('Niniven', 'Ninive', 'Acc');
  for (final name in ['Salomon', 'Gedeon', 'Simeon']) {
    add('${name}is', name, 'Gen');
    add('${name}i', name, 'Dat');
  }
  add('Salomonem', 'Salomon', 'Acc');
  add('Salomone', 'Salomon', 'Abl');
  add('Simeone', 'Simeon', 'Abl');

  // Judah and Judas cannot be distinguished by their oblique forms.
  add('Judam', 'Juda', 'Acc');
  add('Judæ', 'Juda', 'Gen Dat');
  add('Jonathan', 'Jonathas', 'Acc');
  for (final stem in const [
    'Jud',
    'Jonath',
    'Jeremi',
    'Ezechi',
    'Eli',
    'Tobi',
    'Isai',
    'Sedeci',
    'Azari',
    'Zachari',
    'Josi',
    'Amasi',
    'Ozi',
    'Banai',
    'Helci',
    'Nathani',
    'Godoli',
    'Uri',
    'Ochozi',
    'Mathathi',
    'Lysi',
    'Adoni',
    'Jon',
    'Barnab',
    'Anani',
    'Michæ',
    'Oni',
  ]) {
    final lemma = '${stem}as';
    add(lemma, lemma, 'Nom');
    add('$stemæ', lemma, 'Gen Dat');
    add('${stem}a', lemma, 'Abl Voc');
    if (stem != 'Jonath') add('${stem}am', lemma, 'Acc');
  }
  // 2 Sam 11:3 has filia Eliam. Elsewhere Eliam is also the
  // accusative of Elias, so retain both analyses.
  add('Eliam', 'Eliam');
  for (final stem in const [
    'Gomorrh',
    'Adam',
    'Samari',
    'Judæ',
    'Galilæ',
    'Philisthæ',
    'Sar',
    'Jojad',
    'Idumæ',
    'Syri',
    'Assyri',
    'Chaldæ',
    'Galgal',
    'Ramath',
    'Mesopotami',
    'Rebecc',
    'Li',
    'Susann',
    'Marth',
    'Cæsare',
    'Ptolemaid',
  ]) {
    final lemma = '${stem}a';
    add(lemma, lemma, 'Nom Abl Voc');
    add('$stemæ', lemma, 'Gen Dat');
    add('${stem}am', lemma, 'Acc');
  }
  for (final stem in const [
    'Eleazar',
    'Elise',
    'Liban',
    'Antioch',
    'Mardochæ',
    'Demetri',
    'Damasc',
    'Machabæ',
    'Pilat',
    'Timothe',
    'Philipp',
    'Lazar',
    'Jacob',
    'Ptolemæ',
    'Dari',
    'Assuer',
    'Alcim',
    'Zebedæ',
  ]) {
    final lemma = '${stem}us';
    add(lemma, lemma, 'Nom');
    add('${stem}i', lemma, 'Gen');
    add('${stem}um', lemma, 'Acc');
    add('${stem}o', lemma, 'Dat Abl');
  }
  // 1 Maccabees uses both Ptolemaida and the genitive Ptolemaidis.
  // Ptolemaidæ in 1 Maccabees 10:58 specifies the place of the wedding.
  add('Ptolemaidæ', 'Ptolemaida', 'Loc');
  add('Ptolemaidis', 'Ptolemaida', 'Gen');
  add('Ptolemaide', 'Ptolemaida', 'Abl');
  // Herodias has a distinct feminine -ad- stem beside Herodes.
  for (final (ending, cases) in const [
    ('s', 'Nom Voc'),
    ('dis', 'Gen'),
    ('di', 'Dat'),
    ('dem', 'Acc'),
    ('de', 'Abl'),
  ]) {
    add('Herodia$ending', 'Herodias', cases, 'Sing', 'Fem');
  }
  add('Timothee', 'Timotheus', 'Voc');
  add('Jacobe', 'Jacobus', 'Voc');
  add('Philippe', 'Philippus', 'Voc');
  // Philippi can also be the genitive of Philippus. The Macedonian
  // city has a plural paradigm, including the locative in Phil 1:1.
  add('Philippi', 'Philippi', 'Nom Voc', 'Plur');
  add('Philippos', 'Philippi', 'Acc', 'Plur');
  add('Philippis', 'Philippi', 'Dat Abl Loc', 'Plur');
  add('Philipporum', 'Philippi', 'Gen', 'Plur');
  add('Libane', 'Libanus', 'Voc');
  add('Lazare', 'Lazarus', 'Voc');
  // The text uses both the singular and plural forms of Jerusalem.
  add('Jerosolyma', 'Jerosolyma');
  add('Jerosolymam', 'Jerosolyma', 'Acc');
  add('Jerosolymæ', 'Jerosolyma', 'Gen Dat');
  add('Jerosolymis', 'Jerosolyma', 'Dat Abl Loc', 'Plur');
  add('Jerosolymorum', 'Jerosolyma', 'Gen', 'Plur');

  for (final stem in const [
    'Amorrhæ',
    // Peoples with separate noun and adjective readings use the
    // regular paradigms. Regions retain their own names above.
    'Philisthæ',
    'Chananæ',
    'Jebusæ',
    'Hethæ',
    'Hevæ',
    'Med',
    'Pherezæ',
    'Sidoni',
  ]) {
    final lemma = '${stem}us';
    add(lemma, lemma, 'Nom');
    add('${stem}um', lemma, 'Acc');
    add('${stem}o', lemma, 'Dat Abl');
    add('${stem}i', lemma, 'Gen');
    add('${stem}i', lemma, 'Nom Voc', 'Plur');
    add('${stem}os', lemma, 'Acc', 'Plur');
    add('${stem}is', lemma, 'Dat Abl', 'Plur');
    add('${stem}orum', lemma, 'Gen', 'Plur');
  }
  add('Ziphæi', 'Ziphæus', 'Nom', 'Plur');
  add('Themanites', 'Themanites', 'Nom');
  add('Themanitem', 'Themanites', 'Acc');
  add('Philisthinorum', 'Philisthini', 'Gen', 'Plur');
  add('Jesus', 'Jesus', 'Nom');
  add('Jesu', 'Jesus', 'Gen Dat Abl Voc');
  add('Jesum', 'Jesus', 'Acc');
  add('Moyses', 'Moyses', 'Nom Voc');
  add('Moysi', 'Moyses', 'Dat');
  add('Moysen', 'Moyses', 'Acc');
  add('Moysem', 'Moyses', 'Acc');
  add('Moyse', 'Moyses', 'Abl');
  add('Moysis', 'Moyses', 'Gen');
  for (final (lemma, stem) in const [
    ('Nicanor', 'Nicanor'),
    ('Tryphon', 'Tryphon'),
    ('Herodes', 'Herod'),
    ('Holofernes', 'Holofern'),
    ('Simon', 'Simon'),
    ('Joannes', 'Joann'),
    ('Babylon', 'Babylon'),
    ('Pharao', 'Pharaon'),
    ('Jordanis', 'Jordan'),
    ('Sidon', 'Sidon'),
    ('Bacchides', 'Bacchid'),
  ]) {
    add(lemma, lemma, 'Nom Voc');
    add('${stem}is', lemma, 'Gen');
    add('${stem}i', lemma, 'Dat');
    add('${stem}em', lemma, 'Acc');
    add('${stem}e', lemma, 'Abl');
  }
  return out;
}

List<LatinNameReading> latinNames(String folded) => _names[folded] ?? const [];
