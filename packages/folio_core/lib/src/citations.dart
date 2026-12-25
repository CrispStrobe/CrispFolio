import 'fold.dart';
import 'pack.dart';
import 'refs.dart';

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

final _romanToDigit = {'i': '1', 'ii': '2', 'iii': '3', 'iv': '4', 'v': '5'};

int? _parseNumber(String raw) {
  final trimmed = raw.trim();
  if (int.tryParse(trimmed) case final n?) return n > 0 ? n : null;
  return _parseRoman(trimmed);
}

int? _parseRoman(String s) {
  if (s.isEmpty || !RegExp(r'^[IVXLCDM]+$', caseSensitive: false).hasMatch(s)) return null;
  const values = {'I': 1, 'V': 5, 'X': 10, 'L': 50, 'C': 100, 'D': 500, 'M': 1000};
  final up = s.toUpperCase();
  var total = 0, prev = 0;
  for (var i = up.length - 1; i >= 0; i--) {
    final v = values[up[i]]!;
    total += v < prev ? -v : v;
    prev = v;
  }
  return total > 0 && total <= 200 ? total : null;
}

String? _resolveBook(String prefix, String name, {required bool hasDot}) {
  final cleanName = name.replaceAll('.', '').toLowerCase();
  final cleanPrefix = prefix.replaceAll(RegExp(r'[\s.]'), '').toLowerCase();
  if (cleanPrefix.isEmpty && !hasDot && _needsPeriod.contains(cleanName)) return null;
  final digit = _romanToDigit[cleanPrefix] ?? cleanPrefix;
  final key = '$digit$cleanName';
  return _latinBooks[key] ?? bookCode(key);
}

// Scripture: e.g. `Rom. 5, 12`, `I Cor. 13, 4-7`, `Mk 1,1`, `Gen. I, 1`, `Joh 1:1–5`, `Act. 17, 28`.
final _scriptureRe = RegExp(
  r'(?<![\p{L}\d])'
  r'(?:([1-5]|I{1,3}|IV)\s*\.?\s*)?'
  r'([A-ZÄÖÜÉ][\p{L}]{1,15})(\.?)\s+'
  r'(?:(?:cap|c)\.\s*)?'
  r'(\d{1,3}|[IVXLCDM]{1,7})\s*'
  r'(?:[,:.]\s*(?:v\.\s*)?(\d{1,3})(?:\s*[-–—]\s*(\d{1,3}))?)',
  unicode: true,
);

// Summa Theologiae: `ST I q. 14 a. 13`, `I-II q. 90 a. 4`, `1. p. q. 14. a. 13`, `IIa-IIae q. 23 a. 1`.
final _summaRe = RegExp(
  r'(?<![\p{L}\d])'
  r'(?:(?:S\.?\s*Th\.?|ST|Summa(?:\s+theol(?:ogiae|\.)?)?)\s*,?\s*)?'
  r'(I{1,3}a?\s*[-–]\s*I{1,2}ae?|1a?\s*[-–]\s*2ae?|2a?\s*[-–]\s*2ae?|'
  r'[1-3]\.?\s*p\.?|I{1,3}a?|Suppl\.?)\s*,?\s*'
  r'q(?:uaest)?\.?\s*(\d{1,3})\.?\s*,?\s*'
  r'a(?:rt)?\.?\s*(\d{1,3})',
  caseSensitive: false,
  unicode: true,
);

// Summa Contra Gentiles: `SCG I c. 13`, `Contra Gent. III, 48`, `CG II, c. 25`.
final _scgRe = RegExp(
  r'(?<![\p{L}\d])'
  r'(?:S\.?C\.?G\.?|C\.?G\.?|(?:Summa\s+)?Contra\s+Gent(?:iles|\.)?)\s*,?\s*'
  r'(?:lib\.?\s*)?([1-4]|I{1,3}|IV)\s*,?\s*'
  r'(?:c(?:ap)?\.?\s*)?(\d{1,3})',
  caseSensitive: false,
  unicode: true,
);

