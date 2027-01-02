part of 'quran.dart';

// Derived from the 1.0 Quran metadata (C) 2008–2009 Tanzil.info, CC BY.
// https://tanzil.net/res/text/metadata/quran-data.xml
// SHA-256 8867c1d88191472adec9db694b3cd9f135b1a2ef580574d32cf888dcb22c5c7a
// The first quarter of each hizb and the first ayah of each Medina
// mushaf page, reduced to (sura, ayah). These are print locations,
// independent of display size, scrolling and translation line breaks.

// dart format off
const hizbStarts = [
  (1, 1), (2, 75), (2, 142), (2, 203), (2, 253), (3, 15), (3, 93), (3, 171),
  (4, 24), (4, 88), (4, 148), (5, 27), (5, 82), (6, 36), (6, 111), (7, 1),
  (7, 88), (7, 171), (8, 41), (9, 34), (9, 93), (10, 26), (11, 6), (11, 84),
  (12, 53), (13, 19), (15, 1), (16, 51), (17, 1), (17, 99), (18, 75), (20, 1),
  (21, 1), (22, 1), (23, 1), (24, 21), (25, 21), (26, 111), (27, 56), (28, 51),
  (29, 46), (31, 22), (33, 31), (34, 24), (36, 28), (37, 145), (39, 32), (40, 41),
  (41, 47), (43, 24), (46, 1), (48, 18), (51, 31), (55, 1), (58, 1), (62, 1),
  (67, 1), (72, 1), (78, 1), (87, 1),
];

