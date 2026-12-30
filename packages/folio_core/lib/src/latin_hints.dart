import 'fold.dart';
import 'latin_acrostic.dart';
import 'latin_verbs.dart';

/// Independently written hints with optional Georges article identifiers.
typedef LatinHint = ({String lemma, String gloss, String? article});

const _philistine = ('Philistine', 'Philister', 'Philistin', null);

// Keep proper names separate from common words with the same spelling
// (notably Maria and the plural of mare). A name is not a person ID.
const _names = <String, (String, String, String, String?)>{
  'Israël': (
    'Israel, Jacob or his people',
    'Israel, Jakob oder sein Volk',
    'Israël, Jacob ou son peuple',
    '027794',
  ),
  'David': ('David, king of Israel', 'David, König von Israel', 'David, roi d’Israël', '014106'),
  'Jesus': ('Jesus or Joshua', 'Jesus oder Josua', 'Jésus ou Josué', '024032'),
  'Juda': (
    'Judah, a person, tribe or kingdom',
    'Juda, Person, Stamm oder Reich',
    'Juda, personne, tribu ou royaume',
    null,
  ),
  'Judas': ('Judah or Judas', 'Juda oder Judas', 'Juda ou Judas', null),
  'Jerusalem': ('Jerusalem, the city', 'Jerusalem, die Stadt', 'Jérusalem, la ville', '024031'),
  'Jerosolyma': ('Jerusalem, the city', 'Jerusalem, die Stadt', 'Jérusalem, la ville', '023200'),
  'Moyses': ('Moses, leader of Israel', 'Mose, Anführer Israels', 'Moïse, chef d’Israël', '032239'),
  'Saul': ('Saul, a personal name', 'Saul, Personenname', 'Saül, nom de personne', '045042'),
  'Jacob': (
    'Jacob, also called Israel',
    'Jakob, auch Israel genannt',
    'Jacob, aussi appelé Israël',
    '023815',
  ),
  'Aaron': ('Aaron, brother of Moses', 'Aaron, Bruder des Mose', 'Aaron, frère de Moïse', null),
  'Babylon': ('Babylon, a city', 'Babylon, eine Stadt', 'Babylone, une ville', '005777'),
  'Salomon': (
    'Solomon, king of Israel',
    'Salomo, König von Israel',
    'Salomon, roi d’Israël',
    '044605',
  ),
  'Abraham': (
    'Abraham, the patriarch',
    'Abraham, der Stammvater',
    'Abraham, le patriarche',
    '000190',
  ),
  'Pharao': (
    'Pharaoh, ruler of Egypt',
    'Pharao, Herrscher Ägyptens',
    'Pharaon, souverain d’Égypte',
    null,
  ),
  'Jordanis': ('Jordan River', 'Jordan, der Fluss', 'le Jourdain', null),
  'Joseph': ('Joseph, a personal name', 'Josef, Personenname', 'Joseph, nom de personne', '027565'),
  'Josue': ('Joshua, a personal name', 'Josua, Personenname', 'Josué, nom de personne', null),
  'Sion': (
    'Zion, a hill or Jerusalem',
    'Zion, ein Hügel oder Jerusalem',
    'Sion, colline ou Jérusalem',
    null,
  ),
  'Ephraim': (
    'Ephraim, a person, tribe or region',
    'Efraim, Person, Stamm oder Gebiet',
    'Éphraïm, personne, tribu ou région',
    null,
  ),
  'Jonathas': (
    'Jonathan, a personal name',
    'Jonatan, Personenname',
    'Jonathan, nom de personne',
    null,
  ),
  'Benjamin': (
    'Benjamin, a person or tribe',
    'Benjamin, Person oder Stamm',
    'Benjamin, personne ou tribu',
    '006226',
  ),
  'Jeremias': (
    'Jeremiah, a personal name',
    'Jeremia, Personenname',
    'Jérémie, nom de personne',
    '024027',
  ),
  'Moab': (
    'Moab, a person, people or land',
    'Moab, Person, Volk oder Land',
    'Moab, personne, peuple ou pays',
    null,
  ),
  'Simon': ('Simon, a personal name', 'Simon, Personenname', 'Simon, nom de personne', '046783'),
  'Joannes': ('John, a personal name', 'Johannes, Personenname', 'Jean, nom de personne', '027527'),
  'Samaria': (
    'Samaria, a city or region',
    'Samaria, Stadt oder Gebiet',
    'Samarie, ville ou région',
    '044693',
  ),
  'Samuel': (
    'Samuel, a personal name',
    'Samuel, Personenname',
    'Samuel, nom de personne',
    '044726',
  ),
  'Isaac': ('Isaac, son of Abraham', 'Isaak, Sohn Abrahams', 'Isaac, fils d’Abraham', '027751'),
  'Judæa': ('Judea, a region', 'Judäa, eine Region', 'Judée, une région', '027877'),
  'Daniel': (
    'Daniel, a personal name',
    'Daniel, Personenname',
    'Daniel, nom de personne',
    '014054',
  ),
  'Galilæa': ('Galilee, a region', 'Galiläa, eine Region', 'Galilée, une région', '021634'),
  'Maria': ('Mary or Miriam', 'Maria oder Mirjam', 'Marie ou Myriam', '030602'),
  'Raphaël': (
    'Raphael, a personal name',
    'Rafael, Personenname',
    'Raphaël, nom de personne',
    '042482',
  ),
  'Lia': ('Leah, sister of Rachel', 'Lea, Schwester Rahels', 'Léa, sœur de Rachel', null),
  'Rachel': ('Rachel, sister of Leah', 'Rahel, Schwester Leas', 'Rachel, sœur de Léa', null),
  'Ismaël': (
    'Ishmael, a personal name',
    'Ismael, Personenname',
    'Ismaël, nom de personne',
    '027780',
  ),
  'Philisthiim': ('Philistines', 'Philister', 'Philistins', null),
  'Philisthini': ('Philistines', 'Philister', 'Philistins', null),
  'Philisthæus': _philistine,
  'Philisthæa': ('Philistia, a region', 'Philistäa, Gebiet', 'Philistie, région', null),
  'Manasses': (
    'Manasseh, a person or tribe',
    'Manasse, Person oder Stamm',
    'Manassé, personne ou tribu',
    null,
  ),
  'Libanus': ('Lebanon, the mountain range', 'Libanongebirge', 'mont Liban', '029084'),
  'Baal': (
    'Baal, a deity, person or place',
    'Baal, Gottheit, Person oder Ort',
    'Baal, divinité, personne ou lieu',
    null,
  ),
  'Amorrhæus': ('Amorite', 'Amoriter', 'Amorite', null),
  'Antiochus': (
    'Antiochus, a personal name',
    'Antiochos, Personenname',
    'Antiochos, nom de personne',
    '003471',
  ),
  'Sedecias': (
    'Zedekiah, a personal name',
    'Zidkija, Personenname',
    'Sédécias, nom de personne',
    null,
  ),
  'Damascus': ('Damascus, a city', 'Damaskus, Stadt', 'Damas, ville', '014022'),
  'Azarias': ('Azariah, a personal name', 'Asarja, Personenname', 'Azarias, nom de personne', null),
  'Joas': ('Joash, a personal name', 'Joasch, Personenname', 'Joas, nom de personne', null),
  'Eliseus': ('Elisha, a personal name', 'Elischa, Personenname', 'Élisée, nom de personne', null),
  'Isaias': ('Isaiah, a personal name', 'Jesaja, Personenname', 'Isaïe, nom de personne', '027754'),
  'Levi': ('Levi, a person or tribe', 'Levi, Person oder Stamm', 'Lévi, personne ou tribu', null),
  'Assyria': ('Assyria, a region', 'Assyrien, Gebiet', 'Assyrie, région', '004975'),
  'Chaldæa': ('Chaldea, a region', 'Chaldäa, Gebiet', 'Chaldée, région', '009074'),
  'Joab': ('Joab, a personal name', 'Joab, Personenname', 'Joab, nom de personne', null),
  'Galaad': (
    'Gilead, a person or region',
    'Gilead, Person oder Gebiet',
    'Galaad, personne ou région',
    null,
  ),
  'Ezechias': (
    'Hezekiah, a personal name',
    'Hiskija, Personenname',
    'Ézéchias, nom de personne',
    null,
  ),
  'Syria': ('Syria, a region', 'Syrien, Gebiet', 'Syrie, région', null),
  'Nabuchodonosor': (
    'Nebuchadnezzar, a royal name',
    'Nebukadnezzar, Königsname',
    'Nabuchodonosor, nom de roi',
    '032808',
  ),
  'Elias': ('Elijah, a personal name', 'Elija, Personenname', 'Élie, nom de personne', '017549'),
  'Eliam': ('Eliam, a personal name', 'Eliam, Personenname', 'Éliam, nom de personne', null),
  'Ammon': (
    'Ammon, a person or people',
    'Ammon, Person oder Volk',
    'Ammon, personne ou peuple',
    null,
  ),
  'Absalom': (
    'Absalom, a personal name',
    'Abschalom, Personenname',
    'Absalom, nom de personne',
    '000209',
  ),
  'Chanaan': (
    'Canaan, a person or land',
    'Kanaan, Person oder Land',
    'Canaan, personne ou pays',
    null,
  ),
  'Jeroboam': ('Jeroboam, a royal name', 'Jerobeam, Königsname', 'Jéroboam, nom de roi', null),
  'Achab': ('Ahab, a personal name', 'Ahab, Personenname', 'Achab, nom de personne', null),
  'Tobias': ('Tobias or Tobiah', 'Tobias oder Tobija', 'Tobie ou Tobiya', null),
  'Esau': ('Esau, brother of Jacob', 'Esau, Bruder Jakobs', 'Ésaü, frère de Jacob', null),
  'Josaphat': (
    'Jehoshaphat, a person or valley',
    'Joschafat, Person oder Tal',
    'Josaphat, personne ou vallée',
    null,
  ),
  'Ruben': (
    'Reuben, a person or tribe',
    'Ruben, Person oder Stamm',
    'Ruben, personne ou tribu',
    null,
  ),
  'Gad': ('Gad, a person or tribe', 'Gad, Person oder Stamm', 'Gad, personne ou tribu', null),
  'Hebron': (
    'Hebron, a city or person',
    'Hebron, Stadt oder Person',
    'Hébron, ville ou personne',
    null,
  ),
  'Dan': (
    'Dan, a person, tribe or city',
    'Dan, Person, Stamm oder Stadt',
    'Dan, personne, tribu ou ville',
    null,
  ),
  'Bethel': ('Bethel, a place', 'Bet-El, Ort', 'Béthel, lieu', null),
  'Jericho': ('Jericho, a city', 'Jericho, Stadt', 'Jéricho, ville', '024028'),
  'Abner': ('Abner, a personal name', 'Abner, Personenname', 'Abner, nom de personne', null),
  'Job': ('Job, a personal name', 'Ijob, Personenname', 'Job, nom de personne', null),
  'Zacharias': (
    'Zechariah, a personal name',
    'Zacharias, Personenname',
    'Zacharie, nom de personne',
    '054725',
  ),
  'Jehu': ('Jehu, a personal name', 'Jehu, Personenname', 'Jéhu, nom de personne', null),
  'Jojada': ('Jehoiada, a personal name', 'Jojada, Personenname', 'Joad, nom de personne', null),
  'Josias': ('Josiah, a personal name', 'Joschija, Personenname', 'Josias, nom de personne', null),
  'Mardochæus': (
    'Mordecai, a personal name',
    'Mordechai, Personenname',
    'Mardochée, nom de personne',
    null,
  ),
  'Pilatus': (
    'Pilate, a personal name',
    'Pilatus, Personenname',
    'Pilate, nom de personne',
    '039105',
  ),
  'Sadoc': ('Zadok, a personal name', 'Zadok, Personenname', 'Sadoc, nom de personne', null),
  'Abimelech': (
    'Abimelech, a personal name',
    'Abimelech, Personenname',
    'Abimélek, nom de personne',
    null,
  ),
  'Asa': ('Asa, a personal name', 'Asa, Personenname', 'Asa, nom de personne', null),
  'Abram': ('Abram, a personal name', 'Abram, Personenname', 'Abram, nom de personne', null),
  'Demetrius': (
    'Demetrius, a personal name',
    'Demetrios, Personenname',
    'Démétrios, nom de personne',
    '014826',
  ),
  'Joram': ('Jehoram, a personal name', 'Joram, Personenname', 'Joram, nom de personne', null),
  'Sara': ('Sarah, a personal name', 'Sara, Personenname', 'Sara, nom de personne', '044845'),
  'Sarai': ('Sarai, a personal name', 'Sarai, Personenname', 'Saraï, nom de personne', null),
  'Semei': ('Shimei, a personal name', 'Schimi, Personenname', 'Shiméï, nom de personne', null),
  'Asaph': ('Asaph, a personal name', 'Asaf, Personenname', 'Asaph, nom de personne', null),
  'Holofernes': (
    'Holofernes, a personal name',
    'Holofernes, Personenname',
    'Holopherne, nom de personne',
    null,
  ),
  'Philippus': (
    'Philip, a personal name',
    'Philippus, Personenname',
    'Philippe, nom de personne',
    '038089',
  ),
  'Roboam': (
    'Rehoboam, a personal name',
    'Rehabeam, Personenname',
    'Roboam, nom de personne',
    null,
  ),
  'Noë': ('Noah, a personal name', 'Noach, Personenname', 'Noé, nom de personne', '033433'),
  'Philippi': (
    'Philippi, a city in Macedonia',
    'Philippi, Stadt in Makedonien',
    'Philippes, ville de Macédoine',
    '038085',
  ),
  'Bethlehem': ('Bethlehem, a town', 'Betlehem, Stadt', 'Bethléem, ville', '006278'),
  'Basan': ('Bashan, a region', 'Baschan, Gebiet', 'Bashân, région', null),
  'Gabaa': ('Gibeah, a place', 'Gibea, Ort', 'Guibéa, lieu', null),
  'Madian': (
    'Midian, a person, people or land',
    'Midian, Person, Volk oder Land',
    'Madian, personne, peuple ou pays',
    null,
  ),
  'Edom': (
    'Edom, a person, people or land',
    'Edom, Person, Volk oder Land',
    'Édom, personne, peuple ou pays',
    null,
  ),
  'Nephthali': (
    'Naphtali, a person or tribe',
    'Naftali, Person oder Stamm',
    'Nephtali, personne ou tribu',
    null,
  ),
  'Simeon': (
    'Simeon, a person or tribe',
    'Simeon, Person oder Stamm',
    'Siméon, personne ou tribu',
    null,
  ),
  'Zabulon': (
    'Zebulun, a person or tribe',
    'Sebulon, Person oder Stamm',
    'Zabulon, personne ou tribu',
    null,
  ),
  'Joakim': ('Jehoiakim or Joachim', 'Jojakim oder Joachim', 'Joïaqim ou Joachim', null),
  'Aman': ('Haman, a personal name', 'Haman, Personenname', 'Aman, nom de personne', null),
  'Aser': (
    'Asher, a person or tribe',
    'Ascher, Person oder Stamm',
    'Asher, personne ou tribu',
    null,
  ),
  'Eleazar': (
    'Eleazar, a personal name',
    'Eleasar, Personenname',
    'Éléazar, nom de personne',
    null,
  ),
  'Eleazarus': (
    'Eleazar, a personal name',
    'Eleasar, Personenname',
    'Éléazar, nom de personne',
    null,
  ),
  'Sichem': (
    'Shechem, a person or city',
    'Sichem, Person oder Stadt',
    'Sichem, personne ou ville',
    null,
  ),
  'Adam': ('Adam, a personal name', 'Adam, Personenname', 'Adam, nom de personne', '000748'),
  'Adama': ('Admah, a city', 'Adma, Stadt', 'Adma, ville', null),
  'Balaam': ('Balaam, a personal name', 'Bileam, Personenname', 'Balaam, nom de personne', null),
  'Herodes': (
    'Herod, a personal name',
    'Herodes, Personenname',
    'Hérode, nom de personne',
    '023078',
  ),
  'Herodias': (
    'Herodias, a personal name',
    'Herodias, Personenname',
    'Hérodiade, nom de personne',
    null,
  ),
  'Nathan': ('Nathan, a personal name', 'Natan, Personenname', 'Nathan, nom de personne', null),
  'Nicanor': (
    'Nicanor, a personal name',
    'Nikanor, Personenname',
    'Nicanor, nom de personne',
    null,
  ),
  'Core': ('Korah, a personal name', 'Korach, Personenname', 'Coré, nom de personne', null),
  'Idumæa': ('Idumea, a region', 'Idumäa, Gebiet', 'Idumée, région', null),
  'Jacobus': ('James or Jacob', 'Jakobus oder Jakob', 'Jacques ou Jacob', null),
  'Sodoma': ('Sodom, a city', 'Sodom, Stadt', 'Sodome, ville', '047045'),
  'Gomorrha': ('Gomorrah, a city', 'Gomorra, Stadt', 'Gomorrhe, ville', '022210'),
  'Caleb': ('Caleb, a personal name', 'Kaleb, Personenname', 'Caleb, nom de personne', null),
  'Gedeon': ('Gideon, a personal name', 'Gideon, Personenname', 'Gédéon, nom de personne', null),
  'Amalec': (
    'Amalek, a person or people',
    'Amalek, Person oder Volk',
    'Amalec, personne ou peuple',
    null,
  ),
  'Assur': ('Asshur or Assyria', 'Assur oder Assyrien', 'Assour ou Assyrie', null),
  'Banaias': ('Benaiah, a personal name', 'Benaja, Personenname', 'Benaya, nom de personne', null),
  'Caath': ('Kohath, a personal name', 'Kehat, Personenname', 'Qehath, nom de personne', null),
  'Issachar': (
    'Issachar, a person or tribe',
    'Issachar, Person oder Stamm',
    'Issachar, personne ou tribu',
    null,
  ),
  'Timotheus': ('Timothy or Timotheus', 'Timotheus', 'Timothée', '051114'),
  'Urias': ('Uriah, a personal name', 'Urija, Personenname', 'Urie, nom de personne', null),
  'Achaz': ('Ahaz, a personal name', 'Ahas, Personenname', 'Achaz, nom de personne', null),
  'Amasias': ('Amaziah, a personal name', 'Amazja, Personenname', 'Amasias, nom de personne', null),
  'Galgala': ('Gilgal, a place', 'Gilgal, Ort', 'Guilgal, lieu', null),
  'Hesebon': ('Heshbon, a city', 'Heschbon, Stadt', 'Heshbôn, ville', null),
  'Seir': (
    'Seir, a person or region',
    'Seïr, Person oder Gebiet',
    'Séïr, personne ou région',
    null,
  ),
  'Isai': ('Jesse, a personal name', 'Isai, Personenname', 'Jessé, nom de personne', null),
  'Jesse': ('Jesse, a personal name', 'Isai, Personenname', 'Jessé, nom de personne', null),
  'Ochozias': (
    'Ahaziah, a personal name',
    'Ahasja, Personenname',
    'Ochozias, nom de personne',
    null,
  ),
  'Satanas': ('Satan', 'Satan', 'Satan', null),
  'Satan': ('Satan', 'Satan', 'Satan', null),
  'Gabaon': ('Gibeon, a city', 'Gibeon, Stadt', 'Gabaon, ville', null),
  'Geth': ('Gath, a city', 'Gat, Stadt', 'Gath, ville', null),
  'Semeias': (
    'Shemaiah, a personal name',
    'Schemaja, Personenname',
    'Shemaïa, nom de personne',
    null,
  ),
  'Hiram': ('Hiram, a personal name', 'Hiram, Personenname', 'Hiram, nom de personne', null),
  'Silo': ('Shiloh, a place', 'Schilo, Ort', 'Silo, lieu', null),
  'Sinai': (
    'Sinai, mountain or wilderness',
    'Sinai, Berg oder Wüste',
    'Sinaï, montagne ou désert',
    null,
  ),
  'Lot': ('Lot, a personal name', 'Lot, Personenname', 'Lot, nom de personne', null),
  'Antiochia': ('Antioch, a city', 'Antiochia, Stadt', 'Antioche, ville', '003468'),
  'Johanan': (
    'Johanan, a personal name',
    'Johanan, Personenname',
    'Yohanân, nom de personne',
    null,
  ),
  'Machabæus': ('Maccabeus, a surname', 'Makkabäus, Beiname', 'Maccabée, surnom', '030075'),
  'Emath': ('Hamath, city or region', 'Hamat, Stadt oder Gebiet', 'Hamath, ville ou région', null),
  'Esther': ('Esther, a personal name', 'Ester, Personenname', 'Esther, nom de personne', null),
  'Merari': ('Merari, a personal name', 'Merari, Personenname', 'Merari, nom de personne', null),
  'Helcias': (
    'Hilkiah, a personal name',
    'Hilkija, Personenname',
    'Hilqiya, nom de personne',
    null,
  ),
  'Nun': ('Nun, a personal name', 'Nun, Personenname', 'Noun, nom de personne', null),
  'Ozias': ('Uzziah, a personal name', 'Usija, Personenname', 'Ozias, nom de personne', null),
};
final _nameIndex = {for (final entry in _names.entries) fold(entry.key, 'la'): entry};