// Commentator / other-work guards immediately before an unprefixed `1. p. q. ...` or Aristotle work.
final _notThomasGuard = RegExp(
  r'(?:Caietan\w*|Cajetan\w*|B[aá][nñ]ez|Soto|Su[aá]rez|Scot\w*|Bonaventur\w*|Billuart|'
  r'Salmanticens\w*|Capreol\w*|Ferrariens\w*|Sylvestr\w*|Phil\.\s*nat\.?|'
  r'Sent\.?|In\s+\d)\s*,?\s*$',
  caseSensitive: false,
  unicode: true,
);

final _notAristotleGuard = RegExp(
  r'(?:Commentator\w*|Averro\w*|Simplici\w*|Alexand\w*|Themisti\w*|Philopon\w*|'
  r'Thomas|Thom\.|Albert\w*|Cajetan\w*|Caietan\w*)\s*,?\s*(?:in\s+)?$',
  caseSensitive: false,
  unicode: true,
);

typedef _ClassicalPattern = ({RegExp pattern, String author, String work, RegExp? guard});

final List<_ClassicalPattern> _classicalPatterns = [
  // Aristotle
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])(?:Arist(?:ot(?:eles|\.)?)?\.?|Philosoph(?:us|\.)?)\s*,?\s*'
      r'(?:in\s+)?Metaph(?:ysica|\.)?\.?\s*,?\s*'
      r'(?:lib\.?\s*)?(\d{1,2}|[IVX]{1,5})\s*,?\s*(?:c(?:ap)?\.?\s*)?(\d{1,3})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'aristotle',
    work: 'metaphysica',
    guard: _notAristotleGuard,
  ),
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])(?:Arist(?:ot(?:eles|\.)?)?\.?|Philosoph(?:us|\.)?)\s*,?\s*'
      r'(?:in\s+)?(?:Eth(?:ica|\.)?\s*Nic(?:omachea|\.)?|EN)\.?\s*,?\s*'
      r'(?:lib\.?\s*)?(\d{1,2}|[IVX]{1,4})\s*,?\s*(?:c(?:ap)?\.?\s*)?(\d{1,3})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'aristotle',
    work: 'ethica-nicomachea',
    guard: _notAristotleGuard,
  ),
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])(?:Arist(?:ot(?:eles|\.)?)?\.?|Philosoph(?:us|\.)?)\s*,?\s*'
      r'(?:in\s+)?De\s+An(?:ima|\.)?\.?\s*,?\s*'
      r'(?:lib\.?\s*)?([1-3]|I{1,3})\s*,?\s*(?:c(?:ap)?\.?\s*)?(\d{1,3})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'aristotle',
    work: 'de-anima',
    guard: _notAristotleGuard,
  ),
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])(?:Arist(?:ot(?:eles|\.)?)?\.?|Philosoph(?:us|\.)?)\s*,?\s*'
      r'(?:in\s+)?Phys(?:ica|\.)?\.?\s*,?\s*'
      r'(?:lib\.?\s*)?([1-8]|[IVX]{1,4})\s*,?\s*(?:c(?:ap)?\.?\s*)?(\d{1,3})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'aristotle',
    work: 'physica',
    guard: _notAristotleGuard,
  ),
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])(?:Arist(?:ot(?:eles|\.)?)?\.?|Philosoph(?:us|\.)?)\s*,?\s*'
      r'(?:in\s+)?Pol(?:itica|\.)?\.?\s*,?\s*'
      r'(?:lib\.?\s*)?([1-8]|[IVX]{1,4})\s*,?\s*(?:c(?:ap)?\.?\s*)?(\d{1,3})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'aristotle',
    work: 'politica',
    guard: _notAristotleGuard,
  ),
  // Augustine (shared titles like `De Trinitate` only match under explicit author attribution)
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])Aug(?:ust(?:inus|\.)?)?\.?\s*,?\s*'
      r'(?:in\s+)?De\s+Trin(?:itate|\.)?\.?\s*,?\s*'
      r'(?:lib\.?\s*)?(\d{1,2}|[IVX]{1,4})\s*,?\s*(?:c(?:ap)?\.?\s*)?(\d{1,3})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'augustine',
    work: 'de-trinitate',
    guard: null,
  ),
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])Aug(?:ust(?:inus|\.)?)?\.?\s*,?\s*'
      r'(?:in\s+)?De\s+Civ(?:itate|\.)?\s*Dei\.?\s*,?\s*'
      r'(?:lib\.?\s*)?(\d{1,2}|[IVX]{1,5})\s*,?\s*(?:c(?:ap)?\.?\s*)?(\d{1,3})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'augustine',
    work: 'de-civitate-dei',
    guard: null,
  ),
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])Aug(?:ust(?:inus|\.)?)?\.?\s*,?\s*'
      r'(?:in\s+)?Conf(?:ess(?:iones|\.)?)?\.?\s*,?\s*'
      r'(?:lib\.?\s*)?(\d{1,2}|[IVX]{1,4})\s*,?\s*(?:c(?:ap)?\.?\s*)?(\d{1,3})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'augustine',
    work: 'confessiones',
    guard: null,
  ),
  // Boethius
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])Boeth(?:ius|\.)?\.?\s*,?\s*'
      r'(?:in\s+)?(?:De\s+)?Cons(?:ol(?:atione|\.)?)?\s*Phil(?:osophiae|\.)?\.?\s*,?\s*'
      r'(?:lib\.?\s*)?([1-5]|I{1,3}|IV|V)\s*,?\s*(?:(?:prosa|pr|metr|m)\.?\s*)?(\d{1,2})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'boethius',
    work: 'consolatio-philosophiae',
    guard: null,
  ),
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])Boeth(?:ius|\.)?\.?\s*,?\s*'
      r'(?:in\s+)?De\s+Trin(?:itate|\.)?\.?\s*,?\s*(?:c(?:ap)?\.?\s*)?(\d{1,2}|[IVX]{1,3})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'boethius',
    work: 'de-trinitate',
    guard: null,
  ),
  // Anselm
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])Anselm(?:us|\.)?\.?\s*,?\s*'
      r'(?:in\s+)?Prosl(?:ogion|\.)?\.?\s*,?\s*(?:c(?:ap)?\.?\s*)?(\d{1,2}|[IVX]{1,5})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'anselm',
    work: 'proslogion',
    guard: null,
  ),
  // Pseudo-Dionysius
  (
    pattern: RegExp(
      r'(?<![\p{L}\d])(?:Ps\.?-?\s*)?Dion(?:ys(?:ius|\.)?)?\.?\s*,?\s*'
      r'(?:in\s+)?De\s+Div(?:inis|\.)?\s*Nom(?:inibus|\.)?\.?\s*,?\s*'
      r'(?:c(?:ap)?\.?\s*)?(\d{1,2}|[IVX]{1,4})\s*,?\s*(?:§\s*)?(\d{1,3})',
      caseSensitive: false,
      unicode: true,
    ),
    author: 'dionysius',
    work: 'de-divinis-nominibus',
    guard: null,
  ),
];

