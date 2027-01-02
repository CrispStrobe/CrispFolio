part of '../commands.dart';

// CAMeL tags these accusative adverbials as nouns. Their complements
// are genitive. In particular بَيْنَ competes with the verb بَيَّنَ.
const _adverbs = {
  'مع': 'مَعَ',
  'عند': 'عِنْدَ',
  'بعد': 'بَعْدَ',
  'قبل': 'قَبْلَ',
  'بين': 'بَيْنَ',
  'وبين': 'وَبَيْنَ',
};

const _accompaniment = {
  'معه': 'مَعَهُ',
  'معها': 'مَعَهَا',
  'معهم': 'مَعَهُم',
  'معهما': 'مَعَهُمَا',
};

final _possessiveEnding = RegExp(r'ُ(هُ|هَا|هُم|هُمَا)$');

int _adverbPreference(
  Pack pack,
  int token,
  List<Json> forms,
  int left,
  bool Function(int) joined,
  Json? Function(int) neighbor,
) {
  final text = pack.layer('text')!;
  final surface = text.value(left);
  final right = left + 1;
  final complement = text.value(right);
  final before = joined(left - 1) ? text.value(left - 1) : '';
  // من بينِ, من قبلُ and similar expressions have different government.
  if (_constructPreps.containsKey(before) || before == 'أما') return -1;

  final other = token == left ? right : left;
  final raw = pack.layer('camelCandidates')?.value(other);
  if (raw == null || raw.isEmpty) return -1;
  final adjacent = decodeArabicCandidates(raw);
  if (!_canRankArabic(adjacent)) return -1;
  final chosen = AddedMarks.of(pack, other)?.chosen == true ? shownWholeWord(pack, other) : null;
  final adverbs = token == left ? forms : adjacent;
  final nouns = token == left ? adjacent : forms;
  final wanted = _adverbs[surface]!;
  final a = adverbs.indexWhere((c) => c['diac'] == wanted && c['cas'] == 'a' && c['pos'] == 'noun');
  if (a < 0 || (token == right && chosen != null && chosen != wanted)) return -1;

  final fixed = token == left ? chosen : null;
  final noun = _firstArabicReading(complement, nouns, fixed);
  if (noun == null) return -1;
  final after = joined(right) ? text.value(right + 1) : '';
  if (surface == 'بين' &&
      !const {
        'فرق',
        'الفرق',
        'الخلاف',
        'التفرقة',
        'التمييز',
        'والتمييز',
        'الجوار',
        'فيما',
      }.contains(before) &&
      after != 'وبين') {
    return -1;
  }
  if (surface == 'وبين' &&
      !const {'بينه', 'بيني', 'بينها', 'بينهم', 'بيننا'}.contains(before) &&
      !(joined(left - 2) && text.value(left - 2) == 'بين')) {
    return -1;
  }
  // قَبِلَ can also mean "he accepted". Limit this preference to time expressions.
  if (surface == 'قبل' &&
      !const {
        'بلوغ',
        'الانتهاء',
        'الفراغ',
        'الوصول',
        'دخول',
        'طلوع',
        'غروب',
        'الفجر',
      }.contains(complement)) {
    return -1;
  }

  if (noun['pos'] == 'pron_dem' && token == left) return a;
  if (noun['pos'] != 'noun' || noun['lex'] == null) return -1;
  final form = noun['diac'] as String;
  int n;
  if (complement.startsWith('ال')) {
    n = _constructIndex(complement, nouns, noun);
    // In a dispute between people الخَلْق is distinct from الخُلْق (character).
    if (surface == 'بين' && complement == 'الخلق' && before == 'الخلاف') {
      final people = nouns.indexWhere(
        (c) =>
            c['diac'] == 'الخَلْقِ' && c['pos'] == 'noun' && c['lex'] == 'خَلْق' && c['cas'] == 'g',
      );
      if (people >= 0) n = people;
    }
  } else if (after.startsWith('ال') && !_possessiveEnding.hasMatch(form)) {
    final tail = neighbor(right + 1);
    if (tail?['cas'] != 'g' || !const {'noun', 'noun_prop'}.contains(tail?['pos'])) return -1;
    n = _constructIndex(complement, nouns, noun);
  } else if (noun['cas'] == 'n' && _possessiveEnding.hasMatch(form)) {
    final genitive = form.replaceFirstMapped(
      _possessiveEnding,
      (m) => switch (m[1]) {
        'هُ' => 'ِهِ',
        'هُم' => 'ِهِم',
        'هُمَا' => 'ِهِمَا',
        _ => 'ِهَا',
      },
    );
    n = nouns.indexWhere(
      (c) =>
          c['diac'] == genitive &&
          c['cas'] == 'g' &&
          const ['pos', 'lex', 'root', 'num', 'gen'].every((key) => c[key] == noun[key]),
    );
  } else if (noun['cas'] == 'g' && fixed != null) {
    n = nouns.indexOf(noun);
  } else {
    return -1;
  }
  if (n < 0 || (fixed != null && nouns[n]['diac'] != fixed)) return -1;
  return token == left ? a : n;
}