LatinHint? _nameHint(String lemma, String language) {
  final key = switch (fold(lemma, 'la')) {
    'antiochea' => 'antiochia',
    'isaia' => 'isaias',
    'asher' => 'aser',
    'gomorra' => 'gomorrha',
    'naphthali' => 'nephthali',
    'bethleem' => 'bethlehem',
    'ismahel' => 'ismael',
    'ionathan' => 'ionathas',
    final other => other,
  };
  final entry = _nameIndex[key];
  if (entry == null) return null;
  final (en, de, fr, article) = entry.value;
  return (
    lemma: entry.key,
    gloss: switch (language) {
      'de' => de,
      'fr' => fr,
      _ => en,
    },
    article: article,
  );
}

/// An edition's lemma and word class take precedence. Without them, show
/// both Judah and Judas for Judæ, even if the case readings overlap.
List<LatinHint> latinNameHints(
  List<LatinReading> readings,
  String language, {
  String? pos,
  String? lemma,
  String? morphology,
}) {
  if ((pos ?? readings.firstOrNull?.pos) != 'name') return const [];
  if (lemma != null) {
    // PROIEL cites both the patriarch and James under Iacob. A declined
    // form such as Iacobum does not establish the patriarch's identity.
    if (fold(lemma, 'la') == 'iacob' && readings.any((r) => r.lemma == 'Jacobus')) {
      final hint = _nameHint('Jacobus', language)!;
      return [(lemma: lemma, gloss: hint.gloss, article: hint.article)];
    }
    return [?_nameHint(lemma, language)];
  }
  var names = readings.where((r) => r.pos == 'name');
  // A supplied genitive singular distinguishes Philip from Philippi.
  // Leave indeclinables and conflicting or incomplete evidence unresolved.
  if (morphology != null && morphology.isNotEmpty) {
    final supplied = morphology
        .split('|')
        .where((f) => f.startsWith('Case=') || f.startsWith('Number='))
        .toSet();
    final matches = names.where(
      (r) => r.features.isEmpty || r.features.split('|').toSet().containsAll(supplied),
    );
    if (matches.isNotEmpty) names = matches;
  }
  return {for (final name in names) ?_nameHint(name.lemma, language)}.toList();
}

