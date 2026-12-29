import 'universal.dart';

const _morphCacheLimit = 1024;
final _morphCache = <(String, String), String?>{};

/// Explains a morphology code in words, or returns null if any part of it is
/// unknown. Four schemes occur in the texts:
///
/// * Greek New Testament (Robinson): `V-AAI-3S`, `N-DSF`
/// * Septuagint (CCAT): `3AAI-S--`
/// * Hebrew and Aramaic (Open Scriptures): `Vqp3ms`, `Ncfsa`
/// * Universal Dependencies, any language: `Case=Nom|Number=Sing`
String? explainMorphology(String code, String language) {
  if (code.contains('=')) return explainFeatures(code);
  final key = (code, language);
  if (_morphCache.containsKey(key)) return _morphCache[key];
  final result = switch (language) {
    'grc' => _ccat(code) ?? _robinson(code),
    'hbo' => _hebrew(code, _hebrewStems),
    'arc' => _hebrew(code, _aramaicStems),
    _ => null,
  };
  if (_morphCache.length >= _morphCacheLimit) _morphCache.clear();
  return _morphCache[key] = result;
}

const _persons = {'1': '1st person', '2': '2nd person', '3': '3rd person'};
const _numbers = {'S': 'singular', 'P': 'plural', 'D': 'dual'};
const _cases = {
  'N': 'nominative', 'G': 'genitive', 'D': 'dative', 'A': 'accusative', 'V': 'vocative', //
};
const _genders = {'M': 'masculine', 'F': 'feminine', 'N': 'neuter'};
const _tenses = {
  'P': 'present', 'I': 'imperfect', 'F': 'future', 'A': 'aorist', //
  'R': 'perfect', 'X': 'perfect', 'L': 'pluperfect', 'Y': 'pluperfect',
};
const _voices = {
  'A': 'active', 'M': 'middle', 'P': 'passive', 'E': 'middle or passive', //
  'D': 'middle (deponent)', 'O': 'passive (deponent)', 'N': 'middle or passive (deponent)',
};
const _moods = {
  'I': 'indicative', 'S': 'subjunctive', 'O': 'optative', 'M': 'imperative', //
  'D': 'imperative', 'N': 'infinitive', 'P': 'participle',
};

const _wholeCodes = {
  'ADV': 'adverb', 'CONJ': 'conjunction', 'COND': 'conditional particle', 'PRT': 'particle', //
  'PREP': 'preposition', 'INJ': 'interjection', 'HEB': 'Hebrew word', 'ARAM': 'Aramaic word',
  'N-PRI': 'proper noun, indeclinable', 'N-LI': 'letter, indeclinable',
  'N-OI': 'noun, indeclinable', 'A-NUI': 'numeral, indeclinable',
};
const _nominals = {
  'N': 'noun', 'A': 'adjective', 'T': 'article', 'P': 'personal pronoun', //
  'R': 'relative pronoun', 'C': 'reciprocal pronoun', 'D': 'demonstrative pronoun',
  'K': 'correlative pronoun', 'I': 'interrogative pronoun', 'X': 'indefinite pronoun',
  'Q': 'correlative or interrogative pronoun', 'F': 'reflexive pronoun',
  'S': 'possessive pronoun',
};
const _additions = {
  'N': 'negative', 'I': 'interrogative', 'C': 'comparative', 'S': 'superlative', //
  'K': 'contracted with καί', 'ATT': 'Attic form', 'P': 'with particle',
};

/// A morphology code as short as can be. Those of Universal Dependencies name
/// each feature: `Case=Nom|Number=Sing` becomes `Nom.Sing`.
String shortMorphology(String code) => !code.contains('=')
    ? code
    : [for (final f in code.split('|')) f.substring(f.indexOf('=') + 1)].join('.');

