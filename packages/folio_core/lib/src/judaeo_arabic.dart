import 'fold.dart';

/// Whether [language] is Judaeo-Arabic (`jrb`, with optional subtags).
bool isJudaeoArabic(String language) => language.split('-').first == 'jrb';

/// Diacritic convention used when rendering Arabic into Judaeo-Arabic Hebrew script.
enum JudaeoArabicDotStyle {
  /// Classical Blau convention using Hebrew upper dot (`U+05C4`, e.g. `גׄ` for `ج`,
  /// `ג` for `غ`, `דׄ` for `ذ`, `כׄ` for `خ`, `צׄ` for `ض`, `טׄ` for `ظ`, `תׄ` for `ث`,
  /// `הׄ` for `ة`).
  blauUpperDot,

  /// Geresh convention (`U+05F3`, e.g. `ג׳` for `ج`, `ע׳` for `غ`, `ד׳` for `ذ`,
  /// `כ׳` for `خ`, `צ׳` for `ض`, `ט׳` for `ظ`, `ת׳` for `ث`, `ה׳` for `ة`).
  geresh,

  /// Undotted Hebrew letters without diacritic marks (exposes all ambiguities).
  plain,
}

/// Classification of one reversible segment in a [JudaeoArabicView].
enum JudaeoArabicSegmentKind { letter, finalForm, dotted, mark, preserved }

/// One lossless mapping unit between [sourceText] and [renderedText].
class JudaeoArabicSegment {
  const JudaeoArabicSegment({
    required this.sourceStart,
    required this.sourceEnd,
    required this.renderedStart,
    required this.renderedEnd,
    required this.sourceText,
    required this.renderedText,
    required this.kind,
    this.alternatives = const [],
  });

  final int sourceStart, sourceEnd, renderedStart, renderedEnd;
  final String sourceText, renderedText;
  final JudaeoArabicSegmentKind kind;

  /// Candidate readings when [sourceText] is ambiguous (length > 1), or empty when unambiguous.
  final List<String> alternatives;

  bool get ambiguous => alternatives.length > 1;
}

/// An explicitly exposed ambiguous conversion inside a [JudaeoArabicView].
class JudaeoArabicAmbiguity {
  const JudaeoArabicAmbiguity({
    required this.sourceStart,
    required this.sourceEnd,
    required this.renderedStart,
    required this.renderedEnd,
    required this.sourceText,
    required this.renderedText,
    required this.alternatives,
  });

  final int sourceStart, sourceEnd, renderedStart, renderedEnd;
  final String sourceText, renderedText;
  final List<String> alternatives;

  /// Human-readable summary such as `צ → ص / ض`.
  String get summary => '$sourceText → ${alternatives.join(' / ')}';
}

/// A reversible script view of a Judaeo-Arabic or Arabic text.
///
/// The original [source] code points, final forms, marks and mixed-script text
/// are preserved untouched in [segments]; [restore] reconstructs the exact
/// original [source] string code-point for code-point.
class JudaeoArabicView {
  JudaeoArabicView({required this.source, required this.rendered, required this.segments})
    : ambiguities = List.unmodifiable([
        for (final s in segments)
          if (s.ambiguous)
            JudaeoArabicAmbiguity(
              sourceStart: s.sourceStart,
              sourceEnd: s.sourceEnd,
              renderedStart: s.renderedStart,
              renderedEnd: s.renderedEnd,
              sourceText: s.sourceText,
              renderedText: s.renderedText,
              alternatives: s.alternatives,
            ),
      ]);

  final String source;
  final String rendered;
  final List<JudaeoArabicSegment> segments;
  final List<JudaeoArabicAmbiguity> ambiguities;

  bool get hasAmbiguities => ambiguities.isNotEmpty;

  /// Exact round-trip reconstruction of [source] from [segments].
  String restore() {
    final out = StringBuffer();
    for (final s in segments) {
      out.write(s.sourceText);
    }
    return out.toString();
  }

  /// Maps a UTF-16 offset in [rendered] back to the corresponding start offset in [source].
  int sourceOffsetAt(int renderedOffset) {
    if (renderedOffset <= 0 || segments.isEmpty) return 0;
    if (renderedOffset >= rendered.length) return source.length;
    for (final s in segments) {
      if (renderedOffset >= s.renderedStart && renderedOffset < s.renderedEnd) {
        return s.sourceStart;
      }
    }
    return source.length;
  }

