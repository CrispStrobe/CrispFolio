/// Lightweight pure-Dart morphological segmenter and triliteral/quadriliteral
/// root extractor for Classical and Quranic Arabic (zero model files,
/// offline and store-safe).
///
/// Segments attached proclitics (conjunctions, prepositions, definite article,
/// future particle) and enclitics (pronominal and inflectional suffixes), then
/// strips verbal/nominal template affixes to estimate the consonantal root.
library;

import 'marks_layer.dart';

/// Result of lightweight rule-based Arabic morphological analysis.
class ArabicMorph {
  const ArabicMorph({
    required this.surface,
    required this.normalized,
    required this.proclitics,
    required this.stem,
    required this.enclitics,
    required this.root,
    this.pos,
    this.features = const [],
  });

  /// Original written token.
  final String surface;

  /// Diacritic- and tatweel-stripped, hamza-normalised Arabic form.
  final String normalized;

  /// Attached prefixes in surface order (e.g. `['و', 'ب', 'ال']`).
  final List<String> proclitics;

  /// Remaining morphological stem after clitic stripping.
  final String stem;

  /// Attached suffixes in surface order (e.g. `['ون']` or `['هم']`).
  final List<String> enclitics;

  /// Estimated 3- or 4-letter consonantal root (e.g. `كتب`, `علم`, `رحم`).
  final String root;

  /// Coarse Universal Dependencies part of speech when inferred (`NOUN`,
  /// `VERB`, `PART`, `PRON`, `ADP`, `CCONJ`, `SCONJ`), or null if ambiguous.
  final String? pos;

  /// Inferred morphological features (e.g. `Definite=Def`, `Number=Plur`).
  final List<String> features;

  /// Compact human-readable segmentation (e.g. `و+ب+ال+كتاب+هم`).
  String get segmentation => [...proclitics, stem, ...enclitics].join('+');
}

bool _isArabicDiacritic(int c) =>
    c >= 0x0610 &&
    c <= 0x06ED &&
    (c <= 0x061A || (c >= 0x064B && c <= 0x065F) || c == 0x0640 || c == 0x0670 || c >= 0x06D6);

String _stripArabicDiacritics(String word) {
  final out = StringBuffer();
  var changed = false;
  for (var i = 0; i < word.length; i++) {
    final c = word.codeUnitAt(i);
    if (_isArabicDiacritic(c)) {
      changed = true;
      continue;
    }
    out.writeCharCode(c);
  }
  return changed ? out.toString() : word;
}

/// Whether [word] contains Arabic script letters.
bool isArabicWord(String word) {
  for (var i = 0; i < word.length; i++) {
    final c = word.codeUnitAt(i);
    if ((c >= 0x0621 && c <= 0x064A) || c == 0x0671) return true;
  }
  return false;
}

/// Strips Arabic diacritics, Quranic annotation marks, and tatweel, and
/// normalises alif/hamza carriers and alif maqsura for morphological lookup.
String normalizeArabic(String word) {
  final out = StringBuffer();
  for (var i = 0; i < word.length; i++) {
    final c = word.codeUnitAt(i);
    if (_isArabicDiacritic(c)) continue;
    out.writeCharCode(switch (c) {
      0x0622 || 0x0623 || 0x0625 || 0x0671 => 0x0627, // آ أ إ ٱ -> ا
      0x0649 || 0x0626 => 0x064A, // ى ئ -> ي
      0x0624 => 0x0648, // ؤ -> و
      _ => c,
    });
  }
  return out.toString().trim();
}

/// Single-pass equivalent of `normalizeArabic(word).replaceAll(_arabicNonLetters, '')`.
String _normalizeArabicLetters(String word) {
  final out = StringBuffer();
  for (var i = 0; i < word.length; i++) {
    final c = word.codeUnitAt(i);
    if (c == 0x0671) {
      out.writeCharCode(0x0627);
    } else if (c >= 0x0621 && c <= 0x064A && c != 0x0640) {
      out.writeCharCode(switch (c) {
        0x0622 || 0x0623 || 0x0625 => 0x0627, // آ أ إ -> ا
        0x0649 || 0x0626 => 0x064A, // ى ئ -> ي
        0x0624 => 0x0648, // ؤ -> و
        _ => c,
      });
    }
  }
  return out.toString();
}

