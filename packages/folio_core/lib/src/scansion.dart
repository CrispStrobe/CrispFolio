import 'dart:convert';
import 'dart:typed_data';

import 'corpus_graph.dart';
import 'licence.dart';
import 'pack.dart';
import 'unicode.dart';

part 'greek_scansion.dart';

/// Annotation type for non-destructive metrical scansion layers (`DID-05`).
const scansionAnnotationType = 'scansion';

/// Metrical quantity of a syllable.
enum SyllableQuantity {
  long('—'),
  short('◡'),
  anceps('×'),
  elided('‿'),
  unknown('?');

  const SyllableQuantity(this.symbol);

  final String symbol;
}

/// Classical dactylic hexameter foot classification.
enum FootKind { dactyl, spondee, trochee, unresolved }

/// Provenance of a scansion record (`DID-05`: keep manual annotations distinct
/// from automatic suggestions).
enum ScanProvenance { manual, automatic }

/// One scanned syllable linked to its source word index.
class SyllableScan {
  const SyllableScan({
    required this.text,
    required this.wordIndex,
    required this.quantity,
    this.byPosition = false,
    this.elided = false,
  });

  final String text;
  final int wordIndex;
  final SyllableQuantity quantity;
  final bool byPosition;
  final bool elided;

  Map<String, Object?> toJson() => {
    'text': text,
    'wordIndex': wordIndex,
    'quantity': quantity.name,
    if (byPosition) 'byPosition': true,
    if (elided) 'elided': true,
  };

  static SyllableScan fromJson(Map<String, Object?> j) {
    final qName = j['quantity'] as String? ?? 'unknown';
    return SyllableScan(
      text: j['text'] as String? ?? '',
      wordIndex: j['wordIndex'] as int? ?? 0,
      quantity: SyllableQuantity.values.firstWhere(
        (q) => q.name == qName,
        orElse: () => SyllableQuantity.unknown,
      ),
      byPosition: j['byPosition'] as bool? ?? false,
      elided: j['elided'] as bool? ?? false,
    );
  }
}

/// One elision (synaloepha) across two adjacent words in a verse line.
class ElisionMark {
  const ElisionMark({
    required this.fromWord,
    required this.toWord,
    required this.elidedText,
    required this.followingText,
  });

  final int fromWord;
  final int toWord;
  final String elidedText;
  final String followingText;

  Map<String, Object?> toJson() => {
    'fromWord': fromWord,
    'toWord': toWord,
    'elidedText': elidedText,
    'followingText': followingText,
  };

  static ElisionMark fromJson(Map<String, Object?> j) => ElisionMark(
    fromWord: j['fromWord'] as int? ?? 0,
    toWord: j['toWord'] as int? ?? 0,
    elidedText: j['elidedText'] as String? ?? '',
    followingText: j['followingText'] as String? ?? '',
  );
}

/// One foot (1..6) of a hexameter line.
class MetricalFoot {
  const MetricalFoot({required this.number, required this.kind, required this.syllables});

  final int number;
  final FootKind kind;
  final List<SyllableScan> syllables;

  /// Compact quantity signature such as `—◡◡` or `——`.
  String get pattern => [
    for (final s in syllables)
      if (!s.elided) s.quantity.symbol,
  ].join();

  Map<String, Object?> toJson() => {
    'number': number,
    'kind': kind.name,
    'pattern': pattern,
    'syllables': [for (final s in syllables) s.toJson()],
  };

  static MetricalFoot fromJson(Map<String, Object?> j) {
    final kName = j['kind'] as String? ?? 'unresolved';
    return MetricalFoot(
      number: j['number'] as int? ?? 0,
      kind: FootKind.values.firstWhere((k) => k.name == kName, orElse: () => FootKind.unresolved),
      syllables: [
        for (final item in j['syllables'] as List<Object?>? ?? const [])
          if (item is Map<String, Object?>) SyllableScan.fromJson(item),
      ],
    );
  }
}

/// Position inside a foot, after an active syllable and a zero-based source word.
typedef CaesuraPosition = ({int foot, int offset, int after, int wordIndex});

final _greekProclitics = 'εν εις εκ ες προς προ περι υπο επι παρα κατα απο δια συν και ου μη'
    .split(' ')
    .toSet();
final _greekPostpositives = 'τε γε περ ρα γαρ μεν δε δη κε κ αν μοι τοι μιν σοι με σε νυ'
    .split(' ')
    .toSet();
final _latinProclitics = 'in ab sub de ad cum pro per ex sine inter post et sed aut nec si ut'
    .split(' ')
    .toSet();
final _latinConnectives =
    'et sed aut nec at atque dum nam quae qui quam quod cum si ut iam tum nunc non'
        .split(' ')
        .toSet();

String _foldBreakWord(String word) =>
    String.fromCharCodes(decompose(word.toLowerCase()).where((c) => c < 0x300 || c > 0x36f));

int _breakPreference(CaesuraPosition cut, List<String> words, bool greek) {
  final i = cut.wordIndex;
  if (i < 0 || i + 1 >= words.length) return 0;
  final left = _foldBreakWord(words[i]);
  final right = _foldBreakWord(words[i + 1]);
  // Keep a preposition with its complement and a postpositive with its host.
  if (greek) {
    var score = cut.foot == 4 ? 0 : (cut.offset == 1 ? 3 : 2);
    if (_greekPostpositives.contains(right)) score -= 4;
    if (_greekProclitics.contains(left)) score -= 4;
    return score;
  }
  var score = cut.foot == 4 ? 2 : (cut.offset == 1 ? 3 : 1);
  if (_latinProclitics.contains(left)) score -= 5;
  if (_latinConnectives.contains(right)) score += 3;
  if (const {'est', 'sunt', 'erat', 'esse', 'fuit'}.contains(right)) score -= 3;
  if (left.length < 3) score -= 2;
  return score;
}

/// Complete scansion of a single verse line (`DID-05`).
///
/// Unresolved lines are represented explicitly (`resolved == false`, non-empty
/// [unresolvedReason]) rather than forcing an invalid foot division.
class HexameterLineScan {
  const HexameterLineScan({
    required this.ref,
    required this.sourceText,
    required this.language,
    required this.provenance,
    required this.syllables,
    required this.feet,
    required this.elisions,
    required this.resolved,
    this._caesuraFoot,
    this._caesuraOffset,
    this.unresolvedReason = '',
  });

  final String ref;
  final String sourceText;
  final String language;
  final ScanProvenance provenance;
  final List<SyllableScan> syllables;
  final List<MetricalFoot> feet;
  final List<ElisionMark> elisions;
  final bool resolved;
  final int? _caesuraFoot;
  final int? _caesuraOffset;

  /// Active syllables before the break in its foot. Older annotations with
  /// only a foot number cannot distinguish the two cuts in a dactyl.
  int? get caesuraOffset {
    if (!resolved) return null;
    final cut = provenance == ScanProvenance.automatic ? suggestedCaesura : null;
    final foot = _caesuraFoot ?? cut?.foot;
    if (cut != null && cut.foot != foot) return null;
    final offset = provenance == ScanProvenance.manual ? _caesuraOffset : cut?.offset;
    if (foot == null || foot < 1 || foot > feet.length || offset == null) return null;
    return offset > 0 && offset < feet[foot - 1].pattern.length ? offset : null;
  }

  /// Display only. The plain pattern stays independent of the reading.
  String get patternWithCaesura {
    final foot = caesuraFoot, offset = caesuraOffset;
    if (foot == null || offset == null) return formattedPattern;
    final parts = [for (final f in feet) f.pattern];
    parts[foot - 1] = parts[foot - 1].replaceRange(offset, offset, ' ‖ ');
    return parts.join(' | ');
  }

  int? get caesuraFoot => _caesuraFoot ?? suggestedCaesura?.foot;

