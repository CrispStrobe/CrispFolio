import 'package:folio_core/folio_core.dart' show decompose;

import 'json_table.dart';
import 'text.dart';
import 'word.dart';

// What LatinCy adds to spaCy, after its functions.py (MIT licence).

/// Spells a Latin word as the pipeline expects it: no ligatures, no accents or
/// signs for length, u for v and i for j.
String plainLatin(String text) {
  final out = StringBuffer();
  for (final rune in decompose(text)) {
    switch (rune) {
      case 0xC6:
        out.write('Ae');
      case 0xE6:
        out.write('ae');
      case 0x152:
        out.write('Oe');
      case 0x153:
        out.write('oe');
      case 0x76:
        out.write('u');
      case 0x56:
        out.write('U');
      case 0x6A:
        out.write('i');
      case 0x4A:
        out.write('I');
      default:
        final c = String.fromCharCode(rune);
        if (rune < 0x300 || !_mark.hasMatch(c)) out.write(c);
    }
  }
  return out.toString();
}

final _mark = RegExp(r'\p{Mn}', unicode: true);

/// Where the ending -que begins in [word], or -1 if there is none.
int encliticIn(String word) {
  final lowered = lower(word);
  if (lowered.length <= 3 || !lowered.endsWith('que') || _withQue.contains(lowered)) return -1;
  return word.length - 3;
}

/// The spelling that stands in for the lemma of a word without a rule.
String latinNorm(String text) => lower(text).replaceAll('v', 'u').replaceAll('j', 'i');

/// Lets the parts that follow see the words without the difference of u and v.
class LatinNorms implements Component {
  @override
  Iterable<void> run(Document document) sync* {
    document.features = [
      for (final (i, features) in document.features.indexed)
        features.withNorm(latinNorm(document.words[i].text)),
    ];
  }
}

/// Corrects the beginnings of sentences around quotes, brackets and dashes.
class SentenceFixes implements Component {
  @override
  Iterable<void> run(Document document) sync* {
    final words = document.words;
    _afterClosingQuotes(words);
    _inBrackets(words);
    _inDashes(words);
    for (var i = 1; i < words.length; i++) {
      final word = words[i];
      if (word.starts != true || !_closing.contains(word.text) || !_closes(words, i)) continue;
      word.starts = false;
      if (i + 1 < words.length) words[i + 1].starts = true;
    }
    for (var i = 1; i + 1 < words.length; i++) {
      if (words[i].starts == true || !_opens(words, i) || words[i + 1].starts != true) continue;
      words[i].starts = true;
      words[i + 1].starts = false;
    }
  }

  static const _closing = {'"', '”', "'", '’', '»', '›'};
  static const _alwaysClosing = {'”', '’', '»', '›'};
  static const _opening = {'"', "'", '“', '‘', '«', '‹'};
  static const _dashes = {'-', '—', '–', '‐', '‑'};

  /// Whether the quote at [i] opens a sentence: `. "Salve`.
  bool _opens(List<Word> words, int i) =>
      i > 0 &&
      _opening.contains(words[i].text) &&
      !words[i].space &&
      const {'.', '!', '?', ':', ';'}.contains(words[i - 1].text) &&
      words[i - 1].space;

  bool _closes(List<Word> words, int i) =>
      !_opens(words, i) &&
      (_alwaysClosing.contains(words[i].text) || i > 0 && _isEnd(words[i - 1].text));

  bool _isEnd(String text) => const {'.', '!', '?', ';'}.contains(text);

  void _afterClosingQuotes(List<Word> words) {
    for (var i = 1; i + 1 < words.length; i++) {
      final word = words[i];
      if (word.starts != true &&
          _closing.contains(word.text) &&
          word.space &&
          _isEnd(words[i - 1].text) &&
          _closes(words, i)) {
        words[i + 1].starts = true;
      }
    }
  }

  void _inBrackets(List<Word> words) {
    final before = [for (final word in words) word.starts == true];
    for (var i = 1; i < words.length; i++) {
      if (words[i].starts == true && _isInBrackets(words, i, before)) words[i].starts = false;
    }
  }

