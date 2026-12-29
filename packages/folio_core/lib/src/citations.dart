import 'fold.dart';
import 'misreadings.dart';
import 'numbering.dart';
import 'pack.dart';
import 'refs.dart';

part 'hebrew_citations.dart';

/// Broad category of an inline citation, matching the colour groups of
/// scholarly citation graphs (Scripture, classical/patristic, scholastic).
enum CitationKind { scripture, classical, scholastic }

/// An explicit reference parsed from running prose, before checking whether a
/// target pack in the library holds it.
class InlineCitation {
  const InlineCitation({
    required this.start,
    required this.end,
    required this.display,
    required this.kind,
    required this.targetRef,
    this.targetEndRef,
    this.bookCode,
    this.authorHint,
    this.workHint,
  });

  /// Character span inside the passage text.
  final int start, end;

  /// Exact text as printed in the source; display never changes.
  final String display;
  final CitationKind kind;

  /// Canonical target reference (e.g. `ROM.5.12`, `1.14.13`, `4.2`).
  final String targetRef;

  /// End of a verse or section range, if the citation names one.
  final String? targetEndRef;

  /// USFM book code for [CitationKind.scripture], or null.
  final String? bookCode;

  /// Normalised author key for non-biblical citations (e.g. `thomas`, `aristotle`).
  final String? authorHint;

  /// Normalised work key for non-biblical citations (e.g. `summa-theologiae`).
  final String? workHint;
}

/// An [InlineCitation] verified against an actual target pack and passage in
/// the user's library.
class ResolvedCitation {
  const ResolvedCitation({
    required this.citation,
    required this.sourcePassage,
    required this.sourceRef,
    required this.targetPackId,
    required this.targetRef,
    required this.targetPassages,
  });

  final InlineCitation citation;
  final int sourcePassage;
  final String sourceRef;
  final String targetPackId;
  final String targetRef;
  final List<int> targetPassages;
}

/// One directed link in a library's citation graph ("who cites whom").
class CitationEdge {
  const CitationEdge({
    required this.fromPack,
    required this.fromRef,
    required this.toPack,
    required this.toRef,
    required this.display,
    required this.kind,
  });

  CitationEdge.of(ResolvedCitation r, PackInfo source)
    : this(
        fromPack: source.id,
        fromRef: r.sourceRef,
        toPack: r.targetPackId,
        toRef: r.targetRef,
        display: r.citation.display,
        kind: r.citation.kind,
      );

  final String fromPack, fromRef, toPack, toRef, display;
  final CitationKind kind;
}

/// Extra Latin/Vulgate book abbreviations not in `refs.dart`'s `_books`.
const _latinBooks = {
  'ioan': 'JHN',
  'ioann': 'JHN',
  'matth': 'MAT',
  'marc': 'MRK',
  'luc': 'LUK',
  'eccli': 'SIR',
  'paral': '1CH',
  '1paral': '1CH',
  '2paral': '2CH',
  '1mach': '1MA',
  '2mach': '2MA',
  '1ioan': '1JN',
  '2ioan': '2JN',
  '3ioan': '3JN',
  '1ioann': '1JN',
  '2ioann': '2JN',
  '3ioann': '3JN',
  '1petr': '1PE',
  '2petr': '2PE',
  '1thess': '1TH',
  '2thess': '2TH',
  '1tim': '1TI',
  '2tim': '2TI',
  '1cor': '1CO',
  '2cor': '2CO',
  '1reg': '1SA',
  '2reg': '2SA',
  '3reg': '1KI',
  '4reg': '2KI',
  '1sam': '1SA',
  '2sam': '2SA',
  'esdr': 'EZR',
  '1esdr': 'EZR',
  '2esdr': 'NEH',
  '3esdr': '1ES',
  'cantic': 'SNG',
  'psalm': 'PSA',
  'deuteron': 'DEU',
  'exod': 'EXO',
  'genes': 'GEN',
  'apocal': 'REV',
  'iacob': 'JAS',
  'iudae': 'JUD',
  'philipp': 'PHP',
  'philem': 'PHM',
  'ephes': 'EPH',
  'galat': 'GAL',
  'coloss': 'COL',
  'roman': 'ROM',
  '1corinth': '1CO',
  '2corinth': '2CO',
  '1thessal': '1TH',
  '2thessal': '2TH',
  '1timoth': '1TI',
  '2timoth': '2TI',
  'actor': 'ACT',
  'isai': 'ISA',
  'isaiae': 'ISA',
  'ierem': 'JER',
  'jerem': 'JER',
  'thren': 'LAM',
  'ezech': 'EZK',
  'osee': 'HOS',
  'habac': 'HAB',
  'abac': 'HAB',
  'sophon': 'ZEP',
  'aggae': 'HAG',
  'zachar': 'ZEC',
  'malach': 'MAL',
  'levit': 'LEV',
  'iosue': 'JOS',
  'iudic': 'JDG',
  'judic': 'JDG',
  '1regum': '1SA',
  '2regum': '2SA',
  '3regum': '1KI',
  '4regum': '2KI',
  '1paralip': '1CH',
  '2paralip': '2CH',
  '1machab': '1MA',
  '2machab': '2MA',
  'psal': 'PSA',
  'proverb': 'PRO',
  'eccles': 'ECC',
  'sapient': 'WIS',
};

/// Short names that collide with common Latin/English/German words (`Is`, `Am`,
/// `Ex`, `Si`, `Est`, `In`, etc.) and therefore require a trailing period `.`
/// before the chapter number.
const _needsPeriod = {
  'is',
  'es',
  'am',
  'so',
  'na',
  'si',
  'hi',
  'ex',
  'est',
  'os',
  'ac',
  'ga',
  'mi',
  'ru',
  'ba',
  'da',
  'to',
  'ph',
  'jo',
  'io',
};

/// Those of them that hardly are the word they look like if a number follows as
/// in `Ex 3,14`, without a space after the comma.
const _clearIfCompact = {'ex', 'is', 'ac', 'os', 'ga', 'mi', 'ru', 'ph', 'jo'};

/// What makes `Mal 3,5` a number: `10 Mal 3,5 Millionen`.
final _measure = RegExp(
  r'\s*(?:%|€|\$|£|Prozent|Million|Milliard|Uhr|Euro|Meter|(?:[km]?m|kg)(?!\p{L}))',
  unicode: true,
);

final _romanToDigit = {'i': '1', 'ii': '2', 'iii': '3', 'iv': '4', 'v': '5'};

