import 'fold.dart';
import 'pack.dart';

bool hasLemmas(Pack pack) => pack.layer('lemma~') != null;

/// Numbers for the words of a text, the same for forms of one word where that
/// can be known.
class WordNumbers {
  WordNumbers(Pack pack, Map<String, int> numbers, {required bool lemmas})
    : _forms = pack.layer('form')!,
      _lemmas = lemmas ? pack.layer('lemma~') : null {
    final language = pack.info.language;
    _byForm = [
      for (var i = 0; i < _forms.terms.length; i++)
        numbers.putIfAbsent(wordStem(_forms.terms[i], language), () => numbers.length),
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

/// Without lemmas, the beginning of a word stands for all its forms. The Arabic
/// article is dropped.
String wordStem(String form, String language) {
  if (familyOf(language) == 'arabic') {
    final m = RegExp(r'^[وف]?(?:ال|لل)(?=.{2})').firstMatch(form);
    return m == null ? form : form.substring(m.end);
  }
  return form.length > 6 ? form.substring(0, 6) : form;
}