  bool _isInBrackets(List<Word> words, int i, List<bool> starts) {
    var depth = 0;
    for (var j = i - 1; j >= 0; j--) {
      final text = words[j].text;
      for (var k = text.length - 1; k >= 0; k--) {
        final c = text[k];
        if (c == ')' || c == ']') depth++;
        if ((c == '(' || c == '[') && --depth < 0) return true;
      }
      if (starts[j] && j > 0) return false;
    }
    return false;
  }

  void _inDashes(List<Word> words) {
    for (var i = 1; i < words.length; i++) {
      if (words[i].starts != true || !_dashes.contains(words[i].text)) continue;
      var ended = false;
      for (var j = i - 1; j >= 0 && !(words[j].starts == true && j > 0); j--) {
        final text = words[j].text;
        if (text == '!' || text == '?') {
          ended = true;
        } else if (_dashes.contains(text) && ended) {
          words[i].starts = false;
          break;
        }
      }
    }
  }
}

/// Looks lemmas up in the list of LatinCy, if there is one, and tidies them.
class LatinLemmas implements Component {
  LatinLemmas(this._lemmas);

  final JsonTable? _lemmas;

  @override
  Iterable<void> run(Document document) sync* {
    for (final (i, word) in document.words.indexed) {
      if (i % 200 == 199) yield null;
      final text = word.text;
      if (isPunctuation(text)) {
        word
          ..lemma = text
          ..pos = 'PUNCT'
          ..tag = 'punc';
        continue;
      }
      if (word.isEnclitic) continue;
      final isName = word.pos == 'PROPN';
      var found = _lemmas?[text];
      if (found == null && word.starts == true && !isName && startsWithCapital(text)) {
        found = _lemmas?[lower(text)];
      }
      if (found is String) word.lemma = found;
      if (word.lemma.isEmpty) word.lemma = lower(text);
      if (!isName && startsWithCapital(word.lemma)) {
        final first = String.fromCharCode(word.lemma.runes.first);
        word.lemma = lower(first) + word.lemma.substring(first.length);
      }
    }
  }
}

/// Last corrections: -que, forms of sum, and deponents.
class LatinFixes implements Component {
  @override
  Iterable<void> run(Document document) sync* {
    for (final (i, word) in document.words.indexed) {
      if (word.isEnclitic) {
        document.beforeFixes[i] = (word.head, word.dep);
        word
          ..pos = 'CCONJ'
          ..tag = 'conjunction/coordinating'
          ..lemma = lower(word.text)
          ..dep = 'cc'
          ..head = i - 1;
      }
      if (word.lemma == 'sum' && word.pos != 'AUX') {
        word
          ..pos = 'AUX'
          ..tag = 'AUX';
      }
      if (word.pos == 'VERB' &&
          !const {'verb/deponent', 'verb/semideponent', 'verb/impersonal'}.contains(word.tag) &&
          _deponents.contains(word.lemma)) {
        word.tag = 'verb/deponent';
      }
    }
  }
}

/// Words that end in -que without having it as an ending.
const _withQue = {
  'absque',
  'abusque',
  'adaeque',
  'adusque',
  'aeque',
  'antique',
  'atque',
  'circumundique',
  'conseque',
  'cuicumque',
  'cuique',
  'cuiuscumque',
  'cuiusque',
  'cumque',
  'cunque',
  'denique',
  'deque',
  'donique',
  'hucusque',
  'inique',
  'inseque',
  'itaque',
  'longinque',
  'namque',
  'neque',
  'oblique',
  'peraeque',
  'pleraeque',
  'pleramque',
  'pleraque',
  'plerarumque',
  'plerasque',
  'plerique',
  'plerisque',
  'pleroque',
  'plerorumque',
  'plerosque',
  'plerumque',
  'plerusque',
  'praecoque',
  'propinque',
  'quacumque',
  'quaecumque',
  'quaeque',
  'qualiscumque',
  'quamcumque',
  'quamque',
  'quandocumque',
  'quandoque',
  'quantuluscumque',
  'quantumcumque',
  'quantuscumque',
  'quaque',
  'quarumcumque',
  'quarumque',
  'quascumque',
  'quasque',
  'quemcumque',
  'quemque',
  'quibuscumque',
  'quibusque',
  'quicque',
  'quicumque',
  'quidcumque',
  'quidque',
  'quinque',
  'quique',
  'quisque',
  'quocumque',
  'quodcumque',
  'quodque',
  'quomodocumque',
  'quomque',
  'quoque',
  'quorumcumque',
  'quorumque',
  'quoscumque',
  'quosque',
  'quotacumque',
  'quotcumque',
  'quotienscumque',
  'quotiensque',
  'quotusquisque',
  'quousque',
  'relinque',
  'simulatque',
  'torque',
  'ubicumque',
  'ubique',
  'unamquamque',
  'unaquaeque',
  'unaquaque',
  'undecumque',
  'undique',
  'unicuique',
  'uniuscuiusque',
  'unoquoque',
  'unumquemque',
  'unumquidque',
  'unumquodque',
  'unusquisque',
  'usque',
  'usquequaque',
  'utcumque',
  'utercumque',
  'uterque',
  'utique',
  'utraeque',
  'utramque',
  'utraque',
  'utrarumque',
  'utrasque',
  'utrimque',
  'utrique',
  'utrisque',
  'utriusque',
  'utrobique',
  'utroque',
  'utrorumque',
  'utrosque',
  'utrubique',
  'utrumque',
};