const _closedClass = <String, (String pos, String gloss)>{
  'في': ('ADP', 'in'),
  'من': ('ADP', 'from'),
  'الي': ('ADP', 'to'),
  'علي': ('ADP', 'upon'),
  'عن': ('ADP', 'about'),
  'مع': ('ADP', 'with'),
  'حتي': ('ADP', 'until'),
  'بين': ('ADP', 'between'),
  'عند': ('ADP', 'at'),
  'ان': ('SCONJ', 'that/indeed'),
  'لا': ('PART', 'not'),
  'ما': ('PART', 'what/not'),
  'لم': ('PART', 'did not'),
  'لن': ('PART', 'will not'),
  'قد': ('PART', 'indeed'),
  'بل': ('CCONJ', 'rather'),
  'او': ('CCONJ', 'or'),
  'ثم': ('CCONJ', 'then'),
  'ام': ('CCONJ', 'or'),
  'هو': ('PRON', 'he'),
  'هي': ('PRON', 'she'),
  'هم': ('PRON', 'they (m.)'),
  'هن': ('PRON', 'they (f.)'),
  'انت': ('PRON', 'you'),
  'انتم': ('PRON', 'you (pl.)'),
  'انا': ('PRON', 'I'),
  'نحن': ('PRON', 'we'),
  'هذا': ('PRON', 'this (m.)'),
  'هذه': ('PRON', 'this (f.)'),
  'ذلك': ('PRON', 'that (m.)'),
  'تلك': ('PRON', 'that (f.)'),
  'الذي': ('PRON', 'who/which (m.)'),
  'التي': ('PRON', 'who/which (f.)'),
  'الذين': ('PRON', 'who/which (pl.)'),
  'كل': ('DET', 'every/all'),
  'يا': ('PART', 'O'),
};

/// Well-known high-frequency classical/Quranic words whose surface form is
/// irregular or has contracted/assimilated root letters.
const _irregularRoots = <String, (String root, String pos)>{
  'الله': ('اله', 'PROPN'),
  'لله': ('اله', 'PROPN'),
  'بالله': ('اله', 'PROPN'),
  'والله': ('اله', 'PROPN'),
  'تالله': ('اله', 'PROPN'),
  'اسم': ('سمو', 'NOUN'),
  'باسم': ('سمو', 'NOUN'),
  'بسم': ('سمو', 'NOUN'),
  'ابن': ('بنو', 'NOUN'),
  'بني': ('بنو', 'NOUN'),
  'قال': ('قول', 'VERB'),
  'قالوا': ('قول', 'VERB'),
  'يقول': ('قول', 'VERB'),
  'قل': ('قول', 'VERB'),
  'كان': ('كون', 'VERB'),
  'كانوا': ('كون', 'VERB'),
  'يكون': ('كون', 'VERB'),
  // Form VIII assimilates the initial wāw to the infixed tāʾ.
  'اتسع': ('وسع', 'VERB'),
  'يتسع': ('وسع', 'VERB'),
  'كن': ('كون', 'VERB'),
  'ناس': ('انس', 'NOUN'),
  'انسان': ('انس', 'NOUN'),
  'يوم': ('يوم', 'NOUN'),
  'ايام': ('يوم', 'NOUN'),
  'سماء': ('سمو', 'NOUN'),
  'سموات': ('سمو', 'NOUN'),
  'سماوات': ('سمو', 'NOUN'),
  'صلاة': ('صلو', 'NOUN'),
  'زكاة': ('زكو', 'NOUN'),
  'حياة': ('حيي', 'NOUN'),
  'دنيا': ('دنو', 'NOUN'),
  'ايه': ('ايي', 'NOUN'),
  'ايات': ('ايي', 'NOUN'),
  'شيء': ('شيء', 'NOUN'),
};

// Parsed only as part of the corresponding irregular verb reading.
// Do not extrapolate person or mood from an initial letter alone.
List<String> _irregularFeatures(String form) => switch (form) {
  'قال' || 'كان' || 'اتسع' => const ['Aspect=Perf', 'Person=3', 'Gender=Masc', 'Number=Sing'],
  'قالوا' || 'كانوا' => const ['Aspect=Perf', 'Person=3', 'Gender=Masc', 'Number=Plur'],
  'يقول' || 'يكون' || 'يتسع' => const ['Aspect=Imp', 'Person=3', 'Gender=Masc', 'Number=Sing'],
  'قل' || 'كن' => const ['Mood=Imp', 'Person=2', 'Gender=Masc', 'Number=Sing'],
  _ => const [],
};

/// A vocalized entry used where spelling alone cannot recover the root.
typedef ArabicLexeme = ({
  String headword,
  String root,
  String rootWord,
  String pos,
  String gloss,
  String rootGloss,
  String laneHeadword,
});

const _prophecy = (
  headword: 'نُبُوَّة',
  root: 'نبأ',
  rootWord: 'نَبَأ',
  pos: 'NOUN',
  gloss: 'Prophecy or prophethood, the office or gift of a prophet.',
  rootGloss: 'News or tidings. The derived verbs نَبَّأَ and أَنْبَأَ mean “to inform”.',
  laneHeadword: 'نبوءة',
);