int? _parseNumber(String raw) {
  final trimmed = raw.trim();
  if (int.tryParse(trimmed) case final n?) return n > 0 ? n : null;
  return _parseRoman(trimmed);
}

int? _parseRoman(String s) {
  if (s.isEmpty) return null;
  var total = 0, prev = 0;
  for (var i = s.length - 1; i >= 0; i--) {
    final v = switch (s.codeUnitAt(i) | 0x20) {
      0x69 => 1,
      0x76 => 5,
      0x78 => 10,
      0x6C => 50,
      0x63 => 100,
      0x64 => 500,
      0x6D => 1000,
      _ => 0,
    };
    if (v == 0) return null;
    total += v < prev ? -v : v;
    prev = v;
  }
  return total > 0 && total <= 200 ? total : null;
}

final _prefixJunk = RegExp(r'[\s.]');
final _whitespace = RegExp(r'\s+');
final _nonAlphaNum = RegExp(r'[^\p{L}\p{N}]+', unicode: true);
final _migneColumn = RegExp(r'\d+(?=[A-D]?$)');
final _bekkerPage = RegExp(r'^\d+[ab](?=\d)');

String? _resolveBook(String prefix, String name, {required bool hasDot, required bool compact}) {
  final cleanName = name.replaceAll('.', '').toLowerCase();
  final cleanPrefix = prefix.isEmpty ? '' : prefix.replaceAll(_prefixJunk, '').toLowerCase();
  if (cleanPrefix.isEmpty &&
      !hasDot &&
      _needsPeriod.contains(cleanName) &&
      !(compact && _clearIfCompact.contains(cleanName))) {
    return null;
  }
  final digit = _romanToDigit[cleanPrefix] ?? cleanPrefix;
  final key = '$digit$cleanName';
  return _latinBooks[key] ?? bookCode(key);
}

// Scripture: e.g. `Rom. 5, 12`, `I Cor. 13, 4`, `Mk 1,1`, `Gen. I, 1`, `Joh 1:1`, `Matth. xvi. 18`.
final _scriptureRe = RegExp(
  r'(?<![\p{L}\p{M}\d])'
  r'(?:([1-5]|I{1,3}|IV)\s*\.?\s*)?'
  r'(Song of Songs|Song of Solomon|Cantique des cantiques|'
  r'[A-ZÄÖÜÉÈ]\p{M}?[\p{L}\p{M}]{1,15})(?:(\.)\s*|\s+)'
  r'(?:(?:cap|c)\.\s*)?'
  r'(\d{1,3}|[IVXLCDM]{1,9}|[ivxlcdm]{1,9})(?![\p{L}\d])\s*'
  r'([,:.])(\s*)(?:v(?:ers?)?\.\s*)?(\d{1,3})(?!\d)',
  unicode: true,
);

/// What can follow a verse: `-7`, `–2,4` for another chapter, `f.`, `ff.`, `sqq.`
final _rangeRe = RegExp(
  r'\s*[-–—]\s*(\d{1,3})(?!\d)(?:([,:.])\s*(\d{1,3})(?!\d))?|\s?(f|sq|s)(q|f|s)?(?!\p{L})\.?',
  unicode: true,
);

// Summa Theologiae: `ST I q. 14 a. 13`, `I-II q. 90 a. 4`, `1. p. q. 14. a. 13`, `IIa-IIae q. 23 a. 1`,
// `1a2ae q. 90 a. 4`, `1. 2. q. 90. a. 4`.
final _summaRe = RegExp(
  r'(?<![\p{L}\p{M}\d])'
  r'((?:S\.?\s*Th(?:eol)?\.?|ST|Summa(?:\s+theol(?:ogi(?:ae|ca)|\.)?)?)\s*,?\s*)?'
  r'(?:(II?|[12])\s*(?:a\s*[-–—]?|\.?\s*[-–—]|\.(?=\s*2))\s*(?:II|2)\s*(?:ae?|æ)?\.?|'
  r'(I{1,3}|[1-3])(?:\s*\.?\s*(p)(?:ars)?\.?|(a))?|(Suppl(?:ementum|\.)?))\s*,?\s*'
  r'q(?:u(?:aest(?:io)?)?)?\.?\s*(\d{1,3})\.?\s*,?\s*'
  r'a(?:rt)?\.?\s*(\d{1,3})(?!\d)',
  caseSensitive: false,
  unicode: true,
);

// Summa Contra Gentiles: `SCG I c. 13`, `Contra Gent. III, 48`, `CG II, c. 25`.
final _scgRe = RegExp(
  r'(?<![\p{L}\p{M}\d])'
  r'(?:S\.?[Cc]\.?G\.?|C\.?G\.?|(?:Summa\s+)?[Cc]ontra\s+[Gg]ent(?:iles|\.)?)\s*,?\s*'
  r'(?:lib\.?\s*)?([1-4]|I{1,3}|IV)(?![\p{L}\d])\s*[,.:]?\s*'
  r'(?:c(?:ap)?\.?\s*)?(\d{1,3})(?![\p{L}\d])',
  unicode: true,
);

// Others whose works also have questions and articles, right before an unprefixed `1. p. q. ...`.
final _notThomasGuard = RegExp(
  r'(?:Caietan\w*|Cajetan\w*|B[aá][nñ]ez|Soto|Su[aá]rez|Scot\w*|Bonaventur\w*|Billuart|'
  r'Salmanticens\w*|Capreol\w*|Ferrariens\w*|Sylvestr\w*|Phil\.\s*nat|V[aá][sz]quez|Molina|'
  r'Gonet|Durand\w*|Halens\w*|Albert\w*|Quodl\w*|Quaest\w*|Verit\w*|De\s+pot\w*|De\s+malo|'
  r'Disp\w*|Dist\w*|Sent\w*|In\s+\d)\.?\s*,?\s*$',
  caseSensitive: false,
  unicode: true,
);

final _notAristotleGuard = RegExp(
  r'(?:Commentator\w*|Averro\w*|Simplici\w*|Alexand\w*|Themisti\w*|Philopon\w*|'
  r'Thomas|Thom\.|Albert\w*|Cajetan\w*|Caietan\w*)\s*,?\s*(?:in\s+)?$',
  caseSensitive: false,
  unicode: true,
);

typedef _ClassicalPattern = ({
  RegExp pattern,
  String author,
  String work,
  RegExp? guard,
  bool hasPage,
  bool hasSecond,
});

const _aristotle = r'(?:Arist(?:ot(?:eles|elis|le|\.)?)?|Philosoph(?:us)?)';
const _augustine = r'Aug(?:ust(?:in(?:us|e)?)?)?';
const _boethius = r'Boeth(?:ius)?';