const _ordinals = <String, (String, String, String, String?)>{
  'primus': ('first, foremost', 'erster, vorderster', 'premier, principal', null),
  'secundus': ('second, following', 'zweiter, folgend', 'deuxième, suivant', '045624'),
  'tertius': ('third', 'dritte, dritter', 'troisième', '050592'),
  'quartus': ('fourth', 'vierter', 'quatrième', '042074'),
  'quintus': ('fifth', 'fünfter', 'cinquième', '042279'),
  'sextus': ('sixth', 'sechster', 'sixième', '046541'),
  'septimus': ('seventh', 'siebter', 'septième', '046180'),
  'octavus': ('eighth', 'achter', 'huitième', '034479'),
  'nonus': ('ninth', 'neunter', 'neuvième', '033556'),
  'decimus': ('tenth', 'zehnter', 'dixième', '014259'),
  'undecimus': ('eleventh', 'elfter', 'onzième', '052730'),
  'duodecimus': ('twelfth', 'zwölfter', 'douzième', '016943'),
};

const _glosses = <String, (String, String, String, String?)>{
  'quicumque': (
    'whoever, whatever',
    'wer auch immer, was auch immer',
    'quiconque, tout ce qui',
    '042157',
  ),
  'quidam': ('a certain, some', 'ein gewisser, manche', 'un certain, quelques', '042159'),
  'unusquisque': ('each one', 'jeder Einzelne', 'chacun', null),
  'quisquam': (
    'anyone, anything',
    'irgendjemand, irgendetwas',
    'qui que ce soit, quoi que ce soit',
    '042308',
  ),
  'quisquis': (
    'whoever, whatever',
    'wer auch immer, was auch immer',
    'quiconque, tout ce qui',
    '042311',
  ),
  'quisque': ('each, everyone', 'jeder, jede', 'chacun, chaque', '042309'),
  'quilibet': (
    'anyone at all, anything at all',
    'jeder Beliebige, Beliebiges',
    'n’importe qui, n’importe quoi',
    '042178',
  ),
  'quispiam': ('someone, something', 'jemand, etwas', 'quelqu’un, quelque chose', '042307'),
  'aliquis': ('someone, something', 'jemand, etwas', 'quelqu’un, quelque chose', '002159'),
  'uterque': (
    'each of the two, both',
    'jeder von beiden, beide',
    'chacun des deux, les deux',
    '053006',
  ),
  'alteruter': ('one or the other', 'einer von beiden', 'l’un ou l’autre', '002355'),
  'pharisaeus': ('Pharisee', 'Pharisäer', 'pharisien', '038019'),
  'sadducaeus': ('Sadducee', 'Sadduzäer', 'sadducéen', '044438'),
  'aegyptus': ('Egypt', 'Ägypten', 'Égypte', '001310'),
  'aegyptiacus': ('Egyptian', 'ägyptisch', 'égyptien', null),
  'mare': ('sea', 'Meer', 'mer', '030587'),
  'haereo': ('cling, be stuck', 'haften, feststecken', 'adhérer, rester fixé', '022637'),
  'heres': ('heir, heiress', 'Erbe, Erbin', 'héritier, héritière', '023041'),
  'reperio': ('find, discover', 'finden, entdecken', 'trouver, découvrir', '043313'),
  'zelus': ('zeal, jealousy', 'Eifer, Eifersucht', 'zèle, jalousie', '054752'),
  'zelo': ('be zealous or jealous', 'eifern, eifersüchtig sein', 'être zélé ou jaloux', '054746'),
  'zelor': ('be zealous or jealous', 'eifern, eifersüchtig sein', 'être zélé ou jaloux', '054747'),
  ..._ordinals,
  'tertiusdecimus': ('thirteenth', 'dreizehnte', 'treizième', null),
  'quartusdecimus': ('fourteenth', 'vierzehnte', 'quatorzième', null),
  'quintusdecimus': ('fifteenth', 'fünfzehnte', 'quinzième', null),
  'sextusdecimus': ('sixteenth', 'sechzehnte', 'seizième', null),
  'septimusdecimus': ('seventeenth', 'siebzehnte', 'dix-septième', null),
  'octavusdecimus': ('eighteenth', 'achtzehnte', 'dix-huitième', null),
  'nonusdecimus': ('nineteenth', 'neunzehnte', 'dix-neuvième', null),
  'decet': ('it is fitting, suits', 'es ziemt sich, passt', 'il convient', '014219'),
  'libet': ('it pleases', 'es gefällt', 'il plaît', '029125'),
  'licet': (
    'it is allowed, although',
    'es ist erlaubt, obwohl',
    'il est permis, bien que',
    '029181',
  ),
  'oportet': ('it is necessary', 'es ist nötig', 'il faut', '034997'),
  'piget': ('one feels regret', 'es verdrießt', 'on regrette', '038320'),
  'pudet': ('one feels ashamed', 'man schämt sich', 'on a honte', '041434'),
  'paenitet': ('one repents', 'man bereut', 'on se repent', '035582'),
  'poenitet': ('one repents', 'man bereut', 'on se repent', '035582'),
  'taedet': ('one is weary of', 'man ist einer Sache überdrüssig', 'on se lasse de', '049972'),
  'miseret': ('one feels pity', 'man hat Mitleid', 'on a pitié', '031756'),
  'misceo': ('mix, mingle', 'mischen, vermengen', 'mélanger, mêler', '031740'),
  'stercus': ('dung, manure', 'Kot, Mist', 'excrément, fumier', '047847'),
  'Cyrus': ('Cyrus, king of Persia', 'Kyros, König von Persien', 'Cyrus, roi de Perse', '013975'),
  'Jason': ('Jason, a personal name', 'Jason, Personenname', 'Jason, nom de personne', null),
  'Menelaus': (
    'Menelaus, a personal name',
    'Menelaos, Personenname',
    'Ménélas, nom de personne',
    null,
  ),
  'anterior': ('earlier, in front', 'früher, vorderer', 'antérieur, de devant', '003368'),
  'interior': ('inner, more inward', 'innerer, weiter innen', 'intérieur, plus profond', '027018'),
  'intimus': ('innermost, most intimate', 'innerster, vertrautester', 'le plus intime', '027248'),
  'prius': ('before, earlier', 'zuvor, eher', 'auparavant, plus tôt', '040417'),
  'prior': (
    'earlier, first of two',
    'früher, der erste von zweien',
    'antérieur, premier des deux',
    '040405',
  ),
  'pessimus': (
    'worst, very bad',
    'schlechtester, sehr schlecht',
    'le pire, très mauvais',
    '037867',
  ),
  'summus': ('highest, greatest', 'höchster, größter', 'le plus haut, suprême', '049145'),
  'proximus': (
    'nearest, next, neighbor',
    'nächster, Mitmensch',
    'le plus proche, prochain',
    '041257',
  ),
  'intra': ('within, inside', 'innerhalb, innen', 'à l’intérieur', '027270'),
  'turibulum': ('censer', 'Räuchergefäß', 'encensoir', '052388'),
  'heredito': ('inherit', 'erben', 'hériter', '023037'),
  'superumerale': (
    'ephod, a priestly vestment',
    'Efod, ein Priestergewand',
    'éphod, vêtement sacerdotal',
    '049299',
  ),
  'rugio': ('roar, bellow', 'brüllen, dröhnen', 'rugir, mugir', '044184'),
  'pertranseo': ('pass through, go by', 'durchqueren, vorübergehen', 'traverser, passer', '037756'),
  'Cæsarea': ('Caesarea, a city', 'Caesarea, eine Stadt', 'Césarée, ville', '007241'),
  'Sidon': ('Sidon, a coastal city', 'Sidon, eine Küstenstadt', 'Sidon, ville côtière', '046640'),
  'Ptolemaida': ('Ptolemais, a city', 'Ptolemais, eine Stadt', 'Ptolémaïs, ville', null),
  'Magdalena': ('Magdalene, of Magdala', 'Magdalena, aus Magdala', 'Madeleine, de Magdala', null),
  'Nathinæi': ('temple servants', 'Tempeldiener', 'serviteurs du Temple', null),
  'ephi': (
    'ephah, a dry measure',
    'Efa, ein Hohlmaß für Schüttgut',
    'épha, mesure de capacité pour les solides',
    null,
  ),
  'hin': (
    'hin, a liquid measure',
    'Hin, ein Flüssigkeitsmaß',
    'hin, mesure de capacité pour les liquides',
    null,
  ),
  'gomor': (
    'omer, a tenth of an ephah',
    'Gomer, ein Zehntel eines Efa',
    'omer, un dixième d’épha',
    null,
  ),
  'batus': (
    'bath, a liquid measure',
    'Bat, ein Flüssigkeitsmaß',
    'bath, mesure de capacité pour les liquides',
    null,
  ),
  'levita': ('Levite', 'Levit', 'lévite', null),
  'euphrates': ('Euphrates, a river', 'Euphrat, ein Fluss', 'Euphrate, fleuve', null),
  'philisthæus': _philistine,
  'chananæus': ('Canaanite', 'Kanaaniter', 'Cananéen', null),
  'jebusæus': ('Jebusite', 'Jebusiter', 'Jébuséen', null),
  'hethæus': ('Hittite', 'Hetiter', 'Hittite', null),
  'hevæus': ('Hivite', 'Hiwiter', 'Hivvite', null),
  'medus': ('Mede', 'Meder', 'Mède', null),
  'moabita': ('Moabite', 'Moabiter', 'Moabite', null),
  'principium': ('beginning, origin', 'Anfang, Ursprung', 'début, origine', '040401'),
  'creatura': ('creature, creation', 'Geschöpf, Schöpfung', 'créature, création', '013163'),
  'creator': ('creator, maker', 'Schöpfer, Urheber', 'créateur, auteur', '013161'),
  'creo': (
    'create, bring into being',
    'erschaffen, hervorbringen',
    'créer, faire naître',
    '013203',
  ),
  'deus': ('god, deity', 'Gott, Gottheit', 'dieu, divinité', '015447'),
  'caelum': ('sky, heaven', 'Himmel', 'ciel', '007194'),
  'coelum': ('sky, heaven', 'Himmel', 'ciel', '010369'),
  'terra': ('earth, land', 'Erde, Land', 'terre, sol', '050538'),
  'sum': ('be, exist', 'sein, existieren', 'être, exister', '049109'),
  'inanis': ('empty, vain', 'leer, nichtig', 'vide, vain', '024898'),
  'vacuus': ('empty, unoccupied', 'leer, unbesetzt', 'vide, inoccupé', '053099'),
  'tenebrae': ('darkness', 'Finsternis', 'ténèbres', '050378'),
  'facies': ('face, surface', 'Gesicht, Oberfläche', 'visage, surface', '019756'),
  'abyssus': ('depths, abyss', 'Tiefe, Abgrund', 'profondeurs, abîme', '000324'),
  'spiritus': ('breath, spirit', 'Atem, Geist', 'souffle, esprit', '047529'),
  'fero': ('carry, bear', 'tragen, bringen', 'porter, apporter', '020245'),
  'aqua': ('water', 'Wasser', 'eau', '003952'),
  'volo': ('want or fly', 'wollen oder fliegen', 'vouloir ou voler', null),
  'dico': ('say, speak', 'sagen, sprechen', 'dire, parler', null),
  'fio': ('become, happen', 'werden, geschehen', 'devenir, arriver', '020516'),
  'lux': ('light', 'Licht', 'lumière', '029935'),
  'lumen': ('light, lamp', 'Licht, Leuchte', 'lumière, lampe', '029823'),
  'video': ('see, perceive', 'sehen, wahrnehmen', 'voir, apercevoir', '054024'),
  'bonus': ('good', 'gut', 'bon', '006637'),
  'divido': ('divide, separate', 'teilen, trennen', 'diviser, séparer', '016498'),
  'appello': ('call, name', 'nennen, anreden', 'appeler, nommer', null),
  'dies': ('day', 'Tag', 'jour', '015735'),
  'nox': ('night', 'Nacht', 'nuit', '033663'),
  'facio': ('do, make', 'tun, machen', 'faire, réaliser', '019766'),
  'vesper': ('evening', 'Abend', 'soir', '053827'),
  'mane': ('in the morning', 'am Morgen', 'le matin', '030440'),
  'unus': ('one', 'eins, ein', 'un', '052854'),
  'firmamentum': ('support, firmament', 'Stütze, Himmelsgewölbe', 'appui, firmament', '020521'),
  'verbum': ('word', 'Wort', 'mot, parole', '053634'),
  'vita': ('life', 'Leben', 'vie', '054340'),
  'homo': ('human being', 'Mensch', 'être humain', '023398'),
  'mundus': ('world', 'Welt', 'monde', null),
  'dominus': ('master, lord', 'Herr', 'maître, seigneur', '016662'),
  'pater': ('father', 'Vater', 'père', '036290'),
  'filius': ('son', 'Sohn', 'fils', '020483'),
  'amo': ('love', 'lieben', 'aimer', '002685'),
  'lego': ('read, gather', 'lesen, sammeln', 'lire, recueillir', null),
  'scribo': ('write', 'schreiben', 'écrire', '045432'),
  'do': ('give', 'geben', 'donner', '016540'),
  'venio': ('come', 'kommen', 'venir', '053534'),
  'et': ('and, also', 'und, auch', 'et, aussi', '018424'),
  'in': ('in, into', 'in, hinein', 'dans, en', null),
  'autem': ('but, however', 'aber, jedoch', 'mais, cependant', '005603'),
  'super': ('above, over', 'über, oberhalb', 'au-dessus de, sur', '049168'),
  'non': ('not', 'nicht', 'ne … pas', '033520'),
  'daemonium': ('demon, spirit', 'Dämon, Geist', 'démon, esprit', '014012'),
  'tribulatio': ('distress, hardship', 'Bedrängnis, Not', 'détresse, épreuve', '051808'),
  'adsumo': ('take up, adopt', 'aufnehmen, annehmen', 'prendre, adopter', '004963'),
  'afflictio': ('suffering, affliction', 'Leid, Bedrängnis', 'souffrance, affliction', '001651'),
  'contritio': (
    'crushing, contrition',
    'Zerschmetterung, Reue',
    'écrasement, contrition',
    '012508',
  ),
  'dilectio': ('love, affection', 'Liebe, Zuneigung', 'amour, affection', '015867'),
  'incredulitas': (
    'disbelief, lack of faith',
    'Unglaube, Zweifel',
    'incrédulité, manque de foi',
    '025342',
  ),
  'hebdomada': (
    'group of seven, week',
    'Siebenergruppe, Woche',
    'groupe de sept, semaine',
    '022801',
  ),
  'odibilis': ('hateful, detestable', 'verhasst, abscheulich', 'odieux, détestable', '034543'),
  'huiuscemodi': ('of this kind', 'von dieser Art', 'de ce genre', '023577'),
  'eiusmodi': ('of that kind, such', 'derartig, solch', 'de cette sorte, tel', '017430'),
  'istiusmodi': ('of that kind', 'von jener Art', 'de cette sorte', '027814'),
  'cuiusmodi': ('of what kind', 'von welcher Art', 'de quel genre', '013519'),
  'cuiuscemodi': (
    'of whatever kind',
    'von welcher Art auch immer',
    'de quelque genre que ce soit',
    '013517',
  ),
  'huiusmodi': ('of this kind', 'von dieser Art', 'de ce genre', '023578'),
  'gazophylacium': (
    'treasury, offering box',
    'Schatzkammer, Opferkasten',
    'trésor, tronc des offrandes',
    '021756',
  ),
  'habitaculum': ('dwelling, abode', 'Wohnstätte, Behausung', 'demeure, habitation', '022582'),
  'peccator': ('sinner', 'Sünder', 'pécheur', '036447'),
  'holocaustum': (
    'burnt offering',
    'Brandopfer',
    'holocauste, sacrifice consumé par le feu',
    '023368',
  ),
  'occidentalis': ('western', 'westlich', 'occidental', '034375'),
  'buccella': ('morsel, bite', 'Bissen, Happen', 'bouchée, morceau', '006875'),
  'azymus': ('unleavened', 'ungesäuert', 'sans levain', '005767'),
  'qui': ('who, which', 'der, die, das, welcher', 'qui, lequel', '042148'),
  'is': ('he, that one', 'er, dieser', 'il, celui-là', '027750'),
  'ad': ('to, towards', 'zu, nach', 'à, vers', '000732'),
  'ego': ('I', 'ich', 'je, moi', '017385'),
  'tuus': ('your, yours', 'dein', 'ton, le tien', '052487'),
  'omnis': ('all, every', 'alle, jeder', 'tout, chaque', '034830'),
  'ille': ('that one, he', 'jener, er', 'celui-là, il', '024175'),
  'meus': ('my, mine', 'mein', 'mon, le mien', '031483'),
  'de': ('from, about', 'von, über', 'de, au sujet de', '014108'),
  'tu': ('you (singular)', 'du', 'tu, toi', '052240'),
  'hic': ('this, here', 'dieser, hier', 'ceci, ici', null),
  'ut': ('as, so that', 'wie, damit', 'comme, afin que', '052991'),
  'cum': ('with, when', 'mit, als', 'avec, lorsque', null),
  'vos': ('you (plural)', 'ihr, euch', 'vous', '054607'),
  'suus': ('one’s own', 'sein eigener, ihr eigener', 'son propre', '049739'),
  'quia': ('because, that', 'weil, dass', 'parce que, que', '042150'),
  'enim': ('for, indeed', 'denn, nämlich', 'car, en effet', '017896'),
  'populus': ('people, nation', 'Volk, Bevölkerung', 'peuple, nation', null),
  'rex': ('king', 'König', 'roi', '043777'),
  'ipse': ('self, the very one', 'selbst, eben dieser', 'lui-même, celui-là même', '027585'),
  'per': ('through, by means of', 'durch, mittels', 'à travers, au moyen de', '036769'),
  'si': ('if', 'wenn, falls', 'si', '046552'),
  'manus': ('hand, band of people', 'Hand, Schar', 'main, troupe', '030554'),
  'habeo': ('have, hold', 'haben, halten', 'avoir, tenir', '022576'),
  'sed': ('but', 'aber, sondern', 'mais', '045644'),
  'nos': ('we, us', 'wir, uns', 'nous', '033574'),
  'se': ('oneself', 'sich', 'se, soi', '045549'),
  'vester': ('your (plural)', 'euer', 'votre', '053844'),
  'audio': ('hear, listen to', 'hören, zuhören', 'entendre, écouter', '005389'),
  'vir': ('man, husband', 'Mann, Ehemann', 'homme, mari', '054204'),
  'ex': ('out of, from', 'aus, von', 'hors de, de', '018678'),
  'loquor': ('speak, talk', 'sprechen, reden', 'parler', '029626'),
  'domus': ('house, household', 'Haus, Familie', 'maison, maisonnée', '016688'),
  'sicut': ('just as, like', 'wie, ebenso wie', 'comme, de même que', '046623'),
  'noster': ('our, ours', 'unser', 'notre, le nôtre', '033583'),
  'ergo': ('therefore', 'also, daher', 'donc', '018247'),
  'aio': ('say, affirm', 'sagen, bejahen', 'dire, affirmer', '001906'),
  'mitto': ('send, let go', 'senden, loslassen', 'envoyer, laisser aller', '031821'),
  'ab': ('away from, by', 'von, durch', 'de, par', null),
  'usque': ('as far as, until', 'bis, bis hin zu', 'jusque', '052948'),
  'pro': ('for, in place of', 'für, anstelle von', 'pour, à la place de', '040433'),
  'nomen': ('name', 'Name', 'nom', '033496'),
  'quam': ('than, how', 'als, wie', 'que, combien', '042017'),
  'civitas': ('city, community', 'Stadt, Gemeinwesen', 'cité, communauté', '009926'),
  'quoniam': ('since, because', 'da, weil', 'puisque, parce que', '042350'),
  'frater': ('brother', 'Bruder', 'frère', '021071'),
  'ne': ('lest, that … not', 'damit nicht', 'de peur que, pour que … ne … pas', null),
  'cor': ('heart, mind', 'Herz, Sinn', 'cœur, esprit', '012735'),
  'ecce': ('look, behold', 'siehe, seht', 'voici, voilà', '017116'),
  'pecco': ('sin, do wrong', 'sündigen, sich vergehen', 'pécher, commettre une faute', '036452'),
  'quasi': ('as if, like', 'als ob, gleichsam', 'comme si, pour ainsi dire', null),
  'voco': ('call, summon', 'rufen, nennen', 'appeler, convoquer', '054473'),
  'multus': ('much, many', 'viel, zahlreich', 'beaucoup de, nombreux', '032422'),
  'nec': ('and not, nor', 'und nicht, auch nicht', 'et ne … pas, ni', '033024'),
  'pono': ('put, place', 'setzen, stellen, legen', 'poser, placer', '039091'),
  'universus': ('whole, entire', 'ganz, gesamt', 'tout entier', '052840'),
  'anima': ('breath, soul, life', 'Atem, Seele, Leben', 'souffle, âme, vie', '003144'),
  'possum': ('be able, can', 'können, vermögen', 'pouvoir', '039288'),
  'morior': ('die', 'sterben', 'mourir', '032186'),
  'magnus': ('great, large', 'groß, bedeutend', 'grand, important', '030243'),
  'gens': ('people, clan', 'Volk, Geschlecht', 'peuple, clan', '021873'),
  'contra': ('against, opposite', 'gegen, gegenüber', 'contre, en face de', '012457'),
  'respondeo': ('answer, reply', 'antworten, erwidern', 'répondre', '043525'),
  'iste': ('that one', 'jener, dieser da', 'celui-là', '027804'),
  'via': ('road, way', 'Weg, Straße', 'chemin, route', '053926'),
  'princeps': ('leader, first', 'Anführer, Erster', 'chef, premier', '040394'),
  'annus': ('year', 'Jahr', 'année', '003247'),
  'sacerdos': ('priest, priestess', 'Priester, Priesterin', 'prêtre, prêtresse', '044386'),
  'tempus': ('time, season', 'Zeit, Jahreszeit', 'temps, saison', null),
  'quoque': ('also, too', 'auch, ebenfalls', 'aussi, également', '042353'),
  'praecipio': ('instruct, command', 'anweisen, gebieten', 'ordonner, prescrire', '039498'),
  'opus': ('work, task', 'Werk, Arbeit', 'œuvre, travail', '035105'),
  'neque': ('neither, nor', 'weder, noch', 'ni, et ne … pas', '033181'),
  'scio': ('know', 'wissen, kennen', 'savoir, connaître', '045303'),
  'coram': ('in the presence of', 'vor, in Gegenwart von', 'devant, en présence de', '012750'),
  'invenio': ('find, discover', 'finden, entdecken', 'trouver, découvrir', '027403'),
  'oculus': ('eye', 'Auge', 'œil', '034536'),
  'duo': ('two', 'zwei', 'deux', '016928'),
  'ascendo': ('go up, climb', 'hinaufgehen, steigen', 'monter, gravir', '004695'),
  'habito': ('live, dwell', 'wohnen, leben', 'habiter, demeurer', '022589'),
  'servus': ('slave, servant', 'Sklave, Diener', 'esclave, serviteur', '046377'),
  'sto': ('stand', 'stehen', 'être debout', '047955'),
  'propter': ('because of, near', 'wegen, nahe bei', 'à cause de, près de', '040988'),
  'egredior': ('go out, depart', 'hinausgehen, aufbrechen', 'sortir, partir', '017389'),
  'mons': ('mountain, hill', 'Berg, Hügel', 'montagne, colline', '032095'),
  'accipio': ('receive, accept', 'empfangen, annehmen', 'recevoir, accepter', '000420'),
  'sermo': ('speech, conversation', 'Rede, Gespräch', 'parole, conversation', '046288'),
  'mille': ('a thousand', 'tausend', 'mille', '031561'),
  'nolo': ('be unwilling', 'nicht wollen', 'ne pas vouloir', '033490'),
  'post': ('after, behind', 'nach, hinter', 'après, derrière', '039289'),
  'ante': ('before, in front of', 'vor, zuvor', 'avant, devant', '003294'),
  'filia': ('daughter', 'Tochter', 'fille', '020471'),
  'sic': ('thus, in this way', 'so, auf diese Weise', 'ainsi, de cette façon', '046570'),
  'nunc': ('now', 'jetzt, nun', 'maintenant', '033789'),
  'vivo': ('live', 'leben', 'vivre', '054444'),
  'alius': ('other, another', 'anderer, ein anderer', 'autre, un autre', '002186'),
  'ignis': ('fire', 'Feuer', 'feu', '024064'),
  'mulier': ('woman', 'Frau', 'femme', '032311'),
  'uxor': ('wife', 'Ehefrau', 'épouse', '053063'),
  'propheta': ('prophet', 'Prophet', 'prophète', '040927'),
};