const _prophet = (
  headword: 'نَبِيّ',
  root: 'نبأ',
  rootWord: 'نَبَأ',
  pos: 'NOUN',
  gloss: 'A prophet.',
  rootGloss: 'News or tidings. The derived verbs نَبَّأَ and أَنْبَأَ mean “to inform”.',
  laneHeadword: 'نبي',
);

// Short study glosses for al-Munqidh. Headwords checked against the
// Alpheios Lane entries, s.v. رسل، ضل، يقن، حق، برهن، دل. Expand doubled
// radicals in the analysis. Lane redirects برهان under بره to برهن.
const _message = (
  headword: 'رِسَالَة',
  root: 'رسل',
  rootWord: 'أَرْسَلَ',
  pos: 'NOUN',
  gloss: 'A message, a letter or a treatise.',
  rootGloss: 'To send or dispatch.',
  laneHeadword: 'رسالة',
);

const _messenger = (
  headword: 'رَسُول',
  root: 'رسل',
  rootWord: 'أَرْسَلَ',
  pos: 'NOUN',
  gloss: 'A messenger or envoy.',
  rootGloss: 'To send or dispatch.',
  laneHeadword: 'رسول',
);

const _error = (
  headword: 'ضَلَالَة',
  root: 'ضلل',
  rootWord: 'ضَلَّ',
  pos: 'NOUN',
  gloss: 'Error or departure from the right path.',
  rootGloss: 'To go astray or lose the way.',
  laneHeadword: 'ضلالة',
);

const _certainty = (
  headword: 'يَقِين',
  root: 'يقن',
  rootWord: 'أَيْقَنَ',
  pos: 'NOUN',
  gloss: 'Certainty, knowledge free from doubt.',
  rootGloss: 'To be certain of something.',
  laneHeadword: 'يقين',
);

const _reality = (
  headword: 'حَقِيقَة',
  root: 'حقق',
  rootWord: 'حَقَّ',
  pos: 'NOUN',
  gloss: 'The true nature or essence of a thing.',
  rootGloss: 'To be true or established.',
  laneHeadword: 'حقيقة',
);

const _proof = (
  headword: 'بُرْهَان',
  root: 'برهن',
  rootWord: 'بَرْهَنَ',
  pos: 'NOUN',
  gloss: 'A proof or logical demonstration.',
  rootGloss: 'To demonstrate or establish by proof.',
  laneHeadword: 'برهان',
);

const _guide = (
  headword: 'دَلِيل',
  root: 'دلل',
  rootWord: 'دَلَّ',
  pos: 'NOUN',
  gloss: 'A guide, an indication or evidence.',
  rootGloss: 'To point out or show the way.',
  laneHeadword: 'دليل',
);

const _pluralNouns = {
  'انبياء',
  'نبيون',
  'نبيين',
  'رسايل',
  'ضلالات',
  'حقايق',
  'براهين',
  'ادلة',
  'دلايل',
};

// Lane, Arabic–English Lexicon, s.v. نبأ, records the hamzated and
// assimilated forms. The alternative derivation of نَبِيّ is from نبو
// (“elevation”). Keep that distinction when interpreting this root.
const _lexemes = <String, ArabicLexeme>{
  'نبوة': _prophecy,
  'نبوءة': _prophecy,
  'نبي': _prophet,
  'نبيء': _prophet,
  'انبياء': _prophet,
  'نبيون': _prophet,
  'نبيين': _prophet,
  'رسالة': _message,
  'رسايل': _message,
  'رسول': _messenger,
  'ضلالة': _error,
  'ضلالات': _error,
  'يقين': _certainty,
  'حقيقة': _reality,
  'حقايق': _reality,
  'برهان': _proof,
  'براهين': _proof,
  'دليل': _guide,
  'ادلة': _guide,
  'دلايل': _guide,
};

final _arabicNonLetters = RegExp(r'[^\u0621-\u064A]');
final _nounPrefix = RegExp(r'^[وف]?(?:[بك]?ال|لل)');

/// One possible nominal spelling after a definite article and any attached
/// conjunction or preposition. Pass a conservatively folded Arabic token.
/// Leave the letters of the stem untouched, including hamza seats and ى.
String? arabicArticleCandidate(String folded) {
  final prefix = _nounPrefix.matchAsPrefix(folded);
  if (prefix == null || folded.length - prefix.end < 3 || _arabicNonLetters.hasMatch(folded)) {
    return null;
  }
  final stem = folded.substring(prefix.end);
  return _closedClass.containsKey('ال$stem') ? null : stem;
}

ArabicLexeme? _lexeme(String normalized) =>
    _lexemes[normalized] ?? _lexemes[normalized.replaceFirst(_nounPrefix, '')];

/// Looks up forms of entries whose vocalized headwords and roots are attested.
ArabicLexeme? arabicLexeme(String word) => _lexeme(_normalizeArabicLetters(word));