/// A page of Bekker, with or without the book and chapter before it.
const _page =
    r'(?:(?:lib(?:er|ro)?\.?\s*)?(?:\d{1,2}|[IVX]{1,6})(?![\p{L}\d])\s*[,.:]?\s*'
    r'(?:(?:c(?:ap)?\.?\s*)?\d{1,3}(?![\p{L}\d])\s*[,.:]?\s*)?)?'
    r'(?<page>\d{1,4}[ab])(?<line>\d{1,2})?(?![\p{L}\d])|';

/// The pattern of a work: its author, its title and the place, `IV, 2`, `4.2`,
/// `lib. IV, c. 2`. With [pages], also `1003a21`, a page of the edition that
/// everyone cites. [parts] is what can stand before the second number; null if
/// the work has only one.
_ClassicalPattern _classical(
  String author,
  String work,
  String name,
  String title, {
  String? parts = r'c(?:ap)?',
  bool pages = false,
  RegExp? guard,
}) => (
  pattern: RegExp(
    '(?<![\\p{L}\\p{M}\\d])$name\\.?\\s*,?\\s*(?:in\\s+)?$title\\.?\\s*,?\\s*(?:'
    '${pages ? _page : ''}'
    '${parts == null ? r'(?:c(?:ap)?\.?\s*)?' : r'(?:lib(?:er|ro)?\.?\s*)?'}'
    '(?<first>\\d{1,2}|[IVX]{1,6})(?![\\p{L}\\d])'
    '${parts == null ? '' : '\\s*[,.:]?\\s*(?:(?:$parts|§)\\.?\\s*)?(?<second>\\d{1,3})(?![\\p{L}\\d])'})',
    caseSensitive: false,
    unicode: true,
  ),
  author: author,
  work: work,
  guard: guard,
  hasPage: pages,
  hasSecond: parts != null,
);

_ClassicalPattern _ofAristotle(String work, String title) =>
    _classical('aristotle', work, _aristotle, title, pages: true, guard: _notAristotleGuard);

/// The dialogues of Plato, as Latin, English and shortened titles name them.
final _dialogues = {
  for (final MapEntry(key: work, value: names) in const {
    'alcibiades-1': 'alcibiades i|alcibiades 1|alc i|alc 1',
    'alcibiades-2': 'alcibiades ii|alcibiades 2|alc ii|alc 2',
    'apologia': 'apologia|apology|apol|ap',
    'charmides': 'charmides|charm|chrm',
    'cratylus': 'cratylus|crat|cra',
    'critias': 'critias|criti',
    'crito': 'crito|criton|crit',
    'euthydemus': 'euthydemus|euthyd|euthd',
    'euthyphro': 'euthyphro|euthyphron|euthyphr|euthphr',
    'gorgias': 'gorgias|gorg|grg',
    'hippias-maior': 'hippias maior|hippias major|greater hippias|hipp mai|hipp maj|hp ma',
    'hippias-minor': 'hippias minor|lesser hippias|hipp min|hp mi',
    'ion': 'ion',
    'laches': 'laches|lach|la',
    'leges': 'leges|de legibus|laws|leg|lg',
    'lysis': 'lysis|lys|ly',
    'menexenus': 'menexenus|menex|mx',
    'meno': 'meno|menon|men',
    'parmenides': 'parmenides|parm|prm',
    'phaedo': 'phaedo|phaedon|phaed|phd',
    'phaedrus': 'phaedrus|phaedr|phdr',
    'philebus': 'philebus|phileb|phil|phlb',
    'politicus': 'politicus|statesman|polit|plt',
    'protagoras': 'protagoras|protag|prot|prt',
    'respublica': 'respublica|republic|de republica|de rep|resp|rep|r',
    'sophista': 'sophista|sophistes|sophist|soph|sph',
    'symposium': 'symposium|convivium|symp|conv|smp',
    'theaetetus': 'theaetetus|theaet|tht',
    'timaeus': 'timaeus|tim|ti',
  }.entries)
    for (final name in names.split('|')) name: work,
};

final _bookAfter = RegExp(r' (?:[ivx]+|\d)$');

/// Plato is cited by the pages of Stephanus: `Rep. V, 473d`, `Tim. 27d-28a`.
final _platoRe = RegExp(
  r'(?<![\p{L}\p{M}\d])Plat(?:o(?:n(?:is)?)?)?(?:\.\s*|\s*,\s*|\s+)'
  r'(\p{L}+\.?(?:\s+(?:[12](?!\d)|\p{L}+))?)\.?\s*,?\s*'
  r'(?:(?:\d{1,2}|[IVX]{1,4})\s*[,.:]\s*)?(\d{1,3}[a-e])(?:\s*[-–]\s*(?:\d{1,3})?[a-e]|[a-e]|\d{1,2})?(?![\p{L}\d])',
  caseSensitive: false,
  unicode: true,
);

/// The Patrologiae of Migne are cited by volume and column: `PG 3, 585 B`, `PL XXXII, 661`,
/// `P.G., t. 87/3, col. 2852-2856`. The columns go on through the parts of a volume.
final _migneRe = RegExp(
  r'(?<![\p{L}\p{M}\d])M?P\.?\s?([GL])\.?\s*,?\s*(?:(?:tom|vol|[Bb]d|t)\.\s*)?'
  r'(\d{1,3}|[IVXLC]{1,9})(?:\s?[./]\s?[1-3](?=\s*[,:]|\s+col)|[¹²³])?'
  r'(?:\s*[,.:]\s*(?:(?:col{1,2}|cc?|Sp)\.\s*)?|\s+col{1,2}\.\s*)'
  r'(\d{1,4})(?!\d)(?:\s?(?<letter>[A-D])(?!\p{L}))?(?:\s?[-–]\s?(?:(\d{1,4})(?!\d)(?:\s?[A-D](?!\p{L}))?|[A-D](?!\p{L}))|\s?(?:sqq?|ff?|ss?)(?!\p{L})\.?)?(?![\p{L}\d])',
  unicode: true,
);

typedef _ClassicalGroup = ({RegExp trigger, List<_ClassicalPattern> patterns});

