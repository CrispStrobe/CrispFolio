/// Separate grammatical case-ending vs. visible final-mark measurements,
/// editorial/generated/reviewed mark provenance, and century/genre/author/
/// transcription catalogue filters (`EVD-03`). Pure Dart, no `dart:io`.
library;

import 'fold.dart';
import 'marks_layer.dart';
import 'pack.dart';
import 'unicode.dart';
import 'words.dart';

/// Provenance class of diacritical marks on a token (`EVD-03`).
enum MarkOriginClass {
  /// Marks present in the edition's source text or quoted verbatim from a
  /// vocalized reference edition.
  editorial,

  /// Marks predicted automatically by a model or lexicon/rule marker.
  generated,

  /// Marks explicitly reviewed or chosen by a human reader.
  reviewed,
}

/// Transcription provenance class inferred from catalogue metadata (`EVD-03`).
enum TranscriptionKind {
  ocr('OCR'),
  diplomatic('Diplomatic'),
  critical('Critical / Edited'),
  manual('Manual / Proofread');

  const TranscriptionKind(this.label);

  final String label;
}

/// Quantitative diacritic audit separating grammatical case endings from
/// visible final marks and breaking counts down by provenance (`EVD-03`).
class DiacriticEvidenceMetrics {
  const DiacriticEvidenceMetrics({
    required this.totalWords,
    required this.editorialMarkedWords,
    required this.generatedMarkedWords,
    required this.reviewedMarkedWords,
    required this.unmarkedWords,
    required this.visibleFinalMarkCount,
    required this.grammaticalCaseEndingCount,
    required this.lexicalFinalMarkCount,
    required this.internalMarkCount,
  });

  final int totalWords;
  final int editorialMarkedWords;
  final int generatedMarkedWords;
  final int reviewedMarkedWords;
  final int unmarkedWords;

  /// Words carrying any visible diacritic on their final base letter
  /// (including lexical final sukūn, šadda, or invariant particle vowels).
  final int visibleFinalMarkCount;

  /// Words carrying an inflectional Arabic case or mood ending (`iʿrāb`)
  /// stripped by [withoutArabicCaseEndings], counted strictly separately from
  /// [visibleFinalMarkCount].
  final int grammaticalCaseEndingCount;

  /// Words with a visible final mark that is not a grammatical case ending
  /// (e.g. final sukūn or invariant particle vowel).
  final int lexicalFinalMarkCount;

  /// Words carrying diacritics on non-final (stem-internal) base letters.
  final int internalMarkCount;

  int get markedWords => editorialMarkedWords + generatedMarkedWords + reviewedMarkedWords;

  double get grammaticalCaseEndingShare =>
      totalWords == 0 ? 0 : grammaticalCaseEndingCount / totalWords;

  double get visibleFinalMarkShare => totalWords == 0 ? 0 : visibleFinalMarkCount / totalWords;

  Map<String, Object?> toJson() => {
    'totalWords': totalWords,
    'markedWords': markedWords,
    'editorialMarkedWords': editorialMarkedWords,
    'generatedMarkedWords': generatedMarkedWords,
    'reviewedMarkedWords': reviewedMarkedWords,
    'unmarkedWords': unmarkedWords,
    'visibleFinalMarkCount': visibleFinalMarkCount,
    'grammaticalCaseEndingCount': grammaticalCaseEndingCount,
    'lexicalFinalMarkCount': lexicalFinalMarkCount,
    'internalMarkCount': internalMarkCount,
  };
}

const _arabicVowelMarks = {0x64B, 0x64C, 0x64D, 0x64E, 0x64F, 0x650, 0x651, 0x652, 0x670};
const _hebrewVowelMarks = {
  0x5B0,
  0x5B1,
  0x5B2,
  0x5B3,
  0x5B4,
  0x5B5,
  0x5B6,
  0x5B7,
  0x5B8,
  0x5B9,
  0x5BA,
  0x5BB,
  0x5BC,
  0x5C1,
  0x5C2,
  0x5C7,
};
const _greekAccentMarks = {0x300, 0x301, 0x308, 0x313, 0x314, 0x342, 0x345};

bool _isOptionalMarkRune(int rune, String language) {
  final fam = familyOf(language);
  return switch (fam) {
    'arabic' => _arabicVowelMarks.contains(rune),
    'hebrew' => _hebrewVowelMarks.contains(rune),
    'greek' => _greekAccentMarks.contains(rune),
    _ => isMark(rune),
  };
}

