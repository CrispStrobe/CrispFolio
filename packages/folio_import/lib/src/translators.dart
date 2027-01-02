import 'package:folio_core/folio_core.dart';

/// Who translated the text that [info] describes, see [translatorOf].
String? translatorOfPack(PackInfo info) =>
    info.translator ??
    translatorOf(
      id: basePackId(info.id),
      language: info.language,
      title: info.title,
      edition: info.edition,
      credit: info.attribution,
    );

/// Who translated the text of a catalogue, or null if it is no translation or nobody tells. Several names have
/// commas between them; [attributedTranslator] follows a name that is not certain, and those of old translations
/// whose makers nobody knows are [unknownTranslator].
///
/// The catalogues say it in many ways: `Vol. III. Perrin, Bernadotte, translator. Cambridge …`,
/// `On Benefits; tr. Aubrey Stewart (1844–1918)`, `translated by: anonymous, probably Michael Scot`. Each name comes
/// out in one spelling, so that all that somebody translated can stand together.
String? translatorOf({
  required String id,
  required String language,
  String? title,
  String? edition,
  String? credit,
}) {
  final lang = language.split('-').first, says = edition ?? '';
  final known = _byId[id] ?? (_old.contains(lang) ? null : _byBeginning(id));
  if (known != null) return known;
  final from = _origins.entries.where((o) => o.key.hasMatch(id)).firstOrNull?.value;
  switch (from) {
    case 'dfhg' when lang == 'la':
      return 'Karl Müller';
    case 'alcorpus':
      final names = [for (final m in _translatedBy.allMatches(credit ?? '')) _judged(m[1]!)];
      return names.isNotEmpty
          ? names.join(', ')
          : lang == 'la'
          ? unknownTranslator
          : null;
    case 'vetera-novis' when (credit ?? '').contains('Clementine Vulgate'):
      return _byId['vulgata'];
    case 'syriac' when says.contains('Peshitta') || (title ?? '').contains('Peshitta'):
    case 'coptic' when RegExp(r'\.(?:bohairic|sahidica?)-').hasMatch(id):
      return unknownTranslator;
    case 'wroot-bonaventure' when lang == 'en':
      return 'Wilson Pruitt';
    case 'aristotle' when lang != 'grc':
      return _names(says.split(RegExp(r' \((?:[A-Z][a-z]+, )?\d{4}\)')).first);
    case 'plato' when says.endsWith('; Benjamin Jowett'):
      return 'Benjamin Jowett';
    case 'plato' when _loeb.hasMatch(says):
      return _names(_loeb.firstMatch(says)![1]!);
    case 'plato' when lang == 'de':
      return 'Friedrich Schleiermacher';
    case 'public-domain' || 'bonaventure' when !_old.contains(lang):
      return switch (says.split(' · ')) {
        [_, final name, _, ...] when !name.contains('editor') && !_house.hasMatch(name) => _names(
          name.split(RegExp(r'; | \(')).first,
        ),
        _ => null,
      };
    case 'perseus':
      // `Latin by …` is said of the original, too.
      if (lang == 'grc' || (lang == 'la' && !id.startsWith('tlg'))) return null;
      if (_perseus.entries.where((p) => says.contains(p.key)).firstOrNull case final p?
          when !_old.contains(lang)) {
        return p.value;
      }
      if (_leading(says, _translator) case final names?) return names;
      // In the Loeb Classical Library and its like, who edits the text also translates it.
      return const {'en', 'de', 'fr'}.contains(lang) ? _leading(says, _editor) : null;
  }
  if (_hebrewBy.firstMatch(says) case final m?) {
    return m[1]!.trim().split(', ').map(_person).join(', ');
  }
  if (_by.firstMatch(says) ?? (_translations.contains(from) ? _by.firstMatch(credit ?? '') : null)
      case final m?) {
    return _names(m[1]!);
  }
  return null;
}

const _old = {'la', 'grc'};