/// Analyses a single Classical or Quranic Arabic [word] into proclitics, stem,
/// enclitics, inferred coarse POS/features, and estimated consonantal root.
///
/// Returns null if [word] contains no Arabic letters.
ArabicMorph? analyzeArabicWord(String word) {
  final norm = _normalizeArabicLetters(word);
  if (norm.isEmpty) return null;

  if (_closedClass[norm] case final closed?) {
    return ArabicMorph(
      surface: word,
      normalized: norm,
      proclitics: const [],
      stem: norm,
      enclitics: const [],
      root: norm,
      pos: closed.$1,
    );
  }

  if (_irregularRoots[norm] case final irr?) {
    final proclitics = <String>[];
    var stem = norm;
    if (norm == 'بسم' || norm == 'باسم') {
      proclitics.add('ب');
      stem = norm.substring(1);
    } else if (norm == 'لله' || norm == 'بالله' || norm == 'والله' || norm == 'تالله') {
      proclitics.add(norm[0]);
      stem = 'الله';
    }
    return ArabicMorph(
      surface: word,
      normalized: norm,
      proclitics: proclitics,
      stem: stem,
      enclitics: const [],
      root: irr.$1,
      pos: irr.$2,
      features: [
        ..._irregularFeatures(norm),
        if (proclitics.contains('ب')) 'Prep=ب',
        if (proclitics.contains('ل')) 'Prep=ل',
      ],
    );
  }

  final proclitics = <String>[];
  final enclitics = <String>[];
  final features = <String>[];
  String? pos;
  var stem = norm;

  // 1. Conjunction proclitic (و / ف) when enough letters remain.
  if (stem.length >= 4 && (stem.startsWith('و') || stem.startsWith('ف'))) {
    final conj = stem[0];
    final rest = stem.substring(1);
    // Avoid splitting triliteral roots starting with و/ف unless followed by
    // definite article, preposition, imperfect prefix, or long stem (>= 4).
    if (_irregularRoots[rest]?.$2 == 'VERB' ||
        rest.startsWith('ال') ||
        rest.startsWith('لل') ||
        rest.startsWith('ب') && rest.length >= 4 ||
        rest.startsWith('ك') && rest.length >= 4 ||
        rest.length >= 4 && _looksDerivedOrInflected(rest)) {
      proclitics.add(conj);
      features.add('Conj=$conj');
      stem = rest;
    }
  }

  // 2. Definite article / preposition+article combinations.
  if (stem.startsWith('بال') && stem.length >= 6) {
    proclitics.addAll(const ['ب', 'ال']);
    features.addAll(const ['Prep=ب', 'Definite=Def']);
    pos = 'NOUN';
    stem = stem.substring(3);
  } else if (stem.startsWith('كال') && stem.length >= 6) {
    proclitics.addAll(const ['ك', 'ال']);
    features.addAll(const ['Prep=ك', 'Definite=Def']);
    pos = 'NOUN';
    stem = stem.substring(3);
  } else if (stem.startsWith('لل') && stem.length >= 5) {
    proclitics.addAll(const ['ل', 'ال']);
    features.addAll(const ['Prep=ل', 'Definite=Def']);
    pos = 'NOUN';
    stem = stem.substring(2);
  } else if (stem.startsWith('ال') && stem.length >= 5) {
    proclitics.add('ال');
    features.add('Definite=Def');
    pos = 'NOUN';
    stem = stem.substring(2);
  } else if (stem.length >= 4 &&
      !_lexemes.containsKey(stem) &&
      (stem.startsWith('ب') || stem.startsWith('ل') || stem.startsWith('ك'))) {
    // Only strip bare single-letter preposition when the stem is >= 4 chars
    // and the remainder is a known noun/root shape (e.g. باسم, لرب, ككتاب).
    final prep = stem[0];
    final rest = stem.substring(1);
    if (_irregularRoots.containsKey(rest) ||
        rest.length >= 4 && (rest.endsWith('ين') || rest.endsWith('ون') || rest.endsWith('ات'))) {
      proclitics.add(prep);
      features.add('Prep=$prep');
      pos = 'NOUN';
      stem = rest;
    }
  } else if (stem.startsWith('س') &&
      stem.length >= 5 &&
      const {'ي', 'ت', 'ن', 'ا'}.contains(stem[1])) {
    proclitics.add('س');
    features.add('Tense=Fut');
    pos = 'VERB';
    stem = stem.substring(1);
  }

  // Re-check irregular after proclitic stripping (e.g. والناس, بالحق, للناس).
  if (_irregularRoots[stem] case final irr?) {
    return ArabicMorph(
      surface: word,
      normalized: norm,
      proclitics: proclitics,
      stem: stem,
      enclitics: enclitics,
      root: irr.$1,
      pos: pos ?? irr.$2,
      features: [...features, if ((pos ?? irr.$2) == 'VERB') ..._irregularFeatures(stem)],
    );
  }

  // These entries preserve weak radicals that template stripping would lose.
  if (_lexemes[stem] case final entry?) {
    return ArabicMorph(
      surface: word,
      normalized: norm,
      proclitics: proclitics,
      stem: stem,
      enclitics: const [],
      root: entry.root,
      pos: entry.pos,
      features: [
        ...features,
        entry.headword.endsWith('ة') ? 'Gender=Fem' : 'Gender=Masc',
        _pluralNouns.contains(stem) ? 'Number=Plur' : 'Number=Sing',
      ],
    );
  }

  // 3. Pronominal & inflectional enclitics (longest first, keeping >= 3 chars).
  const pronSuffixes = ['كما', 'هم', 'هن', 'كم', 'كن', 'ها', 'نا'];
  for (final s in pronSuffixes) {
    if (stem.endsWith(s) && stem.length - s.length >= 3) {
      enclitics.add(s);
      features.add('Pron=$s');
      stem = stem.substring(0, stem.length - s.length);
      break;
    }
  }

  if (pos != 'VERB' && (stem.endsWith('ون') || stem.endsWith('ين')) && stem.length >= 5) {
    final s = stem.substring(stem.length - 2);
    // Could be imperfective plural verb (يكتبون) or sound masculine plural noun (المسلمون).
    if (proclitics.contains('ال') || !_hasImperfectPrefix(stem)) {
      enclitics.insert(0, s);
      features.addAll(const ['Number=Plur', 'Gender=Masc']);
      pos ??= 'NOUN';
      stem = stem.substring(0, stem.length - 2);
    } else {
      enclitics.insert(0, s);
      features.add('Aspect=Imp');
      if (s == 'ون' && (stem.startsWith('ي') || stem.startsWith('ت'))) {
        features.addAll([
          'Number=Plur',
          'Gender=Masc',
          stem.startsWith('ي') ? 'Person=3' : 'Person=2',
        ]);
      } else if (s == 'ين' && stem.startsWith('ت')) {
        features.addAll(const ['Number=Sing', 'Gender=Fem', 'Person=2']);
      }
      pos = 'VERB';
      stem = stem.substring(0, stem.length - 2);
    }
  } else if (stem.endsWith('ات') && stem.length >= 5) {
    enclitics.insert(0, 'ات');
    features.addAll(const ['Number=Plur', 'Gender=Fem']);
    pos ??= 'NOUN';
    stem = stem.substring(0, stem.length - 2);
  } else if (stem.endsWith('ان') && stem.length >= 5 && !stem.endsWith('مان')) {
    enclitics.insert(0, 'ان');
    features.add('Number=Dual');
    pos ??= 'NOUN';
    stem = stem.substring(0, stem.length - 2);
  } else if (stem.endsWith('وا') && stem.length >= 5) {
    enclitics.insert(0, 'وا');
    features.addAll(const ['Number=Plur', 'Tense=Past']);
    pos = 'VERB';
    stem = stem.substring(0, stem.length - 2);
  } else if (stem.endsWith('ة') && stem.length >= 4) {
    enclitics.insert(0, 'ة');
    features.add('Gender=Fem');
    pos ??= 'NOUN';
    stem = stem.substring(0, stem.length - 1);
  } else if (enclitics.isEmpty && stem.endsWith('ه') && stem.length >= 4) {
    enclitics.add('ه');
    features.add('Pron=ه');
    stem = stem.substring(0, stem.length - 1);
  }

  // 4. Infer verb POS if imperfect prefix remains.
  if (pos == null && _hasImperfectPrefix(stem) && stem.length >= 4) {
    pos = 'VERB';
  }

  // 5. Extract consonantal root via standard Arabic morphological template stripping.
  final root = _extractRoot(stem);

  return ArabicMorph(
    surface: word,
    normalized: norm,
    proclitics: proclitics,
    stem: stem,
    enclitics: enclitics,
    root: root,
    pos: pos,
    features: features,
  );
}