bool _isLetterCluster(List<int> cluster) {
  if (cluster.isEmpty) return false;
  final first = cluster.first;
  return !isMark(first) && first != 0x640 && first != 0x200C && first != 0x200D;
}

List<List<int>> _wordClusters(String word) {
  final clusters = <List<int>>[];
  for (final rune in word.runes) {
    if (isMark(rune) && clusters.isNotEmpty) {
      clusters.last.add(rune);
    } else {
      clusters.add([rune]);
    }
  }
  return clusters;
}

/// Classifies the provenance of diacritical marks on token [token] of [pack],
/// returning `null` if the displayed token carries no optional marks.
MarkOriginClass? markOriginOf(Pack pack, int token) {
  final shown = shownWord(pack, token, marks: true, caseEndings: true);
  final language = pack.info.language;
  final hasMarks = decompose(shown).any((r) => _isOptionalMarkRune(r, language));
  if (!hasMarks) return null;

  final added = AddedMarks.of(pack, token, caseEndings: true);
  if (added == null) return MarkOriginClass.editorial;
  if (added.chosen) return MarkOriginClass.reviewed;
  if (added.edition != null) return MarkOriginClass.editorial;
  if (added.byModel || added.share != null) return MarkOriginClass.generated;
  return MarkOriginClass.editorial;
}

/// Measures grammatical case endings separately from visible final marks and
/// classifies editorial, generated, and reviewed marks across [pack] (`EVD-03`).
DiacriticEvidenceMetrics measureDiacriticEvidence(Pack pack) {
  final language = pack.info.language;
  final isArabic = hasCaseEndings(language);
  var totalWords = 0;
  var editorial = 0;
  var generated = 0;
  var reviewed = 0;
  var unmarked = 0;
  var visibleFinal = 0;
  var grammaticalCase = 0;
  var internal = 0;

  for (var t = 0; t < pack.tokenCount; t++) {
    final shown = shownWord(pack, t, marks: true, caseEndings: true);
    if (!wordPattern.hasMatch(shown)) continue;
    totalWords++;

    final origin = markOriginOf(pack, t);
    switch (origin) {
      case MarkOriginClass.editorial:
        editorial++;
      case MarkOriginClass.generated:
        generated++;
      case MarkOriginClass.reviewed:
        reviewed++;
      case null:
        unmarked++;
    }

    final letterClusters = [
      for (final c in _wordClusters(shown))
        if (_isLetterCluster(c)) c,
    ];
    if (letterClusters.isEmpty) continue;

    final lastCluster = letterClusters.last;
    final hasFinalMark = decompose(
      String.fromCharCodes(lastCluster),
    ).any((r) => _isOptionalMarkRune(r, language));
    if (hasFinalMark) visibleFinal++;

    final hasInternal = letterClusters
        .take(letterClusters.length - 1)
        .any(
          (c) => decompose(String.fromCharCodes(c)).any((r) => _isOptionalMarkRune(r, language)),
        );
    if (hasInternal) internal++;

    if (isArabic && hasFinalMark && withoutArabicCaseEndings(shown) != shown) {
      grammaticalCase++;
    }
  }

  return DiacriticEvidenceMetrics(
    totalWords: totalWords,
    editorialMarkedWords: editorial,
    generatedMarkedWords: generated,
    reviewedMarkedWords: reviewed,
    unmarkedWords: unmarked,
    visibleFinalMarkCount: visibleFinal,
    grammaticalCaseEndingCount: grammaticalCase,
    lexicalFinalMarkCount: visibleFinal - grammaticalCase,
    internalMarkCount: internal,
  );
}

final _yearPattern = RegExp(r'\b(1?\d{3}|[1-9]\d{2})\s*(?:CE|AD|BCE|BC)?\b', caseSensitive: false);
final _centuryTag = RegExp(
  r'\b(\d{1,2})(?:st|nd|rd|th)\s*(?:c\.|cent\.|century)\b',
  caseSensitive: false,
);

/// Extracts an approximate CE century (e.g. `12` for 1101–1200) from [info]'s
/// notes, edition string, or title when explicit dates are present.
int? inferCentury(PackInfo info) {
  final blob = [info.edition ?? '', ...info.notes, info.title].join(' ');
  if (_centuryTag.firstMatch(blob) case final m?) {
    return int.tryParse(m[1]!);
  }
  for (final m in _yearPattern.allMatches(blob)) {
    final raw = m[0]!.toUpperCase();
    final year = int.tryParse(m[1]!);
    if (year == null || year < 100 || year > 2100) continue;
    final cent = ((year - 1) ~/ 100) + 1;
    return raw.contains('BC') ? -cent : cent;
  }
  return null;
}

