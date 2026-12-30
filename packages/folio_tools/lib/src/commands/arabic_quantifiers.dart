part of '../commands.dart';

const _quantifiers = {'كل', 'وكل', 'لكل', 'غير'};

const _hundredsAndThousands = {'مئة': 'مِئَة', 'مائة': 'مِائَة', 'ألف': 'أَلْف'};
const _countedPeriods = {'سنة': 'سَنَة', 'عام': 'عَام', 'يوم': 'يَوْم', 'شهر': 'شَهْر'};

// The construct head loses tanwin and receives case from its own governor.
// Its complement is genitive and can itself be indefinite (في كلِّ عصرٍ).
int _quantifierReading(
  Pack pack,
  int token,
  List<Json> forms,
  int head,
  bool Function(int) joined,
  Json? Function(int) neighbor,
) {
  if (!joined(head)) return -1;
  final text = pack.layer('text')!;
  final surface = text.value(head);
  final right = head + 1;
  final word = text.value(right);
  final before = joined(head - 1) ? text.value(head - 1) : '';
  final prep = _constructPreps[before];
  final particle = _nominalParticles[before];
  final other = surface == 'غير';
  String? selected(int at) =>
      at != token && AddedMarks.of(pack, at)?.chosen == true ? shownWholeWord(pack, at) : null;
  List<Json> readings(int at) {
    if (at == token) return forms;
    final raw = pack.layer('camelCandidates')?.value(at);
    if (raw == null || raw.isEmpty) return const [];
    final list = decodeArabicCandidates(raw);
    return _canRankArabic(list) ? list : const [];
  }

  final heads = readings(head);
  final fixedHead = selected(head);
  final top = _firstArabicReading(surface, heads, fixedHead);
  if (top == null) return -1;
  // A singular followed by its own definite plural in a partitive
  // (وكل كتاب من الكتب) supports the construct even without a comma.
  bool partitive() {
    if (surface != 'وكل' ||
        !joined(right) ||
        text.value(right + 1) != 'من' ||
        !joined(right + 1) ||
        !text.value(right + 2).startsWith('ال')) {
      return false;
    }
    final fixedMin = selected(right + 1);
    if (fixedMin != null && fixedMin != 'مِنْ') return false;
    final singular = neighbor(right);
    final plural = neighbor(right + 2);
    return singular?['pos'] == 'noun' &&
        singular?['num'] == 's' &&
        singular?['lex'] != null &&
        plural?['pos'] == 'noun' &&
        plural?['num'] == 'p' &&
        plural?['cas'] == 'g' &&
        plural?['lex'] == singular?['lex'];
  }

  final isPartitive = partitive();

  // The governor may be one noun further left, as in عن عقيدة كل فرقة.
  int outerIndex = -1;
  int preposition = -1;
  String ending;
  if (surface == 'لكل') {
    if (top['cas'] != 'g') return -1;
    ending = 'g';
  } else if (prep != null && surface != 'وكل') {
    if (top['cas'] != 'g') return -1;
    final fixed = selected(head - 1);
    if (fixed != null && fixed != prep) return -1;
    preposition = readings(head - 1).indexWhere((c) => c['pos'] == 'prep' && c['diac'] == prep);
    if (preposition < 0) return -1;
    ending = 'g';
  } else if (surface == 'كل' && before.isNotEmpty && particle == null) {
    final outer = neighbor(head - 1);
    if (outer == null || outer['pos'] != 'noun' || outer['cas'] != 'g') return -1;
    final governor = joined(head - 2) ? _constructPreps[text.value(head - 2)] : null;
    if (governor != null) {
      final fixed = selected(head - 2);
      if (fixed != null && fixed != governor) return -1;
      preposition = readings(
        head - 2,
      ).indexWhere((c) => c['pos'] == 'prep' && c['diac'] == governor);
      if (preposition < 0) return -1;
    } else {
      final prefix = _attachedPrep.firstMatch(outer['diac'] as String);
      final lex = outer['lex'];
      if (prefix == null || lex is! String || lex.startsWith(prefix[1]![0])) return -1;
    }
    final candidates = readings(head - 1);
    outerIndex = _constructIndex(before, candidates, outer);
    final choice = selected(head - 1);
    if (outerIndex < 0 || (choice != null && choice != candidates[outerIndex]['diac'])) return -1;
    ending = 'g';
  } else if (surface == 'كل' && particle != null && neighbor(head - 1)?['diac'] == particle.$1) {
    ending = 'a';
  } else if (other && const {'هو', 'هي'}.contains(before) && neighbor(head - 1)?['pos'] == 'pron') {
    ending = 'n';
  } else if (other &&
      const {'كان', 'كانت'}.contains(before) &&
      neighbor(head - 1)?['lex'] == 'كَان') {
    ending = 'a';
  } else if (!other &&
      (before.isEmpty || isPartitive) &&
      !const {
        'يوم',
        'ليلة',
        'مرة',
        'ساعة',
        'حين',
        'وقت',
        'عام',
        'سنة',
        'شهر',
        'أسبوع',
        'صباح',
        'مساء',
      }.contains(word) &&
      ((top['cas'] == 'n' && top['pos'] == 'noun_quant') ||
          (surface == 'وكل' &&
              top['lex'] == 'وَكَل' &&
              joined(right) &&
              neighbor(right + 1)?['pos'] == 'verb'))) {
    ending = 'n';
  } else {
    return -1;
  }

  final stem = switch (surface) {
    'غير' => 'غَيْر',
    'وكل' => 'وَكُلّ',
    'لكل' => 'لِكُلّ',
    _ => 'كُلّ',
  };
  final headForm =
      stem +
      switch (ending) {
        'g' => 'ِ',
        'a' => 'َ',
        _ => 'ُ',
      };
  if (fixedHead != null && fixedHead != headForm) return -1;
  final h = heads.indexWhere(
    (c) =>
        c['diac'] == headForm &&
        c['cas'] == ending &&
        c['pos'] == (other ? 'noun' : 'noun_quant') &&
        c['lex'] == (other ? 'غَيْر' : 'كُلّ'),
  );
  if (h < 0) return -1;

  int governingIndex() {
    if (token == head) return h;
    if (token == head - 1 && outerIndex >= 0) return outerIndex;
    return preposition;
  }

  final list = readings(right);
  final fixed = selected(right);
  final noun = _firstArabicReading(word, list, fixed);
  if (noun == null) return -1;
  // In كل ألف سنة the numeral is itself a construct head. Both
  // genitives must be available before displacing e.g. سُنَّة (custom).
  final number = _hundredsAndThousands[word];
  if (!other &&
      number != null &&
      joined(right) &&
      _countedPeriods.containsKey(text.value(right + 1))) {
    final unit = right + 1;
    final period = _countedPeriods[text.value(unit)];
    if (period == null || (joined(unit) && text.value(unit + 1).startsWith('ال'))) return -1;
    int match(int at, List<Json> candidates, String lex, String pos, String form) {
      final choice = selected(at);
      if (choice != null && choice != form) return -1;
      return candidates.indexWhere(
        (c) =>
            c['pos'] == pos &&
            c['lex'] == lex &&
            c['diac'] == form &&
            c['cas'] == 'g' &&
            c['num'] == 's',
      );
    }

    final n = match(right, list, number, 'noun_num', '$number\u0650');
    final u = match(unit, readings(unit), period, 'noun', '$period\u064d');
    if (n < 0 || u < 0) return -1;
    if (token == unit) return u;
    if (token == right) return n;
    return governingIndex();
  }

  int index;
  if (other && prep != null && word == 'الله') {
    index = list.indexWhere(
      (c) => c['pos'] == 'noun_prop' && c['cas'] == 'g' && c['diac'] == 'اللَّٰهِ',
    );
  } else if (other && prep != null && word == 'القبلة') {
    index = _prayerDirection(pack, right, list, joined);
  } else if (word == 'ما' || word == 'من') {
    if (!joined(right)) return -1;
    final predicate = neighbor(right + 1);
    if (predicate?['pos'] != 'verb' &&
        !(word == 'ما' && const {'pron', 'part_neg'}.contains(predicate?['pos']))) {
      return -1;
    }
    index = list.indexWhere(
      (c) => c['pos'] == 'pron_rel' && c['diac'] == (word == 'من' ? 'مَنْ' : 'مَا'),
    );
  } else {
    if (other && prep == null && noun['pos'] != 'adj') return -1;
    if (!const {'noun', 'noun_num', 'adj'}.contains(noun['pos']) || noun['lex'] == null) return -1;
    if (word.startsWith('ال')) {
      index = _constructIndex(word, list, noun);
    } else {
      // Only change the case vowel. Avoid imposing tanwin on the head
      // of a further construct or on a word carrying a possessive suffix.
      if (joined(right) && text.value(right + 1).startsWith('ال')) return -1;
      final form = noun['diac'] as String;
      if (!form.endsWith('ٌ') && !form.endsWith('ٍ')) return -1;
      final target = '${form.substring(0, form.length - 1)}ٍ';
      if (!compatibleArabicReading(word, target)) return -1;
      index = list.indexWhere(
        (c) =>
            c['diac'] == target &&
            c['cas'] == 'g' &&
            const ['lex', 'pos', 'root', 'num', 'gen'].every((k) => c[k] == noun[k]),
      );
    }
  }
  if (index < 0 || (fixed != null && list[index]['diac'] != fixed)) return -1;
  if (token == right + 1 && !isPartitive) {
    // A following adjective must agree with the singular indefinite noun.
    if (outerIndex < 0 ||
        noun['pos'] != 'noun' ||
        noun['num'] != 's' ||
        noun['gen'] == null ||
        !(list[index]['diac'] as String).endsWith('ٍ'))
      return -1;
    final adj = _firstArabicReading(text.value(token), forms, null);
    if (adj == null ||
        adj['pos'] != 'adj' ||
        adj['gen'] != noun['gen'] ||
        adj['num'] != 's' ||
        adj['lex'] == null)
      return -1;
    final form = adj['diac'] as String;
    if (!form.endsWith('ٌ')) return -1;
    final target = '${form.substring(0, form.length - 1)}ٍ';
    return forms.indexWhere(
      (c) =>
          c['diac'] == target &&
          c['cas'] == 'g' &&
          const ['lex', 'root', 'pos', 'num', 'gen'].every((k) => c[k] == adj[k]),
    );
  }
  if (token == right + 1) {
    return forms.indexWhere((c) => c['pos'] == 'prep' && c['diac'] == 'مِنْ');
  }
  return token == right ? index : governingIndex();
}