  /// Maps a UTF-16 offset in [source] forward to the corresponding start offset in [rendered].
  int renderedOffsetAt(int sourceOffset) {
    if (sourceOffset <= 0 || segments.isEmpty) return 0;
    if (sourceOffset >= source.length) return rendered.length;
    for (final s in segments) {
      if (sourceOffset >= s.sourceStart && sourceOffset < s.sourceEnd) {
        return s.renderedStart;
      }
    }
    return rendered.length;
  }
}

bool _isHebrewLetter(int cu) => cu >= 0x05D0 && cu <= 0x05EA;
bool _isHebrewFinal(int cu) =>
    cu == 0x05DA || cu == 0x05DD || cu == 0x05DF || cu == 0x05E3 || cu == 0x05E5;
bool _isHebrewMark(int cu) =>
    (cu >= 0x0591 && cu <= 0x05C7) && cu != 0x05BE && cu != 0x05C0 && cu != 0x05C3 && cu != 0x05C6;
bool _isDottedPairBase(int cu) =>
    cu == 0x05D2 || // ג
    cu == 0x05D3 || // ד
    cu == 0x05D4 || // ה
    cu == 0x05D8 || // ט
    cu == 0x05DA || // ך
    cu == 0x05DB || // כ
    cu == 0x05E2 || // ע
    cu == 0x05E5 || // ץ
    cu == 0x05E6 || // צ
    cu == 0x05EA; // ת

bool _isArabicLetter(int cu) =>
    (cu >= 0x0621 && cu <= 0x063A) || (cu >= 0x0641 && cu <= 0x064A) || cu == 0x0671;
bool _isArabicMark(int cu) =>
    (cu >= 0x064B && cu <= 0x065F) ||
    cu == 0x0670 ||
    cu == 0x0640 ||
    (cu >= 0x06D6 && cu <= 0x06ED);

bool _containsArabic(String s) {
  for (var i = 0; i < s.length; i++) {
    if (_isArabicLetter(s.codeUnitAt(i))) return true;
  }
  return false;
}

bool _containsHebrew(String s) {
  for (var i = 0; i < s.length; i++) {
    if (_isHebrewLetter(s.codeUnitAt(i))) return true;
  }
  return false;
}

int _nextCodeUnitStep(String text, int index) {
  final cu = text.codeUnitAt(index);
  if (cu >= 0xD800 && cu <= 0xDBFF && index + 1 < text.length) {
    final low = text.codeUnitAt(index + 1);
    if (low >= 0xDC00 && low <= 0xDFFF) return 2;
  }
  return 1;
}

