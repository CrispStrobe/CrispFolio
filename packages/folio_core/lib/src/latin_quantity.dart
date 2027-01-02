import 'fold.dart';
import 'latin_quantity_patterns.g.dart';
import 'latin_stem_lengths.g.dart';
import 'latin_verbs.dart';
import 'scansion.dart' show latinScansionQuantity;

// Partial quantities only. A long syllable by position does not establish
// a long vowel. Keys are lemmas, so homographs need not share a marking.
const _longStems = {
  // Joined compounds of modī. Fold i/j only for matching, so the
  // preview keeps the edition's spelling of hujuscemodi and similar forms.
  'hujuscemodi': 'hūiuscemodī',
  'huiusmodi': 'hūiusmodī',
  'ejusmodi': 'ēiusmodī',
  'istiusmodi': 'istīusmodī',
  'cujusmodi': 'cūiusmodī',
  'cuiuscemodi': 'cūiuscemodī',
  'lux': 'lū',
  'lumen': 'lū',
  'nomen': 'nōm',
  'mater': 'māt',
  'rex': 'rē',
  'lex': 'lē',
  'pax': 'pā',
  'vox': 'vō',
  'vita': 'vīt',
  'filius': 'fīli',
  'filia': 'fīli',
  'amicus': 'amīc',
  'amica': 'amīc',
  'sol': 'sōl',
  'luna': 'lūn',
  'donum': 'dōn',
  'forma': 'fōrm',
  'natura': 'nātūr',
  'hora': 'hōr',
  'fama': 'fām',
  'regina': 'rēgīn',
  'regnum': 'rēgn',
  'primus': 'prīm',
  'unus': 'ūn',
  'totus': 'tōt',
  'verus': 'vēr',
  'finis': 'fīn',
  'virtus': 'virtū',
  'salus': 'salū',
  'spiritus': 'spīr',
  'non': 'nōn',
  'sic': 'sīc',
  'si': 'sī',
  'de': 'dē',
  'pro': 'prō',
  'cur': 'cūr',
  'nos': 'nōs',
  'vos': 'vōs',
};
const _perfectStems = {
  'lego': 'lēg',
  'venio': 'vēn',
  'video': 'vīd',
  'facio': 'fēc',
  'fugio': 'fūg',
  'emo': 'ēm',
  'capio': 'cēp',
  'ago': 'ēg',
  'vinco': 'vīc',
  'frango': 'frēg',
  'rumpo': 'rūp',
  'iacio': 'iēc',
  'maneo': 'māns',
  'scribo': 'scrīps',
  'dico': 'dīx',
  'duco': 'dūx',
};
const _longVowels = {'a': 'ā', 'e': 'ē', 'i': 'ī', 'o': 'ō', 'u': 'ū', 'y': 'ȳ'};
final _combining = RegExp(r'\p{M}', unicode: true);

/// A display spelling for a single analysis. All insertions are one-to-one
/// substitutions of matching vowels. Keep the edition's case, u/v, i/j,
/// ligatures and existing marks. Abstain on incompatible spellings.
String latinQuantityForm(String word, LatinReading reading) {
  final form = reading.form;
  if (form.isEmpty || word.length < form.length || reading.pos == 'name') return word;
  final base = word.substring(0, form.length);
  final plain = fold(form, 'la');
  if (plain.length != form.length ||
      plain != fold(base, 'la') ||
      !const {'', 'que', 'ue', 'ne'}.contains(fold(word.substring(form.length), 'la'))) {
    return word;
  }
  final result = word.split('');
  void mark(int i) {
    final original = word[i];
    final lower = original.toLowerCase();
    final long = _longVowels[lower];
    if (long != null &&
        lower == plain[i] &&
        (i + 1 >= word.length || _combining.matchAsPrefix(word, i + 1) == null)) {
      result[i] = lower == original ? long : long.toUpperCase();
    }
  }

  void overlay(String? pattern) {
    if (pattern == null ||
        pattern.length > plain.length ||
        !plain.startsWith(fold(pattern, 'la'))) {
      return;
    }
    for (var i = 0; i < pattern.length; i++) {
      if (_longVowels.values.contains(pattern[i])) mark(i);
    }
  }

  overlay(form);
  final f = reading.features.split('|').toSet();
  final lemma = reading.lemma;
  String? stem(String type) => latinStemLengths['$type:${fold(lemma, 'la')}'];
  if (reading.pos == 'verb') {
    if (!f.contains('VerbForm=Part') &&
        f.contains('Voice=Act') &&
        f.any(const {'Tense=Perf', 'Tense=Pqp', 'Tense=FutPerf'}.contains)) {
      overlay(_perfectStems[lemma] ?? stem('perfect'));
    } else if (f.contains('Tense=Pres') ||
        f.contains('Tense=Imp') ||
        (f.contains('Tense=Fut') && !f.contains('VerbForm=Part'))) {
      overlay(stem('verb'));
    }
    // Dīcere and dicāre share a citation form in the folded index.
    if (lemma == 'dico' &&
        (plain.startsWith('dici') ||
            plain.startsWith('dicu') ||
            plain.startsWith('dice') ||
            plain == 'dic')) {
      overlay('dīc');
    }
    if (lemma == 'duco') overlay('dūc');
    if (lemma == 'scribo') overlay('scrīb');
  } else {
    overlay(_longStems[lemma] ?? stem(reading.pos));
    if (reading.pos == 'pron') {
      overlay(
        const {
          'me': 'mē',
          'te': 'tē',
          'se': 'sē',
          'sese': 'sēsē',
          'tu': 'tū',
          'nos': 'nōs',
          'uos': 'vōs',
          'nobis': 'nōbīs',
          'uobis': 'vōbīs',
          'qui': 'quī',
          'quo': 'quō',
          'quos': 'quōs',
          'quas': 'quās',
        }[plain],
      );
    }
    if (reading.pos == 'prep' && (plain == 'a' || plain == 'e')) mark(0);
  }
  final last = plain.length - 1;
  if (f.contains('Number=Sing')) {
    if (f.contains('Case=Abl') && plain.endsWith('a') && f.contains('Gender=Fem')) mark(last);
    if ((f.contains('Case=Abl') || f.contains('Case=Dat')) && plain.endsWith('o')) mark(last);
    if (plain.endsWith('i') &&
        reading.pos != 'pron' &&
        (f.contains('Case=Gen') || f.contains('Case=Dat'))) {
      mark(last);
    }
  }
  if (f.contains('Number=Plur')) {
    if ((f.contains('Case=Nom') || f.contains('Case=Voc')) && plain.endsWith('i')) mark(last);
    if ((f.contains('Case=Abl') || f.contains('Case=Dat')) && plain.endsWith('is')) mark(last - 1);
    if (f.contains('Case=Acc') && (plain.endsWith('as') || plain.endsWith('os'))) mark(last - 1);
    if (plain.endsWith('es') &&
        (f.contains('Case=Nom') || f.contains('Case=Acc') || f.contains('Case=Voc'))) {
      mark(last - 1);
    }
  }
  return result.join();
}

