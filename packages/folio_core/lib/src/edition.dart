import 'dart:typed_data';

import 'fold.dart';
import 'pack.dart';
import 'similar.dart';
import 'unicode.dart';

/// How an [AbbreviationRule] matches a token.
enum AbbreviationKind { literal, token, regex }

/// One rule from an `abbreviations.tsv` table (`pattern\texpansion\tkind\tnote`).
class AbbreviationRule {
  AbbreviationRule({
    required this.pattern,
    required this.expansion,
    this.kind = AbbreviationKind.literal,
    this.note = '',
  }) : _regex = kind == AbbreviationKind.regex ? _compileRegex(pattern) : null {
    if (pattern.isEmpty) {
      throw const FormatException('Abbreviation pattern must not be empty');
    }
  }

  final String pattern;
  final String expansion;
  final AbbreviationKind kind;
  final String note;
  final RegExp? _regex;

  String get reason => note.isNotEmpty ? 'abbrev: $note' : 'abbrev: $pattern→$expansion';

  late final String _composed = compose(pattern);

  /// Whether the pattern stands for marks apart from their letters, such as a
  /// bare macron. These are only found where the marks are still apart.
  late final bool _seesMarks = kind == AbbreviationKind.regex
      ? pattern.runes.any(isMark) || _markEscape.hasMatch(pattern)
      : pattern.runes.isNotEmpty && isMark(pattern.runes.first);

  static final _markEscape = RegExp(
    r'\\u\{?0*3[0-6]|\\p\{(M|Mn|Mark|gc=M|gc=Mn)\}',
    caseSensitive: false,
  );

  /// Applies this rule to [word], returning the updated word or [word] if unchanged.
  /// A letter with a mark is the same whether it is one character or two.
  String apply(String word) => _apply(word, compose(word));

  /// As [apply], for a word whose composed form is known.
  String _apply(String word, String composed) {
    for (final form in {
      if (_seesMarks) word,
      composed,
      if (_seesMarks) String.fromCharCodes(decompose(word)),
    }) {
      final next = _replaceIn(form);
      if (next != form) return form == word ? next : compose(next);
    }
    return word;
  }

  String _replaceIn(String word) {
    switch (kind) {
      case AbbreviationKind.literal:
        return word.replaceAll(_composed, expansion);
      case AbbreviationKind.token:
        final caseSensitive = _composed != _composed.toLowerCase();
        if (caseSensitive) {
          return word == _composed ? expansion : word;
        }
        if (word.toLowerCase() != _composed) return word;
        return _matchCase(word, expansion);
      case AbbreviationKind.regex:
        return word.replaceAllMapped(_regex!, (m) => _interpolate(expansion, m));
    }
  }

  static RegExp _compileRegex(String pattern) {
    try {
      return RegExp(pattern, unicode: true);
    } on FormatException catch (e) {
      throw FormatException('Invalid abbreviation regex "$pattern": ${e.message}');
    }
  }
}

/// Parses an `abbreviations.tsv` table (`pattern\texpansion[\tkind[\tnote]]`).
///
/// Blank lines, `#` comments, and an optional `pattern\texpansion` header row
/// are skipped. `kind` defaults to `literal` and may be `literal`, `token`, or
/// `regex`.
List<AbbreviationRule> parseAbbreviationTable(String tsv) {
  final rules = <AbbreviationRule>[];
  final lines = tsv.split(RegExp(r'\r?\n'));
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trimRight();
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    final cells = line.split('\t');
    if (cells.length < 2) {
      throw FormatException('Line ${i + 1}: expected at least 2 tab-separated columns');
    }
    final pattern = cells[0].trim();
    final expansion = cells[1].trim();
    if (rules.isEmpty &&
        pattern.toLowerCase() == 'pattern' &&
        expansion.toLowerCase() == 'expansion') {
      continue;
    }
    final kindRaw = cells.length >= 3 && cells[2].trim().isNotEmpty
        ? cells[2].trim().toLowerCase()
        : 'literal';
    final kind = switch (kindRaw) {
      'literal' => AbbreviationKind.literal,
      'token' => AbbreviationKind.token,
      'regex' => AbbreviationKind.regex,
      _ => throw FormatException(
        'Line ${i + 1}: unknown abbreviation kind "$kindRaw" (use literal, token, or regex)',
      ),
    };
    final note = cells.length >= 4 ? cells.sublist(3).join('\t').trim() : '';
    rules.add(AbbreviationRule(pattern: pattern, expansion: expansion, kind: kind, note: note));
  }
  return rules;
}

