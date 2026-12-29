/// Scholastic citation parser and deterministic passage resolver (`MED-33`).
///
/// Parses medieval scholastic structural citations covering `liber`,
/// `distinctio`, `quaestio`, `articulus`, and `argumentum` (including Roman
/// numerals, `I-II` / `II-II` Summa parts, `prol.`, `q. un.`, `arg.`, `obj.`,
/// `sc` / `sed contra`, `corp.` / `resp.`, and `ad N` replies), and resolves
/// them against actual [Pack] passage references without fabricating citations.
///
/// Pure Dart, no `dart:io`.
library;

import 'pack.dart';

/// Precision level of a scholastic citation resolution against a [Pack].
enum ScholasticMatchLevel {
  /// Every specified structural component matched the target passage ref(s).
  exact,

  /// A coarser enclosing unit (e.g. article or question) matched because the
  /// edition does not subdivide down to the requested argumentum/reply.
  ancestor,

  /// No matching passage exists in this edition.
  none,
}

/// Distinguishes documented textual dependence from unreviewed candidate
/// philosophical parallels (`MED-33`).
enum ParallelEvidenceKind {
  /// Explicitly cited in an apparatus, source register, or reviewed note.
  documentedDependence,

  /// Automatically surfaced lexical/thematic candidate awaiting review.
  candidateParallel,
}

/// Role of the terminal `argumentum` / division within a scholastic article or
/// question.
enum ScholasticArgumentKind {
  /// Opening objection (`arg. N`, `obj. N`, `argumentum N`).
  argumentum,

  /// Sed contra (`sc`, `s.c.`, `sed contra`).
  sedContra,

  /// Main determination (`corp.`, `co.`, `resp.`, `respondeo`, `solutio`).
  corpus,

  /// Reply to an objection (`ad N`, `ad arg. N`, `ad obj. N`).
  reply,
}

/// Parsed medieval scholastic structural citation (`MED-33`).
class ScholasticRef {
  const ScholasticRef({
    this.work = '',
    this.liber,
    this.distinctio,
    this.quaestio,
    this.articulus,
    this.argumentKind,
    this.argumentNumber,
    this.raw = '',
  });

  /// Optional work siglum (e.g. `Sent.`, `ST`, `Ord.`, `Lect.`, `Quodl.`).
  final String work;

  /// Book or Summa part normalized to Arabic digits, `I-II`/`II-II`, or `prol`.
  final String? liber;

  /// Distinction (`d.`, `dist.`, `distinctio`), e.g. `'3'` or `'prol'`.
  final String? distinctio;

  /// Question (`q.`, `qu.`, `quaestio`), e.g. `'2'` or `'un'`.
  final String? quaestio;

  /// Article (`a.`, `art.`, `articulus`), e.g. `'1'` or `'un'`.
  final String? articulus;

  /// Optional terminal argument/section kind (`arg.`, `sc`, `corp.`, `ad`).
  final ScholasticArgumentKind? argumentKind;

  /// Optional 1-based number for `argumentum` or `reply`.
  final String? argumentNumber;

  /// Original input string.
  final String raw;

  bool get isEmpty =>
      liber == null &&
      distinctio == null &&
      quaestio == null &&
      articulus == null &&
      argumentKind == null;

  /// Canonical dot-separated coordinate segments (excluding [work]), useful
  /// for deterministic comparison and serialization.
  String get canonical {
    final parts = <String>[
      if (liber != null) 'l$liber',
      if (distinctio != null) 'd$distinctio',
      if (quaestio != null) 'q$quaestio',
      if (articulus != null) 'a$articulus',
      if (argumentKind != null) _argCode(argumentKind!, argumentNumber),
    ];
    return parts.join('.');
  }

  /// Human-readable Latin scholastic citation string.
  String get formatted {
    final parts = <String>[
      if (work.isNotEmpty) work,
      if (liber != null) 'lib. $liber',
      if (distinctio != null) 'd. $distinctio',
      if (quaestio != null) 'q. $quaestio',
      if (articulus != null) 'a. $articulus',
      if (argumentKind != null) _argLabel(argumentKind!, argumentNumber),
    ];
    return parts.join(', ');
  }

