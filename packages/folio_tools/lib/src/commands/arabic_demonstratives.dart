part of '../commands.dart';

// The distal forms often carry CAMeL's unspecified case (u). Prefer an
// explicit genitive when supplied, without assigning one to an invariant form.
const _demonstratives = {
  'هذا': 'هَٰذَا',
  'هذه': 'هَٰذِهِ',
  'ذلك': 'ذَٰلِكَ',
  'تلك': 'تِلْكَ',
  'هؤلاء': 'هَٰؤُلَاءِ',
};

int _demonstrativePhrase(
  Pack pack,
  int token,
  List<Json> forms,
  int left,
  bool Function(int) joined,
) {
  final text = pack.layer('text')!;
  final prep = text.value(left);
  final target = _constructPreps[prep];
  if (target == null || !joined(left)) return -1;
  final middle = left + 1;
  final demonstrative = text.value(middle);
  final expected = _demonstratives[demonstrative];
  if (expected == null) return -1;
  final right = middle + 1;
  final definite = joined(middle) && text.value(right).startsWith('ال');

  // Do not turn مَنْ هذا؟ or a relative مَنْ into a preposition.
  // For مِنْ require both a preceding word and an agreeing overt noun.
  if (prep == 'من' &&
      (!definite ||
          !joined(left - 1) ||
          pack.layer('after')!.value(right).contains(RegExp('[؟?]')))) {
    return -1;
  }

  List<Json> candidates(int at) {
    if (at == token) return forms;
    final raw = pack.layer('camelCandidates')?.value(at);
    if (raw == null || raw.isEmpty) return const [];
    final list = decodeArabicCandidates(raw);
    return _canRankArabic(list) ? list : const [];
  }

  String? chosen(int at) =>
      AddedMarks.of(pack, at)?.chosen == true ? shownWholeWord(pack, at) : null;
  final fixedPrep = token == left ? null : chosen(left),
      fixedDem = token == middle ? null : chosen(middle);
  if ((fixedPrep != null && fixedPrep != target) || (fixedDem != null && fixedDem != expected)) {
    return -1;
  }

  final p = candidates(left).indexWhere((c) => c['pos'] == 'prep' && c['diac'] == target);
  if (p < 0) return -1;
  final pronouns = candidates(middle);
  int find(String grammaticalCase) => pronouns.indexWhere(
    (c) => c['diac'] == expected && c['pos'] == 'pron_dem' && c['cas'] == grammaticalCase,
  );
  var d = find('g');
  if (d < 0) d = find('u');
  if (d < 0) return -1;
  if (token != right && prep != 'من') return token == left ? p : d;
  if (!definite) return -1;

  final nouns = candidates(right);
  final fixed = chosen(right);
  final word = text.value(right);
  var noun = _firstArabicReading(word, nouns, fixed);
  // A guessed name with tanwin after the definite article (الميزانٌ)
  // is weak evidence. Accept a unique vocalized common noun instead.
  if (fixed == null && noun?['pos'] == 'noun_prop' && noun?['diac'] == '$wordٌ') {
    final alternatives = nouns.where(
      (c) =>
          c['pos'] == 'noun' &&
          c['cas'] == 'g' &&
          c['diac'] is String &&
          compatibleArabicReading(word, c['diac'] as String),
    );
    noun = alternatives.singleOrNull;
  }
  if (noun == null || noun['pos'] != 'noun') return -1;
  final dem = pronouns[d];
  // Nonhuman plurals such as العلوم can take feminine singular agreement.
  final agreement =
      dem['num'] == 's' && dem['gen'] == 'f' && noun['num'] == 'p' ||
      dem['num'] == 'p' && noun['num'] == 'p' ||
      dem['num'] == 's' && noun['num'] == 's' && dem['gen'] != null && dem['gen'] == noun['gen'];
  if (!agreement) return -1;
  final n = _constructIndex(word, nouns, noun);
  if (n < 0 || (fixed != null && nouns[n]['diac'] != fixed)) return -1;
  return token == right ? n : (token == left ? p : d);
}