bool _hasImperfectPrefix(String stem) =>
    stem.length >= 4 && const {'ي', 'ت', 'ن', 'ا'}.contains(stem[0]);

bool _looksDerivedOrInflected(String rest) =>
    rest.endsWith('ون') ||
    rest.endsWith('ين') ||
    rest.endsWith('ات') ||
    rest.endsWith('نا') ||
    rest.endsWith('هم') ||
    rest.endsWith('ها') ||
    rest.endsWith('كم') ||
    rest.endsWith('وا') ||
    rest.endsWith('ة') ||
    rest.startsWith('است') ||
    rest.startsWith('مست') ||
    rest.startsWith('ان') ||
    rest.startsWith('مت') ||
    rest.startsWith('ي') ||
    rest.startsWith('ت') ||
    rest.startsWith('م');

/// Extracts an estimated 3- or 4-letter consonantal root from a clitic-stripped
/// Arabic [stem] by matching common Form I–X nominal and verbal templates.
String _extractRoot(String stem) {
  if (stem.length <= 3) return stem;

  var s = stem;
  // Form X (استفعل / مستفعل)
  if ((s.startsWith('است') || s.startsWith('مست')) && s.length >= 6) {
    s = s.substring(3);
  } else if ((s.startsWith('يست') || s.startsWith('تست') || s.startsWith('نست')) && s.length >= 6) {
    s = s.substring(3);
  }
  // Form VII (انفعل / منفعل) or Form V/VI participle (متفعل / متفاعل)
  else if ((s.startsWith('ان') || s.startsWith('من') || s.startsWith('مت')) && s.length >= 5) {
    s = s.substring(2);
  }
  // Form VIII (افتعل / مفتعل / يفتعل): C1 + ت + C2 + C3
  else if (s.length == 5 && const {'ا', 'م', 'ي', 'ت', 'ن'}.contains(s[0]) && s[2] == 'ت') {
    return '${s[1]}${s[3]}${s[4]}';
  }
  // Form IV / imperfect / participial single prefix (م، ي، ت، ن، ا)
  else if (s.length >= 4 && const {'م', 'ي', 'ت', 'ن', 'ا'}.contains(s[0])) {
    final rest = s.substring(1);
    if (rest.length >= 3) s = rest;
  }

  // Common nominal/adjectival suffix -ان (فعلان like رحمن / غضبان) or -ي (nisba)
  if (s.length == 5 && s.endsWith('ان')) {
    s = s.substring(0, 3);
  } else if (s.length == 4 && s.endsWith('ن') && s.startsWith('رحم')) {
    return 'رحم';
  }

  if (s.length == 3) return s;

  // Common 4-letter templates with one long vowel infix:
  // فعال (كتاب -> كتب), فاعل (عالم -> علم), فعيل (رحيم -> رحم), فعول (رسول -> رسل)
  if (s.length == 4) {
    if (s[1] == 'ا') return '${s[0]}${s[2]}${s[3]}';
    if (s[2] == 'ا' || s[2] == 'ي' || s[2] == 'و') return '${s[0]}${s[1]}${s[3]}';
    if (s[3] == 'ي' || s[3] == 'ا') return s.substring(0, 3);
    return s;
  }

  // 5-letter derived stems (e.g. مفاعيل / تفعيل / انفعال / استغفار): strip long vowel infixes.
  final stripped = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (i > 0 && (ch == 'ا' || ch == 'و' || ch == 'ي') && s.length - stripped.length > 3) {
      continue;
    }
    stripped.write(ch);
  }
  final result = stripped.toString();
  return result.length >= 3 ? result.substring(0, result.length > 4 ? 3 : result.length) : s;
}