/// One reviewed row from a `spelling-map.tsv` table (`form\tedition[\treason]`).
///
/// Rules match a word prefix unless [form] ends with `$` (whole word). A rule
/// whose [edition] is `KEEP` (or identical to the stem) shields longer words
/// from shorter prefix rules (for example `coetern\tKEEP` shields *coeternus*
/// from `coeter\tceter`). A capitalised [form] matches case-sensitively so
/// proper names can be targeted or protected without touching common words.
class SpellingRule {
  SpellingRule({required this.form, required this.edition, this.reason = ''})
    : isWholeWord = form.endsWith(r'$'),
      stem = compose(form.endsWith(r'$') ? form.substring(0, form.length - 1) : form) {
    if (stem.isEmpty) {
      throw const FormatException('Spelling rule form must not be empty');
    }
  }

  final String form;
  final String edition;
  final String reason;
  final bool isWholeWord;
  final String stem;

  bool get isKeep => edition == 'KEEP' || edition == form || edition == stem;
  bool get isCaseSensitive => stem != stem.toLowerCase();

  String get label => reason.isNotEmpty ? 'spelling: $reason' : 'spelling: $form→$edition';

  /// A letter with a mark is the same whether it is one character or two.
  bool matches(String word) {
    word = compose(word);
    if (isCaseSensitive) {
      return isWholeWord ? word == stem : word.startsWith(stem);
    }
    final lowWord = word.toLowerCase();
    final lowStem = stem.toLowerCase();
    return isWholeWord ? lowWord == lowStem : lowWord.startsWith(lowStem);
  }

  String apply(String word) {
    if (isKeep) return word;
    word = compose(word);
    final prefix = word.substring(0, stem.length);
    final rest = word.substring(stem.length);
    final replacement = isCaseSensitive ? edition : _matchCase(prefix, edition);
    return '$replacement$rest';
  }
}

/// Parses a `spelling-map.tsv` table (`form\tedition[\treason]`).
List<SpellingRule> parseSpellingMap(String tsv) {
  final rules = <SpellingRule>[];
  final lines = tsv.split(RegExp(r'\r?\n'));
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trimRight();
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    final cells = line.split('\t');
    if (cells.length < 2) {
      throw FormatException('Line ${i + 1}: expected at least 2 tab-separated columns');
    }
    final form = cells[0].trim();
    final edition = cells[1].trim();
    if (rules.isEmpty && form.toLowerCase() == 'form' && edition.toLowerCase() == 'edition') {
      continue;
    }
    final reason = cells.length >= 3 ? cells.sublist(2).join('\t').trim() : '';
    rules.add(SpellingRule(form: form, edition: edition, reason: reason));
  }
  return rules;
}

/// Parses an allowlist of proper names or protected forms (one per line, or
/// comma-separated, ignoring `#` comments).
Set<String> parseAllowList(String text) {
  final out = <String>{};
  for (final line in text.split(RegExp(r'\r?\n'))) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    for (final part in trimmed.split(',')) {
      final token = part.trim();
      if (token.isNotEmpty) out.add(token);
    }
  }
  return out;
}

/// One auditable token change produced by [expandDiplomatic].
class ExpansionChange {
  const ExpansionChange({
    required this.passage,
    required this.token,
    required this.ref,
    required this.before,
    required this.after,
    required this.reason,
  });

  final int passage;
  final int token;
  final String ref;
  final String before;
  final String after;
  final String reason;
}

/// Output of [expandDiplomatic]: updated pack bytes (with a separate `edition`
/// layer while keeping `text` strictly diplomatic) and the full change log.
class ExpansionResult {
  const ExpansionResult({
    required this.bytes,
    required this.pack,
    required this.changes,
    required this.countsByReason,
  });

  final Uint8List bytes;
  final Pack pack;
  final List<ExpansionChange> changes;
  final Map<String, int> countsByReason;
}

const _provenancePrefix = 'Edition layer expanded deterministically';

