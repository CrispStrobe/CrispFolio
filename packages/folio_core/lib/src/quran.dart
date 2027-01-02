import 'dart:convert';

import 'fold.dart';
import 'licence.dart';
import 'pack.dart';

part 'quran_divisions.dart';
part 'tafsir.dart';

/// A chapter of the Quran.
class Sura {
  const Sura._(
    this.number,
    this.name,
    this.arabic,
    this.verses,
    this.revealed, {
    required this.meccan,
  });

  final int number;

  /// Its name in Latin letters, and in Arabic.
  final String name, arabic;
  final int verses;

  /// Its place in the order of revelation, as the Egyptian edition of 1924 counts.
  final int revealed;

  /// Revealed before the emigration to Medina.
  final bool meccan;
}

/// The chapters of the Quran in their order. Names, places and numbers are from
/// the metadata of the Tanzil project, tanzil.net, CC BY.
const suras = [
  Sura._(1, 'Al-Faatiha', 'الفاتحة', 7, 5, meccan: true),
  Sura._(2, 'Al-Baqara', 'البقرة', 286, 87, meccan: false),
  Sura._(3, 'Aal-i-Imraan', 'آل عمران', 200, 89, meccan: false),
  Sura._(4, 'An-Nisaa', 'النساء', 176, 92, meccan: false),
  Sura._(5, 'Al-Maaida', 'المائدة', 120, 112, meccan: false),
  Sura._(6, "Al-An'aam", 'الأنعام', 165, 55, meccan: true),
  Sura._(7, "Al-A'raaf", 'الأعراف', 206, 39, meccan: true),
  Sura._(8, 'Al-Anfaal', 'الأنفال', 75, 88, meccan: false),
  Sura._(9, 'At-Tawba', 'التوبة', 129, 113, meccan: false),
  Sura._(10, 'Yunus', 'يونس', 109, 51, meccan: true),
  Sura._(11, 'Hud', 'هود', 123, 52, meccan: true),
  Sura._(12, 'Yusuf', 'يوسف', 111, 53, meccan: true),
  Sura._(13, "Ar-Ra'd", 'الرعد', 43, 96, meccan: false),
  Sura._(14, 'Ibrahim', 'ابراهيم', 52, 72, meccan: true),
  Sura._(15, 'Al-Hijr', 'الحجر', 99, 54, meccan: true),
  Sura._(16, 'An-Nahl', 'النحل', 128, 70, meccan: true),
  Sura._(17, 'Al-Israa', 'الإسراء', 111, 50, meccan: true),
  Sura._(18, 'Al-Kahf', 'الكهف', 110, 69, meccan: true),
  Sura._(19, 'Maryam', 'مريم', 98, 44, meccan: true),
  Sura._(20, 'Taa-Haa', 'طه', 135, 45, meccan: true),
  Sura._(21, 'Al-Anbiyaa', 'الأنبياء', 112, 73, meccan: true),
  Sura._(22, 'Al-Hajj', 'الحج', 78, 103, meccan: false),
  Sura._(23, 'Al-Muminoon', 'المؤمنون', 118, 74, meccan: true),
  Sura._(24, 'An-Noor', 'النور', 64, 102, meccan: false),
  Sura._(25, 'Al-Furqaan', 'الفرقان', 77, 42, meccan: true),
  Sura._(26, "Ash-Shu'araa", 'الشعراء', 227, 47, meccan: true),
  Sura._(27, 'An-Naml', 'النمل', 93, 48, meccan: true),
  Sura._(28, 'Al-Qasas', 'القصص', 88, 49, meccan: true),
  Sura._(29, 'Al-Ankaboot', 'العنكبوت', 69, 85, meccan: true),
  Sura._(30, 'Ar-Room', 'الروم', 60, 84, meccan: true),
  Sura._(31, 'Luqman', 'لقمان', 34, 57, meccan: true),
  Sura._(32, 'As-Sajda', 'السجدة', 30, 75, meccan: true),
  Sura._(33, 'Al-Ahzaab', 'الأحزاب', 73, 90, meccan: false),
  Sura._(34, 'Saba', 'سبإ', 54, 58, meccan: true),
  Sura._(35, 'Faatir', 'فاطر', 45, 43, meccan: true),
  Sura._(36, 'Yaseen', 'يس', 83, 41, meccan: true),
  Sura._(37, 'As-Saaffaat', 'الصافات', 182, 56, meccan: true),
  Sura._(38, 'Saad', 'ص', 88, 38, meccan: true),
  Sura._(39, 'Az-Zumar', 'الزمر', 75, 59, meccan: true),
  Sura._(40, 'Al-Ghaafir', 'غافر', 85, 60, meccan: true),
  Sura._(41, 'Fussilat', 'فصلت', 54, 61, meccan: true),
  Sura._(42, 'Ash-Shura', 'الشورى', 53, 62, meccan: true),
  Sura._(43, 'Az-Zukhruf', 'الزخرف', 89, 63, meccan: true),
  Sura._(44, 'Ad-Dukhaan', 'الدخان', 59, 64, meccan: true),
  Sura._(45, 'Al-Jaathiya', 'الجاثية', 37, 65, meccan: true),
  Sura._(46, 'Al-Ahqaf', 'الأحقاف', 35, 66, meccan: true),
  Sura._(47, 'Muhammad', 'محمد', 38, 95, meccan: false),
  Sura._(48, 'Al-Fath', 'الفتح', 29, 111, meccan: false),
  Sura._(49, 'Al-Hujuraat', 'الحجرات', 18, 106, meccan: false),
  Sura._(50, 'Qaaf', 'ق', 45, 34, meccan: true),
  Sura._(51, 'Adh-Dhaariyat', 'الذاريات', 60, 67, meccan: true),
  Sura._(52, 'At-Tur', 'الطور', 49, 76, meccan: true),
  Sura._(53, 'An-Najm', 'النجم', 62, 23, meccan: true),
  Sura._(54, 'Al-Qamar', 'القمر', 55, 37, meccan: true),
  Sura._(55, 'Ar-Rahmaan', 'الرحمن', 78, 97, meccan: false),
  Sura._(56, 'Al-Waaqia', 'الواقعة', 96, 46, meccan: true),
  Sura._(57, 'Al-Hadid', 'الحديد', 29, 94, meccan: false),
  Sura._(58, 'Al-Mujaadila', 'المجادلة', 22, 105, meccan: false),
  Sura._(59, 'Al-Hashr', 'الحشر', 24, 101, meccan: false),
  Sura._(60, 'Al-Mumtahana', 'الممتحنة', 13, 91, meccan: false),
  Sura._(61, 'As-Saff', 'الصف', 14, 109, meccan: false),
  Sura._(62, "Al-Jumu'a", 'الجمعة', 11, 110, meccan: false),
  Sura._(63, 'Al-Munaafiqoon', 'المنافقون', 11, 104, meccan: false),
  Sura._(64, 'At-Taghaabun', 'التغابن', 18, 108, meccan: false),
  Sura._(65, 'At-Talaaq', 'الطلاق', 12, 99, meccan: false),
  Sura._(66, 'At-Tahrim', 'التحريم', 12, 107, meccan: false),
  Sura._(67, 'Al-Mulk', 'الملك', 30, 77, meccan: true),
  Sura._(68, 'Al-Qalam', 'القلم', 52, 2, meccan: true),
  Sura._(69, 'Al-Haaqqa', 'الحاقة', 52, 78, meccan: true),
  Sura._(70, "Al-Ma'aarij", 'المعارج', 44, 79, meccan: true),
  Sura._(71, 'Nooh', 'نوح', 28, 71, meccan: true),
  Sura._(72, 'Al-Jinn', 'الجن', 28, 40, meccan: true),
  Sura._(73, 'Al-Muzzammil', 'المزمل', 20, 3, meccan: true),
  Sura._(74, 'Al-Muddaththir', 'المدثر', 56, 4, meccan: true),
  Sura._(75, 'Al-Qiyaama', 'القيامة', 40, 31, meccan: true),
  Sura._(76, 'Al-Insaan', 'الانسان', 31, 98, meccan: false),
  Sura._(77, 'Al-Mursalaat', 'المرسلات', 50, 33, meccan: true),
  Sura._(78, 'An-Naba', 'النبإ', 40, 80, meccan: true),
  Sura._(79, "An-Naazi'aat", 'النازعات', 46, 81, meccan: true),
  Sura._(80, 'Abasa', 'عبس', 42, 24, meccan: true),
  Sura._(81, 'At-Takwir', 'التكوير', 29, 7, meccan: true),
  Sura._(82, 'Al-Infitaar', 'الإنفطار', 19, 82, meccan: true),
  Sura._(83, 'Al-Mutaffifin', 'المطففين', 36, 86, meccan: true),
  Sura._(84, 'Al-Inshiqaaq', 'الإنشقاق', 25, 83, meccan: true),
  Sura._(85, 'Al-Burooj', 'البروج', 22, 27, meccan: true),
  Sura._(86, 'At-Taariq', 'الطارق', 17, 36, meccan: true),
  Sura._(87, "Al-A'laa", 'الأعلى', 19, 8, meccan: true),
  Sura._(88, 'Al-Ghaashiya', 'الغاشية', 26, 68, meccan: true),
  Sura._(89, 'Al-Fajr', 'الفجر', 30, 10, meccan: true),
  Sura._(90, 'Al-Balad', 'البلد', 20, 35, meccan: true),
  Sura._(91, 'Ash-Shams', 'الشمس', 15, 26, meccan: true),
  Sura._(92, 'Al-Lail', 'الليل', 21, 9, meccan: true),
  Sura._(93, 'Ad-Dhuhaa', 'الضحى', 11, 11, meccan: true),
  Sura._(94, 'Ash-Sharh', 'الشرح', 8, 12, meccan: true),
  Sura._(95, 'At-Tin', 'التين', 8, 28, meccan: true),
  Sura._(96, 'Al-Alaq', 'العلق', 19, 1, meccan: true),
  Sura._(97, 'Al-Qadr', 'القدر', 5, 25, meccan: true),
  Sura._(98, 'Al-Bayyina', 'البينة', 8, 100, meccan: false),
  Sura._(99, 'Az-Zalzala', 'الزلزلة', 8, 93, meccan: false),
  Sura._(100, 'Al-Aadiyaat', 'العاديات', 11, 14, meccan: true),
  Sura._(101, "Al-Qaari'a", 'القارعة', 11, 30, meccan: true),
  Sura._(102, 'At-Takaathur', 'التكاثر', 8, 16, meccan: true),
  Sura._(103, 'Al-Asr', 'العصر', 3, 13, meccan: true),
  Sura._(104, 'Al-Humaza', 'الهمزة', 9, 32, meccan: true),
  Sura._(105, 'Al-Fil', 'الفيل', 5, 19, meccan: true),
  Sura._(106, 'Quraish', 'قريش', 4, 29, meccan: true),
  Sura._(107, "Al-Maa'un", 'الماعون', 7, 17, meccan: true),
  Sura._(108, 'Al-Kawthar', 'الكوثر', 3, 15, meccan: true),
  Sura._(109, 'Al-Kaafiroon', 'الكافرون', 6, 18, meccan: true),
  Sura._(110, 'An-Nasr', 'النصر', 3, 114, meccan: false),
  Sura._(111, 'Al-Masad', 'المسد', 5, 6, meccan: true),
  Sura._(112, 'Al-Ikhlaas', 'الإخلاص', 4, 22, meccan: true),
  Sura._(113, 'Al-Falaq', 'الفلق', 5, 20, meccan: true),
  Sura._(114, 'An-Naas', 'الناس', 6, 21, meccan: true),
];