final _radicals = RegExp(r'^(?:[ء-غف-ي]{3,4}|[ء-غف-ي](?:\.[ء-غف-ي]){2,3})$');
final _headword = RegExp(r'^[ء-غف-ي]+$');

/// CAMeL Morph also emits placeholders such as NTWS for unknown roots.
String? camelRoot(Object? raw) =>
    raw is String && _radicals.hasMatch(raw) ? raw.replaceAll('.', '') : null;

/// Conservative dictionary fallbacks. An analyzer ranking by itself is not
/// evidence for a particular lemma or root. Require agreement independently
/// for each field across every reading preserving the source spelling.
({String? lemma, String? root}) arabicCandidateEvidence(
  String surface,
  Iterable<Map<String, dynamic>> candidates,
) {
  final roots = <String?>{}, lemmas = <String?>{};
  for (final candidate in candidates) {
    final form = candidate['diac'];
    if (form is! String || !compatibleArabicReading(surface, form)) continue;
    roots.add(camelRoot(candidate['root']));
    final lex = candidate['lex'];
    final bare = lex is String ? _stripArabicDiacritics(lex) : '';
    lemmas.add(_headword.hasMatch(bare) ? bare : null);
    if (roots.length > 1 && lemmas.length > 1) break;
  }
  return (lemma: lemmas.singleOrNull, root: roots.singleOrNull);
}

/// Surface forms, not dictionary spellings (على → عَلَيْـ before a pronoun).
typedef ArabicPrepPronoun = ({String host, String suffix, String number, String? gender});

const _prepHosts = {
  'مِنْ': 'من',
  'عَنْ': 'عن',
  'فِي': 'في',
  'بِ': 'ب',
  'لَ': 'ل',
  'عَلَيْ': 'على',
  'إِلَيْ': 'إلى',
};