  Map<String, Object?> toJson() => {
    if (work.isNotEmpty) 'work': work,
    if (liber != null) 'liber': liber,
    if (distinctio != null) 'distinctio': distinctio,
    if (quaestio != null) 'quaestio': quaestio,
    if (articulus != null) 'articulus': articulus,
    if (argumentKind != null) 'argumentKind': argumentKind!.name,
    if (argumentNumber != null) 'argumentNumber': argumentNumber,
    'canonical': canonical,
  };
}

/// Resolution result for a [ScholasticRef] against a specific [Pack].
class ScholasticResolution {
  const ScholasticResolution({
    required this.ref,
    required this.level,
    required this.passages,
    this.matchedRefs = const [],
  });

  final ScholasticRef ref;
  final ScholasticMatchLevel level;
  final List<int> passages;
  final List<String> matchedRefs;

  bool get found => passages.isNotEmpty;
}

/// Parses a medieval scholastic citation string into a [ScholasticRef], or
/// returns `null` if [input] does not contain recognizable scholastic
/// structural markers (`liber`, `distinctio`, `quaestio`, `articulus`,
/// `argumentum`, `sed contra`, `corpus`, `ad`).
ScholasticRef? parseScholasticRef(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return null;

  // Require at least one explicit scholastic marker so plain numeric or Bible
  // references are never misclassified as scholastic citations.
  if (!_hasMarker.hasMatch(trimmed)) return null;

  var work = '';
  String? liber;
  String? distinctio;
  String? quaestio;
  String? articulus;
  ScholasticArgumentKind? argKind;
  String? argNum;

  var rest = trimmed;

  // Leading work + Roman book patterns: "I Sent.", "Sent. I", "ST I-II", "Ord. II"
  final leadingBookWork = _leadingBookWork.firstMatch(rest);
  if (leadingBookWork != null) {
    liber = _normNum(leadingBookWork[1]!);
    work = leadingBookWork[2]!.trim();
    rest = rest.substring(leadingBookWork.end).trim();
  } else {
    final leadingWork = _leadingWork.firstMatch(rest);
    if (leadingWork != null) {
      work = leadingWork[1]!.trim();
      if (leadingWork[2] != null && leadingWork[2]!.isNotEmpty) {
        liber = _normPart(leadingWork[2]!);
      }
      rest = rest.substring(leadingWork.end).trim();
    } else {
      final leadingPart = _leadingPart.firstMatch(rest);
      if (leadingPart != null) {
        liber = _normPart(leadingPart[1]!);
        rest = rest.substring(leadingPart.end).trim();
      }
    }
  }

  for (final m in _component.allMatches(rest)) {
    final key = m[1]!.toLowerCase().replaceAll('.', '');
    final val = m[2]?.trim();
    if (key == 'lib' || key == 'liber' || key == 'l' || key == 'bk' || key == 'book') {
      if (val != null && val.isNotEmpty) liber ??= _normPart(val);
    } else if (key == 'd' || key == 'dist' || key == 'distinctio' || key == 'dd') {
      if (val != null && val.isNotEmpty) distinctio ??= _normNum(val);
    } else if (key == 'q' || key == 'qu' || key == 'qq' || key == 'quaestio' || key == 'questio') {
      if (val != null && val.isNotEmpty) quaestio ??= _normNum(val);
    } else if (key == 'a' || key == 'art' || key == 'articulus') {
      if (val != null && val.isNotEmpty) articulus ??= _normNum(val);
    } else if (key == 'arg' || key == 'argumentum' || key == 'obj' || key == 'obiectio') {
      argKind = ScholasticArgumentKind.argumentum;
      if (val != null && val.isNotEmpty) argNum = _normNum(val);
    } else if (key == 'ad') {
      argKind = ScholasticArgumentKind.reply;
      if (val != null && val.isNotEmpty) argNum = _normNum(val);
    } else if (key == 'sc' || key == 'sed contra') {
      argKind = ScholasticArgumentKind.sedContra;
    } else if (key == 'corp' ||
        key == 'co' ||
        key == 'corpus' ||
        key == 'resp' ||
        key == 'respondeo' ||
        key == 'sol' ||
        key == 'solutio') {
      argKind = ScholasticArgumentKind.corpus;
    }
  }

  // Handle "ad arg. 2" / "ad obj. 3" if matched separately.
  final adArg = _adArg.firstMatch(rest);
  if (adArg != null) {
    argKind = ScholasticArgumentKind.reply;
    argNum = _normNum(adArg[1]!);
  }

  // Handle standalone "prol." / "prologus" when no distinction was parsed.
  if (distinctio == null && _prologus.hasMatch(rest)) {
    distinctio = 'prol';
  }

  final parsed = ScholasticRef(
    work: work,
    liber: liber,
    distinctio: distinctio,
    quaestio: quaestio,
    articulus: articulus,
    argumentKind: argKind,
    argumentNumber: argNum,
    raw: trimmed,
  );
  return parsed.isEmpty ? null : parsed;
}