final _index = {for (final entry in _glosses.entries) fold(entry.key, 'la'): entry};

/// The caller controls the order of the edition, surface and reading keys.
LatinHint? latinReadingHint(Iterable<String> lemmas, String language, {String? pos}) {
  for (final lemma in lemmas) {
    final key = switch (fold(lemma, 'la')) {
      'pharisaei' => 'pharisaeus',
      'sadducaei' => 'sadducaeus',
      'quicunque' => 'quicumque',
      'quartadecimus' => 'quartusdecimus',
      'quintadecimus' => 'quintusdecimus',
      'octauodecimus' => 'octauusdecimus',
      'assumo' => 'adsumo',
      'superhumerale' => 'superumerale',
      'magdalene' => 'magdalena',
      'adflictio' => 'afflictio',
      'gazophylachium' => 'gazophylacium',
      final other => other,
    };
    final entry = _index[key];
    if (entry == null) continue;
    // Roman personal names can share an ordinal's spelling.
    if (pos == 'name' && _ordinals.containsKey(entry.key)) continue;
    final (en, de, fr, article) = entry.value;
    final gloss = switch (language) {
      'de' => de,
      'fr' => fr,
      _ => en,
    };
    return (lemma: entry.key, gloss: gloss, article: article);
  }
  return null;
}