/// Split a specific analyzer reading, never an unvocalized spelling alone.
/// Only handle third-person suffixes, with kasra after kasra or yāʾ.
ArabicPrepPronoun? arabicPrepPronoun(Map<String, dynamic> c) {
  final form = c['diac'];
  if (form is! String) return null;
  final lex = c['lex'];
  if (c['pos'] != 'prep' || lex is! String) return null;
  final host = _prepHosts.keys.where(form.startsWith).firstOrNull;
  if (host == null || _stripArabicDiacritics(lex) != _prepHosts[host]) return null;
  final suffix = form.substring(host.length);
  final front = host.endsWith('ِ') || host.endsWith('ي') || host.endsWith('يْ');
  final h = front ? 'هِ' : 'هُ';
  final (number, gender) = switch (suffix) {
    'هَا' => ('singular', 'feminine'),
    _ when suffix == h => ('singular', 'masculine'),
    _ when suffix == '$hمَا' => ('dual', null),
    _ when suffix == '$hمْ' || suffix == '$hم' => ('plural', 'masculine'),
    _ when suffix == '$hنَّ' || suffix == '$hنَّ' => ('plural', 'feminine'),
    _ => (null, null),
  };
  if (number == null) return null;
  return (host: host, suffix: suffix, number: number, gender: gender);
}

/// Features of a pronoun on a particular vocalized reading. Case belongs to
/// the pronoun, not the particle. Keep the surface boundary in أَنِّي.
typedef ArabicPronounAnalysis = ({
  String? prefix,
  String host,
  String hostClass,
  String suffix,
  String person,
  String number,
  String? gender,
  String pronounCase,
});

/// Recognize only analyses whose lemma, part of speech and surface agree.
/// Leave ambiguous second-person gender to the individual analyzer readings.
ArabicPronounAnalysis? arabicPronounAnalysis(Map<String, dynamic> c) {
  if (c['pos'] == 'prep') {
    final reading = c['diac'];
    if (reading is! String) return null;
    final conjunction = const ['وَ', 'فَ'].where(reading.startsWith).firstOrNull;
    final prep = arabicPrepPronoun(
      conjunction == null ? c : {...c, 'diac': reading.substring(conjunction.length)},
    );
    if (prep == null) return null;
    return (
      prefix: conjunction,
      host: prep.host,
      hostClass: 'preposition',
      suffix: prep.suffix,
      person: '3rd person',
      number: prep.number,
      gender: prep.gender,
      pronounCase: 'genitive',
    );
  }
  final form = c['diac'];
  final lex = c['lex'];
  if (form is! String || lex is! String) return null;
  final kind = switch ((lex, c['pos'])) {
    ('أَنَّ', 'conj_sub') => 'subordinating conjunction',
    ('إِنَّ' || 'لَٰكِنَّ', 'verb_pseudo') => 'particle',
    _ => null,
  };
  if (kind == null) return null;
  final prefix = const ['وَ', 'فَ', 'بِ', 'لِ'].where(form.startsWith).firstOrNull;
  if ((prefix == 'بِ' || prefix == 'لِ') && lex != 'أَنَّ') return null;
  final body = form.substring(prefix?.length ?? 0);
  final host = body.endsWith('ي') ? lex.replaceRange(lex.length - 1, lex.length, 'ِ') : lex;
  if (!body.startsWith(host)) return null;
  final suffix = body.substring(host.length);
  final (person, number, gender) = switch (suffix) {
    'ي' when host.endsWith('ِ') => ('1st person', 'singular', null),
    'نَا' => ('1st person', 'plural', null),
    'هُ' => ('3rd person', 'singular', 'masculine'),
    'هَا' => ('3rd person', 'singular', 'feminine'),
    'هُمَا' => ('3rd person', 'dual', null),
    'هُم' || 'هُمْ' => ('3rd person', 'plural', 'masculine'),
    'هُنَّ' || 'هُنَّ' => ('3rd person', 'plural', 'feminine'),
    _ => (null, null, null),
  };
  if (person == null || number == null) return null;
  return (
    prefix: prefix,
    host: host,
    hostClass: kind,
    suffix: suffix,
    person: person,
    number: number,
    gender: gender,
    pronounCase: 'accusative',
  );
}