/// Resolves a scholastic citation [query] (e.g. `Sent. I, d. 3, q. 2, a. 1, ad 2`)
/// against real passage references in [pack].
///
/// Checks exact structured matches first (`l1.d3.q2.a1.ad2`, `1.3.2.1.ad2`,
/// `I.d3.q2.a1`, etc.), and only falls back to the closest enclosing structural
/// ancestor (`ScholasticMatchLevel.ancestor`) when the finer subdivision is not
/// separately numbered in [pack]. Never guesses an unrelated passage.
ScholasticResolution resolveScholasticRef(Pack pack, String query) {
  final parsed = parseScholasticRef(query);
  if (parsed == null) {
    return ScholasticResolution(
      ref: ScholasticRef(raw: query),
      level: ScholasticMatchLevel.none,
      passages: const [],
    );
  }
  return resolveParsedScholasticRef(pack, parsed);
}

/// Resolves an already-parsed [ScholasticRef] against [pack].
ScholasticResolution resolveParsedScholasticRef(Pack pack, ScholasticRef ref) {
  if (ref.isEmpty || pack.passageCount == 0) {
    return ScholasticResolution(ref: ref, level: ScholasticMatchLevel.none, passages: const []);
  }

  final exactHits = <int>[];
  for (var i = 0; i < pack.refs.length; i++) {
    if (_matchesRef(pack.refs[i], ref, allowAncestor: false)) {
      exactHits.add(i);
    }
  }
  if (exactHits.isNotEmpty) {
    return ScholasticResolution(
      ref: ref,
      level: ScholasticMatchLevel.exact,
      passages: exactHits,
      matchedRefs: [for (final i in exactHits) pack.refs[i]],
    );
  }

  // Try progressively coarser ancestors (drop argument -> drop article -> drop question).
  final ancestors = <ScholasticRef>[
    if (ref.argumentKind != null)
      ScholasticRef(
        work: ref.work,
        liber: ref.liber,
        distinctio: ref.distinctio,
        quaestio: ref.quaestio,
        articulus: ref.articulus,
        raw: ref.raw,
      ),
    if (ref.articulus != null)
      ScholasticRef(
        work: ref.work,
        liber: ref.liber,
        distinctio: ref.distinctio,
        quaestio: ref.quaestio,
        raw: ref.raw,
      ),
    if (ref.quaestio != null && ref.distinctio != null)
      ScholasticRef(work: ref.work, liber: ref.liber, distinctio: ref.distinctio, raw: ref.raw),
  ];

  for (final ancestor in ancestors) {
    if (ancestor.isEmpty) continue;
    final hits = <int>[];
    for (var i = 0; i < pack.refs.length; i++) {
      if (_matchesRef(pack.refs[i], ancestor, allowAncestor: false)) {
        hits.add(i);
      }
    }
    if (hits.isNotEmpty) {
      return ScholasticResolution(
        ref: ref,
        level: ScholasticMatchLevel.ancestor,
        passages: hits,
        matchedRefs: [for (final i in hits) pack.refs[i]],
      );
    }
  }

  return ScholasticResolution(ref: ref, level: ScholasticMatchLevel.none, passages: const []);
}