  /// Internal word break, counted in active syllables from the start of
  /// the line. An elision across a boundary precludes a pause there.
  /// A manual reading never gains an inferred break.
  CaesuraPosition? get suggestedCaesura => caesuraCandidates.firstOrNull;

  /// Mark an inferred break on a display copy, preserving accents and
  /// punctuation. A stored manual scan does not supply inferred breaks.
  String showCaesura(CaesuraPosition cut) {
    if (!caesuraCandidates.contains(cut)) throw ArgumentError.value(cut, 'cut');
    final matches = _wordSplitRe.allMatches(sourceText.replaceAll('ʼ', '’')).toList();
    final index = cut.wordIndex;
    if (index < 0 || index + 1 >= matches.length) return sourceText;
    final next = matches[index + 1].start;
    return '${sourceText.substring(0, next).trimRight()} ‖ ${sourceText.substring(next)}';
  }

  /// Experimental alternative. Lexical cues can favour an editorial pause
  /// over the conventional metrical break. Never override a stored reading.
  CaesuraPosition? get contextualCaesura {
    final cuts = caesuraCandidates;
    if (cuts.isEmpty) return null;
    if (cuts.length == 1) return cuts.first;
    final greek = language.toLowerCase().split('-').first == 'grc';
    final input = greek ? sourceText.replaceAll('ʼ', '’') : compose(sourceText);
    final words = [for (final m in _wordSplitRe.allMatches(input)) m[0]!];
    // Ties preserve the traditional order. Punctuation never supplies a label.
    var best = cuts.first;
    var high = _breakPreference(best, words, greek);
    for (final cut in cuts.skip(1)) {
      final score = _breakPreference(cut, words, greek);
      if (score > high) {
        best = cut;
        high = score;
      }
    }
    return best;
  }

  /// Legal central breaks before contextual ranking.
  List<CaesuraPosition> get caesuraCandidates {
    if (!resolved || provenance != ScanProvenance.automatic || feet.length != 6) return const [];
    final cuts = <CaesuraPosition>[];
    final elided = {for (final e in elisions) e.fromWord};
    final greek = language.toLowerCase().split('-').first == 'grc';
    final order = greek ? [(3, 1), (3, 2), (4, 1)] : [(3, 1), (4, 1), (3, 2)];
    for (final (foot, offset) in order) {
      final group = feet[foot - 1].syllables;
      if (group.length <= offset) continue;
      final left = group[offset - 1].wordIndex;
      final right = group[offset].wordIndex;
      if (left == right || elided.contains(left)) continue;
      var after = offset;
      for (var i = 0; i < foot - 1; i++) {
        after += feet[i].syllables.length;
      }
      cuts.add((foot: foot, offset: offset, after: after, wordIndex: left));
    }
    return List.unmodifiable(cuts);
  }

  final String unresolvedReason;

  /// Foot-separated quantity string such as `—◡◡ | —◡◡ | —— | —— | —◡◡ | —×`.
  String get formattedPattern => resolved
      ? [for (final f in feet) f.pattern].join(' | ')
      : [for (final s in syllables) s.quantity.symbol].join();

  /// Compact 4-letter scheme of feet 1–4 (`D`/`S`, e.g. `DSDS`).
  String get firstFourScheme => resolved && feet.length >= 4
      ? [
          for (var i = 0; i < 4; i++)
            switch (feet[i].kind) {
              FootKind.dactyl => 'D',
              FootKind.spondee => 'S',
              _ => '?',
            },
        ].join()
      : '';

  Map<String, Object?> toJson() => {
    'ref': ref,
    'sourceText': sourceText,
    'language': language,
    'provenance': provenance.name,
    'resolved': resolved,
    'pattern': formattedPattern,
    if (firstFourScheme.isNotEmpty) 'scheme': firstFourScheme,
    'caesuraFoot': ?caesuraFoot,
    if (provenance == ScanProvenance.manual) 'caesuraOffset': ?caesuraOffset,
    if (unresolvedReason.isNotEmpty) 'unresolvedReason': unresolvedReason,
    'elisions': [for (final e in elisions) e.toJson()],
    'feet': [for (final f in feet) f.toJson()],
    'syllables': [for (final s in syllables) s.toJson()],
  };

  static HexameterLineScan fromJson(Map<String, Object?> j) {
    final pName = j['provenance'];
    return HexameterLineScan(
      ref: j['ref'] as String? ?? '',
      sourceText: j['sourceText'] as String? ?? '',
      language: j['language'] as String? ?? 'la',
      provenance: ScanProvenance.values.firstWhere(
        (p) => p.name == pName,
        orElse: () => throw const FormatException('Unknown scansion provenance'),
      ),
      resolved: j['resolved'] as bool? ?? false,
      caesuraFoot: j['caesuraFoot'] as int?,
      caesuraOffset: j['caesuraOffset'] as int?,
      unresolvedReason: j['unresolvedReason'] as String? ?? '',
      elisions: [
        for (final item in j['elisions'] as List<Object?>? ?? const [])
          if (item is Map<String, Object?>) ElisionMark.fromJson(item),
      ],
      feet: [
        for (final item in j['feet'] as List<Object?>? ?? const [])
          if (item is Map<String, Object?>) MetricalFoot.fromJson(item),
      ],
      syllables: [
        for (final item in j['syllables'] as List<Object?>? ?? const [])
          if (item is Map<String, Object?>) SyllableScan.fromJson(item),
      ],
    );
  }
}

final _greekScriptRe = RegExp(r'[\u0370-\u03FF\u1F00-\u1FFF]');
final _wordSplitRe = RegExp(r"[\p{L}\u0300-\u036F]+", unicode: true);

/// Parses a manually annotated Latin or Greek hexameter line (`DID-05`).
///
/// Accepts compact quantity notation separated by `|` for feet and optional
/// `//` or `‖` for the principal caesura:
/// - `-`, `—`, `¯`: long syllable
/// - `u`, `◡`, `˘`: short syllable
/// - `x`, `×`: anceps (final syllable of foot 6)
/// - `‿`: elided syllable (does not count toward foot length)
HexameterLineScan parseManualHexameter({
  required String ref,
  required String sourceText,
  required String annotation,
  List<ElisionMark> elisions = const [],
  String language = 'la',
}) {
  final rawFeet = annotation.split('|').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  final feet = <MetricalFoot>[];
  final allSyllables = <SyllableScan>[];
  int? caesuraFoot, caesuraOffset;
  var valid = rawFeet.length == 6;
  var reason = rawFeet.length == 6 ? '' : 'Expected 6 hexameter feet, found ${rawFeet.length}';

  for (var i = 0; i < rawFeet.length; i++) {
    final chunk = rawFeet[i];
    final cleaned = chunk.replaceAll('//', '‖').replaceAll(RegExp(r'\s+'), '');
    final footSyllables = <SyllableScan>[];
    var active = 0;
    for (final rune in cleaned.runes) {
      final ch = String.fromCharCode(rune);
      if (ch == '‖') {
        if (caesuraFoot != null) {
          valid = false;
          reason = 'Expected only one principal caesura';
        } else {
          caesuraFoot = i + 1;
          caesuraOffset = active;
        }
        continue;
      }
      final q = switch (ch) {
        '-' || '—' || '¯' => SyllableQuantity.long,
        'u' || '◡' || '˘' => SyllableQuantity.short,
        'x' || '×' => SyllableQuantity.anceps,
        '‿' => SyllableQuantity.elided,
        _ => SyllableQuantity.unknown,
      };
      if (q == SyllableQuantity.unknown) {
        valid = false;
        reason = 'Unrecognised metrical symbol "$ch" in foot ${i + 1}';
      }
      final s = SyllableScan(
        text: ch,
        wordIndex: i,
        quantity: q,
        elided: q == SyllableQuantity.elided,
      );
      if (!s.elided) active++;
      footSyllables.add(s);
      allSyllables.add(s);
    }
    if (caesuraFoot == i + 1 && (caesuraOffset == 0 || caesuraOffset == active)) {
      valid = false;
      reason = 'A caesura must fall inside foot ${i + 1}';
    }
    final nonElided = [
      for (final s in footSyllables)
        if (!s.elided) s.quantity,
    ];
    final kind = _classifyFoot(nonElided, footNumber: i + 1);
    if (kind == FootKind.unresolved) {
      valid = false;
      if (reason.isEmpty) {
        reason =
            'Foot ${i + 1} has invalid hexameter quantities (${nonElided.map((q) => q.symbol).join()})';
      }
    }
    feet.add(MetricalFoot(number: i + 1, kind: kind, syllables: List.unmodifiable(footSyllables)));
  }

  return HexameterLineScan(
    ref: ref,
    sourceText: sourceText,
    language: language,
    provenance: ScanProvenance.manual,
    syllables: List.unmodifiable(allSyllables),
    feet: List.unmodifiable(feet),
    elisions: List.unmodifiable(elisions),
    resolved: valid,
    caesuraFoot: caesuraFoot,
    caesuraOffset: caesuraOffset,
    unresolvedReason: valid ? '' : reason,
  );
}

