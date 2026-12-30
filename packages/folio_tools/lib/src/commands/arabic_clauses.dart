part of '../commands.dart';

const _conditionalIn = {'إن': 'إِنْ', 'وإن': 'وَإِنْ', 'فإن': 'فَإِنْ'};

// A transitive reading before a relative object. The initial candidate
// must share the root and the following verb must support the construction.
const _relativeObjects = {
  'يضل': ('ض.ل.ل', 'أَضَلّ', 'يُضِلُّ', 'شَاء'),
  'يهدي': ('ه.د.ي', 'هَدَى', 'يَهْدِي', 'شَاء'),
  'ويهدي': ('ه.د.ي', 'هَدَى', 'وَيَهْدِي', 'شَاء'),
  'تنذر': ('ن.ذ.ر', 'أَنْذَر', 'تُنْذِرُ', 'ٱِتَّبَع'),
};

const _among = {'منهم': 'مِنْهُم', 'ومنهم': 'وَمِنْهُم'};

int _clauseReading(
  Pack pack,
  int token,
  List<Json> forms,
  Json top,
  bool Function(int) joined,
  Json? Function(int) neighbor,
) {
  if (!joined(token)) return -1;
  final text = pack.layer('text')!;
  final source = text.value(token);
  final conditional = _conditionalIn[source];
  if (conditional != null) {
    // إِنَّ heads a nominal clause. Conditional and concessive إِنْ
    // can introduce a verb or لم followed by a verb.
    if (top['pos'] != 'verb_pseudo' &&
        !(top['pos'] == 'verb' && top['diac'] == _nominalParticles[source]?.$1)) {
      return -1;
    }
    final next = neighbor(token + 1);
    if (next?['pos'] != 'verb' &&
        !(next?['diac'] == 'لَمْ' &&
            next?['pos'] == 'part_neg' &&
            joined(token + 1) &&
            neighbor(token + 2)?['pos'] == 'verb')) {
      return -1;
    }
    return forms.indexWhere(
      (c) => c['diac'] == conditional && c['lex'] == 'إِنْ' && c['pos'] == 'conj_sub',
    );
  }

  final middle = source == 'من' ? token : token + 1;
  if (!joined(middle - 1) || !joined(middle) || text.value(middle) != 'من') return -1;
  final left = middle - 1;
  final before = text.value(left);
  final among = _among[before];
  final verb = _relativeObjects[before];
  // Bare مَنْ before a verb may also ask a question or set a condition.
  // Limit relative readings to a governor or a partitive construction.
  final partitive = before == 'الناس' && joined(left - 1) && text.value(left - 1) == 'من';
  if (among == null &&
      verb == null &&
      !partitive &&
      !const {'على', 'إلى', 'كل', 'وكل', 'إلا', 'رأي', 'إيمان'}.contains(before)) {
    return -1;
  }
  final following = neighbor(middle + 1);
  if (following?['pos'] != 'verb') return -1;
  final governor = left == token ? top : neighbor(left);
  if (governor == null) return -1;
  if (verb != null &&
      (governor['pos'] != 'verb' || governor['root'] != verb.$1 || following?['lex'] != verb.$4)) {
    return -1;
  }
  if (const {'على', 'إلى'}.contains(before)) {
    // Sentence-initial على من and إلى من can introduce questions.
    // Also leave short questions with a reporting verb undecided.
    if (governor['pos'] != 'prep' || !joined(left - 1)) return -1;
    final after = pack.layer('after')!;
    for (var at = middle + 1; at <= middle + 4; at++) {
      final gap = after.value(at);
      if (gap.contains('؟') || gap.contains('?')) return -1;
      if (!joined(at)) break;
    }
  }
  if (const {'كل', 'وكل'}.contains(before) && governor['lex'] != 'كُلّ') return -1;
  if (const {'رأي', 'إيمان'}.contains(before) && governor['pos'] != 'noun') return -1;
  if (token == middle) {
    if (AddedMarks.of(pack, left)?.chosen == true &&
        ((among != null && governor['diac'] != among) ||
            (verb != null && governor['diac'] != verb.$3))) {
      return -1;
    }
    return forms.indexWhere(_relativeMan);
  }

  final raw = pack.layer('camelCandidates')?.value(middle);
  if (raw == null || raw.isEmpty) return -1;
  final adjacent = decodeArabicCandidates(raw);
  if (!_canRankArabic(adjacent) ||
      !adjacent.any(_relativeMan) ||
      (AddedMarks.of(pack, middle)?.chosen == true && shownWholeWord(pack, middle) != 'مَنْ')) {
    return -1;
  }
  if (among != null) {
    return forms.indexWhere((c) => c['diac'] == among && c['lex'] == 'مِنْ' && c['pos'] == 'prep');
  }
  if (verb == null) return -1;
  return forms.indexWhere(
    (c) =>
        c['diac'] == verb.$3 &&
        c['lex'] == verb.$2 &&
        c['root'] == verb.$1 &&
        c['pos'] == 'verb' &&
        c['vox'] == 'a' &&
        c['mod'] == 'i',
  );
}

bool _relativeMan(Json c) => c['pos'] == 'pron_rel' && c['lex'] == 'مَنْ' && c['diac'] == 'مَنْ';