/// Builds a new pack with an [editionLayer] derived deterministically from
/// [pack]'s diplomatic `text` layer, leaving `text` untouched.
///
/// Steps run in fixed order on each token:
/// 1. Long-s normalisation (`ſ` → `s`) when [normaliseLongS] is true.
/// 2. Typographic ligature expansion (`æ`, `œ`, `ﬁ`, `ﬂ`, `ﬀ`, `ﬃ`, `ﬄ`, `ﬅ`,
///    `ﬆ`) when [expandLigatures] is true.
/// 3. [abbreviations] in table order.
/// 4. Optional vocalic `V` → `U` normalisation in all-caps Latin words when
///    [normaliseCapitalV] is true.
/// 5. Longest-matching rule from [spelling], respecting `KEEP` rows and
///    [allowNames].
ExpansionResult expandDiplomatic(
  Pack pack, {
  List<AbbreviationRule> abbreviations = const [],
  List<SpellingRule> spelling = const [],
  Set<String> allowNames = const {},
  bool normaliseLongS = true,
  bool expandLigatures = true,
  bool normaliseCapitalV = false,
  String? provenance,
}) {
  final orderedSpelling = List<SpellingRule>.of(spelling)
    ..sort((a, b) {
      final byLen = b.stem.length.compareTo(a.stem.length);
      if (byLen != 0) return byLen;
      if (a.isWholeWord != b.isWholeWord) return a.isWholeWord ? -1 : 1;
      if (a.isKeep != b.isKeep) return a.isKeep ? -1 : 1;
      return a.form.compareTo(b.form);
    });

  final exactAllow = <String>{};
  final lowerAllow = <String>{};
  for (final name in allowNames) {
    exactAllow.add(name);
    if (name == name.toLowerCase()) lowerAllow.add(name);
  }
  bool isAllowed(String w) => exactAllow.contains(w) || lowerAllow.contains(w.toLowerCase());

  final textLayer = pack.layer('text')!;
  final edition = List<String>.filled(pack.tokenCount, '');
  final changes = <ExpansionChange>[];
  final countsByReason = <String, int>{};

  for (var p = 0; p < pack.passageCount; p++) {
    final ref = pack.refs[p];
    for (var t = pack.start(p); t < pack.end(p); t++) {
      final original = textLayer.value(t);
      var current = original;
      final reasons = <String>[];

      if (normaliseLongS && current.contains('\u017F')) {
        current = current.replaceAll('\u017F', 's');
        reasons.add('long-s');
      }

      if (expandLigatures) {
        final next = _expandLigatures(current);
        if (next != current) {
          current = next;
          reasons.add('ligature');
        }
      }

      var composed = abbreviations.isEmpty ? current : compose(current);
      for (final rule in abbreviations) {
        final next = rule._apply(current, composed);
        if (next != current) {
          current = next;
          composed = compose(next);
          reasons.add(rule.reason);
        }
      }

      if (normaliseCapitalV) {
        final next = _normaliseCapitalVWord(current);
        if (next != current) {
          current = next;
          reasons.add('capital-v');
        }
      }

      if (orderedSpelling.isNotEmpty && !isAllowed(current)) {
        for (final rule in orderedSpelling) {
          if (!rule.matches(current)) continue;
          if (!rule.isKeep) {
            final next = rule.apply(current);
            if (next != current) {
              current = next;
              reasons.add(rule.label);
            }
          }
          break;
        }
      }

      edition[t] = current;
      if (current != original) {
        final reason = reasons.join('; ');
        changes.add(
          ExpansionChange(
            passage: p,
            token: t,
            ref: ref,
            before: original,
            after: current,
            reason: reason,
          ),
        );
        for (final r in reasons) {
          countsByReason[r] = (countsByReason[r] ?? 0) + 1;
        }
      }
    }
  }

  final noteParts = <String>[
    if (normaliseLongS) 'long-s',
    if (expandLigatures) 'ligatures',
    if (abbreviations.isNotEmpty) '${abbreviations.length} abbreviation rules',
    if (normaliseCapitalV) 'capital-v',
    if (spelling.isNotEmpty) '${spelling.length} spelling rules',
  ];
  final note =
      provenance ??
      '$_provenancePrefix (${noteParts.isEmpty ? 'no rules' : noteParts.join(', ')}; '
          '${changes.length} tokens changed; diplomatic text unchanged).';

  final notes = [
    for (final n in pack.info.notes)
      if (!n.startsWith(_provenancePrefix)) n,
    note,
  ];
  final builder = PackBuilder.from(pack, info: pack.info.withNotes(notes))
    ..layer(editionLayer, edition);
  final bytes = builder.build();
  return ExpansionResult(
    bytes: bytes,
    pack: Pack.open(bytes),
    changes: changes,
    countsByReason: countsByReason,
  );
}

/// Mechanical orthography or transcription issue category detected by [screenPack].
enum ScreenKind { abbrevMark, longS, ligature, strayScript, hyphenSeam, capitalV }

/// One mechanical QA finding in a pack layer.
class ScreenFinding {
  const ScreenFinding({
    required this.passage,
    required this.token,
    required this.ref,
    required this.word,
    required this.kind,
    required this.match,
    required this.detail,
  });

  final int passage;
  final int token;
  final String ref;
  final String word;
  final ScreenKind kind;
  final String match;
  final String detail;
}