/// Where a text comes from, by its id.
final _origins = {
  RegExp(r'^dfhg\.'): 'dfhg',
  RegExp('^alcorpus-'): 'alcorpus',
  RegExp(r'^syriac\.'): 'syriac',
  RegExp(r'^coptic\.'): 'coptic',
  RegExp(r'\.reader-[a-z]+$'): 'aristotle',
  RegExp(r'\.(?:plato|schleiermacher)-[a-z]+$'): 'plato',
  RegExp(r'^public-domain\.'): 'public-domain',
  RegExp(r'^bonaventure\.'): 'bonaventure',
  RegExp(r'^wroot-bonaventure\.'): 'wroot-bonaventure',
  RegExp(r'^vetera-novis\.'): 'vetera-novis',
  RegExp(r'^philosophy-translations\.'): 'philosophy-translations',
  RegExp(r'^political-philosophy\.'): 'political-philosophy',
  RegExp(r'^early-modern-thought\.'): 'early-modern-thought',
  RegExp(r'\.(?:perseus|1st1k|opp)-[a-z]+\d*[a-z]?$'): 'perseus',
};

/// Collections in which the credit names the translator, where the edition does not.
const _translations = {
  'philosophy-translations',
  'political-philosophy',
  'early-modern-thought',
  'vetera-novis',
};

final _translatedBy = RegExp(
  r'translated by: (.*?)(?=; (?:translated|transcribed|edited|proofread|checked|and:)|$)',
);
final _loeb = RegExp(r'; ([^;(]+) \(Loeb, \d{4}(?:–\d+)?\)');
final _by = RegExp(r'(?:^|[;,·] ?)(?:tr\.|trans\.|translated by) ([^;,(]+)');
final _hebrewBy = RegExp('^Hebrew (?:by|translation by) ([^·]+)');
final _house = RegExp('Verlag|Society|Press|publish', caseSensitive: false);
final _translator = RegExp(r',? ?\btranslators?\b');
final _editor = RegExp(r', editors?\b');

/// The names before [role] in a line such as `The Library, Vol 1-2. Frazer, James George, Sir, editor. London`.
String? _leading(String says, RegExp role) {
  final at = role.firstMatch(says)?.start;
  if (at == null) return null;
  // `Goodwin, William W., editor; Baxter, William, translator`
  var before = says
      .substring(0, at)
      .replaceAll(RegExp('^.*(?:editor|creator|Tacitus, Cornelius); ?'), '');
  // After the title and the volume. The points of initials end nothing.
  final end = RegExp(
    r'(?:Vol(?:s|ume)?\. [\dIVXL-]+|[\p{L}’)]{3,}|\d|(?<![\p{L}.])[IVXL]{2,}|\b\p{L}{2}(?<!St|Jr))[.:] ',
    unicode: true,
  ).allMatches(before).lastOrNull;
  if (end != null) before = before.substring(end.end);
  before = before.replaceAll(RegExp(r',? editors?(?: and)?$|, prose$'), '');
  final names = before.trim().isEmpty ? null : _names(before);
  return _noTranslators.contains(names) ? null : names;
}

/// They are said to have translated what they only edited.
const _noTranslators = {'Erich Klostermann', 'Hermann Mutschmann'};

/// `anonymous, probably Michael Scot` and what else the Arabic and Latin Corpus says of its translators.
String _judged(String says) {
  if (says.startsWith(RegExp('anonymous|translator unknown'))) {
    // Of those who are named, one is meant: `John of Seville, the translator probably used further sources`.
    final name = _persons.values
        .followedBy(const [
          'Dominicus Gundisalvi',
          'John of Seville',
          'Gerard of Cremona',
          'Michael Scot',
          'Constantine the African',
          'William of Luna',
          'Hugo of Santalla',
          'Juan Gonzálvez de Burgos',
        ])
        .toSet()
        .where((n) => says.contains(n) || (_latinNames[n]?.any(says.contains) ?? false))
        .firstOrNull;
    return name == null ? unknownTranslator : '$name$attributedTranslator';
  }
  return _person(says.split(',').first);
}

const _latinNames = {
  'Dominicus Gundisalvi': ['Gundisalvi'],
  'Hugo of Santalla': ['Hugo Sanctelliensis'],
  'Juan Gonzálvez de Burgos': ['Juan Gonzalves de Burgos'],
};

/// Several people, `Fowler, Henry Watson and Fowler, Francis George` or `A. S. Way; J. King`.
String _names(String says) {
  final people = says.split(RegExp(r'\s*;\s*|,? and (?!others$)|,? & |\s+/\s+'));
  return {
    for (final p in people)
      if (p.trim().isNotEmpty) _person(p),
  }.join(', ');
}