FootKind _classifyFoot(List<SyllableQuantity> qs, {required int footNumber}) {
  if (footNumber < 6) {
    if (qs.length == 3 &&
        qs[0] == SyllableQuantity.long &&
        qs[1] == SyllableQuantity.short &&
        qs[2] == SyllableQuantity.short) {
      return FootKind.dactyl;
    }
    if (qs.length == 2 && qs[0] == SyllableQuantity.long && qs[1] == SyllableQuantity.long) {
      return FootKind.spondee;
    }
    return FootKind.unresolved;
  }
  // Foot 6: long + anceps/long/short.
  if (qs.length == 2 && qs[0] == SyllableQuantity.long) {
    return switch (qs[1]) {
      SyllableQuantity.long => FootKind.spondee,
      SyllableQuantity.short => FootKind.trochee,
      SyllableQuantity.anceps => FootKind.spondee,
      _ => FootKind.unresolved,
    };
  }
  return FootKind.unresolved;
}

const _longVowels = {'ā', 'ē', 'ī', 'ō', 'ū', 'ȳ', 'Ā', 'Ē', 'Ī', 'Ō', 'Ū', 'Ȳ'};
const _shortVowels = {'ă', 'ĕ', 'ĭ', 'ŏ', 'ŭ', 'Ă', 'Ĕ', 'Ĭ', 'Ŏ', 'Ŭ'};
// A ligature is one long nucleus. Preserve the glyph for display and
// elision records, and keep it distinct from explicit quantity marks.
const _ligatures = {'æ', 'Æ', 'œ', 'Œ'};
const _plainVowels = {..._ligatures, 'a', 'e', 'i', 'o', 'u', 'y', 'A', 'E', 'I', 'O', 'U', 'Y'};
const _diphthongs = {'ae', 'oe', 'au'};

// Ordinary Latin e + u is hiatus (deum, meus). Only a small group of
// particles, interjections and loans normally has the diphthong.
bool _joinedEu(String word, int offset) {
  final lower = word.toLowerCase();
  // Present participle of eo, including the compound forms.
  if (lower.startsWith('eunt', offset)) return false;
  // The pronoun e-um and its compound e-undem keep two vowels.
  if (offset == 0 && _pronounEu.hasMatch(lower)) return false;
  if (offset == 0) return lower.length == 2 || !_isVowelChar(lower[2]);
  if (offset == 1 && lower.startsWith('teucr')) return true;
  return const {
    'ceu',
    'neu',
    'seu',
    'heu',
    'heus',
    'orpheus',
    'theseus',
    'perseus',
    'peleus',
    'atreus',
    'tydeus',
    'nereus',
    'proteus',
    'prometheus',
  }.contains(lower);
}

const _mutes = {'p', 't', 'c', 'b', 'd', 'g', 'f'};
const _liquids = {'l', 'r'};

bool _isVowelChar(String c) =>
    _plainVowels.contains(c) || _longVowels.contains(c) || _shortVowels.contains(c);

String _stripMacron(String c) => switch (c.toLowerCase()) {
  'ā' || 'ă' => 'a',
  'ē' || 'ĕ' => 'e',
  'ī' || 'ĭ' => 'i',
  'ō' || 'ŏ' => 'o',
  'ū' || 'ŭ' => 'u',
  'ȳ' => 'y',
  final other => other,
};

// Common hiatus and contracted pairs in otherwise unmarked text.
bool _joinedPair(String word, int offset, String pair, bool bronze) {
  if (pair == 'eu') return _joinedEu(word, offset);
  if (pair == 'ae' && offset == 0 && _air.hasMatch(word)) return bronze;
  // Greek genitive plural -a-um, e.g. Danaum and Achaum.
  if (pair == 'au' && word.endsWith('aum') && offset == word.length - 3) return false;
  // Tro-es has hiatus, but Troezen and its inflections keep oe.
  if (pair == 'oe' && offset == 2 && (word.startsWith('troes') || word == 'troem')) {
    return false;
  }
  if (pair == 'oe' && offset == 1 && word.startsWith('coerc')) return false;
  if (pair == 'ei' && offset == 1 && word.startsWith('deind')) return true;
  if (pair == 'ui' &&
      offset == 1 &&
      (word == 'huic' ||
          word == 'cui' ||
          word.startsWith('cuique') ||
          word.startsWith('cuiquam') ||
          word == 'cuivis')) {
    return true;
  }
  return _diphthongs.contains(pair);
}

final _troia = RegExp(r'^tr[oō]i[aă]$', caseSensitive: false);
final _pronounEu = RegExp(r'^eu(?:m|ndem)(?:que|ve|ne)?$');
// Iulus and the perfect of eo have vocalic initial i. Use the same
// decision for the preceding word's elision and for the nucleus itself.
final _vocalicI = RegExp(r'^i(?:ul(?:us|um|o|i|e)|i(?:t|sti|stis|mus|sse)?)(?:que|ve|ne)?$');
bool _initialGlide(String word) =>
    word.length > 1 &&
    word.startsWith('i') &&
    _isVowelChar(word[1]) &&
    !_vocalicI.hasMatch(word.split('').map(_stripMacron).join());

// The Greek patronymic Priam-e-i-a has a syllabic i between vowels.
final _priamEia = RegExp(r'^priamei[ao](?:m|s|que)?$');
final _air = RegExp(r'^aer($|a$|e$|is$|em$|i$|i[auo])');
final _glideU = RegExp(r'^(?:ad|as|con|dis|per|in)?su(?:a[dv]|as[aeiou]|et)');
final _glideI = RegExp(
  r'^(?:ab|ad|con|dis|in|ob|sub|trans|pro|re)(?=i(?:ect|ung|unx|unc|ug|ur|us|ac))',
);

/// Lexical vowel evidence shared with the optional Latin reading preview.
/// Do not infer vowel length from a heavy syllable or a metrical foot.
String? latinScansionQuantity(String plain) => _quantityHints[plain];