/// Summary of mechanical QA checks from [screenPack].
class ScreenReport {
  const ScreenReport({
    required this.packId,
    required this.layer,
    required this.tokenCount,
    required this.findings,
    required this.counts,
  });

  final String packId;
  final String layer;
  final int tokenCount;
  final List<ScreenFinding> findings;
  final Map<ScreenKind, int> counts;
}

/// Runs mechanical orthography and transcription QA checks over [pack].
///
/// Checks [layer] (`text` by default, or `edition` to verify an expanded layer)
/// for leftover abbreviation marks, long-s (`ſ`), typographic ligatures, mixed
/// scripts within a single word (such as Cyrillic OCR homoglyphs), dangling
/// line/page-break hyphens, and vocalic `V` in all-caps Latin words.
ScreenReport screenPack(
  Pack pack, {
  String layer = 'text',
  Set<String> allow = const {},
  Set<ScreenKind>? kinds,
}) {
  final target = pack.layer(layer);
  if (target == null) {
    throw ArgumentError('Pack "${pack.info.id}" has no layer "$layer"');
  }
  final afterLayer = pack.layer('after');
  final active = kinds ?? ScreenKind.values.toSet();
  final lang = pack.info.language.toLowerCase().split('-').first;
  final family = familyOf(lang);
  final latinLike =
      family == 'latin' ||
      family == 'german' ||
      const {'en', 'fr', 'it', 'es', 'pt', 'nl', 'pl'}.contains(lang);
  final isLatin = family == 'latin';

  final findings = <ScreenFinding>[];
  final counts = <ScreenKind, int>{};

  void add(int p, int t, String ref, String word, ScreenKind kind, String match, String detail) {
    findings.add(
      ScreenFinding(
        passage: p,
        token: t,
        ref: ref,
        word: word,
        kind: kind,
        match: match,
        detail: detail,
      ),
    );
    counts[kind] = (counts[kind] ?? 0) + 1;
  }

  final checkAbbrev = active.contains(ScreenKind.abbrevMark);
  final checkLongS = active.contains(ScreenKind.longS);
  final checkLigature = active.contains(ScreenKind.ligature);
  final checkStrayScript = active.contains(ScreenKind.strayScript);
  final checkHyphen = active.contains(ScreenKind.hyphenSeam);
  final checkCapitalV = active.contains(ScreenKind.capitalV) && latinLike;

  // Precompute per-term findings once across the vocabulary instead of running
  // regular expressions and script scans on every token occurrence.
  final termCount = target.terms.length;
  // 0 = clean, 1 = skipped (empty or allowed), 2 = has _TermScreen entry.
  final termFlags = Uint8List(termCount);
  final termInfo = List<_TermScreen?>.filled(termCount, null);
  for (var id = 0; id < termCount; id++) {
    final word = target.terms[id];
    if (word.isEmpty || allow.contains(word)) {
      termFlags[id] = 1;
      continue;
    }

    (String, String)? abbrev;
    var needsAfterQ = false;
    if (checkAbbrev) {
      final (found, checkAfterQ) = _findAbbrevWord(word, latinLike: latinLike, isLatin: isLatin);
      abbrev = found;
      needsAfterQ = checkAfterQ;
    }
    final longS = checkLongS && word.contains('\u017F');
    final ligature = checkLigature ? (_ligatureRe.firstMatch(word)?[0]) : null;
    final strayScript = checkStrayScript ? _mixedScriptsDetail(word) : null;
    final hyphen = checkHyphen ? _wordHyphenSeam(word) : null;
    String? capitalV;
    if (checkCapitalV) {
      final normalised = _normaliseCapitalVWord(word);
      if (normalised != word) {
        capitalV = 'vocalic V in capitals (→ $normalised)';
      }
    }

    if (abbrev != null ||
        needsAfterQ ||
        longS ||
        ligature != null ||
        strayScript != null ||
        hyphen != null ||
        capitalV != null) {
      termFlags[id] = 2;
      termInfo[id] = _TermScreen(
        word: word,
        abbrev: abbrev,
        needsAfterQ: needsAfterQ,
        longS: longS,
        ligature: ligature,
        strayScript: strayScript,
        hyphen: hyphen,
        capitalV: capitalV,
      );
    }
  }

  for (var p = 0; p < pack.passageCount; p++) {
    final ref = pack.refs[p];
    final start = pack.start(p);
    final end = pack.end(p);
    final lastToken = end - 1;
    for (var t = start; t < end; t++) {
      final id = target.id(t);
      final flag = termFlags[id];
      if (flag == 1) continue;
      if (flag == 0) {
        if (checkHyphen && t == lastToken && afterLayer != null) {
          final seam = _afterHyphenSeam(afterLayer.value(t));
          if (seam != null) {
            add(
              p,
              t,
              ref,
              target.terms[id],
              ScreenKind.hyphenSeam,
              seam,
              'unjoined line/page-break hyphen',
            );
          }
        }
        continue;
      }

      final info = termInfo[id]!;
      final word = info.word;
      if (info.needsAfterQ) {
        if (afterLayer != null && afterLayer.value(t).startsWith(';')) {
          add(p, t, ref, word, ScreenKind.abbrevMark, 'q;', 'enclitic q; abbreviation');
        } else if (info.abbrev case final abbrev?) {
          add(p, t, ref, word, ScreenKind.abbrevMark, abbrev.$1, abbrev.$2);
        }
      } else if (info.abbrev case final abbrev?) {
        add(p, t, ref, word, ScreenKind.abbrevMark, abbrev.$1, abbrev.$2);
      }

      if (info.longS) {
        add(p, t, ref, word, ScreenKind.longS, '\u017F', 'long s (ſ)');
      }

      if (info.ligature case final lig?) {
        add(p, t, ref, word, ScreenKind.ligature, lig, 'typographic ligature');
      }

      if (info.strayScript case final detail?) {
        add(p, t, ref, word, ScreenKind.strayScript, word, detail);
      }

      if (info.hyphen case final seam?) {
        add(p, t, ref, word, ScreenKind.hyphenSeam, seam, 'unjoined line/page-break hyphen');
      } else if (checkHyphen && t == lastToken && afterLayer != null) {
        final seam = _afterHyphenSeam(afterLayer.value(t));
        if (seam != null) {
          add(p, t, ref, word, ScreenKind.hyphenSeam, seam, 'unjoined line/page-break hyphen');
        }
      }

      if (info.capitalV case final detail?) {
        add(p, t, ref, word, ScreenKind.capitalV, word, detail);
      }
    }
  }

  return ScreenReport(
    packId: pack.info.id,
    layer: layer,
    tokenCount: pack.tokenCount,
    findings: findings,
    counts: counts,
  );
}

