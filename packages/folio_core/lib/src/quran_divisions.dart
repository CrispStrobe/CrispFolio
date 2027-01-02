part of 'quran.dart';

/// A traditional prostration locus (*sajdat al-tilāwa*) in the Quran.
class SajdahLocus {
  const SajdahLocus({
    required this.index,
    required this.sura,
    required this.ayah,
    required this.schools,
    this.obligatoryInShia = false,
  });

  final int index;
  final int sura;
  final int ayah;

  /// Classical legal schools recognizing this locus (e.g. `consensus`,
  /// `shafii-hanbali`, `hanafi-maliki`).
  final String schools;

  /// One of the four *ʿazāʾim* (obligatory prostrations in Twelver Shīʿī fiqh).
  final bool obligatoryInShia;

  String get ref => '$sura.$ayah';
}

/// The 15 traditional *sajdat al-tilāwa* loci across classical legal schools.
///
/// 13 are shared across Sunni schools; Q 22:77 is recognized by Šāfiʿī and
/// Ḥanbalī authorities, and Q 38:24 by Ḥanafī and Mālikī authorities.
const sajdahLoci = [
  SajdahLocus(index: 1, sura: 7, ayah: 206, schools: 'consensus'),
  SajdahLocus(index: 2, sura: 13, ayah: 15, schools: 'consensus'),
  SajdahLocus(index: 3, sura: 16, ayah: 50, schools: 'consensus'),
  SajdahLocus(index: 4, sura: 17, ayah: 109, schools: 'consensus'),
  SajdahLocus(index: 5, sura: 19, ayah: 58, schools: 'consensus'),
  SajdahLocus(index: 6, sura: 22, ayah: 18, schools: 'consensus'),
  SajdahLocus(index: 7, sura: 22, ayah: 77, schools: 'shafii-hanbali'),
  SajdahLocus(index: 8, sura: 25, ayah: 60, schools: 'consensus'),
  SajdahLocus(index: 9, sura: 27, ayah: 26, schools: 'consensus'),
  SajdahLocus(index: 10, sura: 32, ayah: 15, schools: 'consensus', obligatoryInShia: true),
  SajdahLocus(index: 11, sura: 38, ayah: 24, schools: 'hanafi-maliki'),
  SajdahLocus(index: 12, sura: 41, ayah: 38, schools: 'consensus', obligatoryInShia: true),
  SajdahLocus(index: 13, sura: 53, ayah: 62, schools: 'consensus', obligatoryInShia: true),
  SajdahLocus(index: 14, sura: 84, ayah: 21, schools: 'consensus'),
  SajdahLocus(index: 15, sura: 96, ayah: 19, schools: 'consensus', obligatoryInShia: true),
];

/// The seven weekly reading divisions (*manāzil*, sing. *manzil*) of the Quran.
const manzilStarts = [
  (1, 1),
  (5, 1),
  (10, 1),
  (17, 1),
  (26, 1),
  (37, 1),
  (50, 1),
];

/// Disconnected opening letters (*al-ḥurūf al-muqaṭṭaʿāt*) for the 29 suras
/// that open with them: Arabic spelling and scholarly transliteration.
const muqattaatSuras = <int, ({String arabic, String latin})>{
  2: (arabic: 'الم', latin: 'Alif-Lām-Mīm'),
  3: (arabic: 'الم', latin: 'Alif-Lām-Mīm'),
  7: (arabic: 'المص', latin: 'Alif-Lām-Mīm-Ṣād'),
  10: (arabic: 'الر', latin: 'Alif-Lām-Rāʾ'),
  11: (arabic: 'الر', latin: 'Alif-Lām-Rāʾ'),
  12: (arabic: 'الر', latin: 'Alif-Lām-Rāʾ'),
  13: (arabic: 'المر', latin: 'Alif-Lām-Mīm-Rāʾ'),
  14: (arabic: 'الر', latin: 'Alif-Lām-Rāʾ'),
  15: (arabic: 'الر', latin: 'Alif-Lām-Rāʾ'),
  19: (arabic: 'كهيعص', latin: 'Kāf-Hāʾ-Yāʾ-ʿAyn-Ṣād'),
  20: (arabic: 'طه', latin: 'Ṭāʾ-Hāʾ'),
  26: (arabic: 'طسم', latin: 'Ṭāʾ-Sīn-Mīm'),
  27: (arabic: 'طس', latin: 'Ṭāʾ-Sīn'),
  28: (arabic: 'طسم', latin: 'Ṭāʾ-Sīn-Mīm'),
  29: (arabic: 'الم', latin: 'Alif-Lām-Mīm'),
  30: (arabic: 'الم', latin: 'Alif-Lām-Mīm'),
  31: (arabic: 'الم', latin: 'Alif-Lām-Mīm'),
  32: (arabic: 'الم', latin: 'Alif-Lām-Mīm'),
  36: (arabic: 'يس', latin: 'Yāʾ-Sīn'),
  38: (arabic: 'ص', latin: 'Ṣād'),
  40: (arabic: 'حم', latin: 'Ḥāʾ-Mīm'),
  41: (arabic: 'حم', latin: 'Ḥāʾ-Mīm'),
  42: (arabic: 'حم عسق', latin: 'Ḥāʾ-Mīm · ʿAyn-Sīn-Qāf'),
  43: (arabic: 'حم', latin: 'Ḥāʾ-Mīm'),
  44: (arabic: 'حم', latin: 'Ḥāʾ-Mīm'),
  45: (arabic: 'حم', latin: 'Ḥāʾ-Mīm'),
  46: (arabic: 'حم', latin: 'Ḥāʾ-Mīm'),
  50: (arabic: 'ق', latin: 'Qāf'),
  68: (arabic: 'ن', latin: 'Nūn'),
};