/// Classical and patristic patterns partitioned by author so mentioning one
/// author does not run the regexes of all the others.
final List<_ClassicalGroup> _classicalGroups = [
  (
    trigger: RegExp('Arist|Philosoph', caseSensitive: false),
    patterns: [
      _ofAristotle('metaphysica', r'Metaph(?:ysic(?:a|s|orum))?'),
      _ofAristotle(
        'ethica-nicomachea',
        r'(?:Eth(?:ica)?\.?\s*Nic(?:omachea)?|Nic(?:omachean)?\.?\s*Eth(?:ics)?|EN|NE)',
      ),
      _ofAristotle('de-anima', r'(?:De\s+An(?:ima)?|On\s+the\s+Soul)'),
      _ofAristotle('physica', r'Phys(?:ic(?:a|s|orum))?'),
      _ofAristotle('politica', r'Pol(?:itic(?:a|s|orum))?'),
      _ofAristotle('categoriae', r'Cat(?:egor(?:iae|ia|y|ies))?'),
      _ofAristotle(
        'de-interpretatione',
        r'(?:De\s+Interp(?:retatione)?|On\s+Interpretation|Peri\s+Hermeneias)',
      ),
      _ofAristotle(
        'analytica-priora',
        r'(?:Prior\s+Anal(?:ytics)?|Anal(?:ytica)?\.?\s*Prior(?:a|ora)?|Erste\s+Analytik)',
      ),
      _ofAristotle(
        'analytica-posteriora',
        r'(?:Posterior\s+Anal(?:ytics)?|Anal(?:ytica)?\.?\s*Posterior(?:a|ora)?|Zweite\s+Analytik)',
      ),
      _ofAristotle('topica', r'Top(?:ic(?:s|a)?|ik)?'),
      _ofAristotle(
        'de-sophisticis-elenchis',
        r'(?:Soph(?:istical)?\.?\s*(?:Refutations?|Elenchi?)|'
            r'De\s+Soph(?:isticis)?\.?\s*Elenchis?|Sophistische\s+Widerlegungen?)',
      ),
      _ofAristotle('ethica-eudemia', r'(?:Eudemian\s+Ethics?|Ethica\s+Eudemia)'),
      _ofAristotle('magna-moralia', r'(?:Magna\s+Moralia|Great\s+Ethics)'),
      _ofAristotle('oeconomica', r'(?:Oecon(?:omica)?|Economics?)'),
      _ofAristotle('de-caelo', r'(?:De\s+Caelo|On\s+the\s+Heavens?)'),
      _ofAristotle(
        'de-generatione-et-corruptione',
        r'(?:De\s+Gener(?:atione)?(?:\s+et\s+Corruptione)?|On\s+Generation\s+and\s+Corruption)',
      ),
      _ofAristotle('meteorologica', r'(?:Meteorolog(?:ica|y)?)'),
      _ofAristotle(
        'historia-animalium',
        r'(?:Hist(?:oria)?\.?\s*Animal(?:ium)?|History\s+of\s+Animals?)',
      ),
      _ofAristotle(
        'de-partibus-animalium',
        r'(?:De\s+Part(?:ibus)?\.?\s*Animal(?:ium)?|Parts\s+of\s+Animals?)',
      ),
      _ofAristotle(
        'de-generatione-animalium',
        r'(?:De\s+Gener(?:atione)?\.?\s*Animal(?:ium)?|Generation\s+of\s+Animals?)',
      ),
      _ofAristotle('rhetorica', r'(?:Rhet(?:oric(?:a|s)?|orik)?)'),
      _ofAristotle('poetica', r'(?:Poet(?:ic(?:a|s)?|ik)?)'),
      _ofAristotle('de-mundo', r'(?:De\s+Mundo|On\s+the\s+Universe)'),
      _ofAristotle('mechanica', r'(?:Mechan(?:ica|ics)?)'),
      _ofAristotle('problemata', r'(?:Problem(?:ata|s)?)'),
      _ofAristotle('de-colore', r'(?:De\s+Color(?:ibus)?|On\s+Colours?)'),
      _ofAristotle('physiognomonica', r'(?:Physiognomon(?:ica|y)?)'),
      _ofAristotle('de-plantis', r'(?:De\s+Plant(?:is)?|On\s+Plants?)'),
      _ofAristotle(
        'de-lineis-insecabilibus',
        r'(?:De\s+Lineis\s+Insecabilibus|On\s+Indivisible\s+Lines?)',
      ),
      _ofAristotle('de-spiritu', r'(?:De\s+Spiritu|On\s+Breath)'),
      _ofAristotle('de-mirabilibus-auscultationibus', r'(?:De\s+Mirabilibus|Mirabilia)'),
    ],
  ),
  (
    trigger: RegExp('Aug', caseSensitive: false),
    patterns: [
      _classical('augustine', 'de-trinitate', _augustine, r'De\s+Trin(?:itate)?'),
      _classical(
        'augustine',
        'de-civitate-dei',
        _augustine,
        r'(?:De\s+Civ(?:itate)?\.?\s*Dei|City\s+of\s+God)',
      ),
      _classical('augustine', 'confessiones', _augustine, r'Conf(?:ess(?:ion(?:es|um|s)?)?)?'),
    ],
  ),
  (
    trigger: RegExp('Boeth', caseSensitive: false),
    patterns: [
      _classical(
        'boethius',
        'consolatio-philosophiae',
        _boethius,
        r'(?:De\s+)?Cons(?:ol(?:atione|atio)?)?\.?\s*Phil(?:osophiae)?',
        parts: r'prosa|pros|pr|p|metrum|metr|m',
      ),
      _classical('boethius', 'de-trinitate', _boethius, r'De\s+Trin(?:itate)?', parts: null),
    ],
  ),
  (
    trigger: RegExp('Anselm', caseSensitive: false),
    patterns: [
      _classical('anselm', 'proslogion', r'Anselm(?:us)?', r'Prosl(?:ogion)?', parts: null),
    ],
  ),
  (
    trigger: RegExp('Dion', caseSensitive: false),
    patterns: [
      _classical(
        'dionysius',
        'de-divinis-nominibus',
        r'(?:Ps\.?-?\s*)?Dion(?:ys(?:ius)?)?',
        r'De\s+Div(?:inis)?\.?\s*Nom(?:inibus)?',
      ),
    ],
  ),
];

/// Titles that several have used, such as De Trinitate, count only with the author.
final List<_ClassicalPattern> _classicalPatterns = [
  for (final g in _classicalGroups) ...g.patterns,
];

/// Tells quickly that none of [_classicalPatterns] can match.
final _anyAuthor = RegExp('Arist|Philosoph|Aug|Boeth|Anselm|Dion', caseSensitive: false);