final _verb = RegExp(r'^2?([PIFARL])([AMPEDON])([ISOMNP])$');
final _finite = RegExp(r'^([123])([SPD])$');
final _nominal = RegExp(r'^([123])?([SP])?([NGDAV])([SPD])([MFN])?$');

String? _robinson(String code) {
  final whole = _wholeCodes[code];
  if (whole != null) return whole;
  final parts = code.split('-');
  final out = <String>[];
  var next = 1;
  if (parts.first == 'V') {
    final m = parts.length > 1 ? _verb.firstMatch(parts[1]) : null;
    if (m == null) return null;
    out.add('verb, ${_tenses[m[1]]} ${_voices[m[2]]} ${_moods[m[3]]}');
    next = 2;
    if (parts.length > 2) {
      final ending = parts[2];
      final finite = _finite.firstMatch(ending);
      if (finite != null) {
        out.add('${_persons[finite[1]]} ${_numbers[finite[2]]}');
        next = 3;
      } else if (_nominal.firstMatch(ending) case final nominal?) {
        out.add(_declension(nominal));
        next = 3;
      }
    }
  } else if (_nominals[parts.first] case final kind? when parts.length > 1) {
    final m = _nominal.firstMatch(parts[1]);
    if (m == null) return null;
    out
      ..add(kind)
      ..add(_declension(m));
    next = 2;
  } else if (_wholeCodes[parts.first] case final kind?) {
    out.add(kind);
  } else {
    return null;
  }
  for (final part in parts.skip(next)) {
    final addition = _additions[part];
    if (addition == null) return null;
    out.add(addition);
  }
  return out.join(', ');
}

String _declension(RegExpMatch m) => [
  ?_persons[m[1]],
  if (m[2] != null) 'of ${m[2] == 'S' ? 'one' : 'several'}',
  _cases[m[3]]!,
  _numbers[m[4]]!,
  ?_genders[m[5]],
].join(' ');

final _ccatForm = RegExp(r'^[123-][PIFAXY-][AMP-][IDSONP-][NGDAV-][SDP-][MFN-][CS-]$');

String? _ccat(String code) {
  if (!_ccatForm.hasMatch(code)) return null;
  String? at(int i, Map<String, String> names) => names[code[i]];
  final verb = [?at(1, _tenses), ?at(2, _voices), ?at(3, _moods)].join(' ');
  final ending = [?at(0, _persons), ?at(4, _cases), ?at(5, _numbers), ?at(6, _genders)].join(' ');
  final degree = at(7, const {'C': 'comparative', 'S': 'superlative'});
  final all = [verb, ending, ?degree].where((s) => s.isNotEmpty);
  return all.isEmpty ? null : all.join(', ');
}