/// Whether [sura] opens with the Basmala (*bismillāhi r-raḥmāni r-raḥīm*).
/// Sura 9 (*al-Tawba*) is the sole sura without an opening Basmala.
bool hasOpeningBasmala(int sura) => sura >= 1 && sura <= suras.length && sura != 9;

/// The interior Basmala embedded inside Solomon's letter (Q 27:30).
const interiorBasmalaRef = '27.30';

/// Classical regional and Orientalist Quran verse-numbering systems (*ʿadd al-āy*).
enum VerseNumberingSystem {
  /// Kufan tradition (Cairo 1924 / Hafs standard): 6,236 verses.
  kufan('Kufan (Cairo 1924)', 6236),

  /// Early Madinan (*al-Madanī al-awwal*): 6,217 verses.
  madinan1('Madinan I', 6217),

  /// Later Madinan (*al-Madanī al-aḫīr* / Warsh): 6,214 verses.
  madinan2('Madinan II (Warsh)', 6214),

  /// Meccan tradition: 6,219 verses.
  meccan('Meccan', 6219),

  /// Syrian (Damascene/Himsi) tradition: 6,226 verses.
  syrian('Syrian', 6226),

  /// Basran tradition: 6,204 verses.
  basran('Basran', 6204),

  /// Gustav Flügel (1834) edition, followed by Rodwell, Palmer, Rückert,
  /// Kazimirski, and many 19th-century Orientalist concordances: 6,238 verses.
  fluegel('Flügel (1834)', 6238);

  const VerseNumberingSystem(this.label, this.totalVerses);
  final String label;
  final int totalVerses;
}

/// Whether the opening Basmala of [sura] is counted as verse 1 in [system].
bool isNumberedBasmala(int sura, {VerseNumberingSystem system = VerseNumberingSystem.kufan}) =>
    sura == 1 && (system == VerseNumberingSystem.kufan || system == VerseNumberingSystem.meccan);

/// One explicit correspondence between a Kufan verse key and an alternate
/// numbering system (such as Flügel 1834 or Warsh/Madinan II).
class AyahCrosswalkEntry {
  const AyahCrosswalkEntry({
    required this.kufan,
    required this.alternate,
    this.note = '',
  });

  /// Canonical Kufan reference (`sura.ayah` or `sura.a-b`).
  final String kufan;

  /// Reference in the alternate numbering system (`sura.ayah` or `sura.a-b`).
  final String alternate;

  /// Optional scholarly note explaining a split, merge, or unnumbered opening.
  final String note;
}

/// Bidirectional verse-numbering crosswalk between Kufan (Cairo 1924) and
/// another [VerseNumberingSystem]. Only explicitly recorded overrides shift
/// verse numbers; unrecorded ayahs disclose their numbering system rather than
/// silently fabricating a correspondence.
class AyahCrosswalk {
  AyahCrosswalk({
    required this.system,
    required Iterable<AyahCrosswalkEntry> entries,
  }) : entries = List.unmodifiable(entries) {
    for (final entry in this.entries) {
      (_kufanToAlt[entry.kufan] ??= []).add(entry);
      (_altToKufan[entry.alternate] ??= []).add(entry);
    }
  }