/// Where each of the thirty parts for reading begins: chapter and verse. Some
/// prints divide a few of them one or more verses elsewhere.
const juzStarts = [
  (1, 1),
  (2, 142),
  (2, 253),
  (3, 93),
  (4, 24),
  (4, 148),
  (5, 82),
  (6, 111),
  (7, 88),
  (8, 41),
  (9, 93),
  (11, 6),
  (12, 53),
  (15, 1),
  (17, 1),
  (18, 75),
  (21, 1),
  (23, 1),
  (25, 21),
  (27, 56),
  (29, 46),
  (33, 31),
  (36, 28),
  (39, 32),
  (41, 47),
  (46, 1),
  (51, 31),
  (58, 1),
  (67, 1),
  (78, 1),
];

/// The chapters in the order in which they were revealed.
final List<Sura> surasByRevelation = [...suras]..sort((a, b) => a.revealed.compareTo(b.revealed));

/// Whether [pack] is the Quran or a translation of it. The numbers of its
/// chapters and verses tell.
bool isQuran(Pack pack) => _quran[pack] ??=
    !isTafsir(pack) &&
    pack.info.references == 'plain' &&
    pack.outline.length == suras.length &&
    pack.find('114.6').isNotEmpty &&
    pack.find('2.286').isNotEmpty &&
    pack.find('2.287').isEmpty;