// Small original quantity lexicon. Unmarked letters stay ambiguous, including
// inflectional endings and common variants. No reference or verse is a key.
final _quantityHints = <String, String>{
  for (final form
      in '''
    mē tē sē dē ē quī quōs quā sī sīc ō nōbīs sēsē
    ăit ĕgŏ nĕquĕ dĕdĭt tū nē hīs quō dĕŭs dĕās dĕī
    crūdēlis ămŏr crūdēlī pĭĕtātĕ sŏlĭō
    ŏpŭlĕntĭa nōdīs prĭŏr fīnis rŭĭt ĭgnī sēcum
    cŭpīdō vĭcēs hērōs lăcrĭmās ĕquōs ĕquō
    ĕt ăd ĭn ŭt ĕum ĕundem ĭit
    cŭm ăt nĕc sĕd nōmĭnĕ nōmĕn nōmĭnă ŏmnēs ĭpsĕ ĭpsa ĭpsŭm ĭllī ĭllīs
    ĕōrum māter vīnum sōl ŏcŭlī dŏmĭnŭs ănĭma mĕa dīxĭt dīcĭt hăbĕnt
    bēlō nŭmĕrābat tŭlĕrit fāmam mūtābĭlis mūtāta sūcōs frēnōs latē căpŭt
    sublīmis lētālis spectāvī vĭtŭlōs
    trōiānus trōiāna trōiānō trōiānīs trōiānōs trōiānum
    rŭtŭlō rŭtŭlī rŭtŭlōs crīnīta crīnītus lībāte lĭbĕt
    pătĕrās prĕcĭbŭs grăvĭdī lăcĕssīta cedrō itălus
    ĕquīs quattŭŏr stīpĭtĭs dīvĭtĭs fīnĭbŭs gĕrŭnt gĕrĭt prŏhĭbĕnt quŏquĕ mĕmŏrĭa tĕnĕō pĕtīvĭt
    sĭbi tĭbi ŭbi ĭbi tămĕn sŭpĕr măgĭs ĕnĭm ĭtĕm ĭtăquĕ
    sĕnātōrēs pūblĭca pūblĭcam dĭū pŭella pŭellam mĕrīdiem
    lĭbrum lĭbrōs mĕam amīcus amīcum dŏmum dŏmī fēcit
    ĕrat ĕrant sŭmus hăbĕt hăbēre vĕlit pŏtest ămăt
    ăquă sĭnĕ pĕr măre tŭa sŭa mĕa prŏpĕ mĭhi
    rēgīna rēgīnam rēgīnae nātūra nātūram nātūrae nātūrālis
    lūmĭna lūmĭnĕ lūmĭnis mōtĭbŭs mōtus gĕnĕra hŏmĭnum
    rūpĕ rāmī brūma rōma fāma rādīcis ūsūra cĭbōs
    fātīs dēlūbra sēcrēta prīmīs rāra fīnīta īnfīnīta
    vērī vīsīs antīquīs hostīlī plagīs intĕmpestīvīs
    immūtābĭlĕ pīrātĭca sūdōrĕ thēbānōs tītān monstrōsī
    stīpāta fōrmārat dēclīnāmus temptātūrum mīrātur sēdārĕ
    frētus ăgit ăgĭtŭr cănēs mănus mănū lĭquēre vīdēre
    trīvēre vēnēre convēnēre sēntīrĕ fĕrŏr rŏgat pătĭtur
    vĭrōs vĭdĕt pĕtĭt fĭdĕ pălăm făcĭt sŏrŏr mărĭs
    plăcĭdus grăvī adĭtus ūnănĭmam mŏdōs dŏlōs făcĭē
    rĕpĕnte ădămantĭna cĕlĕbĕrrimus ŭlŭlāvit rĭgēns
    splendĭda imbrĭbŭs ordĭnĭbus levĭbŭs ĭmĭtāta vŏrāx
  '''
          .trim()
          .split(RegExp(r'\s+')))
    form.split('').map(_stripMacron).join(): form,
};

// Soft preferences apply only to ambiguous nuclei. They never override
// explicit lengths or length by position.
int _longPreference(String word, int start, int end) {
  // The initial vowel of the dative/ablative plural ending -ibus.
  if (word.endsWith('ibus') && start == word.length - 4) return -5;
  if (word.endsWith('ai') && start == word.length - 2 && word.length > 3) return 4;
  if (end < word.length && _isVowelChar(word[end])) return -5;
  if (word == 'et' || word == 'ad' || word == 'in' || word == 'ut') return -5;
  if (word == 'non') return 3;
  if (word.length - start > 2) return 0;
  final ending = word.substring(start);
  if (ending == 'e') return word.endsWith('que') || word.endsWith('ve') ? -6 : -3;
  if (ending == 'o' || ending == 'i' || ending == 'u') return 2;
  if (ending == 'as' || ending == 'os' || ending == 'es') return 3;
  if (ending == 'us' || ending == 'er' || ending == 'is') return -1;
  if (ending.length == 2 && 'tm'.contains(ending[1])) return -4;
  return 0;
}

class _RawSyllable {
  _RawSyllable({
    required this.text,
    required this.wordIndex,
    required this.fixedLong,
    required this.fixedShort,
    required this.preference,
    required this.vote,
    required this.hint,
  });

  final String text;
  final int wordIndex;
  bool fixedLong;
  final bool fixedShort;
  final int preference;
  final int vote;
  final int hint;
  bool byPosition = false;
  bool elided = false;
}

/// Automatically scans a Latin dactylic hexameter line (`DID-05`).
///
/// Respects explicit macrons (`ā ē ī ō ū`), diphthongs (`ae oe au eu`),
/// length by position (with *muta cum liquida* left flexible), and vowel /
/// `-m` elision before initial vowels or `h-`. Refuses Greek input explicitly.
/// Use [scanGreekHexameter] for epic Greek.
///
/// Set [mixedText] for conservative screening when the input may be prose.
/// This excludes uncommon cadences, including some genuine epic lines.
/// [quantityHints] supplies experimental soft votes keyed by lowercase plain
/// spelling. Values use the same letters with macrons or breves. Explicit
/// quantities and the built-in dictionary take precedence. In mixed text,
/// hints may only rerank lines already accepted without them.
/// [schemePrior] optionally breaks exact score ties using five-foot D/S counts.
HexameterLineScan scanLatinHexameter(
  String line, {
  String ref = '',
  String language = 'la',
  bool mixedText = false,
  Map<String, int>? schemePrior,
  Map<String, String>? quantityHints,
}) {
  final code = language.toLowerCase().split('-').first;
  if ((code != 'la' && code != 'lat') || _greekScriptRe.hasMatch(line)) {
    throw const FormatException('scanLatinHexameter expects Latin input');
  }

  final words = [for (final m in _wordSplitRe.allMatches(compose(line))) m[0]!];
  if (words.isEmpty) {
    return HexameterLineScan(
      ref: ref,
      sourceText: line,
      language: language,
      provenance: ScanProvenance.automatic,
      syllables: const [],
      feet: const [],
      elisions: const [],
      resolved: false,
      unresolvedReason: 'No Latin words in line',
    );
  }

  // Some spellings allow multiple syllabifications. Compare their lexical
  // conflicts without using verse references or inferring a word's meaning.
  final ambiguousAir = words.any((w) => _air.hasMatch(w.toLowerCase()));
  final ambiguousU = words.any((w) => w.toLowerCase().startsWith('suet'));
  // The usual Tro-ja can also be scanned Tro-i-a.
  final ambiguousTroia = words.any((w) => _troia.hasMatch(w));
  final ambiguous = ambiguousAir || ambiguousU || ambiguousTroia;
  final guard = mixedText && quantityHints != null && quantityHints.isNotEmpty;
  // Alternate syllabifications can win independently. For those rare
  // spellings screen the whole line before comparing individual readings.
  if (guard && ambiguous) {
    final baseline = scanLatinHexameter(
      line,
      ref: ref,
      language: language,
      mixedText: true,
      schemePrior: schemePrior,
    );
    if (!baseline.resolved) return baseline;
  }
  HexameterLineScan? best;
  int? fewest;
  for (final bronze in [false, if (ambiguousAir) true]) {
    for (final splitU in [false, if (ambiguousU) true]) {
      for (final splitTroia in [false, if (ambiguousTroia) true]) {
        final reading = _scanLatin(
          words,
          line,
          ref,
          language,
          bronze: bronze,
          splitU: splitU,
          splitTroia: splitTroia,
          schemePrior: schemePrior,
          quantityHints: quantityHints,
          checkRanking: guard && !ambiguous,
          mixedText: mixedText,
        );
        best ??= reading.scan;
        if (!reading.scan.resolved) continue;
        // Prefer a supported central break when syllabifications tie.
        // For Troia, also compare the regularity of the fifth foot.
        bool regularClose(HexameterLineScan scan) => scan.feet[4].kind == FootKind.dactyl;
        if (fewest == null ||
            reading.conflicts < fewest ||
            (reading.conflicts == fewest &&
                reading.scan.caesuraCandidates.isNotEmpty &&
                (best.caesuraCandidates.isEmpty ||
                    (splitTroia && !regularClose(best) && regularClose(reading.scan))))) {
          best = reading.scan;
          fewest = reading.conflicts;
          if (fewest == 0 &&
              (!ambiguous ||
                  (best.caesuraCandidates.isNotEmpty && (!ambiguousTroia || regularClose(best))))) {
            return best;
          }
        }
      }
    }
  }
  return best!;
}