/// A group of distinct spellings within one pack that share the same
/// historical [spellingKey], such as `inhaerentia` (12) and `inherentia` (3).
class SpellingCandidate {
  const SpellingCandidate({required this.key, required this.forms});

  final String key;

  /// Surface forms sorted most frequent first.
  final List<(String form, int count)> forms;

  int get total => forms.fold(0, (sum, e) => sum + e.$2);

  /// Count of the second-most-frequent spelling, used to rank review priority.
  int get secondaryCount => forms.length > 1 ? forms[1].$2 : 0;
}

/// Discovers intra-text spelling variants in [pack] for house-map review.
///
/// Groups lowercase word forms that fold to the same [spellingKey] and returns
/// groups where at least two spellings appear at least [floor] times, sorted by
/// secondary-form frequency descending.
List<SpellingCandidate> spellingCandidates(
  Pack pack, {
  String layer = 'text',
  int floor = 2,
  Set<String> allow = const {},
}) {
  final target = pack.layer(layer);
  if (target == null) {
    throw ArgumentError('Pack "${pack.info.id}" has no layer "$layer"');
  }
  final lang = pack.info.language;
  final counts = <String, int>{};
  final termCount = target.terms.length;
  Uint32List? rawCounts;
  if (!target.indexed) {
    rawCounts = Uint32List(termCount);
    for (var t = 0; t < pack.tokenCount; t++) {
      rawCounts[target.id(t)]++;
    }
  }
  for (var id = 0; id < termCount; id++) {
    final n = target.indexed ? target.count(id) : rawCounts![id];
    if (n == 0) continue;
    final raw = target.terms[id];
    if (raw.length < 3 || allow.contains(raw) || !_wordLettersRe.hasMatch(raw)) continue;
    final low = raw.toLowerCase();
    if (allow.contains(low)) continue;
    counts[low] = (counts[low] ?? 0) + n;
  }

  final groups = <String, List<(String, int)>>{};
  for (final entry in counts.entries) {
    final folded = fold(entry.key, lang);
    if (folded.length < 3) continue;
    final key = spellingKey(folded, lang);
    if (key.length < 2) continue;
    groups.putIfAbsent(key, () => []).add((entry.key, entry.value));
  }

  final out = <SpellingCandidate>[];
  for (final entry in groups.entries) {
    final forms = entry.value
      ..sort((a, b) {
        final byCount = b.$2.compareTo(a.$2);
        return byCount != 0 ? byCount : a.$1.compareTo(b.$1);
      });
    if (forms.length < 2) continue;
    final qualifying = forms.where((f) => f.$2 >= floor).length;
    if (qualifying < 2) continue;
    out.add(SpellingCandidate(key: entry.key, forms: forms));
  }

  out.sort((a, b) {
    final bySec = b.secondaryCount.compareTo(a.secondaryCount);
    if (bySec != 0) return bySec;
    final byTotal = b.total.compareTo(a.total);
    if (byTotal != 0) return byTotal;
    return a.key.compareTo(b.key);
  });
  return out;
}