bool _hasAsciiDigit(String text) {
  for (var i = 0; i < text.length; i++) {
    final c = text.codeUnitAt(i);
    if (c >= 0x30 && c <= 0x39) return true;
  }
  return false;
}

/// Every match of [_summaRe] has `q`/`Q` followed later by `a`/`A`.
bool _mayMatchSumma(String text) {
  var qAt = -1;
  for (var i = 0; i < text.length; i++) {
    final c = text.codeUnitAt(i);
    if (c == 0x71 || c == 0x51) {
      qAt = i;
      break;
    }
  }
  if (qAt < 0) return false;
  for (var i = qAt + 1; i < text.length; i++) {
    final c = text.codeUnitAt(i);
    if (c == 0x61 || c == 0x41) return true;
  }
  return false;
}

/// Every match of [_scgRe] has `C`/`c` followed by `G`, `.G`, or `ontra`.
bool _mayMatchScg(String text) {
  final len = text.length;
  for (var i = 0; i + 1 < len; i++) {
    final c = text.codeUnitAt(i);
    if (c != 0x43 && c != 0x63) continue;
    final next = text.codeUnitAt(i + 1);
    if (next == 0x47) return true;
    if (next == 0x2E && i + 2 < len && text.codeUnitAt(i + 2) == 0x47) return true;
    if (next == 0x6F &&
        i + 5 < len &&
        text.codeUnitAt(i + 2) == 0x6E &&
        text.codeUnitAt(i + 3) == 0x74 &&
        text.codeUnitAt(i + 4) == 0x72 &&
        text.codeUnitAt(i + 5) == 0x61) {
      return true;
    }
  }
  return false;
}

/// Every match of [_platoRe] contains case-insensitive `plat`.
bool _mayMatchPlato(String text) {
  final end = text.length - 3;
  for (var i = 0; i < end; i++) {
    if ((text.codeUnitAt(i) | 0x20) == 0x70 &&
        (text.codeUnitAt(i + 1) | 0x20) == 0x6C &&
        (text.codeUnitAt(i + 2) | 0x20) == 0x61 &&
        (text.codeUnitAt(i + 3) | 0x20) == 0x74) {
      return true;
    }
  }
  return false;
}

/// Every match of [_migneRe] has `P` followed within 1..3 code units by `G` or `L`.
bool _mayMatchMigne(String text) {
  final len = text.length;
  for (var i = 0; i + 1 < len; i++) {
    if (text.codeUnitAt(i) != 0x50) continue;
    final limit = i + 4 < len ? i + 4 : len;
    for (var j = i + 1; j < limit; j++) {
      final c = text.codeUnitAt(j);
      if (c == 0x47 || c == 0x4C) return true;
    }
  }
  return false;
}

/// Every match of [_scriptureRe] has a book-name starter `[A-ZÄÖÜÉÈ]`,
/// followed later by `,`, `:`, or `.`, followed later by an ASCII digit.
bool _mayMatchScripture(String text) {
  final len = text.length;
  var i = 0;
  for (; i < len; i++) {
    final c = text.codeUnitAt(i);
    if ((c >= 0x41 && c <= 0x5A) || c == 0xC4 || c == 0xD6 || c == 0xDC || c == 0xC9 || c == 0xC8) {
      break;
    }
  }
  if (i >= len) return false;
  for (i++; i < len; i++) {
    final c = text.codeUnitAt(i);
    if (c == 0x2C || c == 0x3A || c == 0x2E) break;
  }
  if (i >= len) return false;
  for (i++; i < len; i++) {
    final c = text.codeUnitAt(i);
    if (c >= 0x30 && c <= 0x39) return true;
  }
  return false;
}

