/// Reversible Judaeo-Arabic script view and cross-script search aids (`SCH-02`).
///
/// Converts between Classical Judaeo-Arabic in Hebrew script (Blau standard,
/// both dotted and undotted) and Arabic script while preserving exact source
/// code points, final Hebrew forms, diacritical marks, punctuation, and mixed
/// text, and exposing every ambiguous character conversion explicitly rather
/// than guessing silently.
///
/// Pure Dart, no `dart:io`.
library;

/// Direction of a Judaeo-Arabic script conversion.
enum JudaeoArabicDirection {
  /// Hebrew-script Judaeo-Arabic → Arabic script.
  hebrewToArabic,

  /// Arabic script → Hebrew-script Judaeo-Arabic.
  arabicToHebrew,
}

/// An explicitly flagged ambiguous character mapping (for example undotted
/// Hebrew `ג` which can represent Arabic `ج` or `غ`, or word-final `ה` which
/// can represent `ه` or `ة`).
class ScriptAmbiguity {
  const ScriptAmbiguity({
    required this.sourceOffset,
    required this.sourceText,
    required this.renderedOffset,
    required this.chosen,
    required this.alternatives,
  });

  /// UTF-16 offset in the original source text.
  final int sourceOffset;

  /// Exact source grapheme(s) that were ambiguous.
  final String sourceText;

  /// UTF-16 offset in the rendered output text.
  final int renderedOffset;

  /// Default rendered form chosen for display.
  final String chosen;

  /// All plausible target readings (always includes [chosen] first).
  final List<String> alternatives;
}

/// One reversible segment mapping an exact slice of [source] to a slice of
/// [rendered]. Concatenating all `sourceSlice` values restores the original
/// string code-point for code-point.
class ScriptSegment {
  const ScriptSegment({
    required this.sourceStart,
    required this.sourceEnd,
    required this.sourceSlice,
    required this.renderedStart,
    required this.renderedEnd,
    required this.renderedSlice,
    this.ambiguous = false,
  });

  final int sourceStart;
  final int sourceEnd;
  final String sourceSlice;
  final int renderedStart;
  final int renderedEnd;
  final String renderedSlice;
  final bool ambiguous;
}

/// Reversible conversion result preserving exact source code points, final
/// forms, marks, mixed-script runs, and explicit ambiguities.
class ReversibleScriptView {
  const ReversibleScriptView({
    required this.direction,
    required this.source,
    required this.rendered,
    required this.segments,
    required this.ambiguities,
  });

  final JudaeoArabicDirection direction;
  final String source;
  final String rendered;
  final List<ScriptSegment> segments;
  final List<ScriptAmbiguity> ambiguities;

  /// Restores the exact original source code points from [segments].
  String restoreSource() => [for (final s in segments) s.sourceSlice].join();

  /// Maps a rendered offset back to the exact enclosing [ScriptSegment].
  ScriptSegment? segmentAtRendered(int offset) {
    for (final s in segments) {
      if (offset >= s.renderedStart && offset < s.renderedEnd) return s;
    }
    return null;
  }
}