  final VerseNumberingSystem system;
  final List<AyahCrosswalkEntry> entries;
  final Map<String, List<AyahCrosswalkEntry>> _kufanToAlt = {};
  final Map<String, List<AyahCrosswalkEntry>> _altToKufan = {};

  /// Parses a TSV crosswalk (`kufan\talternate[\tnote]`), skipping `#` comments.
  factory AyahCrosswalk.parseTsv(VerseNumberingSystem system, String tsv) {
    final rows = <AyahCrosswalkEntry>[];
    for (final raw in const LineSplitter().convert(tsv)) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final parts = line.split('\t');
      if (parts.length < 2) {
        throw FormatException('Invalid crosswalk row: $line');
      }
      final k = parts[0].trim().replaceAll(':', '.');
      final a = parts[1].trim().replaceAll(':', '.');
      final note = parts.length >= 3 ? parts.sublist(2).join('\t').trim() : '';
      rows.add(AyahCrosswalkEntry(kufan: k, alternate: a, note: note));
    }
    return AyahCrosswalk(system: system, entries: rows);
  }

  /// Explicit correspondences for a canonical Kufan ref (e.g. `1.7`).
  List<AyahCrosswalkEntry> fromKufan(String ref) =>
      List.unmodifiable(_kufanToAlt[ref.trim().replaceAll(':', '.')] ?? const []);

  /// Explicit correspondences for an alternate-system ref (e.g. Flügel `1.6`).
  List<AyahCrosswalkEntry> toKufan(String ref) =>
      List.unmodifiable(_altToKufan[ref.trim().replaceAll(':', '.')] ?? const []);
}

/// Verified opening crosswalk entries for Gustav Flügel (1834) vs. Kufan
/// (Sura 1 Basmala shift & split final verse, plus unnumbered *muqaṭṭaʿāt*
/// opening markers in Suras 2 and 3). Full-Quran crosswalk tables can be loaded
/// via [AyahCrosswalk.parseTsv].
final AyahCrosswalk fluegelCoreCrosswalk = AyahCrosswalk(
  system: VerseNumberingSystem.fluegel,
  entries: const [
    AyahCrosswalkEntry(
      kufan: '1.1',
      alternate: '1.0',
      note: 'Opening Basmala unnumbered in Flügel (1834)',
    ),
    AyahCrosswalkEntry(kufan: '1.2', alternate: '1.1'),
    AyahCrosswalkEntry(kufan: '1.3', alternate: '1.2'),
    AyahCrosswalkEntry(kufan: '1.4', alternate: '1.3'),
    AyahCrosswalkEntry(kufan: '1.5', alternate: '1.4'),
    AyahCrosswalkEntry(kufan: '1.6', alternate: '1.5'),
    AyahCrosswalkEntry(
      kufan: '1.7',
      alternate: '1.6-7',
      note: 'Kufan 1:7 split at anʿamta ʿalayhim into Flügel 1:6–7',
    ),
    AyahCrosswalkEntry(
      kufan: '2.1',
      alternate: '2.0',
      note: 'Muqaṭṭaʿāt Alif-Lām-Mīm unnumbered in Flügel (1834)',
    ),
    AyahCrosswalkEntry(kufan: '2.2', alternate: '2.1'),
    AyahCrosswalkEntry(
      kufan: '3.1',
      alternate: '3.0',
      note: 'Muqaṭṭaʿāt Alif-Lām-Mīm unnumbered in Flügel (1834)',
    ),
    AyahCrosswalkEntry(kufan: '3.2', alternate: '3.1'),
  ],
);