({HexameterLineScan scan, int conflicts}) _scanLatin(
  List<String> words,
  String line,
  String ref,
  String language, {
  required bool bronze,
  required bool splitU,
  required bool splitTroia,
  required Map<String, int>? schemePrior,
  required Map<String, String>? quantityHints,
  required bool checkRanking,
  required bool mixedText,
}) {
  final raw = <_RawSyllable>[];
  final elisions = <ElisionMark>[];

  // Record consonants and offsets in the same pass that chooses nuclei.
  // This keeps glides and diphthongs in sync with positional length.
  final stream = StringBuffer();
  final offsets = <int>[];
  final wordEnds = <int>[];
  final wordSyllableRanges = <({int start, int end})>[];
  for (var wIdx = 0; wIdx < words.length; wIdx++) {
    final w = words[wIdx];
    final lower = w.toLowerCase();
    final startIdx = raw.length;
    final plain = lower.split('').map(_stripMacron).join();
    final hint =
        _quantityHints[plain] ??
        (plain.endsWith('que') ? _quantityHints[plain.substring(0, plain.length - 3)] : null);
    final candidate = hint != null ? null : quantityHints?[plain];
    final inferred =
        candidate != null &&
            candidate.length == plain.length &&
            candidate.split('').map(_stripMacron).join() == plain
        ? candidate
        : null;
    final prefix = _glideI.firstMatch(plain);
    final glideU = _glideU.hasMatch(plain) && !(splitU && plain.startsWith('suet'))
        ? plain.indexOf('su') + 1
        : -1;
    for (var i = 0; i < w.length; i++) {
      final ch = w[i];
      final c = lower[i];
      if (!_isVowelChar(ch)) {
        if (c != 'h') stream.write(c);
        continue;
      }
      final beforeVowel = i + 1 < w.length && _isVowelChar(w[i + 1]);
      if (beforeVowel && c == 'u' && i > 0) {
        if (lower[i - 1] == 'q' || (i >= 2 && lower.substring(i - 2, i) == 'ng') || i == glideU) {
          continue;
        }
      }
      final vocalicTroia = splitTroia && i == 3 && _troia.hasMatch(lower);
      if (beforeVowel && c == 'i' && !vocalicTroia && !(i == 6 && _priamEia.hasMatch(plain))) {
        final between = i > 0 && _isVowelChar(w[i - 1]) && !(i >= 2 && lower[i - 2] == 'q');
        final compound = prefix?.end == i;
        if ((i == 0 && _initialGlide(lower)) ||
            between ||
            compound ||
            (i == 2 && plain.startsWith('abiet'))) {
          stream.write(between ? 'jj' : 'j');
          continue;
        }
      }
      final joined = beforeVowel && _joinedPair(lower, i, lower.substring(i, i + 2), bronze);
      final diphthong = joined || _ligatures.contains(ch);
      final end = i + (joined ? 2 : 1);
      final mark = hint != null && i < hint.length ? hint[i] : '';
      final learned =
          inferred == null || diphthong || _longVowels.contains(ch) || _shortVowels.contains(ch)
          ? ''
          : inferred[i];
      final vote = _longVowels.contains(learned)
          ? 4
          : _shortVowels.contains(learned)
          ? -4
          : 0;
      final preference = _longVowels.contains(mark)
          ? 10
          : _shortVowels.contains(mark)
          ? -10
          : _longPreference(lower, i, end);
      raw.add(
        _RawSyllable(
          text: w.substring(i, end),
          wordIndex: wIdx,
          fixedLong: diphthong || _longVowels.contains(ch),
          fixedShort: _shortVowels.contains(ch),
          preference: preference,
          vote: vote,
          hint: diphthong || _longVowels.contains(ch) || _shortVowels.contains(ch)
              ? 0
              : _longVowels.contains(mark)
              ? 1
              : _shortVowels.contains(mark)
              ? -1
              : 0,
        ),
      );
      stream.write('V');
      offsets.add(stream.length);
      i = end - 1;
    }
    wordEnds.add(stream.length);
    wordSyllableRanges.add((start: startIdx, end: raw.length));
  }

  // Detect elision (final vowel or vowel + 'm' before vowel or 'h' + vowel).
  for (var wIdx = 0; wIdx + 1 < words.length; wIdx++) {
    final currWord = words[wIdx];
    final nextWord = words[wIdx + 1];
    final range = wordSyllableRanges[wIdx];
    if (range.start == range.end) continue;
    final lowerCurr = currWord.toLowerCase();
    final lowerNext = nextWord.toLowerCase();
    final endsVowel = _isVowelChar(currWord[currWord.length - 1]);
    final endsVowelM =
        lowerCurr.length >= 2 &&
        lowerCurr.endsWith('m') &&
        _isVowelChar(currWord[currWord.length - 2]);
    final initialGlide = _initialGlide(lowerNext);
    final nextStartsVowelOrH =
        (!initialGlide && _isVowelChar(nextWord[0])) ||
        (lowerNext.startsWith('h') && nextWord.length >= 2 && _isVowelChar(nextWord[1]));
    if ((endsVowel || endsVowelM) && nextStartsVowelOrH) {
      final lastSyl = raw[range.end - 1];
      lastSyl.elided = true;
      elisions.add(
        ElisionMark(
          fromWord: wIdx,
          toWord: wIdx + 1,
          elidedText: currWord,
          followingText: nextWord,
        ),
      );
    }
  }

  // Compute length by position across the flattened letter stream of non-elided nuclei.
  _applyLengthByPosition(stream.toString(), offsets, raw, wordEnds);

  final active = [
    for (var i = 0; i < raw.length; i++)
      if (!raw[i].elided) i,
  ];
  ({HexameterLineScan scan, int conflicts}) decline(String reason) {
    return (
      conflicts: 0,
      scan: HexameterLineScan(
        ref: ref,
        sourceText: line,
        language: language,
        provenance: ScanProvenance.automatic,
        syllables: [
          for (final r in raw)
            SyllableScan(
              text: r.text,
              wordIndex: r.wordIndex,
              quantity: r.elided
                  ? SyllableQuantity.elided
                  : r.fixedLong
                  ? SyllableQuantity.long
                  : r.fixedShort
                  ? SyllableQuantity.short
                  : SyllableQuantity.unknown,
              byPosition: r.byPosition,
              elided: r.elided,
            ),
        ],
        feet: const [],
        elisions: List.unmodifiable(elisions),
        resolved: false,
        unresolvedReason: reason,
      ),
    );
  }

  if (active.length < 12 || active.length > 17) {
    return decline('Active syllable count ${active.length} outside Latin hexameter range (12–17)');
  }
  final result = _solveHexameterFeet(raw, active, schemePrior, checkRanking);
  // Only selection uses learned votes. If the same candidate wins, every
  // subsequent confidence check is identical with and without the votes.
  if (result.changed) {
    final baseline = scanLatinHexameter(
      line,
      ref: ref,
      language: language,
      mixedText: true,
      schemePrior: schemePrior,
    );
    if (!baseline.resolved) return (scan: baseline, conflicts: 0);
  }
  final solved = result.feet;
  if (solved == null) {
    return decline('No valid 6-foot dactylic hexameter scansion satisfies syllable quantities');
  }

  // Build final SyllableScan and MetricalFoot objects preserving elided syllables inline.
  final assigned = <int, SyllableQuantity>{};
  for (final foot in solved) {
    for (final entry in foot.entries) {
      assigned[entry.key] = entry.value;
    }
  }
  final finalSyllables = [
    for (var i = 0; i < raw.length; i++)
      SyllableScan(
        text: raw[i].text,
        wordIndex: raw[i].wordIndex,
        quantity: raw[i].elided
            ? SyllableQuantity.elided
            : (assigned[i] ?? SyllableQuantity.unknown),
        byPosition: raw[i].byPosition,
        elided: raw[i].elided,
      ),
  ];

  final finalFeet = <MetricalFoot>[];
  for (var f = 0; f < 6; f++) {
    final indices = solved[f].keys.toList();
    final footSyls = [for (final idx in indices) finalSyllables[idx]];
    final kind = _classifyFoot([for (final s in footSyls) s.quantity], footNumber: f + 1);
    finalFeet.add(MetricalFoot(number: f + 1, kind: kind, syllables: List.unmodifiable(footSyls)));
  }

  var conflicts = 0;
  var doubtful = 0;
  for (final i in active) {
    if (raw[i].byPosition) continue;
    if ((raw[i].preference <= -3 && assigned[i] == SyllableQuantity.long) ||
        (raw[i].preference >= 3 && assigned[i] == SyllableQuantity.short)) {
      doubtful++;
    }
    if ((raw[i].hint == 1 && assigned[i] == SyllableQuantity.short) ||
        (raw[i].hint == -1 && assigned[i] == SyllableQuantity.long)) {
      conflicts++;
    }
  }
  // An uncommon cadence alone is insufficient to disqualify epic verse.
  final tail = raw[active.last].wordIndex;
  final longEnding = raw[active[active.length - 4]].wordIndex == tail;
  final scan = HexameterLineScan(
    ref: ref,
    sourceText: line,
    language: language,
    provenance: ScanProvenance.automatic,
    syllables: List.unmodifiable(finalSyllables),
    feet: List.unmodifiable(finalFeet),
    elisions: List.unmodifiable(elisions),
    resolved: true,
  );
  final spondaic = finalFeet[4].kind == FootKind.spondee;
  final noBreak = scan.caesuraCandidates.isEmpty;
  // A spondaic fifth usually follows a dactyl. Keep exceptional double
  // spondees when the heavy positions are supported independently.
  final weakClose =
      spondaic &&
      finalFeet[3].kind == FootKind.spondee &&
      active
              .skip(active.length - 6)
              .take(5)
              .where((i) => !raw[i].fixedLong && raw[i].preference <= 0)
              .length >=
          2;
  final marked = raw.any((v) => _longVowels.contains(v.text) || v.fixedShort);
  final single = raw[active[active.length - 2]].wordIndex != tail;
  if (mixedText && !marked) {
    // One unusual boundary is common in verse (especially a final est).
    // Only relax the normal cadence when independent quantities support it.
    final unusual = (noBreak ? 1 : 0) + (single || longEnding ? 1 : 0);
    final supported = active
        .take(active.length - 1)
        .where((i) => raw[i].fixedLong || raw[i].hint == 1)
        .length;
    // A detached monosyllable after four spondees provides particularly
    // weak evidence for verse. A preceding elision can join the ending.
    final detached =
        single &&
        finalFeet.take(4).every((f) => f.kind == FootKind.spondee) &&
        !elisions.any((e) => e.toWord == tail);
    if (detached ||
        spondaic ||
        conflicts > 0 ||
        unusual > 1 ||
        (unusual == 1 && (doubtful > 1 || supported < 4)) ||
        (doubtful >= 2 && (doubtful > 2 || supported < 6))) {
      return decline('Insufficient evidence for verse in mixed Latin text');
    }
  }
  if (!marked &&
      (weakClose ||
          conflicts >= 3 ||
          (longEnding && conflicts > 0) ||
          (spondaic && (conflicts > 0 || doubtful >= 2 || (noBreak && !longEnding))) ||
          (!spondaic && ((longEnding && noBreak) || (doubtful >= 3 && conflicts > 0))))) {
    return decline('Unlikely Latin cadence or conflicting vowel quantities');
  }
  return (scan: scan, conflicts: conflicts);
}

