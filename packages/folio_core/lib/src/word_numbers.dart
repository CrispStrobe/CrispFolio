import 'arabic_morph.dart';
import 'fold.dart';
import 'pack.dart';

bool hasLemmas(Pack pack) => pack.layer('lemma~') != null;

/// Numbers for the words of a text, the same for forms of one word where that
/// can be known.
class WordNumbers {
  /// A text without lemmas can take them from [known], by its forms.
  WordNumbers(
    Pack pack,
    Map<String, int> numbers, {
    required bool lemmas,
    Map<String, String> known = const {},
  }) : _forms = pack.layer('form')!,
       _lemmas = lemmas ? pack.layer('lemma~') : null {
    final language = pack.info.language;
    _byForm = [
      for (var i = 0; i < _forms.terms.length; i++)
        numbers.putIfAbsent(switch (known[_forms.terms[i]]) {
          final lemma? when lemmas => '=$lemma',
          _ => wordStem(_forms.terms[i], language),
        }, () => numbers.length),
    ];
    _byLemma = [
      for (var i = 0; i < (_lemmas?.terms.length ?? 0); i++)
        numbers.putIfAbsent('=${_lemmas!.terms[i]}', () => numbers.length),
    ];
  }

  final Layer _forms;
  final Layer? _lemmas;
  late final List<int> _byForm, _byLemma;

  int operator [](int token) => switch (_lemmas) {
    final l? when l.value(token).isNotEmpty => _byLemma[l.id(token)],
    _ => _byForm[_forms.id(token)],
  };
}

/// The lemma of each form of [pack], the most frequent one where it has several.
Map<String, String> lemmasByForm(Pack pack) {
  final forms = pack.layer('form')!, lemmas = pack.layer('lemma~');
  if (lemmas == null) return const {};
  final counts = <int, Map<int, int>>{};
  for (var t = 0; t < pack.tokenCount; t++) {
    if (lemmas.value(t).isEmpty) continue;
    final of = counts[forms.id(t)] ??= {};
    of.update(lemmas.id(t), (n) => n + 1, ifAbsent: () => 1);
  }
  return {
    for (final MapEntry(key: form, value: of) in counts.entries)
      forms.terms[form]: lemmas.terms[of.entries.reduce((a, b) => b.value > a.value ? b : a).key],
  };
}

/// Without lemmas, the beginning of a word stands for all its forms. Arabic
/// tokens are segmented with [analyzeArabicWord] so proclitics (`و، ف، ب، ك، ل، ال`)
/// and enclitics (`هم، ها، ون، ين، ات، ة`) do not split one word across many types.
String wordStem(String form, String language) {
  if (familyOf(language) == 'arabic') {
    final morph = analyzeArabicWord(form);
    if (morph != null && morph.stem.length >= 2) return morph.stem;
    final m = RegExp(r'^[وف]?(?:ال|لل)(?=.{2})').firstMatch(form);
    return m == null ? form : form.substring(m.end);
  }
  return form.length > 6 ? form.substring(0, 6) : form;
}