/// Verbs that are passive in form only.
const _deponents = {
  'admiror',
  'adulor',
  'aerumnor',
  'aemulor',
  'altercor',
  'amplector',
  'ancillor',
  'arbitror',
  'architector',
  'assentor',
  'auspicor',
  'auxilior',
  'auocor',
  'bacchor',
  'calumnior',
  'causor',
  'celor',
  'cogitor',
  'comitor',
  'commentor',
  'comminiscor',
  'comprecor',
  'conor',
  'contemplor',
  'conuiuor',
  'criminor',
  'cunctor',
  'demiror',
  'depopulor',
  'deprecor',
  'detestor',
  'dignor',
  'dominor',
  'eluctor',
  'emulor',
  'epulor',
  'exhereditor',
  'exsecror',
  'fabricor',
  'fabulor',
  'faneror',
  'for',
  'frustror',
  'furor',
  'glorior',
  'gratulor',
  'hortor',
  'hospitior',
  'imitor',
  'immoror',
  'imprecor',
  'indignor',
  'insidior',
  'interpretor',
  'iocor',
  'irascor',
  'laetor',
  'lamentor',
  'latrocinor',
  'luctor',
  'machinor',
  'meditor',
  'mercor',
  'metor',
  'minitor',
  'minor',
  'miror',
  'misereor',
  'moderor',
  'modulor',
  'moror',
  'mutuor',
  'negotior',
  'nidulor',
  'nugor',
  'obstetricor',
  'obtrector',
  'ominor',
  'opinor',
  'oscitor',
  'osculor',
  'pabulor',
  'palor',
  'parasitor',
  'peregrinor',
  'periclitor',
  'philosophor',
  'pigneror',
  'populor',
  'praedor',
  'precor',
  'prosternor',
  'ratiocinor',
  'rimor',
  'rusticor',
  'sciscitor',
  'scrutor',
  'sector',
  'sermocinor',
  'solor',
  'spatior',
  'speculor',
  'stipulor',
  'stomachor',
  'suffragor',
  'suspicor',
  'testificor',
  'testor',
  'tumultuor',
  'tutor',
  'uador',
  'uagor',
  'ueneror',
  'uersor',
  'uociferor',
  'confiteor',
  'fateor',
  'liceor',
  'mereor',
  'polliceor',
  'profiteor',
  'reor',
  'tueor',
  'uereor',
  'adipiscor',
  'complector',
  'consequor',
  'defungor',
  'egredior',
  'eloquor',
  'experior',
  'fruor',
  'fungor',
  'gradior',
  'labor',
  'loquor',
  'morior',
  'nanciscor',
  'nascor',
  'nitor',
  'obliuiscor',
  'obsequor',
  'paciscor',
  'pascor',
  'patior',
  'perfruor',
  'perfungor',
  'persequor',
  'plector',
  'proficiscor',
  'queror',
  'reminiscor',
  'reuertor',
  'ringor',
  'sequor',
  'ulciscor',
  'utor',
  'uescor',
  'assentior',
  'blandior',
  'largior',
  'metior',
  'molior',
  'opperior',
  'ordior',
  'orior',
  'partior',
  'potior',
  'sortior',
};