/// Converts Hebrew-script Judaeo-Arabic to Arabic script reversibly.
///
/// Dotted Judaeo-Arabic diacritics (upper dot U+05C4, rafe U+05BF, geresh
/// U+05F3, dot above U+0307, diaeresis U+0308 for `ה̈` → `ة`) are mapped
/// unambiguously; undotted polyvalent letters (`ג`, `ד`, `כ`/`ך`, `צ`/`ץ`, `ט`,
/// `ת`, word-final `ה`) are flagged in [ReversibleScriptView.ambiguities].
/// Non-Hebrew segments (Arabic, Latin, numbers, punctuation, whitespace) and
/// marks are passed through intact.
ReversibleScriptView judaeoArabicToArabic(String source) {
  final out = StringBuffer();
  final segments = <ScriptSegment>[];
  final ambiguities = <ScriptAmbiguity>[];
  var i = 0;
  while (i < source.length) {
    final ch = source[i];
    if (!_isHebrewLetter(ch.codeUnitAt(0))) {
      final start = i;
      final rStart = out.length;
      out.write(ch);
      i++;
      segments.add(
        ScriptSegment(
          sourceStart: start,
          sourceEnd: i,
          sourceSlice: ch,
          renderedStart: rStart,
          renderedEnd: out.length,
          renderedSlice: ch,
        ),
      );
      continue;
    }

    // Consume trailing Judaeo-Arabic diacritic marks belonging to this letter.
    final start = i;
    var j = i + 1;
    var hasDot = false;
    var hasDiaeresis = false;
    final preservedMarks = StringBuffer();
    while (j < source.length) {
      final u = source.codeUnitAt(j);
      if (u == 0x05C4 || u == 0x0307 || u == 0x05F3 || u == 0x05BF) {
        hasDot = true;
        j++;
      } else if (u == 0x0308) {
        hasDiaeresis = true;
        j++;
      } else if (_isHebrewMark(u)) {
        preservedMarks.writeCharCode(u);
        j++;
      } else {
        break;
      }
    }
    final slice = source.substring(start, j);
    final isWordFinal = j >= source.length || !_isHebrewLetter(source.codeUnitAt(j));
    final (chosen, alts) = _hebrewLetterToArabic(
      ch,
      dotted: hasDot,
      diaeresis: hasDiaeresis,
      wordFinal: isWordFinal,
    );
    final rendered = '$chosen$preservedMarks';
    final rStart = out.length;
    out.write(rendered);
    final isAmbiguous = alts.length > 1;
    if (isAmbiguous) {
      ambiguities.add(
        ScriptAmbiguity(
          sourceOffset: start,
          sourceText: slice,
          renderedOffset: rStart,
          chosen: chosen,
          alternatives: alts,
        ),
      );
    }
    segments.add(
      ScriptSegment(
        sourceStart: start,
        sourceEnd: j,
        sourceSlice: slice,
        renderedStart: rStart,
        renderedEnd: out.length,
        renderedSlice: rendered,
        ambiguous: isAmbiguous,
      ),
    );
    i = j;
  }
  return ReversibleScriptView(
    direction: JudaeoArabicDirection.hebrewToArabic,
    source: source,
    rendered: out.toString(),
    segments: segments,
    ambiguities: ambiguities,
  );
}

/// Converts Arabic-script text to Classical Judaeo-Arabic in Hebrew script
/// reversibly, preserving final Hebrew letterforms (`ך`, `ם`, `ן`, `ף`, `ץ`),
/// Arabic diacritics (harakat), and mixed-script text.
///
/// When [dotted] is true (default), distinct Judaeo-Arabic diacritics (`ג̇`,
/// `ד̇`, `כ̇`/`ך̇`, `צ̇`/`ץ̇`, `ט̇`, `ת̇`, `ה̈`) are emitted so the script carries
/// unambiguous consonantal distinctions. When [dotted] is false, undotted
/// medieval manuscript orthography is emitted and every conflated letter is
/// recorded in [ReversibleScriptView.ambiguities].
ReversibleScriptView arabicToJudaeoArabic(String source, {bool dotted = true}) {
  final out = StringBuffer();
  final segments = <ScriptSegment>[];
  final ambiguities = <ScriptAmbiguity>[];
  var i = 0;
  while (i < source.length) {
    final code = source.codeUnitAt(i);
    if (!_isArabicLetter(code)) {
      final start = i;
      final rStart = out.length;
      final ch = source[i];
      out.write(ch);
      i++;
      segments.add(
        ScriptSegment(
          sourceStart: start,
          sourceEnd: i,
          sourceSlice: ch,
          renderedStart: rStart,
          renderedEnd: out.length,
          renderedSlice: ch,
        ),
      );
      continue;
    }

    final start = i;
    var j = i + 1;
    final marks = StringBuffer();
    while (j < source.length && _isArabicMark(source.codeUnitAt(j))) {
      marks.writeCharCode(source.codeUnitAt(j));
      j++;
    }
    final slice = source.substring(start, j);
    final isWordFinal = j >= source.length || !_isArabicLetter(source.codeUnitAt(j));
    final (chosen, alts) = _arabicLetterToHebrew(
      source[start],
      wordFinal: isWordFinal,
      dotted: dotted,
    );
    final rendered = '$chosen$marks';
    final rStart = out.length;
    out.write(rendered);
    final isAmbiguous = alts.length > 1;
    if (isAmbiguous) {
      ambiguities.add(
        ScriptAmbiguity(
          sourceOffset: start,
          sourceText: slice,
          renderedOffset: rStart,
          chosen: chosen,
          alternatives: alts,
        ),
      );
    }
    segments.add(
      ScriptSegment(
        sourceStart: start,
        sourceEnd: j,
        sourceSlice: slice,
        renderedStart: rStart,
        renderedEnd: out.length,
        renderedSlice: rendered,
        ambiguous: isAmbiguous,
      ),
    );
    i = j;
  }
  return ReversibleScriptView(
    direction: JudaeoArabicDirection.arabicToHebrew,
    source: source,
    rendered: out.toString(),
    segments: segments,
    ambiguities: ambiguities,
  );
}