// ---------------------------------------------------------------------------
// Internal helpers
// ---------------------------------------------------------------------------

final _wordLettersRe = RegExp(r'^\p{L}+$', unicode: true);
final _ligatureRe = RegExp(r'[æÆœŒﬁﬂﬀﬃﬄﬅﬆ]');
final _allCapsLatinRe = RegExp(r'^[A-Z]{3,}$');
final _romanNumeralRe = RegExp(r'^[IVXLCDM]+$');
final _abbrevExtRe = RegExp(r'[\uA720-\uA7FF\u204A\u0363-\u036F\u1DD1-\u1DF5]');
final _latinCombiningRe = RegExp(r'[\u0303\u0304\u0305]');
final _nasalVowelRe = RegExp(r'[āēīōūĀĒĪŌŪãẽĩõũÃẼĨÕŨ]');
final _latinOnlyAbbrevRe = RegExp(r'[ñÑęĘ]');

const _ligatureMap = {
  'ﬁ': 'fi',
  'ﬂ': 'fl',
  'ﬀ': 'ff',
  'ﬃ': 'ffi',
  'ﬄ': 'ffl',
  'ﬅ': 'st',
  'ﬆ': 'st',
  'æ': 'ae',
  'œ': 'oe',
};

String _expandLigatures(String word) {
  if (!_ligatureRe.hasMatch(word)) return word;
  final allCaps = word == word.toUpperCase() && word != word.toLowerCase();
  final out = StringBuffer();
  for (var i = 0; i < word.length; i++) {
    final ch = word[i];
    if (ch == 'Æ') {
      out.write(allCaps ? 'AE' : 'Ae');
    } else if (ch == 'Œ') {
      out.write(allCaps ? 'OE' : 'Oe');
    } else {
      out.write(_ligatureMap[ch] ?? ch);
    }
  }
  return out.toString();
}

String _matchCase(String source, String target) {
  if (target.isEmpty || source.isEmpty) return target;
  final isUpper = source == source.toUpperCase() && source != source.toLowerCase();
  if (isUpper && source.length > 1) return target.toUpperCase();
  final first = source[0];
  final isTitle = first == first.toUpperCase() && first != first.toLowerCase();
  if (isTitle) {
    return target[0].toUpperCase() + target.substring(1);
  }
  return target;
}

String _interpolate(String template, Match match) {
  final out = StringBuffer();
  for (var i = 0; i < template.length; i++) {
    if (template[i] == r'$' && i + 1 < template.length) {
      final next = template[i + 1];
      if (next == r'$') {
        out.write(r'$');
        i++;
        continue;
      }
      if (next == '{') {
        final close = template.indexOf('}', i + 2);
        if (close > i + 2) {
          final group = int.tryParse(template.substring(i + 2, close));
          if (group != null && group >= 0 && group <= match.groupCount) {
            out.write(match.group(group) ?? '');
            i = close;
            continue;
          }
        }
      }
      final digit = next.codeUnitAt(0) - 0x30;
      if (digit >= 0 && digit <= 9 && digit <= match.groupCount) {
        out.write(match.group(digit) ?? '');
        i++;
        continue;
      }
    }
    out.write(template[i]);
  }
  return out.toString();
}

bool _isLatinVowel(int codeUnit) =>
    codeUnit == 0x41 || // A
    codeUnit == 0x45 || // E
    codeUnit == 0x49 || // I
    codeUnit == 0x4F || // O
    codeUnit == 0x55 || // U
    codeUnit == 0x59; // Y