/// Verbs with separate infinitive hints and WORDS conjugation references.
const latinAmbiguousVerbs = {'dico', 'lego', 'appello', 'volo'};

// The folded WORDS lemma alone cannot distinguish these entries.
// Keep the full set when a surface form belongs to both paradigms.
const _senses = {
  'adamoVerb': (
    'adamo',
    'grow fond of, fall in love with',
    'lieb gewinnen, sich verlieben in',
    'prendre en affection, s’éprendre de',
    '000757',
  ),
  'isaiahCitation': ('Isaia', 'Isaiah', 'Jesaja', 'Isaïe', '027754'),
  'incense': ('libanus', 'frankincense', 'Weihrauch', 'encens', '029085'),
  'adversary': (
    'satan',
    'adversary, opponent',
    'Widersacher, Gegner',
    'adversaire, opposant',
    null,
  ),
  'baalDeity': ('Baal', 'Baal, a deity', 'Baal, Gottheit', 'Baal, divinité', '005769'),
  'levisLight': ('lĕvis', 'light, slight', 'leicht, gering', 'léger, faible', '029057'),
  'levisSmooth': ('lēvis', 'smooth, polished', 'glatt, poliert', 'lisse, poli', '029056'),
  'aegyptiusNoun': ('Ægyptius', 'an Egyptian', 'Ägypter', 'Égyptien', '001309'),
  'aegyptiusAdj': ('Ægyptius', 'Egyptian', 'ägyptisch', 'égyptien', '001309'),
  'assyriusNoun': ('Assyrius', 'an Assyrian', 'Assyrer', 'Assyrien', '004976'),
  'assyriusAdj': ('Assyrius', 'Assyrian', 'assyrisch', 'assyrien', '004976'),
  'chaldaeusNoun': ('Chaldæus', 'a Chaldean', 'Chaldäer', 'Chaldéen', null),
  'chaldaeusAdj': ('Chaldæus', 'Chaldean', 'chaldäisch', 'chaldéen', null),
  'mariaSeas': ('mare', 'seas', 'Meere', 'mers', '030587'),
  'judaeusNoun': ('Judæus', 'Jew or Judean', 'Jude oder Judäer', 'Juif ou Judéen', null),
  'judaeusAdj': ('Judæus', 'Jewish or Judean', 'jüdisch oder judäisch', 'juif ou judéen', null),
  'interiusAdv': ('intra', 'further inside', 'weiter innen', 'plus à l’intérieur', '027270'),
  'velle': ('velle', 'want, be willing', 'wollen, bereit sein', 'vouloir, consentir', '054510'),
  'volare': ('volāre', 'fly', 'fliegen', 'voler dans les airs', '054509'),
  'dicere': ('dīcere', 'say, speak', 'sagen, sprechen', 'dire, parler', '015693'),
  'dicare': ('dicāre', 'dedicate, consecrate', 'widmen, weihen', 'dédier, consacrer', '015692'),
  'legere': ('legere', 'read, gather', 'lesen, sammeln', 'lire, recueillir', '028822'),
  'legare': ('lēgāre', 'bequeath, entrust', 'vermachen, anvertrauen', 'léguer, confier', '028821'),
  'appellare': ('appellāre', 'call, name', 'nennen, anreden', 'appeler, nommer', '003799'),
  'appellere': (
    'appellere',
    'drive towards, bring ashore',
    'herantreiben, anlanden',
    'pousser vers, aborder',
    '003800',
  ),
  'batusMasc': (
    'batus',
    'bath, a liquid measure',
    'Bat, ein Flüssigkeitsmaß',
    'bath, mesure de capacité pour les liquides',
    null,
  ),
  'batusFem': ('batus', 'bramble', 'Brombeerstrauch', 'ronce', null),
  'populusMasc': ('populus', 'people, nation', 'Volk, Bevölkerung', 'peuple, nation', '039161'),
  'populusFem': ('pōpulus', 'poplar tree', 'Pappel', 'peuplier', '039162'),
};