const medinaPageStarts = [
  (1, 1), (2, 1), (2, 6), (2, 17), (2, 25), (2, 30), (2, 38), (2, 49),
  (2, 58), (2, 62), (2, 70), (2, 77), (2, 84), (2, 89), (2, 94), (2, 102),
  (2, 106), (2, 113), (2, 120), (2, 127), (2, 135), (2, 142), (2, 146), (2, 154),
  (2, 164), (2, 170), (2, 177), (2, 182), (2, 187), (2, 191), (2, 197), (2, 203),
  (2, 211), (2, 216), (2, 220), (2, 225), (2, 231), (2, 234), (2, 238), (2, 246),
  (2, 249), (2, 253), (2, 257), (2, 260), (2, 265), (2, 270), (2, 275), (2, 282),
  (2, 283), (3, 1), (3, 10), (3, 16), (3, 23), (3, 30), (3, 38), (3, 46),
  (3, 53), (3, 62), (3, 71), (3, 78), (3, 84), (3, 92), (3, 101), (3, 109),
  (3, 116), (3, 122), (3, 133), (3, 141), (3, 149), (3, 154), (3, 158), (3, 166),
  (3, 174), (3, 181), (3, 187), (3, 195), (4, 1), (4, 7), (4, 12), (4, 15),
  (4, 20), (4, 24), (4, 27), (4, 34), (4, 38), (4, 45), (4, 52), (4, 60),
  (4, 66), (4, 75), (4, 80), (4, 87), (4, 92), (4, 95), (4, 102), (4, 106),
  (4, 114), (4, 122), (4, 128), (4, 135), (4, 141), (4, 148), (4, 155), (4, 163),
  (4, 171), (4, 176), (5, 3), (5, 6), (5, 10), (5, 14), (5, 18), (5, 24),
  (5, 32), (5, 37), (5, 42), (5, 46), (5, 51), (5, 58), (5, 65), (5, 71),
  (5, 77), (5, 83), (5, 90), (5, 96), (5, 104), (5, 109), (5, 114), (6, 1),
  (6, 9), (6, 19), (6, 28), (6, 36), (6, 45), (6, 53), (6, 60), (6, 69),
  (6, 74), (6, 82), (6, 91), (6, 95), (6, 102), (6, 111), (6, 119), (6, 125),
  (6, 132), (6, 138), (6, 143), (6, 147), (6, 152), (6, 158), (7, 1), (7, 12),
  (7, 23), (7, 31), (7, 38), (7, 44), (7, 52), (7, 58), (7, 68), (7, 74),
  (7, 82), (7, 88), (7, 96), (7, 105), (7, 121), (7, 131), (7, 138), (7, 144),
  (7, 150), (7, 156), (7, 160), (7, 164), (7, 171), (7, 179), (7, 188), (7, 196),
  (8, 1), (8, 9), (8, 17), (8, 26), (8, 34), (8, 41), (8, 46), (8, 53),
  (8, 62), (8, 70), (9, 1), (9, 7), (9, 14), (9, 21), (9, 27), (9, 32),
  (9, 37), (9, 41), (9, 48), (9, 55), (9, 62), (9, 69), (9, 73), (9, 80),
  (9, 87), (9, 94), (9, 100), (9, 107), (9, 112), (9, 118), (9, 123), (10, 1),
  (10, 7), (10, 15), (10, 21), (10, 26), (10, 34), (10, 43), (10, 54), (10, 62),
  (10, 71), (10, 79), (10, 89), (10, 98), (10, 107), (11, 6), (11, 13), (11, 20),
  (11, 29), (11, 38), (11, 46), (11, 54), (11, 63), (11, 72), (11, 82), (11, 89),
  (11, 98), (11, 109), (11, 118), (12, 5), (12, 15), (12, 23), (12, 31), (12, 38),
  (12, 44), (12, 53), (12, 64), (12, 70), (12, 79), (12, 87), (12, 96), (12, 104),
  (13, 1), (13, 6), (13, 14), (13, 19), (13, 29), (13, 35), (13, 43), (14, 6),
  (14, 11), (14, 19), (14, 25), (14, 34), (14, 43), (15, 1), (15, 16), (15, 32),
  (15, 52), (15, 71), (15, 91), (16, 7), (16, 15), (16, 27), (16, 35), (16, 43),
  (16, 55), (16, 65), (16, 73), (16, 80), (16, 88), (16, 94), (16, 103), (16, 111),
  (16, 119), (17, 1), (17, 8), (17, 18), (17, 28), (17, 39), (17, 50), (17, 59),
  (17, 67), (17, 76), (17, 87), (17, 97), (17, 105), (18, 5), (18, 16), (18, 21),
  (18, 28), (18, 35), (18, 46), (18, 54), (18, 62), (18, 75), (18, 84), (18, 98),
  (19, 1), (19, 12), (19, 26), (19, 39), (19, 52), (19, 65), (19, 77), (19, 96),
  (20, 13), (20, 38), (20, 52), (20, 65), (20, 77), (20, 88), (20, 99), (20, 114),
  (20, 126), (21, 1), (21, 11), (21, 25), (21, 36), (21, 45), (21, 58), (21, 73),
  (21, 82), (21, 91), (21, 102), (22, 1), (22, 6), (22, 16), (22, 24), (22, 31),
  (22, 39), (22, 47), (22, 56), (22, 65), (22, 73), (23, 1), (23, 18), (23, 28),
  (23, 43), (23, 60), (23, 75), (23, 90), (23, 105), (24, 1), (24, 11), (24, 21),
  (24, 28), (24, 32), (24, 37), (24, 44), (24, 54), (24, 59), (24, 62), (25, 3),
  (25, 12), (25, 21), (25, 33), (25, 44), (25, 56), (25, 68), (26, 1), (26, 20),
  (26, 40), (26, 61), (26, 84), (26, 112), (26, 137), (26, 160), (26, 184), (26, 207),
  (27, 1), (27, 14), (27, 23), (27, 36), (27, 45), (27, 56), (27, 64), (27, 77),
  (27, 89), (28, 6), (28, 14), (28, 22), (28, 29), (28, 36), (28, 44), (28, 51),
  (28, 60), (28, 71), (28, 78), (28, 85), (29, 7), (29, 15), (29, 24), (29, 31),
  (29, 39), (29, 46), (29, 53), (29, 64), (30, 6), (30, 16), (30, 25), (30, 33),
  (30, 42), (30, 51), (31, 1), (31, 12), (31, 20), (31, 29), (32, 1), (32, 12),
  (32, 21), (33, 1), (33, 7), (33, 16), (33, 23), (33, 31), (33, 36), (33, 44),
  (33, 51), (33, 55), (33, 63), (34, 1), (34, 8), (34, 15), (34, 23), (34, 32),
  (34, 40), (34, 49), (35, 4), (35, 12), (35, 19), (35, 31), (35, 39), (35, 45),
  (36, 13), (36, 28), (36, 41), (36, 55), (36, 71), (37, 1), (37, 25), (37, 52),
  (37, 77), (37, 103), (37, 127), (37, 154), (38, 1), (38, 17), (38, 27), (38, 43),
  (38, 62), (38, 84), (39, 6), (39, 11), (39, 22), (39, 32), (39, 41), (39, 48),
  (39, 57), (39, 68), (39, 75), (40, 8), (40, 17), (40, 26), (40, 34), (40, 41),
  (40, 50), (40, 59), (40, 67), (40, 78), (41, 1), (41, 12), (41, 21), (41, 30),
  (41, 39), (41, 47), (42, 1), (42, 11), (42, 16), (42, 23), (42, 32), (42, 45),
  (42, 52), (43, 11), (43, 23), (43, 34), (43, 48), (43, 61), (43, 74), (44, 1),
  (44, 19), (44, 40), (45, 1), (45, 14), (45, 23), (45, 33), (46, 6), (46, 15),
  (46, 21), (46, 29), (47, 1), (47, 12), (47, 20), (47, 30), (48, 1), (48, 10),
  (48, 16), (48, 24), (48, 29), (49, 5), (49, 12), (50, 1), (50, 16), (50, 36),
  (51, 7), (51, 31), (51, 52), (52, 15), (52, 32), (53, 1), (53, 27), (53, 45),
  (54, 7), (54, 28), (54, 50), (55, 17), (55, 41), (55, 68), (56, 17), (56, 51),
  (56, 77), (57, 4), (57, 12), (57, 19), (57, 25), (58, 1), (58, 7), (58, 12),
  (58, 22), (59, 4), (59, 10), (59, 17), (60, 1), (60, 6), (60, 12), (61, 6),
  (62, 1), (62, 9), (63, 5), (64, 1), (64, 10), (65, 1), (65, 6), (66, 1),
  (66, 8), (67, 1), (67, 13), (67, 27), (68, 16), (68, 43), (69, 9), (69, 35),
  (70, 11), (70, 40), (71, 11), (72, 1), (72, 14), (73, 1), (73, 20), (74, 18),
  (74, 48), (75, 20), (76, 6), (76, 26), (77, 20), (78, 1), (78, 31), (79, 16),
  (80, 1), (81, 1), (82, 1), (83, 7), (83, 35), (85, 1), (86, 1), (87, 16),
  (89, 1), (89, 24), (91, 1), (92, 15), (95, 1), (97, 1), (98, 8), (100, 10),
  (103, 1), (106, 1), (109, 1), (112, 1),
];

// dart format on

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
final _pageAnnot = RegExp(r'^(page|mushaf|p\.|صفحة|ص)$', caseSensitive: false);
final _hizbAnnot = RegExp(r'^(hizb|ḥizb|حزب|الحزب)$', caseSensitive: false);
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

  if (_pageAnnot.hasMatch(word) && numbers != null) {
    final n = int.tryParse(numbers);
    if (n == null || n < 1 || n > 604) return const [];
    return _passagesWithAnnotation(pack, 'page', '$n');
  }

  if (_hizbAnnot.hasMatch(word) && numbers != null) {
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