/// Display only those long vowels supported at the same position by every
/// available reading. Contextual ranking must never decide an ambiguous mark.
String latinQuantityConsensus(String word, List<LatinReading> readings) {
  if (readings.isEmpty) return word;
  final shared = latinQuantityForm(word, readings.first).split('');
  for (final reading in readings.skip(1)) {
    final form = latinQuantityForm(word, reading);
    for (var i = 0; i < shared.length; i++) {
      if (shared[i] != form[i]) shared[i] = word[i];
    }
  }
  return shared.join();
}

/// Predicted Unicode overlay. A manual selection takes precedence over
/// corpus patterns. Never overwrite an existing mark or cross a ligature.
String latinQuantityPrediction(String word, List<LatinReading> readings, {LatinReading? choice}) {
  if (choice != null && readings.contains(choice)) return latinQuantityForm(word, choice);
  final shared = latinQuantityConsensus(word, readings);
  if (readings.isEmpty || readings.first.pos == 'name' || readings.first.pos == 'letter') {
    return shared;
  }
  final preferred = latinQuantityForm(word, readings.first);
  final plain = word.toLowerCase();
  if (!RegExp(r'^[a-z]+$').hasMatch(plain)) return preferred;
  final meter = latinScansionQuantity(plain);
  final example = latinQuantityPatterns[plain];
  final suffix = plain.length >= 6
      ? latinQuantityPatterns['-${plain.substring(plain.length - 4)}']
      : null;
  final letters = preferred.split('');
  final alternatives = readings.map((r) => latinQuantityForm(word, r)).toSet();
  for (var i = 0; i < word.length; i++) {
    final long = _longVowels[plain[i]];
    if (long == null || preferred[i] != word[i] || alternatives.any((v) => v[i] != word[i])) {
      continue;
    }
    final index = i + 4 - word.length;
    final observed = meter?[i];
    if (observed != null && 'ăĕĭŏŭ'.contains(observed)) continue;
    if (observed == long || example?[i] == long || (index >= 0 && suffix?[index] == long)) {
      letters[i] = word[i] == plain[i] ? long : long.toUpperCase();
    }
  }
  return letters.join();
}

/// Ordered, non-overlapping UTF-16 changes compatible with
/// crisp_diacritics.TextChange.new. Only the optional overlay is modified.
/// [offset] is the token's position in the original UTF-16 string, never
/// a CrispNLP UTF-8 byte offset.
Iterable<T> latinQuantityChanges<T>(
  String word,
  List<LatinReading> readings,
  T Function(int start, int end, String text) create, {
  int offset = 0,
  bool predict = false,
  LatinReading? choice,
}) sync* {
  if (offset < 0) throw RangeError.value(offset, 'offset');
  final marked = predict
      ? latinQuantityPrediction(word, readings, choice: choice)
      : latinQuantityConsensus(word, readings);
  for (var i = 0; i < word.length; i++) {
    if (marked[i] != word[i]) yield create(offset + i, offset + i + 1, marked[i]);
  }
}