/// Produces normalized cross-script search keys for a query in either Arabic
/// script or Hebrew-script Judaeo-Arabic, stripping vowels/diacritics and
/// unifying final Hebrew forms and dotted/undotted Judaeo-Arabic consonants so
/// a search in either script matches both.
Set<String> judaeoArabicSearchKeys(String query) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) return const {};
  final keys = <String>{};
  final rawHe = _normaliseHebrewKey(trimmed);
  final rawAr = _normaliseArabicKey(trimmed);
  if (rawHe.isNotEmpty) keys.add(rawHe);
  if (rawAr.isNotEmpty) keys.add(rawAr);

  final toAr = judaeoArabicToArabic(trimmed).rendered;
  final toArKey = _normaliseArabicKey(toAr);
  if (toArKey.isNotEmpty) keys.add(toArKey);

  final toHeUndotted = arabicToJudaeoArabic(trimmed, dotted: false).rendered;
  final toHeKey = _normaliseHebrewKey(toHeUndotted);
  if (toHeKey.isNotEmpty) keys.add(toHeKey);
  return keys;
}

bool _isHebrewLetter(int u) => u >= 0x05D0 && u <= 0x05EA;
bool _isHebrewMark(int u) => (u >= 0x0591 && u <= 0x05C7) || u == 0x0307 || u == 0x0308;
bool _isArabicLetter(int u) =>
    (u >= 0x0621 && u <= 0x063A) || (u >= 0x0641 && u <= 0x064A) || u == 0x0671;
bool _isArabicMark(int u) => (u >= 0x064B && u <= 0x065F) || u == 0x0670 || u == 0x0640;

(String, List<String>) _hebrewLetterToArabic(
  String ch, {
  required bool dotted,
  required bool diaeresis,
  required bool wordFinal,
}) {
  return switch (ch) {
    'א' => ('ا', const ['ا']),
    'ב' => ('ب', const ['ب']),
    'ג' => dotted ? ('غ', const ['غ', 'ج']) : ('ج', const ['ج', 'غ']),
    'ד' => dotted ? ('ذ', const ['ذ']) : ('د', const ['د', 'ذ']),
    'ה' =>
      diaeresis
          ? ('ة', const ['ة'])
          : wordFinal
          ? ('ه', const ['ه', 'ة'])
          : ('ه', const ['ه']),
    'ו' => ('و', const ['و']),
    'ז' => ('ز', const ['ز']),
    'ח' => ('ح', const ['ح']),
    'ט' => dotted ? ('ظ', const ['ظ']) : ('ط', const ['ط', 'ظ']),
    'י' => ('ي', const ['ي']),
    'כ' || 'ך' => dotted ? ('خ', const ['خ']) : ('ك', const ['ك', 'خ']),
    'ל' => ('ل', const ['ل']),
    'מ' || 'ם' => ('م', const ['م']),
    'נ' || 'ן' => ('ن', const ['ن']),
    'ס' => ('س', const ['س']),
    'ע' => ('ع', const ['ع']),
    'פ' || 'ף' => ('ف', const ['ف']),
    'צ' || 'ץ' => dotted ? ('ض', const ['ض']) : ('ص', const ['ص', 'ض']),
    'ק' => ('ق', const ['ق']),
    'ר' => ('ر', const ['ر']),
    'ש' => ('ش', const ['ش']),
    'ת' => dotted ? ('ث', const ['ث']) : ('ت', const ['ت', 'ث']),
    _ => (ch, [ch]),
  };
}