bool _matchesRef(String packRef, ScholasticRef target, {required bool allowAncestor}) {
  final normPack = packRef.trim();
  if (normPack.isEmpty) return false;

  // Case 1: The pack ref itself parses as a structured scholastic ref (e.g.
  // `l1.d3.q2.a1.ad2`, `I.d3.q2.a1`, `d. 3, q. 2, a. 1`).
  final parsedPack = _parseCompactScta(normPack) ?? parseScholasticRef(normPack);
  if (parsedPack != null) {
    return _sameStructured(parsedPack, target, allowAncestor: allowAncestor);
  }

  // Case 2: Purely dot-separated positional numeric/Roman ref (e.g. `1.3.2.1`,
  // `I.3.2.1`, `I-II.94.2`, `1.3.2.1.ad2`).
  final rawParts = normPack.split(RegExp(r'[.:/\s]+')).where((s) => s.isNotEmpty).toList();
  if (rawParts.isEmpty) return false;
  final targetPositional = _positionalSegments(target);
  if (targetPositional.isEmpty) return false;
  if (rawParts.length != targetPositional.length) return false;

  for (var i = 0; i < rawParts.length; i++) {
    final p = _normSegment(rawParts[i]);
    final t = _normSegment(targetPositional[i]);
    if (p != t) return false;
  }
  return true;
}

bool _sameStructured(ScholasticRef actual, ScholasticRef target, {required bool allowAncestor}) {
  bool eq(String? a, String? b) =>
      a == null || b == null ? a == b : _normSegment(a) == _normSegment(b);

  if (target.liber != null && actual.liber != null && !eq(actual.liber, target.liber)) {
    return false;
  }
  if (target.liber != null && actual.liber == null && target.distinctio == null) {
    return false;
  }
  if (!eq(actual.distinctio, target.distinctio)) return false;
  if (!eq(actual.quaestio, target.quaestio)) return false;
  if (!eq(actual.articulus, target.articulus)) return false;
  if (actual.argumentKind != target.argumentKind) {
    if (!allowAncestor || target.argumentKind == null) return false;
  }
  if (target.argumentNumber != null && !eq(actual.argumentNumber, target.argumentNumber)) {
    return false;
  }
  return true;
}

ScholasticRef? _parseCompactScta(String raw) {
  final m = _compactScta.firstMatch(raw.trim());
  if (m == null) return null;
  ScholasticArgumentKind? argKind;
  String? argNum;
  final tail = m[5]?.toLowerCase();
  if (tail != null && tail.isNotEmpty) {
    if (tail.startsWith('ad')) {
      argKind = ScholasticArgumentKind.reply;
      argNum = _normNum(tail.substring(2));
    } else if (tail.startsWith('arg') || tail.startsWith('obj')) {
      argKind = ScholasticArgumentKind.argumentum;
      argNum = _normNum(tail.substring(3));
    } else if (tail == 'sc') {
      argKind = ScholasticArgumentKind.sedContra;
    } else if (tail == 'corp' || tail == 'co' || tail == 'resp') {
      argKind = ScholasticArgumentKind.corpus;
    }
  }
  final parsed = ScholasticRef(
    liber: m[1] == null ? null : _normPart(m[1]!),
    distinctio: m[2] == null ? null : _normNum(m[2]!),
    quaestio: m[3] == null ? null : _normNum(m[3]!),
    articulus: m[4] == null ? null : _normNum(m[4]!),
    argumentKind: argKind,
    argumentNumber: argNum,
    raw: raw,
  );
  return parsed.isEmpty ? null : parsed;
}

List<String> _positionalSegments(ScholasticRef ref) => [
  if (ref.liber != null) ref.liber!,
  if (ref.distinctio != null) ref.distinctio!,
  if (ref.quaestio != null) ref.quaestio!,
  if (ref.articulus != null) ref.articulus!,
  if (ref.argumentKind != null) _argCode(ref.argumentKind!, ref.argumentNumber),
];

String _normSegment(String s) {
  final low = s.trim().toLowerCase();
  final part = _normPart(low);
  return part.toLowerCase();
}

String _normPart(String s) {
  final cleaned = s.trim().replaceAll('–', '-').replaceAll('—', '-');
  if (cleaned.contains('-')) {
    return cleaned.split('-').map(_normNum).join('-');
  }
  return _normNum(cleaned);
}

String _normNum(String s) {
  final cleaned = s.trim().toLowerCase().replaceAll('.', '');
  if (cleaned == 'prol' || cleaned == 'prologus' || cleaned == 'prolog') return 'prol';
  if (cleaned == 'un' || cleaned == 'unica' || cleaned == 'unicus') return 'un';
  if (RegExp(r'^\d+$').hasMatch(cleaned)) return int.parse(cleaned).toString();
  final roman = _romanToInt(cleaned);
  return roman == null ? cleaned : '$roman';
}