String _normaliseSummaPart(String raw) {
  final clean = raw.toLowerCase().replaceAll(RegExp(r'[\s.]'), '');
  if (clean.startsWith('suppl')) return 'suppl';
  if (clean.contains('-')) {
    final [a, b] = clean.split(RegExp(r'[-–]'));
    return '${_partNum(a)}-${_partNum(b)}';
  }
  return _partNum(clean);
}

String _partNum(String raw) {
  final stripped = raw.replaceAll(RegExp(r'[ape]+$'), '');
  return switch (stripped) {
    '1' || 'i' => '1',
    '2' || 'ii' => '2',
    '3' || 'iii' => '3',
    _ => stripped,
  };
}

/// Finds explicit biblical, scholastic, and classical/patristic citations in
/// [text], sorted by offset with non-overlapping spans.
List<InlineCitation> findCitations(String text) {
  final found = <InlineCitation>[];

  // 1. Scholastic: Summa Theologiae.
  for (final m in _summaRe.allMatches(text)) {
    final full = m[0]!;
    final hasExplicitSumma = RegExp(
      r'^(?:S\.?\s*Th|ST|Summa)',
      caseSensitive: false,
    ).hasMatch(full);
    if (!hasExplicitSumma) {
      final before = text.substring(m.start > 48 ? m.start - 48 : 0, m.start);
      if (_notThomasGuard.hasMatch(before)) continue;
    }
    final part = _normaliseSummaPart(m[1]!);
    final q = int.parse(m[2]!), a = int.parse(m[3]!);
    found.add(
      InlineCitation(
        start: m.start,
        end: m.end,
        display: full,
        kind: CitationKind.scholastic,
        targetRef: '$part.$q.$a',
        authorHint: 'thomas',
        workHint: 'summa-theologiae',
      ),
    );
  }

  // 2. Scholastic: Summa Contra Gentiles.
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

  // 3. Classical & Patristic.
  for (final spec in _classicalPatterns) {
    for (final m in spec.pattern.allMatches(text)) {
      if (spec.guard case final guard?) {
        final before = text.substring(m.start > 48 ? m.start - 48 : 0, m.start);
        if (guard.hasMatch(before)) continue;
      }
      final first = _parseNumber(m[1]!);
      if (first == null) continue;
      final second = m.groupCount >= 2 && m[2] != null ? _parseNumber(m[2]!) : null;
      final ref = second == null ? '$first' : '$first.$second';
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

  // 4. Scripture.
  for (final m in _scriptureRe.allMatches(text)) {
    final code = _resolveBook(m[1] ?? '', m[2]!, hasDot: m[3] == '.');
    if (code == null) continue;
    final chapter = _parseNumber(m[4]!);
    final verse = m[5] == null ? null : int.tryParse(m[5]!);
    if (chapter == null || verse == null || verse <= 0) continue;
    final endVerse = m[6] == null ? null : int.tryParse(m[6]!);
    found.add(
      InlineCitation(
        start: m.start,
        end: m.end,
        display: m[0]!,
        kind: CitationKind.scripture,
        targetRef: '$code.$chapter.$verse',
        targetEndRef: endVerse != null && endVerse >= verse ? '$code.$chapter.$endVerse' : null,
        bookCode: code,
      ),
    );
  }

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

const _authorAliases = {
  'thomas': ['thomas', 'aquinas', 'aquin'],
  'aristotle': ['aristotle', 'aristotel', 'αριστοτελ'],
  'augustine': ['augustin', 'aug'],
  'boethius': ['boeth'],
  'anselm': ['anselm'],
  'dionysius': ['dionys', 'areopag'],
};

const _workAliases = {
  'summa-theologiae': ['summa theologiae', 'summa theologica', 'st'],
  'summa-contra-gentiles': ['contra gentiles', 'scg'],
  'metaphysica': ['metaphys', 'μετα τα φυσικα'],
  'ethica-nicomachea': ['nicomach', 'ηθικα νικομαχεια'],
  'de-anima': ['de anima', 'περι ψυχης'],
  'physica': ['physic', 'φυσικη'],
  'politica': ['politic', 'πολιτικ'],
  'de-trinitate': ['de trinitate', 'trinity'],
  'de-civitate-dei': ['civitate dei', 'city of god'],
  'confessiones': ['confession'],
  'consolatio-philosophiae': ['consolation', 'consolatio'],
  'proslogion': ['proslogion'],
  'de-divinis-nominibus': ['divinis nominibus', 'divine names'],
};

bool _packMatchesHint(PackInfo info, InlineCitation c) {
  final haystack = fold(
    '${info.id} ${info.author ?? ''} ${info.title} ${info.edition ?? ''}',
    info.language,
  );
  if (c.authorHint case final author?) {
    final aliases = _authorAliases[author] ?? [author];
    if (!aliases.any(haystack.contains)) return false;
  }
  if (c.workHint case final work?) {
    final aliases = _workAliases[work] ?? [work];
    if (!aliases.any(haystack.contains)) return false;
  }
  return true;
}

/// Resolves inline citations in [source] against [targets]. Never guesses: a
/// citation resolves only when a matching pack in [targets] actually contains
/// the referenced passage.
({List<ResolvedCitation> resolved, List<(int passage, InlineCitation citation)> unresolved})
resolveCitations(Pack source, List<Pack> targets, {Iterable<int>? passages}) {
  final candidates = [
    for (final t in targets)
      if (t.info.id != source.info.id) t,
  ];
  // Prefer same-language biblical editions when resolving Scripture citations.
  final bibles =
      [
        for (final t in candidates)
          if (t.info.references == 'bible') t,
      ]..sort((a, b) {
        final aSame = a.info.language.split('-').first == source.info.language.split('-').first;
        final bSame = b.info.language.split('-').first == source.info.language.split('-').first;
        if (aSame != bSame) return aSame ? -1 : 1;
        return a.info.id.compareTo(b.info.id);
      });

  final resolved = <ResolvedCitation>[];
  final unresolved = <(int, InlineCitation)>[];
  final indices = passages ?? Iterable<int>.generate(source.passageCount);

  for (final p in indices) {
    final text = source.passageText(p);
    if (text.isEmpty) continue;
    for (final citation in findCitations(text)) {
      final pool = citation.kind == CitationKind.scripture
          ? bibles
          : [
              for (final t in candidates)
                if (_packMatchesHint(t.info, citation)) t,
            ];
      ResolvedCitation? hit;
      for (final target in pool) {
        final refToQuery = citation.targetEndRef == null
            ? citation.targetRef
            : '${citation.targetRef}-${citation.targetEndRef}';
        final matched = target.resolve(refToQuery);
        if (matched.isNotEmpty) {
          hit = ResolvedCitation(
            citation: citation,
            sourcePassage: p,
            sourceRef: source.refs[p],
            targetPackId: target.info.id,
            targetRef: target.refs[matched.first],
            targetPassages: matched,
          );
          break;
        }
      }
      if (hit != null) {
        resolved.add(hit);
      } else {
        unresolved.add((p, citation));
      }
    }
  }
  return (resolved: resolved, unresolved: unresolved);
}

/// Computes verified outgoing citations from [pack] and incoming backlinks
/// ("cited by") from all other packs in [library].
({List<CitationEdge> outgoing, List<CitationEdge> incoming}) citationGraph(
  Pack pack,
  List<Pack> library, {
  Iterable<int>? passages,
}) {
  final out = resolveCitations(pack, library, passages: passages).resolved;
  final outgoing = [
    for (final r in out)
      CitationEdge(
        fromPack: pack.info.id,
        fromRef: r.sourceRef,
        toPack: r.targetPackId,
        toRef: r.targetRef,
        display: r.citation.display,
        kind: r.citation.kind,
      ),
  ];

  final wanted = passages?.toSet();
  final incoming = <CitationEdge>[];
  for (final other in library) {
    if (other.info.id == pack.info.id) continue;
    final back = resolveCitations(other, [pack]).resolved;
    for (final r in back) {
      if (wanted != null && !r.targetPassages.any(wanted.contains)) continue;
      incoming.add(
        CitationEdge(
          fromPack: other.info.id,
          fromRef: r.sourceRef,
          toPack: pack.info.id,
          toRef: r.targetRef,
          display: r.citation.display,
          kind: r.citation.kind,
        ),
      );
    }
  }
  return (outgoing: outgoing, incoming: incoming);
}