String _normaliseCapitalVWord(String word) {
  if (!word.contains('V') || !_allCapsLatinRe.hasMatch(word) || _romanNumeralRe.hasMatch(word)) {
    return word;
  }
  final codes = word.codeUnits.toList();
  var changed = false;
  for (var i = 0; i < codes.length; i++) {
    if (codes[i] != 0x56) continue; // 'V'
    final prev = i > 0 ? codes[i - 1] : 0;
    final next = i + 1 < codes.length ? codes[i + 1] : 0;
    final afterQ = prev == 0x51; // Q + V
    final initialBeforeConsonant = i == 0 && next != 0 && !_isLatinVowel(next) && next != 0x56;
    final betweenConsonants =
        prev != 0 &&
        !_isLatinVowel(prev) &&
        prev != 0x56 &&
        (next == 0 || (!_isLatinVowel(next) && next != 0x56));
    final beforeFinalEnding =
        i == codes.length - 2 &&
        (next == 0x53 || next == 0x4D || next == 0x52 || next == 0x4E || next == 0x54);
    if (afterQ || initialBeforeConsonant || betweenConsonants || beforeFinalEnding) {
      codes[i] = 0x55; // 'U'
      changed = true;
    }
  }
  return changed ? String.fromCharCodes(codes) : word;
}

class _TermScreen {
  const _TermScreen({
    required this.word,
    required this.abbrev,
    required this.needsAfterQ,
    required this.longS,
    required this.ligature,
    required this.strayScript,
    required this.hyphen,
    required this.capitalV,
  });

  final String word;
  final (String, String)? abbrev;
  final bool needsAfterQ;
  final bool longS;
  final String? ligature;
  final String? strayScript;
  final String? hyphen;
  final String? capitalV;
}

/// Evaluates the word-only portion of abbreviation screening and reports
/// whether an enclitic `q`/`Q` + `;` check against `after` is still needed.
((String, String)?, bool) _findAbbrevWord(
  String word, {
  required bool latinLike,
  required bool isLatin,
}) {
  final ext = _abbrevExtRe.firstMatch(word);
  if (ext != null) return ((ext[0]!, 'medieval abbreviation glyph'), false);
  if (word.contains('q;') || word.contains('Q;')) {
    return (('q;', 'enclitic q; abbreviation'), false);
  }
  final endsWithQ = word.endsWith('q') || word.endsWith('Q');
  if (!latinLike) return (null, endsWithQ);
  final comb = _latinCombiningRe.firstMatch(word);
  if (comb != null) return ((comb[0]!, 'combining nasal/abbreviation bar'), endsWithQ);
  final nasal = _nasalVowelRe.firstMatch(word);
  if (nasal != null) return ((nasal[0]!, 'nasal/macron abbreviation vowel'), endsWithQ);
  if (isLatin) {
    final latOnly = _latinOnlyAbbrevRe.firstMatch(word);
    if (latOnly != null) return ((latOnly[0]!, 'medieval Latin abbreviation glyph'), endsWithQ);
  }
  return (null, endsWithQ);
}

// Script bitmask in alphabetical order: arabic, cyrillic, greek, hebrew, latin.
const _scriptNames = ['arabic', 'cyrillic', 'greek', 'hebrew', 'latin'];

String? _mixedScriptsDetail(String word) {
  var mask = 0;
  for (var i = 0; i < word.length; i++) {
    final c = word.codeUnitAt(i);
    if ((c >= 0x0041 && c <= 0x005A) ||
        (c >= 0x0061 && c <= 0x007A) ||
        (c >= 0x00C0 && c <= 0x024F && c != 0x00D7 && c != 0x00F7) ||
        (c >= 0x1E00 && c <= 0x1EFF)) {
      mask |= 1 << 4;
    } else if ((c >= 0x0370 && c <= 0x03FF) || (c >= 0x1F00 && c <= 0x1FFF)) {
      mask |= 1 << 2;
    } else if (c >= 0x0400 && c <= 0x052F) {
      mask |= 1 << 1;
    } else if (c >= 0x05D0 && c <= 0x05EA) {
      mask |= 1 << 3;
    } else if ((c >= 0x0621 && c <= 0x064A) || (c >= 0x0671 && c <= 0x06D3)) {
      mask |= 1 << 0;
    }
  }
  if ((mask & (mask - 1)) == 0) return null;
  final buf = StringBuffer('mixed scripts (');
  var first = true;
  for (var bit = 0; bit < _scriptNames.length; bit++) {
    if ((mask & (1 << bit)) != 0) {
      if (!first) buf.write('+');
      buf.write(_scriptNames[bit]);
      first = false;
    }
  }
  buf.write(')');
  return buf.toString();
}

const _hyphenChars = {'-', '\u2010', '\u2011', '\u2E17'};

String? _wordHyphenSeam(String word) {
  if (word.length > 1) {
    final last = word[word.length - 1];
    if (_hyphenChars.contains(last)) return last;
  }
  return null;
}