LatinHint _setim(String pos, String language) {
  final place = pos == 'name';
  final gloss = switch (language) {
    'de' => place ? 'Schittim, ein Ort' : 'Akazienholz',
    'fr' => place ? 'Shittim, lieu' : 'bois d’acacia',
    _ => place ? 'Shittim, a place' : 'acacia wood',
  };
  return (lemma: place ? 'Setim' : 'setim', gloss: gloss, article: null);
}

// Some editions cite the plural Iudaei as the noun lemma.
List<LatinHint> latinClassHints(String word, String lemma, String? pos, String language) {
  final key = fold(lemma, 'la');
  if (key == 'adamo' && (pos == 'verb' || pos == null)) {
    return _localizedSenses(['adamoVerb'], language);
  }
  if (key == 'mare' && fold(word, 'la') == 'maria' && (pos == 'noun' || pos == null)) {
    return _localizedSenses(['mariaSeas'], language);
  }
  // The Index Thomisticus also tags Isaiae in verse citations as NOUN.
  if (pos == 'noun' && key == 'isaia' && fold(word, 'la') == 'isaiae') {
    return _localizedSenses(['isaiahCitation'], language);
  }
  if (pos == 'noun' && key == 'libanus') return _localizedSenses(['incense'], language);
  if (pos == 'noun' && key == 'satan') return _localizedSenses(['adversary'], language);
  if (pos == 'noun' && key == 'baal') return _localizedSenses(['baalDeity'], language);
  if (key == 'leuis' && (pos == 'adj' || pos == null)) {
    final marked = word.toLowerCase();
    return _localizedSenses([
      if (!marked.startsWith('lē') && !marked.startsWith('le\u0304')) 'levisLight',
      if (!marked.startsWith('lĕ') && !marked.startsWith('le\u0306')) 'levisSmooth',
    ], language);
  }
  final family = switch (key) {
    'iudaeus' || 'iudaei' => 'judaeus',
    'aegyptius' || 'aegyptii' => 'aegyptius',
    'assyrius' || 'assyrii' => 'assyrius',
    'chaldaeus' || 'chaldaei' => 'chaldaeus',
    _ => null,
  };
  if (family == null) return const [];
  return _localizedSenses([
    if (pos == null || pos == 'noun') '${family}Noun',
    if ((pos == null || pos == 'adj') && key.endsWith('us')) '${family}Adj',
  ], language);
}