// Preserve the stored case. Distinguish the direction of prayer from a
// kiss only with nearby prayer vocabulary or legal discussion of direction.
int _prayerDirection(Pack pack, int token, List<Json> forms, bool Function(int) joined) {
  final text = pack.layer('text')!;
  final top = _firstArabicReading(text.value(token), forms, null);
  if (top == null || top['pos'] != 'noun_prop' || top['lex'] != 'قبلة') return -1;
  final ending = switch (top['cas']) {
    'g' => 'ِ',
    'n' => 'ُ',
    'a' => 'َ',
    _ => null,
  };
  if (ending == null) return -1;
  bool supported() {
    for (final step in [-1, 1]) {
      var at = token;
      for (var distance = 1; distance <= 6; distance++) {
        if (!joined(step < 0 ? at - 1 : at)) break;
        at += step;
        final word = text.value(at);
        if (const {
          'الصلاة',
          'يصلي',
          'نصلي',
          'الكعبة',
          'المحراب',
          'استقبال',
          'تحديد',
        }.contains(word))
          return true;
        if (step < 0 && distance == 1 && const {'لمعرفة', 'بدلائل', 'اتجاه', 'جهة'}.contains(word))
          return true;
        if (step < 0 &&
            distance == 2 &&
            text.value(token - 1) == 'في' &&
            const {'المجتهد', 'كالمجتهد', 'المقلد', 'فالمقلد'}.contains(word))
          return true;
      }
    }
    return false;
  }

  if (!supported()) return -1;
  return forms.indexWhere(
    (c) =>
        c['pos'] == 'noun' &&
        c['lex'] == 'قِبْلَة' &&
        c['cas'] == top['cas'] &&
        c['diac'] == 'القِبْلَة$ending',
  );
}