/// Finds explicit biblical, scholastic, and classical/patristic citations in
/// [text], sorted by offset with non-overlapping spans.
List<InlineCitation> findCitations(String text) {
  final found = _hebrewCitations(text).toList();
  // Latin-script patterns require a digit. Hebrew references do not.
  if (!_hasAsciiDigit(text)) return found;

  // 1. Scholastic: Summa Theologiae.
  if (_mayMatchSumma(text)) {
    for (final m in _summaRe.allMatches(text)) {
      if (m[1] == null) {
        // A bare `2 q. 3 a. 1` can be anything.
        if (m[3] != null && int.tryParse(m[3]!) != null && m[4] == null && m[5] == null) continue;
        final before = text.substring(m.start > 48 ? m.start - 48 : 0, m.start);
        if (_notThomasGuard.hasMatch(before)) continue;
      }
      final part = m[6] != null
          ? 'suppl'
          : m[2] != null
          ? '${_parseNumber(m[2]!)}-2'
          : '${_parseNumber(m[3]!)}';
      found.add(
        InlineCitation(
          start: m.start,
          end: m.end,
          display: m[0]!,
          kind: CitationKind.scholastic,
          targetRef: '$part.${int.parse(m[7]!)}.${int.parse(m[8]!)}',
          authorHint: 'thomas',
          workHint: 'summa-theologiae',
        ),
      );
    }
  }

  // 2. Scholastic: Summa Contra Gentiles.
  if (_mayMatchScg(text)) {
    for (final m in _scgRe.allMatches(text)) {
      final book = _parseNumber(m[1]!);
      final chapter = int.tryParse(m[2]!);
      if (book == null || chapter == null) continue;
      found.add(
        InlineCitation(
          start: m.start,
          end: m.end,
          display: m[0]!,
          kind: CitationKind.scholastic,
          targetRef: '$book.$chapter',
          authorHint: 'thomas',
          workHint: 'summa-contra-gentiles',
        ),
      );
    }
  }

  // 3. Classical & Patristic.
  if (_anyAuthor.hasMatch(text)) {
    for (final group in _classicalGroups) {
      if (!group.trigger.hasMatch(text)) continue;
      for (final spec in group.patterns) {
        for (final m in spec.pattern.allMatches(text)) {
          if (spec.guard case final guard?) {
            final before = text.substring(m.start > 48 ? m.start - 48 : 0, m.start);
            if (guard.hasMatch(before)) continue;
          }
          final String ref;
          if (spec.hasPage && m.namedGroup('page') != null) {
            ref = '${m.namedGroup('page')!}${m.namedGroup('line') ?? ''}'.toLowerCase();
          } else {
            final first = _parseNumber(m.namedGroup('first')!);
            if (first == null) continue;
            final second = spec.hasSecond ? m.namedGroup('second') : null;
            ref = second == null ? '$first' : '$first.$second';
          }
          found.add(
            InlineCitation(
              start: m.start,
              end: m.end,
              display: m[0]!,
              kind: CitationKind.classical,
              targetRef: ref,
              authorHint: spec.author,
              workHint: spec.work,
            ),
          );
        }
      }
    }
  }

  if (_mayMatchPlato(text)) {
    for (final m in _platoRe.allMatches(text)) {
      final title = m[1]!.toLowerCase().replaceAll('.', '').replaceAll(_whitespace, ' ');
      // What follows can be the number of the book: `Rep. II 368a`.
      final work = _dialogues[title] ?? _dialogues[title.replaceFirst(_bookAfter, '')];
      if (work == null) continue;
      found.add(
        InlineCitation(
          start: m.start,
          end: m.end,
          display: m[0]!,
          kind: CitationKind.classical,
          targetRef: m[2]!.toLowerCase(),
          authorHint: 'plato',
          workHint: work,
        ),
      );
    }
  }

  // 4. Migne, by volume and column.
  if (_mayMatchMigne(text)) {
    for (final m in _migneRe.allMatches(text)) {
      final volume = _parseNumber(m[2]!);
      if (volume == null || volume > (m[1] == 'G' ? 161 : 221)) continue;
      final column = int.parse(m[3]!), last = int.tryParse(m[5] ?? '') ?? 0;
      final letter = m.namedGroup('letter') ?? '';
      // The works of Augustine have marks with the volume, as they can go over two.
      final greek = m[1] == 'G';
      found.add(
        InlineCitation(
          start: m.start,
          end: m.end,
          display: m[0]!,
          kind: CitationKind.classical,
          targetRef: greek ? '$column$letter' : '$volume.$column$letter',
          targetEndRef: greek && last > column ? '$last' : null,
          authorHint: 'migne',
          workHint: 'p${m[1]!.toLowerCase()}$volume',
        ),
      );
    }
  }

  // 5. Scripture.
  if (_mayMatchScripture(text)) {
    for (final m in _scriptureRe.allMatches(text)) {
      final name = m[2]!, hasDot = m[3] != null, compact = m[6]!.isEmpty;
      var start = m.start;
      var code = _resolveBook(m[1] ?? '', name, hasDot: hasDot, compact: compact);
      if (code == null && m[1] != null) {
        // The number belongs to a list or a sentence: `1. Rom. 5, 12`.
        code = _resolveBook('', name, hasDot: hasDot, compact: compact);
        start = text.indexOf(name, m.start + m[1]!.length);
      }
      if (code == null) continue;
      final written = m[4]!;
      if (!hasDot && written == written.toLowerCase() && int.tryParse(written) == null) continue;
      if (!hasDot && _measure.matchAsPrefix(text, m.end) != null) continue;
      final chapter = _parseNumber(written), verse = int.parse(m[7]!);
      if (chapter == null || verse == 0) continue;
      var end = m.end;
      String? last;
      if (_rangeRe.matchAsPrefix(text, m.end) case final range?) {
        final to = int.tryParse(range[1] ?? '');
        if (range[4] != null) {
          end = range.end;
          // How far `ff.` goes is left to the reader.
          if (range[5] == null) last = '$code.$chapter.${verse + 1}';
        } else if (range[2] == m[5] && to! > chapter && to <= chapter + 3) {
          end = range.end;
          last = '$code.$to.${int.parse(range[3]!)}';
        } else if (to! >= verse) {
          end = m.end + range[0]!.indexOf(range[1]!) + range[1]!.length;
          last = '$code.$chapter.$to';
        }
      }
      found.add(
        InlineCitation(
          start: start,
          end: end,
          display: text.substring(start, end),
          kind: CitationKind.scripture,
          targetRef: '$code.$chapter.$verse',
          targetEndRef: last,
          bookCode: code,
        ),
      );
    }
  }

  if (found.length <= 1) return found;

  // Sort by start offset (longer match first on ties) and drop overlaps.
  found.sort((a, b) => a.start != b.start ? a.start.compareTo(b.start) : b.end.compareTo(a.end));
  final clean = <InlineCitation>[];
  var cursor = 0;
  for (final c in found) {
    if (c.start < cursor) continue;
    clean.add(c);
    cursor = c.end;
  }
  return clean;
}

/// The citations in the text of [pack], with the passage of each.
Iterable<(int passage, InlineCitation citation)> citationsIn(
  Pack pack, {
  Iterable<int>? passages,
}) sync* {
  for (final p in passages ?? Iterable<int>.generate(pack.passageCount)) {
    for (final c in findCitations(pack.passageText(p))) {
      yield (p, c);
    }
  }
}

const _authorAliases = {
  'thomas': ['thomas', 'aquin'],
  'aristotle': ['aristot', 'αριστοτελ'],
  'augustine': ['august'],
  'boethius': ['boeth', 'boece'],
  'anselm': ['anselm'],
  'dionysius': ['dionys', 'pseudo dionys', 'areopag'],
  'plato': ['plato', 'platon', 'πλατων'],
};