int? _romanToInt(String raw) {
  if (!RegExp(r'^[ivxlcdm]+$').hasMatch(raw)) return null;
  const vals = {'i': 1, 'v': 5, 'x': 10, 'l': 50, 'c': 100, 'd': 500, 'm': 1000};
  var total = 0;
  var prev = 0;
  for (var i = raw.length - 1; i >= 0; i--) {
    final v = vals[raw[i]]!;
    if (v < prev) {
      total -= v;
    } else {
      total += v;
      prev = v;
    }
  }
  return total > 0 ? total : null;
}

String _argCode(ScholasticArgumentKind kind, String? number) => switch (kind) {
  ScholasticArgumentKind.argumentum => number == null ? 'arg' : 'arg$number',
  ScholasticArgumentKind.sedContra => 'sc',
  ScholasticArgumentKind.corpus => 'corp',
  ScholasticArgumentKind.reply => number == null ? 'ad' : 'ad$number',
};

String _argLabel(ScholasticArgumentKind kind, String? number) => switch (kind) {
  ScholasticArgumentKind.argumentum => number == null ? 'arg.' : 'arg. $number',
  ScholasticArgumentKind.sedContra => 'sed contra',
  ScholasticArgumentKind.corpus => 'corp.',
  ScholasticArgumentKind.reply => number == null ? 'ad arg.' : 'ad $number',
};

final _hasMarker = RegExp(
  r'(?:\b(?:lib(?:er)?\.?|dist(?:inctio)?\.?|d\.|q(?:u|uaestio|uestio|q)?\.?|art(?:iculus)?\.?|a\.|arg(?:umentum)?\.?|obj(?:ectio)?\.?|obiectio|sed\s+contra|s\.?c\.?|corp(?:us)?\.?|resp(?:ondeo)?\.?|sol(?:utio)?\.?|ad\s+(?:\d+|[ivx]+|arg))\b)|(?:^l\d+(?:[._-]?d\d+))',
  caseSensitive: false,
);

final _leadingBookWork = RegExp(
  r'^([IVX]+|\d+)\s+(Sent\.?|Ord\.?|Lect\.?|Rep\.?|ST|STh\.?)(?=\s|,|\.|$)',
  caseSensitive: false,
);

final _leadingWork = RegExp(
  r'^(Sent\.?|Ord\.?|Lect\.?|Rep\.?|Quodl\.?|ST|STh\.?|In\s+Sent\.?)\s*([IVX]+(?:-[IVX]+)?|\d+(?:-\d+)?)?(?=\s|,|$)',
  caseSensitive: false,
);

final _leadingPart = RegExp(r'^([IVX]+(?:-[IVX]+)?)(?=\s*,\s*(?:d|q|dist|quaest))');

final _component = RegExp(
  r'\b(lib(?:er)?\.?|l\.|bk\.?|book|dist(?:inctio)?\.?|d\.|dd\.?|quaestio|questio|qu\.?|qq\.?|q\.|articulus|art\.?|a\.|argumentum|arg\.?|obiectio|obj\.?|ad|sed\s+contra|sc\.?|corpus|corp\.?|co\.?|respondeo|resp\.?|solutio|sol\.?)\s*(?:([IVX]+(?:-[IVX]+)?|\d+|prol(?:ogus)?\.?|un(?:ica|icus)?\.?)\b)?',
  caseSensitive: false,
);

final _adArg = RegExp(
  r'\bad\s+(?:arg(?:umentum)?\.?|obj(?:ectio)?\.?)\s*(\d+|[ivx]+)\b',
  caseSensitive: false,
);

final _prologus = RegExp(r'\bprol(?:ogus|og)?\.?\b', caseSensitive: false);

final _compactScta = RegExp(
  r'^(?:l([IVX]+|\d+))?[._-]?(?:d(\d+|prol))?[._-]?(?:q(\d+|un))?[._-]?(?:a(\d+|un))?[._-]?(ad\d+|arg\d+|obj\d+|sc|corp|co|resp)?$',
  caseSensitive: false,
);