String? _afterHyphenSeam(String after) {
  final trimmed = after.trim();
  if (trimmed.isNotEmpty) {
    final last = trimmed[trimmed.length - 1];
    if (_hyphenChars.contains(last)) return last;
  }
  return null;
}

final _hasDiplomatic = Expando<bool>();

/// Whether [pack] carries EpiDoc/diplomatic editorial annotations (`supplied`,
/// `unclear`, `gap`, `alternative`, or line milestones) that distinguish a
/// diplomatic rendering from a normalised reading view.
bool hasDiplomaticAnnotations(Pack pack) => _hasDiplomatic[pack] ??= pack.annotations.any(
  (a) =>
      a.type == 'supplied' ||
      a.type == 'unclear' ||
      a.type == 'gap' ||
      a.type == 'alternative' ||
      (a.type == 'milestone' && a.data['unit'] == 'line'),
);

/// Formats a TEI/EpiDoc `<gap>` annotation using standard Leiden signs.
String formatLeidenGap(Map<String, String> data) {
  final qty = int.tryParse(data['quantity'] ?? '');
  final unit = data['unit'] ?? '';
  if (qty != null && qty > 0) {
    if (unit == 'character' && qty <= 6) return '[${'.' * qty}]';
    return '[.$qty.]';
  }
  return '[…]';
}

/// Applies Leiden diplomatic notation to a single token [word] at index [token]
/// in [passage]: combining underdots (`\u0323`) for `<unclear>`, square brackets
/// `[...]` for `<supplied>`, parentheses `(...)` for `<ex>` abbreviations, and
/// mid-word line-break markers for `<lb break="no"/>`.
String formatLeidenToken(
  Pack pack,
  int passage,
  int token,
  String word,
  List<Annotation> annotations,
) {
  if (word.isEmpty || annotations.isEmpty) return word;
  final uncertain = List<bool>.filled(word.length, false);
  final opens = <int, StringBuffer>{};
  final closes = <int, StringBuffer>{};
  final breaks = <int, StringBuffer>{};
  final refPrefix = '${pack.refs[passage]}.';

  for (final a in annotations) {
    if (a.type == 'unclear' && a.start <= token && token < a.end) {
      final single = a.start == token && a.end == token + 1;
      final from = single ? (int.tryParse(a.data['from'] ?? '') ?? 0) : 0;
      final to = single ? (int.tryParse(a.data['to'] ?? '') ?? word.length) : word.length;
      final lo = from.clamp(0, word.length);
      final hi = to.clamp(lo, word.length);
      for (var i = lo; i < hi; i++) {
        uncertain[i] = true;
      }
    } else if (a.type == 'supplied' && a.start <= token && token < a.end) {
      final abbrev = a.data['reason'] == 'abbreviation';
      final openMark = abbrev ? '(' : '[';
      final closeMark = abbrev ? ')' : ']';
      final single = a.start == token && a.end == token + 1;
      if (single && a.data.containsKey('from') && a.data.containsKey('to')) {
        final lo = (int.tryParse(a.data['from']!) ?? 0).clamp(0, word.length);
        final hi = (int.tryParse(a.data['to']!) ?? word.length).clamp(lo, word.length);
        if (hi > lo) {
          (opens[lo] ??= StringBuffer()).write(openMark);
          (closes[hi] ??= StringBuffer()).write(closeMark);
        }
      } else {
        if (token == a.start) (opens[0] ??= StringBuffer()).write(openMark);
        if (token == a.end - 1) (closes[word.length] ??= StringBuffer()).write(closeMark);
      }
    } else if (a.type == 'milestone' &&
        a.data['unit'] == 'line' &&
        a.start == token &&
        a.end == token &&
        a.data['at'] != null) {
      final at = int.tryParse(a.data['at']!) ?? -1;
      if (at > 0 && at < word.length) {
        var n = a.data['n'] ?? '';
        if (n.startsWith(refPrefix)) n = n.substring(refPrefix.length);
        (breaks[at] ??= StringBuffer()).write(n.isEmpty ? '-\n' : '-\n$n ');
      }
    }
  }

  if (opens.isEmpty && closes.isEmpty && breaks.isEmpty && !uncertain.any((u) => u)) {
    return word;
  }
  final out = StringBuffer();
  for (var i = 0; i <= word.length; i++) {
    if (closes[i] case final c?) out.write(c);
    if (breaks[i] case final b?) out.write(b);
    if (opens[i] case final o?) out.write(o);
    if (i < word.length) {
      final ch = word[i];
      out.write(ch);
      if (uncertain[i] && !isMark(word.codeUnitAt(i))) {
        out.write('\u0323');
      }
    }
  }
  return '$out';
}