/// High-frequency Quranic weak, hollow, defective, and assimilated stems whose
/// triliteral root cannot be recovered reliably by regular affix stripping alone.
///
/// Always treated as a deterministic classical-morphology estimate — distinct
/// from attested QAC or Tafsir Center *Ṣarf* annotations.
const Map<String, String> _quranWeakRootTable = {
  'قال': 'قول',
  'قالوا': 'قول',
  'قالت': 'قول',
  'قل': 'قول',
  'قلنا': 'قول',
  'قيل': 'قول',
  'يقول': 'قول',
  'يقولون': 'قول',
  'تقول': 'قول',
  'قول': 'قول',
  'كان': 'كون',
  'كانوا': 'كون',
  'كانت': 'كون',
  'كن': 'كون',
  'كنتم': 'كون',
  'كنا': 'كون',
  'يكون': 'كون',
  'يكن': 'كون',
  'تكن': 'كون',
  'جاء': 'جيأ',
  'جاءك': 'جيأ',
  'جاءهم': 'جيأ',
  'جيء': 'جيأ',
  'شاء': 'شيأ',
  'يشاء': 'شيأ',
  'شيء': 'شيأ',
  'اشياء': 'شيأ',
  'راى': 'رأي',
  'يرى': 'رأي',
  'ترى': 'رأي',
  'اتى': 'أتي',
  'ياتي': 'أتي',
  'اتوا': 'أتي',
  'اوتوا': 'أتي',
  'دعا': 'دعو',
  'يدعو': 'دعو',
  'يدعون': 'دعو',
  'ادعوا': 'دعو',
  'هدى': 'هدي',
  'يهدي': 'هدي',
  'اهدنا': 'هدي',
  'اتقوا': 'وقي',
  'يتق': 'وقي',
  'متقين': 'وقي',
  'تقوى': 'وقي',
  'صلاة': 'صلو',
  'صلوة': 'صلو',
  'زكاة': 'زكو',
  'زكوة': 'زكو',
  'حياة': 'حيي',
  'حيوة': 'حيي',
  'سماء': 'سمو',
  'سموات': 'سمو',
  'سماوات': 'سمو',
  'اسم': 'سمو',
  'بسم': 'سمو',
  'اسماء': 'سمو',
  'اية': 'أيي',
  'ايات': 'أيي',
  'ايت': 'أيي',
  'نبي': 'نبأ',
  'نبيين': 'نبأ',
  'انبياء': 'نبأ',
  'امنوا': 'أمن',
  'مؤمنين': 'أمن',
  'مومنون': 'أمن',
  'ايمان': 'أمن',
  'الله': 'أله',
  'لله': 'أله',
  'بالله': 'أله',
  'تالله': 'أله',
  'والله': 'أله',
  'فالله': 'أله',
  'اللهم': 'أله',
  'اله': 'أله',
  'ابن': 'بني',
  'بني': 'بني',
  'بنو': 'بني',
  'يد': 'يدي',
  'ايدي': 'يدي',
  'ماء': 'موه',
  // High-frequency geminate (muḍāʿaf), hollow (aǧwaf), and Uthmani dagger-alif forms
  'رب': 'ربب',
  'شر': 'شرر',
  'كل': 'كلل',
  'حق': 'حقق',
  'ضل': 'ضلل',
  'ظن': 'ظنن',
  'حب': 'حبب',
  'حبا': 'حبب',
  'ود': 'ودد',
  'جنة': 'جنن',
  'جنت': 'جنن',
  'صفا': 'صفف',
  'نار': 'نور',
  'نارا': 'نور',
  'مال': 'مول',
  'مالا': 'مول',
  'دار': 'دور',
  'خير': 'خير',
  'ليل': 'ليل',
  'ليلا': 'ليل',
  'يل': 'ليل',
  'نهار': 'نهر',
  'وجوه': 'وجه',
  'انسن': 'أنس',
  'انسان': 'أنس',
  'صلحت': 'صلح',
  'صالحات': 'صلح',
  'ير': 'رأي',
  'ترو': 'رأي',
  'تواص': 'وصي',
  'يتيم': 'يتم',
  'يتيما': 'يتم',
};

/// Returns a disambiguated triliteral root estimate for high-frequency Quranic
/// weak/hollow/defective forms (including with attached proclitics `و ف ب ل ك س`
/// and definite article `ال`), or null if no high-confidence weak-root rule matches.
String? quranWeakRootGuess(String surface) {
  final norm = _normalizeArabicLetters(surface);
  if (norm.isEmpty) return null;
  if (_quranWeakRootTable[norm] case final hit?) return hit;
  // Strip single/paired proclitics (e.g. و+قال, ف+قل, ب+اسم, ل+الله, و+ال+صلاة).
  var rest = norm;
  for (var step = 0; step < 2 && rest.length > 2; step++) {
    if (rest.startsWith('ال') && rest.length > 3) {
      rest = rest.substring(2);
      if (_quranWeakRootTable[rest] case final hit?) return hit;
      break;
    }
    if ('وفبلكس'.contains(rest[0])) {
      rest = rest.substring(1);
      if (_quranWeakRootTable[rest] case final hit?) return hit;
    } else {
      break;
    }
  }
  return null;
}