void _applyLengthByPosition(
  String flat,
  List<int> nucleusEndOffsets,
  List<_RawSyllable> raw,
  List<int> wordEnds,
) {
  for (var s = 0; s < raw.length; s++) {
    if (raw[s].elided) continue;
    final start = nucleusEndOffsets[s];
    final nextStart = s + 1 < nucleusEndOffsets.length ? nucleusEndOffsets[s + 1] - 1 : flat.length;
    if (start >= nextStart) continue;
    final between = flat.substring(start, nextStart);
    if (between.contains('x') || between.contains('z')) {
      raw[s].fixedLong = true;
      raw[s].byPosition = true;
    } else if (between.length >= 2) {
      // A stop and liquid can form one onset, but not when the stop
      // ends the previous word (e.g. dedit rursus).
      final isMutaLiquida =
          between.length == 2 &&
          wordEnds[raw[s].wordIndex] != start + 1 &&
          _mutes.contains(between[0]) &&
          _liquids.contains(between[1]);
      if (!isMutaLiquida) {
        raw[s].fixedLong = true;
        raw[s].byPosition = true;
      }
    }
  }
}

({List<Map<int, SyllableQuantity>>? feet, bool changed}) _solveHexameterFeet(
  List<_RawSyllable> raw,
  List<int> active,
  Map<String, int>? schemePrior,
  bool checkRanking,
) {
  int? baselineScore;
  var baselinePrior = 0;
  List<Map<int, SyllableQuantity>>? baseline;
  var bestPrior = 0;
  bool canBeLong(int idx) => !raw[idx].fixedShort || raw[idx].byPosition;
  bool canBeShort(int idx) => !raw[idx].fixedLong;

  List<Map<int, SyllableQuantity>>? best;
  int preference(int idx) => raw[idx].fixedLong ? 0 : raw[idx].preference;
  int vote(int idx) => raw[idx].fixedLong ? 0 : raw[idx].vote;

  // A break after the third foot's first long is common. An exact word
  // boundary between feet three and four is less usual in Latin epic.
  int breakScore(int foot, int start, int end) {
    if (foot != 2) return 0;
    if (raw[active[start]].wordIndex != raw[active[start + 1]].wordIndex) return 4;
    if (raw[active[end - 1]].wordIndex != raw[active[end]].wordIndex) return -2;
    return 0;
  }

  int? bestScore;

  void backtrack(int foot, int pos, List<Map<int, SyllableQuantity>> acc, int score, int votes) {
    final remainingFeet = 6 - foot;
    final remainingSyls = active.length - pos;
    if (remainingSyls < remainingFeet * 2 || remainingSyls > (remainingFeet - 1) * 3 + 2) {
      return;
    }
    if (foot == 5) {
      if (remainingSyls != 2) return;
      final a = active[pos], b = active[pos + 1];
      if (!canBeLong(a)) return;
      final ranked = score + votes;
      if (bestScore != null && ranked < bestScore! && (!checkRanking || score < baselineScore!)) {
        return;
      }
      final prior = schemePrior?[acc.map((f) => f.length == 2 ? 'S' : 'D').join()] ?? 0;
      final candidate = [
        ...acc,
        {a: SyllableQuantity.long, b: SyllableQuantity.anceps},
      ];
      if (checkRanking &&
          (baselineScore == null ||
              score > baselineScore! ||
              (score == baselineScore && prior > baselinePrior))) {
        baselinePrior = prior;
        baselineScore = score;
        baseline = candidate;
      }
      if (bestScore == null || ranked > bestScore! || (ranked == bestScore && prior > bestPrior)) {
        bestPrior = prior;
        bestScore = ranked;
        best = candidate;
      }
      return;
    }

    // Prefer dactyl in foot 5 (standard heroic hexameter), allow spondee too.
    final tryDactylFirst = foot == 4;
    void tryDactyl() {
      if (pos + 3 >= active.length) return;
      final a = active[pos], b = active[pos + 1], c = active[pos + 2];
      if (canBeLong(a) && canBeShort(b) && canBeShort(c)) {
        final bonus =
            preference(a) + breakScore(foot, pos, pos + 3) + const [2, 0, 0, -1, 12][foot];
        backtrack(
          foot + 1,
          pos + 3,
          [
            ...acc,
            {a: SyllableQuantity.long, b: SyllableQuantity.short, c: SyllableQuantity.short},
          ],
          score + bonus,
          votes + vote(a),
        );
      }
    }

    void trySpondee() {
      if (pos + 2 >= active.length) return;
      final a = active[pos], b = active[pos + 1];
      if (canBeLong(a) && canBeLong(b)) {
        final bonus = preference(a) + preference(b) + breakScore(foot, pos, pos + 2);
        backtrack(
          foot + 1,
          pos + 2,
          [
            ...acc,
            {a: SyllableQuantity.long, b: SyllableQuantity.long},
          ],
          score + bonus,
          votes + vote(a) + vote(b),
        );
      }
    }

    if (tryDactylFirst) {
      tryDactyl();
      trySpondee();
    } else {
      trySpondee();
      tryDactyl();
    }
  }

  backtrack(0, 0, const [], 0, 0);
  return (feet: best, changed: checkRanking && !identical(best, baseline));
}