/// Converts Judaeo-Arabic text in Hebrew script to a reversible Arabic-script [JudaeoArabicView].
///
/// Preserves exact source code points, final forms (`ך ם ן ף ץ`), Hebrew marks
/// (upper dot, geresh, niqqud, cantillation), and mixed non-Hebrew text. Exposes
/// all ambiguous undotted letters (`ג ד ט כ/ך צ/ץ ת`, word-final `ה`/`י`, plain `ש`).
JudaeoArabicView judaeoArabicToArabic(String text) {
  final segments = <JudaeoArabicSegment>[];
  final rendered = StringBuffer();
  var i = 0;
  while (i < text.length) {
    final cu = text.codeUnitAt(i);
    if (!_isHebrewLetter(cu)) {
      final step = _nextCodeUnitStep(text, i);
      final piece = text.substring(i, i + step);
      final startOut = rendered.length;
      final isMark = _isHebrewMark(cu);
      final outPiece = isMark ? '' : piece;
      rendered.write(outPiece);
      segments.add(
        JudaeoArabicSegment(
          sourceStart: i,
          sourceEnd: i + step,
          renderedStart: startOut,
          renderedEnd: rendered.length,
          sourceText: piece,
          renderedText: outPiece,
          kind: isMark ? JudaeoArabicSegmentKind.mark : JudaeoArabicSegmentKind.preserved,
        ),
      );
      i += step;
      continue;
    }

    // Collect attached combining marks (and optional geresh/upper-dot/rafe for dotted pairs).
    final start = i;
    var end = i + 1;
    var hasDot = false;
    var shinDot = false;
    var sinDot = false;
    final arabicMarks = StringBuffer();
    final dottedCapable = _isDottedPairBase(cu);
    while (end < text.length) {
      final m = text.codeUnitAt(end);
      if (m == 0x05C4 || m == 0x05C5 || m == 0x05BF) {
        if (dottedCapable) hasDot = true;
        end++;
      } else if (m == 0x05F3 && dottedCapable) {
        hasDot = true;
        end++;
      } else if (m == 0x05C1) {
        shinDot = true;
        end++;
      } else if (m == 0x05C2) {
        sinDot = true;
        end++;
      } else if (_isHebrewMark(m)) {
        final mapped = _hebrewMarkToArabic(m);
        if (mapped != null) arabicMarks.write(mapped);
        end++;
      } else {
        break;
      }
    }

    final wordFinal = end >= text.length || !_isHebrewLetter(text.codeUnitAt(end));
    final (baseOut, alternatives) = _hebrewToArabicLetter(
      cu,
      dotted: hasDot,
      shinDot: shinDot,
      sinDot: sinDot,
      wordFinal: wordFinal,
    );
    final outPiece = '$baseOut$arabicMarks';
    final startOut = rendered.length;
    rendered.write(outPiece);
    final kind = hasDot || shinDot || sinDot
        ? JudaeoArabicSegmentKind.dotted
        : _isHebrewFinal(cu)
        ? JudaeoArabicSegmentKind.finalForm
        : JudaeoArabicSegmentKind.letter;
    segments.add(
      JudaeoArabicSegment(
        sourceStart: start,
        sourceEnd: end,
        renderedStart: startOut,
        renderedEnd: rendered.length,
        sourceText: text.substring(start, end),
        renderedText: outPiece,
        kind: kind,
        alternatives: alternatives,
      ),
    );
    i = end;
  }
  return JudaeoArabicView(
    source: text,
    rendered: rendered.toString(),
    segments: List.unmodifiable(segments),
  );
}

String? _hebrewMarkToArabic(int cu) => switch (cu) {
  0x05B7 || 0x05B8 || 0x05B2 => '\u064E', // patah / qamats -> fatha
  0x05B4 => '\u0650', // hiriq -> kasra
  0x05BB => '\u064F', // qubuts -> damma
  0x05B0 => '\u0652', // shva -> sukun
  0x05BC => '\u0651', // dagesh -> shadda
  _ => null,
};

(String, List<String>) _hebrewToArabicLetter(
  int cu, {
  required bool dotted,
  required bool shinDot,
  required bool sinDot,
  required bool wordFinal,
}) => switch (cu) {
  0x05D0 => ('ا', const []), // א
  0x05D1 => ('ب', const []), // ב
  0x05D2 => dotted ? ('ج', const []) : ('ج', const ['ج', 'غ']), // ג / גׄ
  0x05D3 => dotted ? ('ذ', const []) : ('د', const ['د', 'ذ']), // ד / דׄ
  0x05D4 =>
    dotted
        ? ('ة', const [])
        : wordFinal
        ? ('ه', const ['ه', 'ة'])
        : ('ه', const []), // ה / הׄ
  0x05D5 => ('و', const []), // ו
  0x05D6 => ('ز', const []), // ז
  0x05D7 => ('ح', const []), // ח
  0x05D8 => dotted ? ('ظ', const []) : ('ط', const ['ط', 'ظ']), // ט / טׄ
  0x05D9 => wordFinal ? ('ي', const ['ي', 'ى']) : ('ي', const []), // י
  0x05DA || 0x05DB => dotted ? ('خ', const []) : ('ك', const ['ك', 'خ']), // ך / כ
  0x05DC => ('ل', const []), // ל
  0x05DD || 0x05DE => ('م', const []), // ם / מ
  0x05DF || 0x05E0 => ('ن', const []), // ן / נ
  0x05E1 => ('س', const []), // ס
  0x05E2 => dotted ? ('غ', const []) : ('ع', const []), // ע / עׄ
  0x05E3 || 0x05E4 => ('ف', const []), // ף / פ
  0x05E5 || 0x05E6 => dotted ? ('ض', const []) : ('ص', const ['ص', 'ض']), // ץ / צ
  0x05E7 => ('ق', const []), // ק
  0x05E8 => ('ر', const []), // ר
  0x05E9 =>
    sinDot
        ? ('س', const [])
        : shinDot
        ? ('ش', const [])
        : ('ش', const ['ش', 'س']), // ש
  0x05EA => dotted ? ('ث', const []) : ('ت', const ['ت', 'ث']), // ת / תׄ
  _ => (String.fromCharCode(cu), const []),
};