final _quran = Expando<bool>();

/// The chapter that [passage] of the Quran belongs to.
Sura suraOf(Pack pack, int passage) => suras[int.parse(pack.refs[passage].split('.').first) - 1];

/// Fixed Hafs reading divisions in the Medina mushaf.
enum QuranDivision {
  juz(juzStarts),
  hizb(hizbStarts),
  page(medinaPageStarts);

  const QuranDivision(this.starts);
  final List<(int, int)> starts;

  /// The one-based location of an ayah.
  int numberAt(int sura, int ayah) =>
      starts.lastIndexWhere((at) => at.$1 < sura || (at.$1 == sura && at.$2 <= ayah)) + 1;
}

QuranDivision? quranDivisionNamed(String name) {
  if (_juz.hasMatch(name)) return QuranDivision.juz;
  if (_hizb.hasMatch(name)) return QuranDivision.hizb;
  if (_page.hasMatch(name)) return QuranDivision.page;
  return null;
}

/// Resolve one location even before the chosen edition has been installed.
(int, int)? quranDestination(String input) {
  final text = quranDigits(input).trim();
  final named = _named.firstMatch(text);
  final word = named?[1]?.trim() ?? '';
  final numbers = named == null ? text : named[2] ?? '';
  if (quranDivisionNamed(word) case final division?) {
    final n = int.tryParse(numbers) ?? 0;
    return n >= 1 && n <= division.starts.length ? division.starts[n - 1] : null;
  }
  final parts = numbers.split(RegExp('[:,.]'));
  final chapter = word.isEmpty || _sura.hasMatch(word)
      ? int.tryParse(parts.removeAt(0))
      : suraNamed(word)?.number;
  if (chapter == null || chapter < 1 || chapter > suras.length || parts.length > 1) return null;
  final ayah = numbers.isEmpty || parts.isEmpty ? 1 : int.tryParse(parts.single);
  if (ayah == null || ayah < 1 || ayah > suras[chapter - 1].verses) return null;
  return (chapter, ayah);
}