/// Attaches [scans] to [pack] as non-destructive `scansion` annotations
/// matched by passage `ref`, keeping the base text layer untouched (`DID-05`).
Uint8List attachScansionLayer(Pack pack, Iterable<HexameterLineScan> scans) {
  final byRef = {for (final s in scans) s.ref: s};
  final builder = PackBuilder.from(pack);
  // Updating one line must leave manual work on all other lines intact.
  final updated = <(int, int)>{
    for (var p = 0; p < pack.passageCount; p++)
      if (byRef.containsKey(pack.refs[p])) (pack.start(p), pack.end(p)),
  };
  builder.annotations.removeWhere(
    (a) => a.type == scansionAnnotationType && updated.contains((a.start, a.end)),
  );
  for (var p = 0; p < pack.passageCount; p++) {
    final scan = byRef[pack.refs[p]];
    if (scan == null) continue;
    builder.annotations.add(
      Annotation(scansionAnnotationType, pack.start(p), pack.end(p), {
        'provenance': scan.provenance.name,
        'resolved': '${scan.resolved}',
        'pattern': scan.formattedPattern,
        if (scan.firstFourScheme.isNotEmpty) 'scheme': scan.firstFourScheme,
        if (scan.caesuraFoot != null) 'caesura': '${scan.caesuraFoot}',
        if (scan.unresolvedReason.isNotEmpty) 'reason': scan.unresolvedReason,
        'json': jsonEncode(scan.toJson()),
      }),
    );
  }
  return builder.build();
}

/// Reads the [HexameterLineScan] attached to [passage] in [pack], if any.
HexameterLineScan? scansionOf(Pack pack, int passage) {
  for (final a in pack.annotationsOf(passage)) {
    if (a.type != scansionAnnotationType) continue;
    final raw = a.data['json'];
    if (raw == null) continue;
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, Object?>) return HexameterLineScan.fromJson(decoded);
  }
  return null;
}

// ---------------------------------------------------------------------------
// Prosody-Layer CQL & CorpusGraph Stand-Off Overlays (DH-44)
// ---------------------------------------------------------------------------

/// Summary statistics from compiling a hexameter or Arabic *arūḍ* prosody layer
/// over a [Pack] (DH-44).
class ProsodyOverlaySummary {
  const ProsodyOverlaySummary({
    required this.metreSystem,
    required this.passagesScanned,
    required this.passagesResolved,
    required this.annotatedTokens,
    required this.overlayBytes,
    this.meterCounts = const {},
    this.footKindCounts = const {},
    this.caesuraFootCounts = const {},
  });

  final String metreSystem;
  final int passagesScanned;
  final int passagesResolved;
  final int annotatedTokens;
  final Uint8List overlayBytes;
  final Map<String, int> meterCounts;
  final Map<String, int> footKindCounts;
  final Map<String, int> caesuraFootCounts;

  Map<String, Object?> toJson() => {
    'metre_system': metreSystem,
    'passages_scanned': passagesScanned,
    'passages_resolved': passagesResolved,
    'annotated_tokens': annotatedTokens,
    'overlay_bytes': overlayBytes.length,
    if (meterCounts.isNotEmpty) 'meters': meterCounts,
    if (footKindCounts.isNotEmpty) 'foot_kinds': footKindCounts,
    if (caesuraFootCounts.isNotEmpty) 'caesura_feet': caesuraFootCounts,
  };
}

/// Scans a Greek or Latin [pack] for dactylic hexameter (preferring checked
/// stored `scansion` annotations over automatic scans) and emits a non-destructive
/// stand-off `.folio-layer` [GraphOverlay] exposing `verse_line` nodes and token
/// slot features (`metre_foot`, `metre_kind`, `metre_pattern`, `metre_caesura`,
/// `metre_elision`) for `GraphQuery` (DH-44).
ProsodyOverlaySummary buildHexameterProsodyOverlay(
  Pack pack, {
  String? overlayId,
  Licence? licence,
  String? attribution,
  bool mixedText = false,
  String? baseSha256,
}) {
  final lang = pack.info.language.toLowerCase().split('-').first;
  final cleanId = (overlayId?.trim().isNotEmpty ?? false)
      ? overlayId!.trim()
      : '${pack.info.id}.prosody';
  final overlayInfo = PackInfo(
    id: cleanId,
    title: '${pack.info.title} (Hexameter prosody overlay)',
    language: pack.info.language,
    licence: licence ?? Licence.parse('CC0-1.0'),
    attribution: attribution ?? 'CrispFolio local hexameter scansion',
    source: 'crispfolio:hexameter',
  );
  final builder = GraphOverlayBuilder(
    info: overlayInfo,
    baseId: pack.info.id,
    baseSha256: baseSha256,
    tokenCount: pack.tokenCount,
  );

  var resolved = 0;
  var annotatedTokens = 0;
  final footKindCounts = <String, int>{};
  final caesuraFootCounts = <String, int>{};

  for (var p = 0; p < pack.passageCount; p++) {
    final start = pack.start(p), end = pack.end(p);
    if (end <= start) continue;
    final line = pack.passageText(p).trim();
    if (line.isEmpty || line.length > 300 || line.contains(RegExp(r'[\r\n]'))) continue;
    HexameterLineScan? scan;
    try {
      scan = scansionOf(pack, p);
      if (scan == null || scan.sourceText.trim() != line) {
        scan = switch (lang) {
          'grc' => scanGreekHexameter(line, ref: pack.refs[p], mixedText: mixedText),
          'la' || 'lat' => scanLatinHexameter(
            line,
            ref: pack.refs[p],
            language: pack.info.language,
            mixedText: mixedText,
          ),
          _ => null,
        };
      }
    } catch (_) {
      scan = null;
    }
    if (scan == null || !scan.resolved) continue;
    resolved++;

    final slots = [for (var t = start; t < end; t++) t];
    final lineNode = builder.graph.addNode('verse_line', slots);
    builder.graph.setNodeFeature('metre', lineNode, 'hexameter', description: 'Metrical system');
    builder.graph.setNodeFeature(
      'metre_pattern',
      lineNode,
      scan.formattedPattern,
      description: 'Hexameter foot quantity pattern',
    );
    if (scan.firstFourScheme.isNotEmpty) {
      builder.graph.setNodeFeature(
        'metre_scheme',
        lineNode,
        scan.firstFourScheme,
        description: 'First four feet D/S scheme',
      );
    }
    if (scan.caesuraFoot case final cf?) {
      final key = '$cf';
      caesuraFootCounts.update(key, (v) => v + 1, ifAbsent: () => 1);
      builder.graph.setNodeFeature('caesura_foot', lineNode, key, description: 'Main caesura foot');
    }

    // Map per-word foot kind / foot number / elision / caesura onto token slots.
    final wordFootNum = <int, int>{};
    final wordFootKind = <int, String>{};
    for (final foot in scan.feet) {
      footKindCounts.update(foot.kind.name, (v) => v + 1, ifAbsent: () => 1);
      for (final syl in foot.syllables) {
        wordFootNum.putIfAbsent(syl.wordIndex, () => foot.number);
        wordFootKind.putIfAbsent(syl.wordIndex, () => foot.kind.name);
      }
    }
    final elidedWords = {for (final e in scan.elisions) e.fromWord};
    final caesuraWord = scan.suggestedCaesura?.wordIndex;

    final spanLen = end - start;
    for (var wi = 0; wi < spanLen; wi++) {
      final tok = start + wi;
      final fNum = wordFootNum[wi];
      final fKind = wordFootKind[wi];
      if (fNum != null) {
        builder.graph.setNodeFeature(
          'metre_foot',
          tok,
          '$fNum',
          description: 'Hexameter foot (1-6)',
        );
        annotatedTokens++;
      }
      if (fKind != null) {
        builder.graph.setNodeFeature(
          'metre_kind',
          tok,
          fKind,
          description: 'Hexameter foot kind (dactyl/spondee/trochee)',
        );
      }
      if (elidedWords.contains(wi)) {
        builder.graph.setNodeFeature('metre_elision', tok, 'yes', description: 'Elided word end');
      }
      if (caesuraWord != null && wi == caesuraWord) {
        builder.graph.setNodeFeature(
          'metre_caesura',
          tok,
          'yes',
          description: 'Token immediately before main caesura',
        );
      }
    }
  }

  return ProsodyOverlaySummary(
    metreSystem: 'hexameter',
    passagesScanned: pack.passageCount,
    passagesResolved: resolved,
    annotatedTokens: annotatedTokens,
    overlayBytes: builder.build(),
    meterCounts: resolved > 0 ? {'hexameter': resolved} : const {},
    footKindCounts: footKindCounts,
    caesuraFootCounts: caesuraFootCounts,
  );
}