/// How titles of the works begin, in the languages of their editions.
const _workAliases = {
  'summa-theologiae': [
    'summa theologi',
    'summa of theolog',
    'somme theolog',
    'summe der theolog',
    'supplementum tertiae partis',
  ],
  'summa-contra-gentiles': ['contra gentiles', 'contra gentes'],
  'metaphysica': ['metaphys', 'μετα τα φυσικα', 'των μετα τα φυσικα'],
  'ethica-nicomachea': [
    'nicomach',
    'nikomach',
    'ethica nicomach',
    'ηθικα νικομαχεια',
    'ηθικων νικομαχειων',
  ],
  'de-anima': ['de anima', 'on the soul', 'über die seele', 'περι ψυχης'],
  'physica': ['physic', 'physik', 'physique', 'φυσικη', 'φυσικα'],
  'politica': ['politic', 'politik', 'politique', 'πολιτικ'],
  'categoriae': ['categor', 'κατηγορ'],
  'de-interpretatione': [
    'de interpretatione',
    'on interpretation',
    'peri hermeneias',
    'περι ερμηνειας',
  ],
  'analytica-priora': ['prior analytic', 'analytica priora', 'erste analytik', 'πρωτα αναλυτικα'],
  'analytica-posteriora': [
    'posterior analytic',
    'analytica posteriora',
    'zweite analytik',
    'δευτερα αναλυτικα',
  ],
  'topica': ['topic', 'topik', 'τοπικ'],
  'de-sophisticis-elenchis': ['sophistic', 'elench', 'widerlegung', 'σοφιστικοι ελεγχοι'],
  'ethica-eudemia': ['eudem', 'ηθικα ευδημεια'],
  'magna-moralia': ['magna moral', 'great ethics', 'μεγαλα ηθικα'],
  'oeconomica': ['oeconomic', 'oikonom', 'ökonomik', 'οικονομικ'],
  'de-caelo': ['on the heavens', 'de caelo', 'über den himmel', 'ουρανος'],
  'de-generatione-et-corruptione': [
    'generation and corruption',
    'de generatione',
    'werden und vergehen',
  ],
  'meteorologica': ['meteorolog', 'μετεωρολογικ'],
  'historia-animalium': ['history of animals', 'historia animalium', 'tiergeschichte'],
  'de-partibus-animalium': ['parts of animals', 'de partibus animalium', 'ζωων μοριων'],
  'de-generatione-animalium': [
    'generation of animals',
    'de generatione animalium',
    'ζωων γενεσεως',
  ],
  'rhetorica': ['rhetoric', 'rhetorik', 'ρητορικ'],
  'poetica': ['poetic', 'poetik', 'poetics', 'ποιητικ'],
  'de-mundo': ['de mundo', 'on the universe'],
  'mechanica': ['mechanic', 'mechanik', 'μηχανικα'],
  'problemata': ['problemata', 'problems', 'προβληματα'],
  'de-colore': ['de coloribus', 'on colours', 'on colors'],
  'physiognomonica': ['physiognomon', 'φυσιογνωμονικα'],
  'de-plantis': ['de plantis', 'on plants'],
  'de-lineis-insecabilibus': ['de lineis insecabilibus', 'indivisible lines'],
  'de-spiritu': ['de spiritu', 'on breath'],
  'de-mirabilibus-auscultationibus': ['de mirabilibus', 'mirabilia'],
  'de-trinitate': ['de trinitate', 'on the trinity', 'the trinity', 'de la trinite'],
  'de-civitate-dei': ['de civitate dei', 'city of god', 'vom gottesstaat', 'la cite de dieu'],
  'confessiones': ['confession', 'bekenntnisse'],
  'consolatio-philosophiae': ['consolation', 'consolatio', 'trost der philosophie'],
  'proslogion': ['proslogi'],
  'de-divinis-nominibus': ['de divinis nominibus', 'divine names', 'on the divine names'],
  'alcibiades-1': ['alcibiades 1', 'first alcibiades'],
  'alcibiades-2': ['alcibiades 2', 'second alcibiades'],
  'apologia': ['apolog'],
  'charmides': ['charmid'],
  'cratylus': ['cratyl', 'kratyl'],
  'critias': ['critias', 'kritias'],
  'crito': ['crito', 'kriton'],
  'euthydemus': ['euthydem'],
  'euthyphro': ['euthyphr'],
  'gorgias': ['gorgias'],
  'hippias-maior': ['greater hippias', 'hippias maior', 'hippias major'],
  'hippias-minor': ['lesser hippias', 'hippias minor'],
  'ion': ['ion'],
  'laches': ['laches'],
  'leges': ['laws', 'leges', 'de legibus', 'gesetze', 'lois'],
  'lysis': ['lysis'],
  'menexenus': ['menexen'],
  'meno': ['meno'],
  'parmenides': ['parmenid'],
  'phaedo': ['phaedo', 'phaidon'],
  'phaedrus': ['phaedr', 'phaidros'],
  'philebus': ['phileb'],
  'politicus': ['statesman', 'politicus', 'politikos'],
  'protagoras': ['protagoras'],
  'respublica': ['republic', 'respublica', 'res publica', 'der staat', 'republique'],
  'sophista': ['sophist'],
  'symposium': ['symposi', 'convivium', 'gastmahl', 'banquet'],
  'theaetetus': ['theaetet', 'theaitet'],
  'timaeus': ['timae', 'timai'],
};

/// Short names of works that are ids of texts, or parts of one: `st`, `aquinas-st`.
const _workIds = {'summa-theologiae': 'st', 'summa-contra-gentiles': 'scg'};

/// Editions that have one part of a work, and how that part is cited.
const _partTitles = {
  'summa-theologiae': {
    'prima secundae': '1-2',
    'secunda secundae': '2-2',
    'prima pars': '1',
    'tertia pars': '3',
    'supplementum tertiae': 'suppl',
  },
  'summa-contra-gentiles': {
    'liber primus': '1',
    'liber secundus': '2',
    'liber tertius': '3',
    'liber quartus': '4',
  },
};

/// The works that patterns can find, each once.
final _works = {
  (author: 'thomas', work: 'summa-theologiae'),
  (author: 'thomas', work: 'summa-contra-gentiles'),
  for (final p in _classicalPatterns) (author: p.author, work: p.work),
  for (final work in _dialogues.values) (author: 'plato', work: work),
};

/// Which of [_works] an installed text is, with the part it has of it.
typedef _Holding = ({String author, String work, String? part});

final _holdings = Expando<List<_Holding>>();

List<_Holding> _holdingsOf(PackInfo info) => _holdings[info] ??= () {
  String plain(String s) => ' ${fold(s, info.language).replaceAll(_nonAlphaNum, ' ').trim()} ';
  // Commentaries name their subject in the title, so an author who is known decides.
  final author = info.author ?? '', titles = plain('${info.id} ${info.title}');
  final by = author.isEmpty ? titles : plain(author);
  bool begins(String text, Iterable<String> names) =>
      names.any((name) => text.contains(plain(name).trimRight()));
  final id = plain(info.id);
  return [
    // The edition says where in Migne it is: `PG 3, 585–998`, `Migne, Patrologia Latina 36–37`.
    if (_inMigne.firstMatch(info.edition ?? '') case final m?)
      for (var v = int.parse(m[2]!); v <= int.parse(m[3] ?? m[2]!); v++)
        (author: 'migne', work: '${m[1]!.endsWith('Latina') ? 'pl' : 'pg'}$v', part: null),
    for (final (author: author, work: work) in _works)
      if (begins(by, _authorAliases[author]!) &&
          (begins(titles, _workAliases[work]!) || id.contains(' ${_workIds[work] ?? '-'} ')))
        (
          author: author,
          work: work,
          part: _partTitles[work]?.entries.where((e) => begins(titles, [e.key])).firstOrNull?.value,
        ),
  ];
}();

final _inMigne = RegExp(
  r'^(PG|Migne, Patrologia (?:Latina|Graeca)) (\d+)(?:–(\d+))?(?:\.\d)?(?:, (\d+)–(\d+))?$',
);