String _person(String says) {
  var name = says.replaceAll(RegExp(r'\([^)]*\)|,? (?:Sir|Rev)\b\.?|, of Paris'), '').trim();
  // `Fowler, Harold North`
  final parts = name.split(RegExp(r'\s*,\s*'))..removeWhere((p) => p.isEmpty || p == 'editor');
  name = parts.length < 2 ? name : '${parts.skip(1).join(' ')} ${parts.first}';
  name = name
      .replaceAll(RegExp(r'(?<=\p{L}\p{L})\.(?= |$)(?<!St\.)', unicode: true), '')
      .replaceAll(RegExp(r'\s+'), ' ');
  // `W.R.M. Lamb`, `Evelyn S Shuckburgh`
  name = name
      .replaceAllMapped(RegExp(r'\b([A-Z])\.(?=[A-Z])'), (m) => '${m[1]}. ')
      .replaceAllMapped(RegExp(r'\b([A-Z])(?= )'), (m) => '${m[1]}.');
  return _persons[name] ?? name;
}

String? _byBeginning(String id) {
  for (final MapEntry(:key, :value) in _byPrefix.entries) {
    if (id.startsWith(key)) return value;
  }
  return null;
}

/// What stands in editions of Perseus that name their translator in other ways, or whose line is cut off.
const _perseus = {
  'Bostock': 'John Bostock, Henry Thomas Riley',
  'Burton, Sir Richard': 'Richard Francis Burton',
  'Church, Alfred John': 'Alfred John Church, William Jackson Brodribb',
  'DeWitt, Norman W': 'Norman Wentworth DeWitt, Norman Johnstone DeWitt',
  'Fowler, H. W': 'Henry Watson Fowler, Francis George Fowler',
  'Hawes, Greta': 'Greta Hawes and others',
  'Jebb, Richard Claverhouse': 'Richard Claverhouse Jebb',
  'Lamb, W': 'Walter Rangeley Maitland Lamb',
  'Lamb. W': 'Walter Rangeley Maitland Lamb',
  'translated by W.R.M. Lamb': 'Walter Rangeley Maitland Lamb',
  'McDevitte, William Alexander and Bohn': 'William Alexander McDevitte, William S. Bohn',
  'Michael Heseltine': 'Michael Heseltine',
  'Rhoades': 'James Rhoades',
  'Rolfe, John C': 'John Carew Rolfe',
  'Smart, A. M.': 'Christopher Smart',
  'Vince, C. A': 'Charles Anthony Vince, James Herbert Vince',
  'Vince, J. H': 'James Herbert Vince',
  'World English Bible': 'Michael Paul Johnson and others',
  'translation by Kirsopp Lake': 'Kirsopp Lake',
};

/// Other spellings of a name.
const _persons = {
  'Alexander M. D. Thomson': 'Alexander Thomson',
  'Canon Roberts': 'William Masfen Roberts',
  'unknown': unknownTranslator,
  'W. C. Helmbold': 'William Clark Helmbold',
  'A. S. L. Farquharson': 'Arthur Spenser Loat Farquharson',
  'A. T. Murray': 'Augustus Taber Murray',
  'Berthaumier': 'Louis Berthaumier',
  'C. A. Vince': 'Charles Anthony Vince',
  'C. D. Yonge': 'Charles Duke Yonge',
  'E. S. Forster': 'Edward Seymour Forster',
  'F. Fetherstone': 'F. Fetherston',
  'F. G. Kenyon': 'Frederic George Kenyon',
  'Frederic G. Kenyon': 'Frederic George Kenyon',
  'H. N. Fowler': 'Harold North Fowler',
  'H. F. Stewart': 'Hugh Fraser Stewart',
  'E. K. Rand': 'Edward Kennard Rand',
  'H. R. James': 'Henry Rosher James',
  'H. J. Lawlor': 'Hugh Jackson Lawlor',
  'Hugo Sanctelliensis': 'Hugo of Santalla',
  'Ibn Tibon': 'Samuel ibn Tibbon',
  'Iohannis Toletanus': 'John of Toledo',
  'Issac Chauncy': 'Isaac Chauncy',
  'J. H. Vince': 'James Herbert Vince',
  'J. H. Freese': 'John Henry Freese',
  'J. O. Burtt': 'John Ormiston Burtt',
  'J. S. Watson': 'John Selby Watson',
  'J.-B. M. Roze': 'Jean-Baptiste Marie Roze',
  'John Philips': 'John Phillips',
  'John C. Rolfe': 'John Carew Rolfe',
  'Juan Gonzalves de Burgos': 'Juan Gonzálvez de Burgos',
  'M. H. Morgan': 'Morris Hicky Morgan',
  'Morgan Matthew': 'Matthew Morgan',
  'O. F. Owen': 'Octavius Freire Owen',
  'P. Thomas Villanova': 'Thomas Villanova Gerster',
  'R. D. Hicks': 'Robert Drew Hicks',
  'R. G. Bury': 'Robert Gregg Bury',
  'R. H. M. Elwes': 'Robert Harvey Monro Elwes',
  'S. H. Butcher': 'Samuel Henry Butcher',
  'St. G. Stock': 'St. George Stock',
  'W. H. Fyfe': 'William Hamilton Fyfe',
  'W. H. Hutchings': 'William Henry Hutchings',
  'W. H. S. Jones': 'William Henry Samuel Jones',
  'W. R. M. Lamb': 'Walter Rangeley Maitland Lamb',
  'William C. Helmbold': 'William Clark Helmbold',
  'William A. McDevitte': 'William Alexander McDevitte',
  'J. M. D. Meiklejohn': 'John Miller Dow Meiklejohn',
};