/// Converts Arabic-script text to a reversible Judaeo-Arabic Hebrew-script [JudaeoArabicView].
///
/// Emits proper Hebrew final forms (`ך ם ן ף ץ`) at word ends, follows [dots] for
/// diacritic pairs, preserves marks and mixed text in segments, and guarantees exact
/// code-point round-trips via [JudaeoArabicView.restore].
JudaeoArabicView arabicToJudaeoArabic(
  String text, {
  JudaeoArabicDotStyle dots = JudaeoArabicDotStyle.blauUpperDot,
}) {
  final segments = <JudaeoArabicSegment>[];
  final rendered = StringBuffer();
  var i = 0;
  while (i < text.length) {
    final cu = text.codeUnitAt(i);
    if (!_isArabicLetter(cu)) {
      final step = _nextCodeUnitStep(text, i);
      final piece = text.substring(i, i + step);
      final startOut = rendered.length;
      final isMark = _isArabicMark(cu);
      final outPiece = isMark ? '' : piece;
      rendered.write(outPiece);
      segments.add(
        JudaeoArabicSegment(
          sourceStart: i,
          sourceEnd: i + step,
          renderedStart: startOut,
          renderedEnd: rendered.length,
          sourceText: piece,
          renderedText: outPiece,
          kind: isMark ? JudaeoArabicSegmentKind.mark : JudaeoArabicSegmentKind.preserved,
        ),
      );
      i += step;
      continue;
    }

    final start = i;
    var end = i + 1;
    while (end < text.length && _isArabicMark(text.codeUnitAt(end))) {
      end++;
    }
    final wordFinal = end >= text.length || !_isArabicLetter(text.codeUnitAt(end));
    final (outPiece, kind, alternatives) = _arabicToHebrewLetter(
      cu,
      wordFinal: wordFinal,
      dots: dots,
    );
    final startOut = rendered.length;
    rendered.write(outPiece);
    segments.add(
      JudaeoArabicSegment(
        sourceStart: start,
        sourceEnd: end,
        renderedStart: startOut,
        renderedEnd: rendered.length,
        sourceText: text.substring(start, end),
        renderedText: outPiece,
        kind: kind,
        alternatives: alternatives,
      ),
    );
    i = end;
  }
  return JudaeoArabicView(
    source: text,
    rendered: rendered.toString(),
    segments: List.unmodifiable(segments),
  );
}