/// Whether a citation can lead to a text at all. For most of a library it
/// cannot, and nothing needs to be read to know that.
bool canBeCited(PackInfo info) => info.references == 'bible' || _holdingsOf(info).isNotEmpty;

/// Finds the places that citations in one text mean.
///
/// Verses are counted differently in Latin, English and other Bibles: Ps 50 of
/// a Latin author is Ps 51. A source that does not say how it counts is taken to
/// follow the Bible of its language.
class CitationMatcher {
  CitationMatcher(this.source);

  final PackInfo source;

  late final String? _counting =
      source.numbering ??
      switch (_language(source)) {
        'la' => 'vul',
        'en' => 'eng',
        'grc' => 'lxx',
        _ => null,
      };

  static String _language(PackInfo info) => info.language.split('-').first;

  /// [targets] in the order in which to look into them: first Bibles in the
  /// language of the source, then those that count verses as it does. A text that people
  /// have read comes before the scan of the volume that it stands in.
  List<PackInfo> ranked(Iterable<PackInfo> targets) {
    final all = [
      for (final t in targets)
        if (t.id != source.id && canBeCited(t)) t,
    ];
    int rank(PackInfo t) =>
        (_language(t) == _language(source) ? 0 : 2) + (t.numbering == _counting ? 0 : 1);
    return [
      ...[
        for (final t in all)
          if (t.references == 'bible') t,
      ]..sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : a.id.compareTo(b.id)),
      for (final scanned in [false, true])
        for (final t in all)
          if (t.references != 'bible' && t.notes.contains(misreadNote) == scanned) t,
    ];
  }

  /// Whether [target] is a text that [citation] speaks of.
  bool means(InlineCitation citation, PackInfo target) => citation.kind == CitationKind.scripture
      ? target.references == 'bible'
      : target.references != 'bible' && _places(citation, target).isNotEmpty;

  /// The references that [target] can have for [citation], the best first.
  List<String> _places(InlineCitation citation, PackInfo target) {
    final ref = citation.targetRef;
    if (citation.kind == CitationKind.scripture) {
      // A Hebrew citation embedded in English prose still uses Tanakh numbering.
      final hebrew = _lettersHe.hasMatch(citation.display);
      final from = _inNumbering(ref, target, hebrew).firstOrNull;
      if (from == null) return const [];
      final to = citation.targetEndRef == null
          ? null
          : _inNumbering(citation.targetEndRef!, target, hebrew).lastOrNull;
      // The last verse of a range can be missing in an edition.
      return [if (to != null) '$from-$to', from];
    }
    for (final h in _holdingsOf(target)) {
      if (h.author != citation.authorHint || h.work != citation.workHint) continue;
      if (h.author == 'migne') {
        // Many works share a volume; only one or two have the column.
        final at = _inMigne.firstMatch(target.edition!)!, end = citation.targetEndRef;
        if (at[4] != null) {
          final column = int.parse(_migneColumn.stringMatch(ref)!);
          if (column < int.parse(at[4]!) || column > int.parse(at[5]!)) return const [];
        }
        // In the scan of a volume the columns are marks with the volume before them.
        if (at[1]!.endsWith('Graeca')) return ['${h.work.substring(2)}.${ref.split('.').last}'];
        return [if (end != null) '$ref-$end', ref];
      }
      final part = h.part;
      if (part != null) return [if (ref.startsWith('$part.')) ref.substring(part.length + 1)];
      final page = _bekkerPage.stringMatch(ref);
      return [ref, ?page];
    }
    return const [];
  }

  List<String> _inNumbering(String ref, PackInfo target, bool hebrew) {
    final counting = hebrew ? null : _counting;
    if (counting == target.numbering) return [ref];
    final there = Numbering.named(target.numbering);
    return [
      for (final r in Numbering.named(counting)?.toOriginal(ref) ?? [ref])
        ...(there?.fromOriginal(r) ?? [r]),
    ];
  }

  /// The place in [target] that [citation] means, or null if it has none.
  ResolvedCitation? match(int passage, String ref, InlineCitation citation, Pack target) {
    if (!means(citation, target.info)) return null;
    for (final place in _places(citation, target.info)) {
      // `36.279` is a column, and `36.2` could also be the second sermon on Psalm 36.
      final found =
          citation.authorHint == 'migne' && (target.info.edition ?? '').startsWith('Migne,')
          ? target.marked(place)
          : target.resolve(place);
      if (found.isEmpty) continue;
      return ResolvedCitation(
        citation: citation,
        sourcePassage: passage,
        sourceRef: ref,
        targetPackId: target.info.id,
        targetRef: target.refs[found.first],
        targetPassages: found,
      );
    }
    return null;
  }
}

/// Resolves inline citations in [source] against [targets]. Never guesses: a
/// citation resolves only when a matching pack in [targets] actually contains
/// the referenced passage.
({List<ResolvedCitation> resolved, List<(int passage, InlineCitation citation)> unresolved})
resolveCitations(Pack source, List<Pack> targets, {Iterable<int>? passages}) {
  final matcher = CitationMatcher(source.info);
  final packs = {for (final t in targets) t.info.id: t};
  final order = [for (final t in matcher.ranked(packs.values.map((p) => p.info))) packs[t.id]!];
  final resolved = <ResolvedCitation>[];
  final unresolved = <(int, InlineCitation)>[];
  for (final (p, citation) in citationsIn(source, passages: passages)) {
    ResolvedCitation? hit;
    for (final target in order) {
      hit = matcher.match(p, source.refs[p], citation, target);
      if (hit != null) break;
    }
    hit == null ? unresolved.add((p, citation)) : resolved.add(hit);
  }
  return (resolved: resolved, unresolved: unresolved);
}

/// Computes verified outgoing citations from [pack] and incoming backlinks
/// ("cited by") from all other packs in [library]. Bibles cite nothing.
({List<CitationEdge> outgoing, List<CitationEdge> incoming}) citationGraph(
  Pack pack,
  List<Pack> library, {
  Iterable<int>? passages,
}) {
  final wanted = passages?.toSet();
  return (
    outgoing: [
      for (final r in resolveCitations(pack, library, passages: passages).resolved)
        CitationEdge.of(r, pack.info),
    ],
    incoming: [
      if (canBeCited(pack.info))
        for (final other in library)
          if (other.info.id != pack.info.id && other.info.references != 'bible')
            for (final r in resolveCitations(other, [pack]).resolved)
              if (wanted == null || r.targetPassages.any(wanted.contains))
                CitationEdge.of(r, other.info),
    ],
  );
}