/// Of whole series, by the beginning of their ids.
const _byPrefix = {
  // Ausonius and Boethius in the Loeb Classical Library, without the word “translator”.
  'stoa0045.stoa': 'Hugh G. Evelyn-White',
  'tlg2959.': 'Gottlieb Nathanael Bonwetsch',
  'stoa0058.stoa': 'Hugh Fraser Stewart, Edward Kennard Rand',
  'philosophy-translations.schleiermacher-': 'Friedrich Schleiermacher',
};

/// What the catalogues do not say, or not so that a program finds it.
const _byId = {
  'mtp-sanskrit-b.asvaghosa.buddhacarita-cowell': 'Edward Byles Cowell',
  'tlg0016.tlg001.macaulay-eng1': 'George Campbell Macaulay',
  // Bibles
  'asv': 'Philip Schaff and others',
  'bbe': 'Samuel Henry Hooke',
  'brenton': 'Lancelot Charles Lee Brenton',
  'cornilescu': 'Dumitru Cornilescu',
  'cuvs': 'Calvin Mateer, Chauncey Goodrich and others',
  'cuvt': 'Calvin Mateer, Chauncey Goodrich and others',
  'darby': 'John Nelson Darby',
  'douay': 'Gregory Martin, Richard Challoner',
  'elberfelder': 'Julius Anton von Poseck, Carl Brockhaus, John Nelson Darby',
  'fbv': 'Jonathan Gallagher',
  'geneva1599': 'William Whittingham and others',
  'haw1868': 'Hiram Bingham and others',
  'jps1917': 'Max Margolis and others',
  'kjv': 'Lancelot Andrewes and others',
  'kralicka': 'Jan Blahoslav and others',
  'kautzsch': 'Emil Kautzsch, Carl Weizsäcker',
  'kulish': 'Panteleimon Kulish, Ivan Puluj',
  'leeser': 'Isaac Leeser',
  'londona': 'Ludwik Lejzer Zamenhof and others',
  'luther': 'Martin Luther',
  'onkelos': 'John Wesley Etheridge',
  'reina-valera': 'Casiodoro de Reina, Cipriano de Valera',
  'riveduta': 'Giovanni Luzzi and others',
  'rv': 'Charles John Ellicott and others',
  'segond': 'Louis Segond',
  'srp1868': 'Đuro Daničić, Vuk Karadžić',
  'targums.jerusalem': unknownTranslator,
  'targums.jonathan': 'Jonathan ben Uzziel$attributedTranslator',
  'targums.onkelos': 'Onkelos$attributedTranslator',
  'targums.writings': unknownTranslator,
  'tcent': 'Robert Adam Boyd',
  'tyndale1534': 'William Tyndale',
  'vandyck': 'Eli Smith, Cornelius Van Dyck',
  'vulgata': 'Jerome and others',
  'web': 'Michael Paul Johnson and others',
  'webster': 'Noah Webster',
  'wmb': 'Michael Paul Johnson and others',
  'wycliffe': 'John Wycliffe and others',
  'ylt': 'Robert Young',
  // The Quran
  'quran-de-rwwad': 'Rowwad Translation Center',
  'quran-de-aburida': 'Abu Rida',
  'quran-en-palmer': 'E. H. Palmer',
  'quran-en-sale': 'George Sale',
  'quran-en-yusuf-ali': 'Abdullah Yusuf Ali',
  'quran-ru-sablukov': 'Gordy Semyonovich Sablukov',
  'quran-ru-krachkovsky': 'Ignaty Yulianovich Krachkovsky',
  'quran-ur-kanzuliman': 'Ahmed Raza Khan',
  'quran-ur-mahmudulhasan': 'Mahmud ul Hasan',
  'quran-nl-keyzer': 'Salomo Keyzer',
  'quran-fr-hameedullah': 'Muhammad Hamidullah',
  'bubenheim': 'Frank Bubenheim, Nadeem Elyas',
  'pickthall': 'Marmaduke Pickthall',
  'rodwell': 'John Medows Rodwell',
  // Others
  'bonaventure.de-lebensbaum-1888': unknownTranslator,
  'latin-library.ficino': 'Marsilio Ficino',
  'ocp.andronicus-asaph-mingana-en': 'Alphonse Mingana',
  'ocp.lament-seila-james-en': 'Montague Rhodes James',
  'ocp.prayer-manasseh-ryle': 'Herbert Edward Ryle',
  'ocp.repentance-adam-issaverdens': 'Jacques Issaverdens',
  'ocp.testament-hezekiah-charles': 'Robert Henry Charles',
  'ocp.treatise-shem-mingana-en': 'Alphonse Mingana',
  'phi0472.phi001.perseus-eng4': 'Leonard Charles Smithers',
  'phi0550.phi001.perseus-eng1': 'William Ellery Leonard',
  'phi0845.phi002.perseus-eng1': 'Harrison Boyd Ash, Edward Seymour Forster, Edward H. Heffner',
  'phi1212.phi002.perseus-eng1': 'William Adlington, Stephen Gaselee',
  'sefaria-vocalized.duties-of-the-heart': 'Judah ibn Tibbon',
  'stoa0023.stoa001.perseus-eng3': 'Charles Duke Yonge',
  'stoa0054.stoa006.perseus-eng1': 'John Edward King',
  'tlg2001.tlg043.1st1k-lat1': 'Moses Alatino',
  'tlg2001.tlg044.1st1k-lat1': 'Moses Finzi',
  'tlg2034.tlg006.opp-lat1': 'Boethius',
  'tlg2703.tlg001.1st1k-lat1': 'Pierre Poussines',
  'tlg4024.tlg001.1st1k-lat1': 'Bonaventura Vulcanius',
  'stoa0146d.stoa001.1st1k-lat1': unknownTranslator,
  'tlg0317.tlg001.1st1k-eng1': 'Montague Rhodes James',
  'tlg2038.tlg001.1st1k-eng1': 'Montague Rhodes James',
  'tlg2948.tlg001.1st1k-eng1': 'Montague Rhodes James',
  'tlg0012.tlg001.perseus-eng4': 'Samuel Butler',
  'tlg0012.tlg002.perseus-eng4': 'Samuel Butler',
  'tlg0557.tlg001.perseus-eng4': 'Thomas Wentworth Higginson',
  'tlg0557.tlg002.perseus-eng4': 'Thomas Wentworth Higginson',
  'tlg0557.tlg003a.perseus-eng4': 'Thomas Wentworth Higginson',
  'tlg1216.tlg001.perseus-eng1': 'Kirsopp Lake',
  'tlg1271.tlg001.perseus-eng1': 'Kirsopp Lake',
  'tlg1271.tlg002.perseus-eng1': 'Kirsopp Lake',
  'tlg1419.tlg001.perseus-eng1': 'Kirsopp Lake',
  'tlg1484.tlg001.perseus-eng1': 'Kirsopp Lake',
  'transmission-kuzari-ar': 'Nabih Bashir',
  'transmission-tafsir-rasag': 'Saadia Gaon',
  'vetera-novis.liber-de-causis': 'Gerard of Cremona$attributedTranslator',
  'vetera-novis.the-celestial-hierarchy.la': 'Balthasar Cordier',
  'vetera-novis.mystical-theology.la': 'Balthasar Cordier',
  'vetera-novis.on-the-divine-names.la': 'Balthasar Cordier',
};