(String, JudaeoArabicSegmentKind, List<String>) _arabicToHebrewLetter(
  int cu, {
  required bool wordFinal,
  required JudaeoArabicDotStyle dots,
}) {
  final dot = switch (dots) {
    JudaeoArabicDotStyle.blauUpperDot => '\u05C4',
    JudaeoArabicDotStyle.geresh => '\u05F3',
    JudaeoArabicDotStyle.plain => '',
  };
  final plain = dots == JudaeoArabicDotStyle.plain;
  switch (cu) {
    case 0x0627 || 0x0623 || 0x0625 || 0x0622 || 0x0671: // ا أ إ آ ٱ
      return ('א', JudaeoArabicSegmentKind.letter, cu == 0x0627 ? const [] : const ['א', 'אׄ']);
    case 0x0621: // ء
      return ('א', JudaeoArabicSegmentKind.letter, const ['א', 'י', 'ו']);
    case 0x0624: // ؤ
      return ('ו', JudaeoArabicSegmentKind.letter, const ['ו', 'א']);
    case 0x0626: // ئ
      return ('י', JudaeoArabicSegmentKind.letter, const ['י', 'א']);
    case 0x0628: // ب
      return ('ב', JudaeoArabicSegmentKind.letter, const []);
    case 0x0629: // ة
      return plain
          ? ('ה', JudaeoArabicSegmentKind.letter, const ['ה', 'ת'])
          : ('ה$dot', JudaeoArabicSegmentKind.dotted, const []);
    case 0x062A: // ت
      return ('ת', JudaeoArabicSegmentKind.letter, const []);
    case 0x062B: // ث
      return plain
          ? ('ת', JudaeoArabicSegmentKind.letter, const ['ת', 'תׄ'])
          : ('ת$dot', JudaeoArabicSegmentKind.dotted, const []);
    case 0x062C: // ج
      return plain
          ? ('ג', JudaeoArabicSegmentKind.letter, const ['ג', 'גׄ'])
          : ('ג$dot', JudaeoArabicSegmentKind.dotted, const []);
    case 0x062D: // ح
      return ('ח', JudaeoArabicSegmentKind.letter, const []);
    case 0x062E: // خ
      final base = wordFinal ? 'ך' : 'כ';
      return plain
          ? (
              base,
              wordFinal ? JudaeoArabicSegmentKind.finalForm : JudaeoArabicSegmentKind.letter,
              [base, '$base\u05C4'],
            )
          : ('$base$dot', JudaeoArabicSegmentKind.dotted, const []);
    case 0x062F: // د
      return ('ד', JudaeoArabicSegmentKind.letter, const []);
    case 0x0630: // ذ
      return plain
          ? ('ד', JudaeoArabicSegmentKind.letter, const ['ד', 'דׄ'])
          : ('ד$dot', JudaeoArabicSegmentKind.dotted, const []);
    case 0x0631: // ر
      return ('ר', JudaeoArabicSegmentKind.letter, const []);
    case 0x0632: // ز
      return ('ז', JudaeoArabicSegmentKind.letter, const []);
    case 0x0633: // س
      return ('ס', JudaeoArabicSegmentKind.letter, const []);
    case 0x0634: // ش
      return ('ש', JudaeoArabicSegmentKind.letter, const []);
    case 0x0635: // ص
      return (
        wordFinal ? 'ץ' : 'צ',
        wordFinal ? JudaeoArabicSegmentKind.finalForm : JudaeoArabicSegmentKind.letter,
        const [],
      );
    case 0x0636: // ض
      final base = wordFinal ? 'ץ' : 'צ';
      return plain
          ? (
              base,
              wordFinal ? JudaeoArabicSegmentKind.finalForm : JudaeoArabicSegmentKind.letter,
              [base, '$base\u05C4'],
            )
          : ('$base$dot', JudaeoArabicSegmentKind.dotted, const []);
    case 0x0637: // ط
      return ('ט', JudaeoArabicSegmentKind.letter, const []);
    case 0x0638: // ظ
      return plain
          ? ('ט', JudaeoArabicSegmentKind.letter, const ['ט', 'טׄ'])
          : ('ט$dot', JudaeoArabicSegmentKind.dotted, const []);
    case 0x0639: // ع
      return ('ע', JudaeoArabicSegmentKind.letter, const []);
    case 0x063A: // غ
      return switch (dots) {
        JudaeoArabicDotStyle.blauUpperDot => (
          'ג',
          JudaeoArabicSegmentKind.letter,
          const ['ג', 'עׄ'],
        ),
        JudaeoArabicDotStyle.geresh => ('ע\u05F3', JudaeoArabicSegmentKind.dotted, const []),
        JudaeoArabicDotStyle.plain => ('ג', JudaeoArabicSegmentKind.letter, const ['ג', 'ע']),
      };
    case 0x0641: // ف
      return (
        wordFinal ? 'ף' : 'פ',
        wordFinal ? JudaeoArabicSegmentKind.finalForm : JudaeoArabicSegmentKind.letter,
        const [],
      );
    case 0x0642: // ق
      return ('ק', JudaeoArabicSegmentKind.letter, const []);
    case 0x0643: // ك
      return (
        wordFinal ? 'ך' : 'כ',
        wordFinal ? JudaeoArabicSegmentKind.finalForm : JudaeoArabicSegmentKind.letter,
        const [],
      );
    case 0x0644: // ل
      return ('ל', JudaeoArabicSegmentKind.letter, const []);
    case 0x0645: // م
      return (
        wordFinal ? 'ם' : 'מ',
        wordFinal ? JudaeoArabicSegmentKind.finalForm : JudaeoArabicSegmentKind.letter,
        const [],
      );
    case 0x0646: // ن
      return (
        wordFinal ? 'ן' : 'נ',
        wordFinal ? JudaeoArabicSegmentKind.finalForm : JudaeoArabicSegmentKind.letter,
        const [],
      );
    case 0x0647: // ه
      return ('ה', JudaeoArabicSegmentKind.letter, const []);
    case 0x0648: // و
      return ('ו', JudaeoArabicSegmentKind.letter, const []);
    case 0x0649: // ى
      return ('י', JudaeoArabicSegmentKind.letter, const ['י', 'א']);
    case 0x064A: // ي
      return ('י', JudaeoArabicSegmentKind.letter, const []);
    default:
      return (String.fromCharCode(cu), JudaeoArabicSegmentKind.preserved, const []);
  }
}