/// Compiles Arabic *arūḍ* metre reports (one JSON map per verse line from
/// `folio arud` / `crisp-arud`) into a non-destructive stand-off `.folio-layer`
/// [GraphOverlay] exposing `verse_line` nodes (`arud_meter`, `arud_form`,
/// `arud_ending`, `arud_status`) and per-token `arud_hemistich` (`first`/`second`)
/// and `arud_meter` slot features (DH-44).
ProsodyOverlaySummary buildArudProsodyOverlay(
  Pack pack,
  List<Map<String, Object?>> reports, {
  String? overlayId,
  Licence? licence,
  String? attribution,
  String? baseSha256,
}) {
  final cleanId = (overlayId?.trim().isNotEmpty ?? false)
      ? overlayId!.trim()
      : '${pack.info.id}.arud';
  final overlayInfo = PackInfo(
    id: cleanId,
    title: '${pack.info.title} (Arabic arud prosody overlay)',
    language: pack.info.language,
    licence: licence ?? Licence.parse('CC0-1.0'),
    attribution: attribution ?? 'CrispFolio local Arabic arud scansion',
    source: 'crispfolio:arud',
  );
  final builder = GraphOverlayBuilder(
    info: overlayInfo,
    baseId: pack.info.id,
    baseSha256: baseSha256,
    tokenCount: pack.tokenCount,
  );

  final count = pack.passageCount < reports.length ? pack.passageCount : reports.length;
  var resolved = 0;
  var annotatedTokens = 0;
  final meterCounts = <String, int>{};

  for (var p = 0; p < count; p++) {
    final start = pack.start(p), end = pack.end(p);
    if (end <= start) continue;
    final row = reports[p];
    final status = (row['status'] as String?) ?? '';
    final matches = row['matches'] as List<Object?>? ?? const [];
    if (status != 'exact' || matches.isEmpty) continue;
    final firstMatch = matches.first;
    if (firstMatch is! Map<String, Object?>) continue;
    final meterName = (firstMatch['name'] as String?)?.trim() ?? '';
    if (meterName.isEmpty) continue;
    resolved++;
    meterCounts.update(meterName, (v) => v + 1, ifAbsent: () => 1);

    final slots = [for (var t = start; t < end; t++) t];
    final lineNode = builder.graph.addNode('verse_line', slots);
    builder.graph.setNodeFeature('metre', lineNode, 'arud', description: 'Arabic arud system');
    builder.graph.setNodeFeature(
      'arud_meter',
      lineNode,
      meterName,
      description: 'Arabic bahr name',
    );
    if (firstMatch['form'] case final String form when form.isNotEmpty) {
      builder.graph.setNodeFeature('arud_form', lineNode, form, description: 'Arud form/darb');
    }
    if (row['ending'] case final String ending when ending.isNotEmpty) {
      builder.graph.setNodeFeature('arud_ending', lineNode, ending, description: 'Rhyme/ending');
    }
    if (firstMatch['first'] case final String f1 when f1.isNotEmpty) {
      builder.graph.setNodeFeature('arud_first', lineNode, f1, description: 'First hemistich feet');
    }
    if (firstMatch['second'] case final String f2 when f2.isNotEmpty) {
      builder.graph.setNodeFeature(
        'arud_second',
        lineNode,
        f2,
        description: 'Second hemistich feet',
      );
    }

    final mid = start + ((end - start) ~/ 2);
    for (var t = start; t < end; t++) {
      builder.graph.setNodeFeature('arud_meter', t, meterName, description: 'Arabic bahr name');
      builder.graph.setNodeFeature(
        'arud_hemistich',
        t,
        t < mid ? 'first' : 'second',
        description: 'Verse hemistich (sadr / ajuz)',
      );
      annotatedTokens++;
    }
  }

  return ProsodyOverlaySummary(
    metreSystem: 'arud',
    passagesScanned: count,
    passagesResolved: resolved,
    annotatedTokens: annotatedTokens,
    overlayBytes: builder.build(),
    meterCounts: meterCounts,
  );
}

/// Materializes queryable CQP prosody token layers (`metre_foot`, `metre_kind`,
/// `metre_caesura`, `metre_elision` for Greek/Latin hexameter, or `arud_meter`,
/// `arud_hemistich` for Arabic *arūḍ*) onto a new [PackBuilder] derived from
/// [pack], enabling CQP queries such as `[metre_kind="dactyl"] [metre_caesura="yes"]`
/// or `[arud_meter="al-tawil" & arud_hemistich="first"]` (DH-44).
PackBuilder addProsodyLayersToPack(
  Pack pack, {
  bool mixedText = false,
  List<Map<String, Object?>>? arudReports,
}) {
  final summary = arudReports != null
      ? buildArudProsodyOverlay(pack, arudReports)
      : buildHexameterProsodyOverlay(pack, mixedText: mixedText);
  final overlay = GraphOverlay.open(summary.overlayBytes);
  final graph = CorpusGraph.of(pack, overlays: [overlay]);
  final builder = PackBuilder.from(pack);
  final n = pack.tokenCount;

  final layerNames = arudReports != null
      ? const ['arud_meter', 'arud_hemistich']
      : const ['metre_foot', 'metre_kind', 'metre_caesura', 'metre_elision'];
  for (final name in layerNames) {
    final col = List<String>.filled(n, '');
    var any = false;
    for (var t = 0; t < n; t++) {
      final v = graph.featureValue(name, t);
      if (v != null && v.isNotEmpty) {
        col[t] = v;
        any = true;
      }
    }
    if (any) builder.layer(name, col);
  }
  return builder;
}