/// Strips Arabic vocalization (*taškīl*), Quranic annotation marks (`U+06D6`–`U+06ED`),
/// dagger alif (`U+0670`), small high/low letters, and tatweel (`U+0640`) while
/// preserving consonantal letters and diacritical dots (*iʿǧām*).
String stripQuranicMarks(String text) {
  final out = StringBuffer();
  for (final rune in text.runes) {
    // Harakāt, tanwīn, shadda, sukūn, maddah/hamza combining marks, dagger alif,
    // tatweel, Quranic stop/annotation signs (U+06D6..U+06ED), small waw/ya.
    if (rune == 0x0640 ||
        (rune >= 0x064B && rune <= 0x065F) ||
        rune == 0x0670 ||
        (rune >= 0x06D6 && rune <= 0x06ED)) {
      continue;
    }
    out.writeCharCode(rune);
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

bool _isArabicLetterRune(int rune) =>
    (rune >= 0x0621 && rune <= 0x063A) ||
    (rune >= 0x0641 && rune <= 0x064A) ||
    rune == 0x0671;

/// Converts Arabic text into its classical dotless consonantal skeleton (*rasm* /
/// archigraphemes) for comparing *qirāʾāt* and early Hijazi/Kufic manuscripts.
///
/// Position-aware archigraphemes follow Arabic paleography:
/// - Initial/medial denticles `ب ت ث ن ي ئ` → `ٮ` (U+066E dotless beh), so
///   e.g. `يَعْلَمُونَ` and `تَعْلَمُونَ` share the exact same *rasm*.
/// - Final/isolated: `ب ت ث` → `ٮ`, `ن` → `ں` (dotless noon), `ي ئ ى` → `ى`.
/// - `ج ح خ` → `ح`, `د ذ` → `د`, `ر ز` → `ر`, `س ش` → `س`, `ص ض` → `ص`,
///   `ط ظ` → `ط`, `ع غ` → `ع`, `ف` → `ڡ`, `ق` → `ٯ`, `أ إ آ ٱ` → `ا`,
///   `ة` → `ه`, `ؤ` → `و`.
String toArabicRasm(String text, {bool keepStandaloneHamza = false}) {
  final stripped = stripQuranicMarks(text);
  final runes = stripped.runes.toList(growable: false);
  final out = StringBuffer();
  for (var i = 0; i < runes.length; i++) {
    final rune = runes[i];
    final hasNextLetter = i + 1 < runes.length && _isArabicLetterRune(runes[i + 1]);
    final mapped = switch (rune) {
      0x0621 => keepStandaloneHamza ? 'ء' : '', // ء standalone hamza
      0x0622 || 0x0623 || 0x0625 || 0x0671 => 'ا', // آ أ إ ٱ -> ا
      0x0624 => 'و', // ؤ -> و
      0x0626 || 0x064A => hasNextLetter ? 'ٮ' : 'ى', // ئ ي -> ٮ (init/med), ى (final)
      0x0628 || 0x062A || 0x062B => 'ٮ', // ب ت ث -> ٮ (dotless beh)
      0x0629 => 'ه', // ة -> ه
      0x062C || 0x062E => 'ح', // ج خ -> ح
      0x0630 => 'د', // ذ -> د
      0x0632 => 'ر', // ز -> ر
      0x0634 => 'س', // ش -> س
      0x0636 => 'ص', // ض -> ص
      0x0638 => 'ط', // ظ -> ط
      0x063A => 'ع', // غ -> ع
      0x0641 => 'ڡ', // ف -> ڡ (dotless feh)
      0x0642 => 'ٯ', // ق -> ٯ (dotless qaf)
      0x0646 => hasNextLetter ? 'ٮ' : 'ں', // ن -> ٮ (init/med), ں (final)
      _ => String.fromCharCode(rune),
    };
    out.write(mapped);
  }
  return out.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Whether two Arabic readings share the exact same dotless consonantal *rasm*.
bool sameRasm(String a, String b) => toArabicRasm(a) == toArabicRasm(b);

/// Textual-criticism classification of the difference between two Quranic
/// readings (for *qirāʾāt* and early manuscript apparatus).
enum ReadingDiffKind {
  /// Byte-for-byte identical after whitespace normalization.
  identical,

  /// Identical consonantal letters and dots; differs only in vowels/diacritics (*taškīl*).
  vocalization,

  /// Identical bare *rasm*; differs in diacritical dotting (*iʿǧām*, e.g. `يعلمون` vs `تعلمون`).
  dotting,

  /// Differs in the underlying consonantal skeleton (*rasm*, e.g. `ملك` vs `مالك`).
  rasm,
}

/// Classifies the orthographic/linguistic layer at which two Quranic readings differ.
ReadingDiffKind classifyQuranicDiff(String a, String b) {
  final na = a.trim().replaceAll(RegExp(r'\s+'), ' ');
  final nb = b.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (na == nb) return ReadingDiffKind.identical;
  if (stripQuranicMarks(na) == stripQuranicMarks(nb)) return ReadingDiffKind.vocalization;
  if (sameRasm(na, nb)) return ReadingDiffKind.dotting;
  return ReadingDiffKind.rasm;
}

/// Looks up the traditional [SajdahLocus] for a verse reference (e.g. `32.15` or
/// `32:15`), or returns null if the verse is not a *sajdah* locus.
SajdahLocus? sajdahAt(String ref) {
  final span = ayahSpan(ref);
  if (span == null || span.first != span.last) return null;
  for (final locus in sajdahLoci) {
    if (locus.sura == span.sura && locus.ayah == span.first) return locus;
  }
  return null;
}

/// Resolves passages carrying a structural annotation (such as `page`, `hizb`,
/// `ruku`, or `rub`) matching [value], returning distinct sorted passage indices.
List<int> _passagesWithAnnotation(Pack pack, String kind, String value) {
  final hits = <int>{};
  for (final a in pack.annotations) {
    if (a.type != kind) continue;
    final v = a.data['n'] ?? a.data['value'] ?? a.data['id'];
    if (v != value) continue;
    final p = pack.passageOf(a.start);
    if (p >= 0 && p < pack.passageCount) hits.add(p);
  }
  final sorted = hits.toList()..sort();
  return sorted;
}

final _manzil = RegExp(r'^(manzil|منزل|المنزل)$', caseSensitive: false);
final _sajdah = RegExp(r'^(sajdah?|prostration|سجدة|السجدة)$', caseSensitive: false);
final _page = RegExp(r'^(page|mushaf|p\.|صفحة|ص)$', caseSensitive: false);
final _hizb = RegExp(r'^(hizb|ḥizb|حزب|الحزب)$', caseSensitive: false);
final _ruku = RegExp(r"^(ruku['ʿ]?|rukūʿ?|ركوع|الركوع)$", caseSensitive: false);
final _fluegel = RegExp(r'^(fl[uü]e?gel)$', caseSensitive: false);

List<int> _resolveExtendedQuranDivision(Pack pack, String word, String? numbers) {
  int start((int, int) at) => pack.find('${at.$1}.${at.$2}').firstOrNull ?? 0;

  if (_manzil.hasMatch(word)) {
    final n = int.tryParse(numbers ?? '') ?? 0;
    if (n < 1 || n > manzilStarts.length) return const [];
    final to = n == manzilStarts.length ? pack.passageCount : start(manzilStarts[n]);
    return [for (var p = start(manzilStarts[n - 1]); p < to; p++) p];
  }

  if (_sajdah.hasMatch(word)) {
    if (numbers == null || numbers.isEmpty) {
      return [
        for (final locus in sajdahLoci) ...pack.find(locus.ref),
      ];
    }
    final n = int.tryParse(numbers) ?? 0;
    if (n < 1 || n > sajdahLoci.length) return const [];
    return pack.find(sajdahLoci[n - 1].ref);
  }

  if (_page.hasMatch(word) && numbers != null) {
    final n = int.tryParse(numbers);
    if (n == null || n < 1 || n > 604) return const [];
    return _passagesWithAnnotation(pack, 'page', '$n');
  }

  if (_hizb.hasMatch(word) && numbers != null) {
    final n = int.tryParse(numbers);
    if (n == null || n < 1 || n > 60) return const [];
    final annotated = _passagesWithAnnotation(pack, 'hizb', '$n');
    if (annotated.isNotEmpty) return annotated;
    // Odd hizbs begin at exact Juz boundaries (Hizb 2k-1 = Juz k).
    if (n.isOdd) {
      final juzIndex = (n + 1) ~/ 2;
      final from = start(juzStarts[juzIndex - 1]);
      final to = juzIndex == juzStarts.length ? pack.passageCount : start(juzStarts[juzIndex]);
      final mid = from + ((to - from) ~/ 2);
      return [for (var p = from; p < mid; p++) p];
    }
    return const [];
  }

  if (_ruku.hasMatch(word) && numbers != null) {
    final n = int.tryParse(numbers);
    if (n == null || n < 1) return const [];
    return _passagesWithAnnotation(pack, 'ruku', '$n');
  }

  if (_fluegel.hasMatch(word) && numbers != null) {
    final hits = fluegelCoreCrosswalk.toKufan(numbers);
    if (hits.isEmpty) return const [];
    return [for (final h in hits) ...pack.resolve(h.kufan)];
  }

  return const [];
}