final _wildcardPattern = RegExp('[*?]');

String _foldPreservingWildcards(String value, String language) =>
    value.splitMapJoin(_wildcardPattern, onNonMatch: (s) => fold(s, language));

/// Generates cross-script folded search variants between Arabic and Judaeo-Arabic.
///
/// - When [targetLanguage] is Judaeo-Arabic (`jrb`) and [query] contains Arabic letters,
///   converts the Arabic query into folded Judaeo-Arabic Hebrew search forms (covering
///   both classical `ג` and Maghrebi `ע` spellings for `غ`, and final `ء` elision).
/// - When [targetLanguage] is in the Arabic family and [query] contains Hebrew letters,
///   expands the Judaeo-Arabic query into up to [maxVariants] folded Arabic-script forms
///   (respecting explicit upper dots/geresh without unnecessary branching) alongside the
///   folded Hebrew form so embedded Hebrew quotations remain searchable.
/// - Returns `[folded]` unchanged for all other language/script combinations.
List<String> judaeoArabicSearchForms(
  String query, {
  required String targetLanguage,
  int maxVariants = 16,
}) {
  final baseFold = _foldPreservingWildcards(query, targetLanguage);
  if (isJudaeoArabic(targetLanguage) && _containsArabic(query)) {
    final variants = <String>{baseFold};
    final options = <List<String>>[];
    final view = arabicToJudaeoArabic(query, dots: JudaeoArabicDotStyle.plain);
    for (var i = 0; i < view.segments.length; i++) {
      final seg = view.segments[i];
      if (seg.sourceText.isEmpty) continue;
      final cu = seg.sourceText.codeUnitAt(0);
      if (cu == 0x063A) {
        // غ can appear as ג (classical Blau) or ע/ע׳ (Maghrebi).
        options.add(const ['ג', 'ע']);
      } else if (cu == 0x0621 && i == view.segments.length - 1) {
        // Final standalone hamza (e.g. شيء -> שי or שיא).
        options.add(const ['', 'א']);
      } else if (cu == 0x0629) {
        // ة is usually ה, occasionally ת in construct or phonetic spelling.
        options.add(const ['ה', 'ת']);
      } else if (seg.kind == JudaeoArabicSegmentKind.mark) {
        continue;
      } else {
        options.add([_foldPreservingWildcards(seg.renderedText, 'jrb')]);
      }
    }
    _expand(options, maxVariants, (s) => variants.add(_foldPreservingWildcards(s, 'jrb')));
    return variants.toList(growable: false);
  }

  if (familyOf(targetLanguage) == 'arabic' && _containsHebrew(query)) {
    final variants = <String>{baseFold};
    final view = judaeoArabicToArabic(query);
    final options = <List<String>>[];
    for (final seg in view.segments) {
      if (seg.kind == JudaeoArabicSegmentKind.mark) continue;
      if (seg.ambiguous) {
        // Fold each alternative into Arabic search space and deduplicate (e.g. ه/ة both fold to ه).
        final distinct = <String>{
          for (final alt in seg.alternatives) _foldPreservingWildcards(alt, targetLanguage),
        }.toList();
        options.add(distinct);
      } else {
        options.add([_foldPreservingWildcards(seg.renderedText, targetLanguage)]);
      }
    }
    _expand(options, maxVariants, (s) => variants.add(_foldPreservingWildcards(s, targetLanguage)));
    return variants.toList(growable: false);
  }

  return [baseFold];
}

void _expand(List<List<String>> slots, int limit, void Function(String) emit) {
  var emitted = 0;
  final parts = List<String>.filled(slots.length, '');
  void walk(int idx) {
    if (emitted >= limit) return;
    if (idx == slots.length) {
      emit(parts.join());
      emitted++;
      return;
    }
    for (final choice in slots[idx]) {
      parts[idx] = choice;
      walk(idx + 1);
      if (emitted >= limit) return;
    }
  }

  walk(0);
}