/// Keep morphological explanations and their senses together even when
/// syntax reorders the readings. No article is chosen on frequency alone.
String? latinSenseForReading(String word, LatinReading reading, String language) {
  if (reading.pos == 'letter') return acrosticGloss(word, language);
  final lemma = reading.lemma;
  final specific = latinClassHints(word, lemma, reading.pos, language);
  if (specific.isNotEmpty) return specific.map((hint) => hint.gloss).join(' / ');
  if (lemma == 'intra' && reading.pos == 'adv' && reading.features == 'Degree=Cmp') {
    return _localizedSenses(['interiusAdv'], language).single.gloss;
  }
  if ((reading.pos == 'adj' && (lemma == 'interior' || lemma == 'prior')) ||
      (reading.pos == 'adv' && lemma == 'prius')) {
    return latinReadingHint([lemma], language)?.gloss;
  }
  if (lemma == 'setim' || lemma == 'Setim') return _setim(reading.pos, language).gloss;
  if ((lemma == 'populus' || lemma == 'batus') && reading.pos == 'noun') {
    return _localizedSenses([
      reading.features.contains('Gender=Fem') ? '${lemma}Fem' : '${lemma}Masc',
    ], language).single.gloss;
  }
  if (reading.pos != 'verb' || !latinAmbiguousVerbs.contains(lemma)) return null;
  final choices = latinVerbAlternatives(word, lemma, features: reading.features);
  if (choices.isEmpty) return null;
  return _localizedSenses(
    choices,
    language,
  ).map((hint) => '${hint.lemma} · ${hint.gloss}').join(' / ');
}