const _semiticGenders = {'m': 'masculine', 'f': 'feminine', 'b': 'common', 'c': 'common'};
const _semiticNumbers = {'s': 'singular', 'p': 'plural', 'd': 'dual'};
const _states = {'a': 'absolute', 'c': 'construct', 'd': 'determined'};
const _semiticKinds = {
  'A': ('adjective', {'a': '', 'c': 'cardinal number', 'g': 'gentilic', 'o': 'ordinal number'}),
  'N': ('noun', {'c': '', 'g': 'gentilic', 'p': 'proper name'}),
  'P': (
    'pronoun',
    {
      'd': 'demonstrative',
      'f': 'indefinite',
      'i': 'interrogative',
      'p': 'personal',
      'r': 'relative',
    },
  ),
  'R': ('preposition', {'d': 'with article'}),
  'S': (
    'suffix',
    {'d': 'directional he', 'h': 'paragogic he', 'n': 'paragogic nun', 'p': 'pronominal'},
  ),
  'T': (
    'particle',
    {
      'a': 'affirmation', 'd': 'definite article', 'e': 'exhortation', 'i': 'interrogative', //
      'j': 'interjection', 'm': 'demonstrative', 'n': 'negative', 'o': 'direct object marker',
      'r': 'relative',
    },
  ),
  'C': ('conjunction', <String, String>{}),
  'D': ('adverb', <String, String>{}),
};
const _conjugations = {
  'p': 'perfect', 'q': 'sequential perfect', 'i': 'imperfect', 'w': 'sequential imperfect', //
  'h': 'cohortative', 'j': 'jussive', 'v': 'imperative', 'r': 'active participle',
  's': 'passive participle', 'a': 'infinitive absolute', 'c': 'infinitive construct',
};
const _hebrewStems = {
  'q': 'Qal', 'N': 'Niphal', 'p': 'Piel', 'P': 'Pual', 'h': 'Hiphil', 'H': 'Hophal', //
  't': 'Hithpael', 'o': 'Polel', 'O': 'Polal', 'r': 'Hithpolel', 'm': 'Poel', 'M': 'Poal',
  'k': 'Palel', 'K': 'Pulal', 'Q': 'Qal passive', 'l': 'Pilpel', 'L': 'Polpal',
  'f': 'Hithpalpel', 'D': 'Nithpael', 'j': 'Pealal', 'i': 'Pilel', 'u': 'Hothpaal',
  'c': 'Tiphil', 'v': 'Hishtaphel', 'w': 'Nithpalel', 'y': 'Nithpoel', 'z': 'Hithpoel',
};
const _aramaicStems = {
  'q': 'Peal', 'Q': 'Peil', 'u': 'Hithpeel', 'p': 'Pael', 'P': 'Ithpaal', 'M': 'Hithpaal', //
  'a': 'Aphel', 'h': 'Haphel', 's': 'Saphel', 'e': 'Shaphel', 'H': 'Hophal', 'i': 'Ithpeel',
  't': 'Hishtaphel', 'v': 'Ishtaphel', 'w': 'Hithaphel', 'o': 'Polel', 'z': 'Ithpoel',
  'r': 'Hithpolel', 'f': 'Hithpalpel', 'b': 'Hephal', 'c': 'Tiphel', 'm': 'Poel',
  'l': 'Palpel', 'L': 'Ithpalpel', 'O': 'Ithpolel', 'G': 'Ittaphal',
};

final _semiticFinite = RegExp(r'^([123])([mfbc])([spd])$');
final _semiticNominal = RegExp(r'^([mfbcx])([spdx])([acdx])?$');

String? _hebrew(String code, Map<String, String> stems) {
  if (code.isEmpty) return null;
  final out = <String>[];
  var rest = '';
  if (code[0] == 'V') {
    if (code.length < 3) return null;
    final stem = stems[code[1]], conjugation = _conjugations[code[2]];
    if (stem == null || conjugation == null) return null;
    out
      ..add('verb')
      ..add('$stem $conjugation');
    rest = code.substring(3);
  } else {
    final kind = _semiticKinds[code[0]];
    if (kind == null) return null;
    out.add(kind.$1);
    if (code.length > 1) {
      final type = kind.$2[code[1]];
      if (type == null) return null;
      if (type.isNotEmpty) out.add(type);
      rest = code.substring(2);
    }
  }
  // Demonstratives leave the person open: `Pdxms`.
  if (rest.startsWith('x') && rest.length == 3 && code[0] == 'P') rest = rest.substring(1);
  if (rest.isEmpty) return out.join(', ');
  final finite = _semiticFinite.firstMatch(rest);
  if (finite != null) {
    out.add('${_persons[finite[1]]} ${_semiticGenders[finite[2]]} ${_semiticNumbers[finite[3]]}');
  } else if (_semiticNominal.firstMatch(rest) case final nominal?) {
    final ending = [
      ?_semiticGenders[nominal[1]],
      ?_semiticNumbers[nominal[2]],
      ?_states[nominal[3]],
    ].join(' ');
    if (ending.isNotEmpty) out.add(ending);
  } else {
    return null;
  }
  return out.join(', ');
}