/// The passages of the Quran that [ref] names in words: `Al-Baqara 255`,
/// `Sura 2:255-257`, `البقرة`, or `Juz 30`.
List<int> resolveQuran(Pack pack, String ref) {
  final m = _named.firstMatch(ref.trim());
  if (m == null) return const [];
  final word = m[1]!.trim(), numbers = m[2]?.replaceAll(RegExp('[:,]'), '.');
  if (quranDivisionNamed(word) case final division?) {
    final starts = division.starts;
    final n = int.tryParse(numbers ?? '') ?? 0;
    if (n < 1 || n > starts.length) return const [];
    int? start((int, int) at) => pack.find('${at.$1}.${at.$2}').firstOrNull;
    final from = start(starts[n - 1]);
    final to = n == starts.length ? pack.passageCount : start(starts[n]);
    if (from == null || to == null) return const [];
    return [for (var p = from; p < to; p++) p];
  }
  if (_sura.hasMatch(word)) return numbers == null ? const [] : pack.resolve(numbers);
  final extended = _resolveExtendedQuranDivision(pack, word, numbers);
  if (extended.isNotEmpty) return extended;
  final sura = suraNamed(word);
  if (sura == null) return const [];
  return pack.resolve(numbers == null ? '${sura.number}' : '${sura.number}.$numbers');
}

final _named = RegExp(r'^(\D+?)\s*(\d[\d.:,\-–\s]*)?$');
final _juz = RegExp(r"^(juz['ʾʼ’]?|dschuz['ʾʼ’]?|جزء|الجزء)$", caseSensitive: false);
final _hizb = RegExp(r'^(hizb|ḥizb|حزب|الحزب)$', caseSensitive: false);
final _page = RegExp(r'^(page|seite|mushaf|p\.|صفحة|الصفحة)$', caseSensitive: false);
final _sura = RegExp(r'^(s[uū]rah?|sure|sourate|سورة)$', caseSensitive: false);