List<LatinHint> latinWordHints(
  String word,
  String language,
  List<LatinReading> readings, {
  String? lemma,
  String? predictedLemma,
  String? pos,
  String? morphology,
}) {
  if (readings.firstOrNull?.pos == 'letter' &&
      (pos == null || pos == 'letter') &&
      (lemma == null || lemma == word)) {
    final gloss = acrosticGloss(word, language);
    if (gloss != null) return [(lemma: word, gloss: gloss, article: null)];
  }
  final surface = fold(word, 'la');
  final names = latinNameHints(readings, language, pos: pos, lemma: lemma, morphology: morphology);
  if (lemma != null) {
    final specific = latinClassHints(word, lemma, pos, language);
    if (specific.isNotEmpty) return specific;
  } else if (surface == 'maria' ||
      surface.startsWith('adam') ||
      surface == 'satan' ||
      surface == 'baal' ||
      surface.startsWith('liban') ||
      surface.startsWith('leu') ||
      surface.startsWith('iudae') ||
      surface.startsWith('aegypti') ||
      surface.startsWith('assyri') ||
      surface.startsWith('chaldae')) {
    final specific = <LatinHint>{
      for (final r in readings)
        if (pos == null || r.pos == pos) ...latinClassHints(word, r.lemma, r.pos, language),
    };
    if (specific.isNotEmpty) {
      final alternatives = latinNameHints(
        readings,
        language,
        pos: pos ?? 'name',
        morphology: morphology,
      );
      return names.isEmpty ? [...specific, ...alternatives] : [...names, ...specific];
    }
  }
  if (names.isNotEmpty) return names;
  if (lemma == null && (surface.startsWith('creatur') || surface == 'creator')) {
    final keys = {
      for (final r in readings)
        if (pos == null || r.pos == pos) r.lemma,
    };
    if (keys.isNotEmpty) {
      return [
        for (final key in keys) ?latinReadingHint([key], language),
      ];
    }
  }
  // Zelo can itself be an oblique noun. Preserve both verbal entries
  // for zelatus, where the deponent can have active meaning.
  if (lemma == null && (surface.startsWith('zel') || surface == 'haeres')) {
    final family = surface == 'haeres'
        ? const {'heres', 'haereo'}
        : const {'zelus', 'zelo', 'zelor'};
    final keys = readings.map((r) => r.lemma).where(family.contains).toSet();
    if (keys.isNotEmpty) {
      return [
        for (final key in keys) ?latinReadingHint([key], language),
      ];
    }
  }
  if (surface == 'prius' && lemma == null) {
    final keys = readings
        .where((r) => r.pos == 'adv' || r.pos == 'adj')
        .map((r) => r.lemma)
        .toSet();
    if (keys.isNotEmpty) {
      return [
        for (final key in keys) ?latinReadingHint([key], language),
      ];
    }
  }
  if (surface == 'interius') {
    final keys = lemma == null ? readings.map((r) => r.lemma).toSet() : {fold(lemma, 'la')};
    if (keys.contains('intra')) {
      return [
        if (keys.contains('interior')) latinReadingHint(['interior'], language)!,
        ..._localizedSenses(['interiusAdv'], language),
      ];
    }
  }
  if (fold(lemma ?? word, 'la') == 'setim') {
    final positions = readings.map((r) => r.pos).toSet();
    if (positions.isEmpty) positions.addAll(['noun', 'name']);
    return [for (final pos in positions) _setim(pos, language)];
  }
  if (lemma != null && _senses.containsKey(fold(lemma, 'la'))) {
    return _localizedSenses([fold(lemma, 'la')], language);
  }
  final hint = latinReadingHint(
    lemma != null ? [lemma] : [word, for (final r in readings) r.lemma, ?predictedLemma],
    language,
    pos: pos ?? readings.firstOrNull?.pos,
  );
  if (hint == null) return const [];
  final key = hint.lemma;
  final choices = <String>{};
  if (key == 'populus' || key == 'batus') {
    final features = morphology?.split('|') ?? const <String>[];
    final marked = word.toLowerCase();
    if (features.contains('Gender=Fem') || features.contains('Gender=Masc')) {
      choices.add(features.contains('Gender=Fem') ? 'Fem' : 'Masc');
    } else if (marked.startsWith('pōp') || marked.startsWith('po\u0304p')) {
      choices.add('Fem');
    } else if (marked.startsWith('pŏp') || marked.startsWith('po\u0306p')) {
      choices.add('Masc');
    } else {
      for (final r in readings.where((r) => r.lemma == key && r.pos == 'noun')) {
        if (r.features.contains('Gender=Fem')) choices.add('Fem');
        if (r.features.contains('Gender=Masc')) choices.add('Masc');
      }
      if (choices.isEmpty) choices.addAll(['Masc', 'Fem']);
    }
    return _localizedSenses(choices.map((gender) => '$key$gender'), language);
  } else if (latinAmbiguousVerbs.contains(key)) {
    if (lemma == null &&
        readings.isNotEmpty &&
        !readings.any((r) => r.lemma == key && r.pos == 'verb')) {
      return const [];
    }
    choices.addAll(latinVerbAlternatives(word, key, features: morphology));
    if (choices.isEmpty) choices.addAll(latinInfinitives(key, word: word));
  } else {
    return [hint];
  }
  return _localizedSenses(choices, language);
}

List<LatinHint> _localizedSenses(Iterable<String> choices, String language) {
  return [
    for (final choice in choices)
      if (_senses[choice] case (final title, final en, final de, final fr, final article))
        (
          lemma: title,
          gloss: switch (language) {
            'de' => de,
            'fr' => fr,
            _ => en,
          },
          article: article,
        ),
  ];
}