const _upperDot = '\u0307';
const _diaeresis = '\u0308';

(String, List<String>) _arabicLetterToHebrew(
  String ch, {
  required bool wordFinal,
  required bool dotted,
}) {
  String kaf() => wordFinal ? 'ך' : 'כ';
  String mem() => wordFinal ? 'ם' : 'מ';
  String nun() => wordFinal ? 'ן' : 'נ';
  String pe() => wordFinal ? 'ף' : 'פ';
  String tsadi() => wordFinal ? 'ץ' : 'צ';

  return switch (ch) {
    'ا' || 'أ' || 'إ' || 'آ' || 'ٱ' || 'ء' => ('א', const ['א']),
    'ب' => ('ב', const ['ב']),
    'ت' => ('ת', const ['ת']),
    'ث' => dotted ? ('ת$_upperDot', const ['ת$_upperDot']) : ('ת', const ['ת', 'ת$_upperDot']),
    'ج' => ('ג', const ['ג']),
    'ح' => ('ח', const ['ח']),
    'خ' =>
      dotted
          ? ('${kaf()}$_upperDot', ['${kaf()}$_upperDot'])
          : (kaf(), [kaf(), '${kaf()}$_upperDot']),
    'د' => ('ד', const ['ד']),
    'ذ' => dotted ? ('ד$_upperDot', const ['ד$_upperDot']) : ('ד', const ['ד', 'ד$_upperDot']),
    'ر' => ('ר', const ['ר']),
    'ز' => ('ז', const ['ז']),
    'س' => ('ס', const ['ס']),
    'ش' => ('ש', const ['ש']),
    'ص' => (tsadi(), [tsadi()]),
    'ض' =>
      dotted
          ? ('${tsadi()}$_upperDot', ['${tsadi()}$_upperDot'])
          : (tsadi(), [tsadi(), '${tsadi()}$_upperDot']),
    'ط' => ('ט', const ['ט']),
    'ظ' => dotted ? ('ט$_upperDot', const ['ט$_upperDot']) : ('ט', const ['ט', 'ט$_upperDot']),
    'ع' => ('ע', const ['ע']),
    'غ' => dotted ? ('ג$_upperDot', const ['ג$_upperDot']) : ('ג', const ['ג', 'ג$_upperDot']),
    'ف' => (pe(), [pe()]),
    'ق' => ('ק', const ['ק']),
    'ك' => (kaf(), [kaf()]),
    'ل' => ('ל', const ['ל']),
    'م' => (mem(), [mem()]),
    'ن' => (nun(), [nun()]),
    'ه' => ('ה', const ['ה']),
    'ة' => dotted ? ('ה$_diaeresis', const ['ה$_diaeresis']) : ('ה', const ['ה', 'ה$_diaeresis']),
    'و' || 'ؤ' => ('ו', const ['ו']),
    'ي' || 'ى' || 'ئ' => ('י', const ['י']),
    _ => (ch, [ch]),
  };
}

String _normaliseHebrewKey(String text) {
  final out = StringBuffer();
  for (final code in text.codeUnits) {
    if (_isHebrewMark(code) || code == 0x05F3 || code == 0x05F4) continue;
    final ch = String.fromCharCode(code);
    out.write(switch (ch) {
      'ך' => 'כ',
      'ם' => 'מ',
      'ן' => 'נ',
      'ף' => 'פ',
      'ץ' => 'צ',
      _ => ch,
    });
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

String _normaliseArabicKey(String text) {
  final out = StringBuffer();
  for (final code in text.codeUnits) {
    if (_isArabicMark(code)) continue;
    final ch = String.fromCharCode(code);
    out.write(switch (ch) {
      'أ' || 'إ' || 'آ' || 'ٱ' => 'ا',
      'ى' => 'ي',
      'ة' => 'ه',
      'غ' => 'ج',
      'ذ' => 'د',
      'خ' => 'ك',
      'ض' => 'ص',
      'ظ' => 'ط',
      'ث' => 'ت',
      _ => ch,
    });
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}