/// Accept Arabic and Persian numerals in references and the chapter browser.
String quranDigits(String input) =>
    input.replaceAllMapped(RegExp('[٠-٩۰-۹]'), (m) => (m[0]!.codeUnitAt(0) & 15).toString());

/// Filter without changing the order selected by the reader.
Iterable<Sura> filterSuras(Iterable<Sura> all, String query) {
  final text = quranDigits(query).trim();
  if (text.isEmpty) return all;
  final match = _named.firstMatch(text);
  final word = match?[1]?.trim() ?? '';
  if (word.isEmpty || _sura.hasMatch(word)) {
    final number = (match?[2] ?? text).split(RegExp('[.:,]')).first;
    return all.where((s) => s.number.toString() == number);
  }
  final key = _key(word);
  return all.where((s) => _key(s.name).contains(key) || _key(s.arabic).contains(key));
}

/// The chapter called [name], in Arabic or in one of the usual spellings with
/// Latin letters: `al-Baqara`, `Baqarah`, `Ya-Sin`, `Yaseen`.
Sura? suraNamed(String name) => _byName[_key(name)];

final _byName = {
  for (final s in suras) ...{_key(s.name): s, _key(s.arabic): s},
  'imran': suras[2],
};

/// [name] without what the spellings differ in: the article, long vowels,
/// doubled letters and signs.
String _key(String name) {
  var s = fold(name.trim(), 'ar').replaceFirst(RegExp(r'^(sura[ht]?|sure|سوره)\s+'), '');
  if (RegExp(r'[\u0600-\u06FF]').hasMatch(s)) {
    return s.replaceFirst(RegExp('^ال'), '').replaceAll(RegExp(r'\s'), '');
  }
  s = fold(s, 'en').replaceAll(RegExp("[ʿʾʼ‘’'`]"), '');
  s = s
      .replaceFirst(RegExp(r'^a(l|n|r|sh|s|t|z|dh|d)[- ](?=\w)'), '')
      .replaceAll(RegExp('[^a-z]'), '');
  for (final (from, to) in const [
    ('oo', 'u'),
    ('ou', 'u'),
    ('ee', 'i'),
    ('ai', 'ay'),
    ('au', 'aw'),
    ('dsch', 'j'),
    ('dh', 'd'),
    ('th', 't'),
  ]) {
    s = s.replaceAll(from, to);
  }
  s = s.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);
  return s.replaceFirst(RegExp(r'(?<=a)h$'), '');
}

/// Every requested ayah must have an exact match. A prefix can also resolve
/// to a chapter or a subdivision and must never stand in for a missing verse.
List<int>? matchingAyahs(Pack edition, Iterable<String> references) {
  if (!isQuran(edition)) return null;
  final places = <int>[];
  for (final ref in references) {
    final found = edition.find(ref);
    if (found.length != 1 || edition.refs[found.single] != ref) return null;
    places.add(found.single);
  }
  return places;
}

/// One tafsir entry covers one continuous passage within a sura.
typedef AyahSpan = ({int sura, int first, int last});

final _span = RegExp(r'^([1-9]\d{0,2})[:.]([1-9]\d{0,2})(?:[-–]([1-9]\d{0,2}))?$');

AyahSpan? ayahSpan(String ref) {
  final m = _span.firstMatch(quranDigits(ref).trim());
  if (m == null) return null;
  final s = int.parse(m[1]!), a = int.parse(m[2]!), b = int.parse(m[3] ?? m[2]!);
  if (s > suras.length || b < a || b > suras[s - 1].verses) return null;
  return (sura: s, first: a, last: b);
}

/// Visit each overlapping note once, even if it covers several requested ayahs.
Iterable<int> tafsirPlaces(Pack notes, String from, String to) sync* {
  if (!isTafsir(notes)) return;
  final a = ayahSpan(from), b = ayahSpan(to);
  if (a == null || b == null || (a.sura == b.sura && a.first > b.last)) return;
  for (var s = a.sura; s <= b.sura; s++) {
    for (final p in notes.find('$s')) {
      final span = ayahSpan(notes.refs[p]);
      if (span == null ||
          s == a.sura && span.last < a.first ||
          s == b.sura && span.first > b.last) {
        continue;
      }
      yield p;
    }
  }
}