/// Infers transcription provenance from [info]'s notes, edition, and attribution.
TranscriptionKind inferTranscriptionKind(PackInfo info) {
  final blob = '${info.edition ?? ''} ${info.attribution} ${info.notes.join(' ')}'.toLowerCase();
  if (blob.contains('diplomatic') || blob.contains('manuscript') || blob.contains('alto')) {
    return TranscriptionKind.diplomatic;
  }
  if (blob.contains('proofread') || blob.contains('collated') || blob.contains('validated')) {
    return TranscriptionKind.manual;
  }
  if (blob.contains('ocr') ||
      blob.contains('text recognition') ||
      blob.contains('archive.org/details')) {
    return TranscriptionKind.ocr;
  }
  return TranscriptionKind.critical;
}

/// Infers a coarse scholarly genre tag from [info].
String inferGenre(PackInfo info) {
  if (info.references == 'bible') return 'scripture';
  if (info.references == 'quran' || info.id.contains('quran')) return 'scripture';
  if (info.references == 'lexicon') return 'lexicon';
  if (info.references == 'commentary') return 'commentary';
  final blob = '${info.title} ${info.edition ?? ''} ${info.notes.join(' ')}'.toLowerCase();
  if (blob.contains('commentar') || blob.contains('tafsir') || blob.contains('tafsīr')) {
    return 'commentary';
  }
  if (blob.contains('hadith') || blob.contains('ḥadīṯ') || blob.contains('sunan')) {
    return 'hadith';
  }
  if (blob.contains('fiqh') || blob.contains('canon') || blob.contains('law')) return 'law';
  if (blob.contains('poet') || blob.contains('verse') || blob.contains('diwan')) return 'poetry';
  if (blob.contains('philosoph') ||
      blob.contains('metaphys') ||
      blob.contains('ethic') ||
      blob.contains('logic') ||
      blob.contains('kalam') ||
      blob.contains('kalām')) {
    return 'philosophy';
  }
  if (blob.contains('histor') || blob.contains('chronicl') || blob.contains('annal')) {
    return 'history';
  }
  return 'prose';
}

/// Multi-faceted scholarly catalogue filter combining century, genre, author,
/// transcription provenance, and language metadata (`EVD-03`).
class CatalogueEvidenceFilter {
  const CatalogueEvidenceFilter({
    this.language,
    this.authorQuery,
    this.genre,
    this.centuryMin,
    this.centuryMax,
    this.transcription,
    this.onlyWithAddedMarks = false,
  });

  final String? language;
  final String? authorQuery;
  final String? genre;
  final int? centuryMin;
  final int? centuryMax;
  final TranscriptionKind? transcription;
  final bool onlyWithAddedMarks;

  bool matches(PackInfo info) {
    if (language != null &&
        language!.isNotEmpty &&
        info.language.toLowerCase() != language!.toLowerCase()) {
      return false;
    }
    if (authorQuery != null && authorQuery!.trim().isNotEmpty) {
      final needle = authorQuery!.trim().toLowerCase();
      final hay = (info.author ?? '').toLowerCase();
      if (!hay.contains(needle)) return false;
    }
    if (genre != null && genre!.isNotEmpty && inferGenre(info) != genre!.toLowerCase()) {
      return false;
    }
    if (centuryMin != null || centuryMax != null) {
      final cent = inferCentury(info);
      if (cent == null) return false;
      if (centuryMin != null && cent < centuryMin!) return false;
      if (centuryMax != null && cent > centuryMax!) return false;
    }
    if (transcription != null && inferTranscriptionKind(info) != transcription) {
      return false;
    }
    if (onlyWithAddedMarks &&
        !info.notes.any((n) => n.startsWith('A program added the vowel points or accents: '))) {
      return false;
    }
    return true;
  }
}

/// Filters [packs] using [filter], preserving deterministic input order.
List<PackInfo> filterCatalogueEvidence(Iterable<PackInfo> packs, CatalogueEvidenceFilter filter) =>
    [
      for (final p in packs)
        if (filter.matches(p)) p,
    ];
