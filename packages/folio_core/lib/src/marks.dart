import 'dart:math';
import 'dart:typed_data';

import 'fold.dart';
import 'pack.dart';
import 'similar.dart';
import 'unicode.dart';
import 'words.dart';

part 'marks_learnt_prefixes.dart';
part 'marks_prefixes.dart';
part 'marks_quoted.dart';

/// The marks that a script can leave out and a reader would add: vowel points
/// in Hebrew, vowel signs in Arabic, accents and breathings in Greek.
///
/// Hebrew accents, meteg and the Quranic signs of recitation are not among
/// them. They follow a tradition, not the word, so only an edition can give
/// them.
const _addable = {
  'hebrew': {
    0x5B0, 0x5B1, 0x5B2, 0x5B3, 0x5B4, 0x5B5, 0x5B6, 0x5B7, 0x5B8, 0x5B9, 0x5BA, 0x5BB, 0x5BC, //
    0x5C1, 0x5C2, 0x5C7,
  },
  'arabic': {0x64B, 0x64C, 0x64D, 0x64E, 0x64F, 0x650, 0x651, 0x652, 0x670},
  'greek': {0x300, 0x301, 0x308, 0x313, 0x314, 0x342, 0x345},
};

/// Marks that are part of a letter: the hamza and madda of Arabic.
const _spelling = {0x653, 0x654, 0x655};

/// Signs inside words that are not letters: tatweel, joiners.
const _silent = {0x640, 0x200C, 0x200D};

/// Two ways to write the same point, one of them rare.
const _same = {0x5BA: 0x5B9, 0x5C7: 0x5B8};

/// Whether [Marker] can add marks to texts in [language].
bool hasOptionalMarks(String language) =>
    language.split('-').first != 'el' &&
    _addable.containsKey(familyOf(language)) &&
    language != 'cop';

/// A letter with its marks.
class _Letter {
  _Letter(this.written, this.key, this.marks, this.others);

  /// As it stands in the text.
  String written;

  /// The bare letter, or empty for signs that are not letters.
  final String key;

  /// The marks that could have been left out, in canonical order.
  final List<int> marks;

  /// Accents and signs of recitation, which only an edition can give.
  final List<int> others;
}

String _keyOf(List<_Letter> word) => [for (final l in word) l.key].join();

List<_Letter> _letters(String word, String family) {
  final clusters = <List<int>>[];
  for (final rune in word.runes) {
    if (isMark(rune) && clusters.isNotEmpty) {
      clusters.last.add(rune);
    } else {
      clusters.add([rune]);
    }
  }
  final addable = _addable[family]!;
  return [
    for (final cluster in clusters)
      () {
        final written = String.fromCharCodes(cluster), marks = <int>[], others = <int>[];
        final bare = <int>[];
        for (final (i, rune) in decompose(written).indexed) {
          if (addable.contains(rune)) {
            final mark = _same[rune] ?? rune;
            // Some editions have the same one twice by mistake.
            if (!marks.contains(mark)) marks.add(mark);
          } else if (i == 0 || _spelling.contains(rune)) {
            bare.add(rune == 0x671 ? 0x627 : rune);
          } else {
            others.add(rune);
          }
        }
        final silent = _silent.contains(cluster.first);
        return _Letter(
          written,
          silent ? '' : compose(String.fromCharCodes(bare)).toLowerCase(),
          _ordered(marks),
          others,
        );
      }(),
  ];
}

/// Unicode puts most marks in order by itself. Only between a Greek breathing
/// and an accent the order counts: the accent comes last.
List<int> _ordered(List<int> marks) {
  int rank(int m) => m == 0x300 || m == 0x301 || m == 0x342 ? m + 0x100 : m;
  return marks..sort((a, b) => rank(a).compareTo(rank(b)));
}

/// [text] without the marks that can be left out, everything else as it is.
String withoutMarks(String text, String language) {
  final addable = _addable[familyOf(language)];
  if (addable == null) return text;
  final out = <int>[];
  for (final rune in text.runes) {
    if (addable.contains(rune)) continue;
    // Greek letters come with their marks in one character.
    final parts = decompose(String.fromCharCode(rune));
    if (parts.any(addable.contains)) {
      out.addAll(compose(String.fromCharCodes(parts.where((p) => !addable.contains(p)))).runes);
    } else {
      out.add(rune);
    }
  }
  return String.fromCharCodes(out);
}

/// One way to mark a word.
class Reading {
  Reading(
    this.text,
    this.share, {
    this.weakest,
    this.letterScores = const [],
    this.others = const [],
    this.agreed = false,
  });

  final String text;

  /// How likely it is, from 0 to 1. What is missing from 1 over all readings
  /// is for one that was never seen: the rarer the word, the more.
  final double share;

  /// The share of its least certain letter, if a model read it. This tells wrong
  /// words better than the share of all letters together, but compares with none
  /// of the texts.
  final double? weakest;

  /// Raw joint mark-label scores in base-letter order. A word can have
  /// unsupported letters, so only a complete mapping can be shown.
  final List<double> letterScores;

  /// What a model that is not sure would read next, the likeliest first.
  final List<String> others;

  /// Whether rules and a model that is sure of it read the same, see
  /// [Marker.agreedShare].
  final bool agreed;
}

enum Marking {
  /// The marks of an edition that has the same words.
  quoted,

  /// The likeliest reading.
  added,

  /// The marks that a model chose, for want of a sure reading.
  modelled,

  /// The marks that were there are all that the word gets.
  kept,

  /// The word is not in the texts that were learnt from.
  unknown,
}

/// A word of a text that was marked, or the text between two words.
class MarkedWord {
  MarkedWord(this.original, this.text, this.marking, this.readings, {this.quoted});

  final String original, text;

  /// Null between words.
  final Marking? marking;

  /// The likeliest first. Empty unless [marking] is [Marking.added] or
  /// [Marking.modelled]. For the latter, what else the model would read comes
  /// last, with a share of 0: it does not compare with those of the texts.
  final List<Reading> readings;

  /// Where the marks come from, if [marking] is [Marking.quoted].
  final Quoted? quoted;

  double get share => readings.isEmpty ? 0 : readings.first.share;
}

/// Adds marks to words by what stands in texts that have them. It knows only
/// words it has seen, and chooses between their readings by the words before
/// and after.
class Marker {
  Marker(this.language) : _family = familyOf(language) {
    if (!hasOptionalMarks(language)) throw ArgumentError.value(language, 'language');
  }

  final String language;
  final String _family;

  /// Numbers of the bare words.
  final _ids = <String, int>{};

  /// For each word its readings, and for each reading its number and how often
  /// it stands there. A reading is the marks of the letters, with commas.
  final _readings = <int, Map<String, _Count>>{};
  int _readingCount = 0;

  /// How often a reading stands after and before a word: number of the
  /// reading and of the word in one key.
  final _after = <int, int>{}, _before = <int, int>{};

  /// How often a last syllable has a grave (first) or an acute accent before
  /// each word, and in each word, where no pause follows. Before enclitics,
  /// and in question words, it stays acute.
  final _toneBefore = <int, (int, int)>{}, _toneIn = <int, (int, int)>{};

  /// Words learnt.
  int get words => _words;
  int _words = 0;

  int get differentWords => _readings.length;

  static const _none = -1;

  /// Below 2^53, so that browsers count alike.
  static int _pair(int reading, int word) => reading * 0x4000000 + word + 2;

  /// What learning needs to know of each form as it is written.
  final _seen = <String, _Form>{};

  _Form _form(String written) => _seen[written] ??= () {
    final word = _letters(written, _family), tone = _lastTone(word);
    final accents = tone < 0 ? const <int>[] : word[tone].marks;
    return _Form(
      _ids.putIfAbsent(_keyOf(word), () => _ids.length),
      _reading(word),
      letters: word.where((l) => l.key.isNotEmpty).length,
      marked: word.where((l) => l.marks.isNotEmpty).length,
      grave: accents.contains(_grave) ? 1 : 0,
      acute: accents.contains(_acute) ? 1 : 0,
    );
  }();

  /// Learns from a passage, if it is marked throughout. Returns whether it is.
  bool learn(String passage) {
    final matches = wordPattern.allMatches(passage).toList();
    final words = [for (final m in matches) _form(m[0]!)];
    _prefixes = null;
    _learntPrefixes = null;
    var letters = 0, marked = 0, wordsMarked = 0;
    for (final word in words) {
      letters += word.letters;
      marked += word.marked;
      if (word.marked > 0) wordsMarked++;
    }
    final greek = _family == 'greek';
    if (words.isEmpty || (greek ? wordsMarked < words.length * 0.6 : marked < letters * 0.4)) {
      return false;
    }
    for (final (i, word) in words.indexed) {
      // In a pointed text, a word without points is one that the edition left
      // so on purpose, such as a Hebrew word that is not read as written.
      if (!greek && word.letters > 1 && word.marked == 0) continue;
      if (_abbreviated(passage, matches[i])) continue;
      _words++;
      final count = word.count ??= (_readings[word.id] ??= {}).putIfAbsent(
        word.reading,
        () => _Count(_readingCount++),
      );
      count.times++;
      final last = i + 1 == words.length;
      _increase(_after, _pair(count.number, i == 0 ? _none : words[i - 1].id));
      _increase(_before, _pair(count.number, last ? _none : words[i + 1].id));
      if (greek && !last && word.grave + word.acute > 0) {
        if (!_noPause(passage, matches[i], matches[i + 1])) continue;
        for (final (map, id) in [(_toneBefore, words[i + 1].id), (_toneIn, word.id)]) {
          final (grave, acute) = map[id] ?? (0, 0);
          map[id] = (grave + word.grave, acute + word.acute);
        }
      }
    }
    return true;
  }

  /// Learns [word] with its marks as if it stood three times in an edition, with
  /// the words [before] and [after] in the same passage. Measured: more often
  /// makes hardly a difference, once helps less.
  void teach(String word, {String? before, String? after}) {
    _prefixes = null;
    _learntPrefixes = null;
    final form = _form(word);
    if (form.marked == 0) return;
    final count = form.count ??= (_readings[form.id] ??= {}).putIfAbsent(
      form.reading,
      () => _Count(_readingCount++),
    );
    final last = before == null ? _none : _form(before).id;
    final next = after == null ? _none : _form(after).id;
    for (var i = 0; i < 3; i++) {
      _words++;
      count.times++;
      _increase(_after, _pair(count.number, last));
      _increase(_before, _pair(count.number, next));
    }
  }

  static void _increase(Map<int, int> map, int key) => map[key] = (map[key] ?? 0) + 1;

  /// For Hebrew, made when it is first needed after something was learnt.
  _Prefixes? _prefixes;

  /// The same for Arabic.
  _LearntPrefixes? _learntPrefixes;

  /// A Hebrew word that was seen only without the letter for "and", "the" or
  /// the like before it, or only with one.
  MarkedWord? _restoreByPrefix(String original, List<_Letter> word, bool marked) {
    final scores = {
      for (final e in (_prefixes ??= _Prefixes(_ids, _readings)).readings(_keyOf(word)).entries)
        if (_agrees(word, e.key.split(','))) e.key: e.value,
    };
    if (scores.isEmpty) return null;
    final sorted = scores.entries.toList()
      ..sort((a, b) {
        final byScore = b.value.compareTo(a.value);
        return byScore != 0 ? byScore : a.key.compareTo(b.key);
      });
    final found = [
      for (final e in sorted) Reading(_write(word, e.key.split(','), grave: false), e.value),
    ];
    final text = found.first.text;
    return MarkedWord(
      original,
      text,
      marked && text == original ? Marking.kept : Marking.added,
      found,
    );
  }

  /// Whether [word] is a part of a Hebrew abbreviation, such as ב"ד or גמ׳. It is
  /// read as the words it stands for, and editions leave it without points.
  bool _abbreviated(String text, Match word) {
    if (_family != 'hebrew') return false;
    bool letter(int at) =>
        at >= 0 && at < text.length && text.codeUnitAt(at) >= 0x5D0 && text.codeUnitAt(at) <= 0x5EA;
    bool isIn(int at, String signs) => at >= 0 && at < text.length && signs.contains(text[at]);
    const two = '"\u05F4\u201D';
    final start = word.start, end = word.end;
    // The sign stands before the last letter. After it, a quotation may begin.
    if (isIn(end, two) && letter(end + 1)) {
      var last = end + 2;
      while (last < text.length && isMark(text.codeUnitAt(last))) {
        last++;
      }
      return !letter(last);
    }
    if (isIn(start - 1, two) &&
        start > 1 &&
        (letter(start - 2) || isMark(text.codeUnitAt(start - 2)))) {
      return _letters(word[0]!, _family).length == 1;
    }
    return isIn(end, '\u05F3') || isIn(end, "'\u2019") && !isIn(start - 1, "'\u2018\u2019");
  }

  static bool _noPause(String text, Match word, Match next) =>
      text.substring(word.end, next.start).trim().isEmpty;

  /// The letter that has the accent if the last syllable has one, or -1.
  /// An elided word has lost its last syllable.
  static int _lastTone(List<_Letter> word) => word.any((l) => _elision.contains(l.key))
      ? -1
      : word.lastIndexWhere((l) => _greekVowels.contains(l.key));

  /// A grave accent is an acute one that another word follows, so it is learnt
  /// as such.
  static String _reading(List<_Letter> word) => [
    for (final l in word)
      if (l.key.isNotEmpty)
        String.fromCharCodes(_ordered([for (final m in l.marks) m == _grave ? _acute : m])),
  ].join(',');

  /// The words of [text] with their marks, and what stands between them. The
  /// `original` parts joined are [text] itself.
  ///
  /// Words in [quoted], which [quotedIn] finds for the same text, take the
  /// marks of their edition, with [accents] also its Hebrew accents or signs of
  /// recitation. A word whose likeliest reading has a share below [sure] gets
  /// the one of [model], which has a reading for each word of [text] or none at
  /// all. With [surer] only if the model gives it a larger share. A Greek model
  /// need not know when an acute turns grave.
  ///
  /// With [rules], [model] has what rules say, which do not know how sure they
  /// are. Where they agree with the texts, the word is that of the texts. Else
  /// theirs gets [listedByRules] if the texts know it for this word, too, and
  /// [newByRules] if not, and the readings of the texts share the rest. If it is
  /// [Reading.agreed], the word gets at least the share that this has proved to have.
  /// One of a model that stands among them and has [overTexts] or more as
  /// [Reading.weakest] is taken even if the texts are sure. With [overrules] that
  /// is so for a [model] without rules, too; such a word keeps a share of
  /// [agreedAgainstTexts], so that it still counts as doubtful.
  List<MarkedWord> restore(
    String text, {
    List<Quoted> quoted = const [],
    bool accents = false,
    List<Reading> model = const [],
    double sure = 0.9,
    bool surer = false,
    bool rules = false,
    bool overrules = false,
  }) {
    final printed = <int, (Quoted, List<_Letter>)>{
      for (final q in quoted)
        for (final (i, word) in q._words.indexed)
          if (word != null) q.first + i: (q, word),
    };
    final out = <MarkedWord>[];
    final matches = wordPattern.allMatches(text).toList();
    final words = [for (final m in matches) _letters(m[0]!, _family)];
    if (model.isNotEmpty && model.length != words.length) {
      throw ArgumentError('${words.length} words, but ${model.length} readings of the model');
    }
    const unseen = -2;
    final ids = [for (final w in words) _ids[_keyOf(w)] ?? unseen];
    var at = 0;
    for (final (i, m) in matches.indexed) {
      if (m.start > at) out.add(_between(text.substring(at, m.start)));
      at = m.end;
      final next = i + 1 < words.length ? matches[i + 1] : null;
      final noPause = next != null && _noPause(text, m, next);
      if (_abbreviated(text, m)) {
        out.add(MarkedWord(m[0]!, m[0]!, Marking.kept, const []));
        continue;
      }
      if (printed[i] case (final from, final edition)) {
        final marks = _reading(edition).split(',');
        if (_agrees(words[i], marks)) {
          // The end of a quotation may stand before a pause here and not there.
          final last = i + 1 == from.first + from.count;
          final grave = last
              ? _turnsGrave(ids[i], next == null ? _none : ids[i + 1], noPause: noPause)
              : _lastTone(edition) >= 0 && edition[_lastTone(edition)].marks.contains(_grave);
          final written = _write(
            words[i],
            marks,
            grave: grave,
            others: accents
                ? [
                    for (final l in edition)
                      if (l.key.isNotEmpty) l.others,
                  ]
                : null,
          );
          out.add(MarkedWord(m[0]!, written, Marking.quoted, const [], quoted: from));
          continue;
        }
      }
      final word = _restore(
        m[0]!,
        words[i],
        ids[i],
        i == 0 ? _none : ids[i - 1],
        next == null ? _none : ids[i + 1],
        noPause: noPause,
      );
      final open = word.marking == Marking.unknown || word.marking == Marking.added;
      var chosen =
          open &&
              model.isNotEmpty &&
              (word.share < sure || (rules || overrules) && (model[i].weakest ?? 0) >= overTexts)
          ? model[i]
          : null;
      if (chosen != null && _family == 'greek') {
        // Models write each acute as such, also where it turns grave.
        final grave = _turnsGrave(ids[i], next == null ? _none : ids[i + 1], noPause: noPause);
        String printed(String read) =>
            _write(words[i], _reading(_letters(read, _family)).split(','), grave: grave);
        chosen = Reading(
          printed(chosen.text),
          chosen.share,
          others: [for (final o in chosen.others) printed(o)],
        );
      }
      // Without the sign for "no vowel", which editions leave out in places.
      String plain(String word) => compose(word).replaceAll('\u0652', '');
      if (model.isNotEmpty && model[i].agreed && word.marking == Marking.added) {
        final share = agreedShare(model[i].weakest ?? model[i].share);
        if (share > word.share && plain(model[i].text) == plain(word.text)) {
          final rest = (1 - share) / (1 - word.share);
          out.add(
            MarkedWord(m[0]!, word.text, Marking.added, [
              Reading(word.readings.first.text, share),
              for (final r in word.readings.skip(1)) Reading(r.text, r.share * rest),
            ]),
          );
          continue;
        }
      }
      var others = word.readings;
      if (rules && chosen != null) {
        final same = plain(chosen.text);
        if (same == plain(word.text)) {
          chosen = null;
        } else {
          final listed = others.any((r) => plain(r.text) == same);
          chosen = Reading(
            chosen.text,
            chosen.agreed
                ? agreedAgainstTexts
                : listed
                ? listedByRules
                : newByRules,
            letterScores: chosen.letterScores,
          );
          others = [for (final r in others) Reading(r.text, r.share * (1 - chosen.share))];
        }
      }
      if (!rules && chosen != null && word.share >= sure) {
        // It overrules texts that are sure, so the word stays doubtful.
        if (plain(chosen.text) == plain(word.text)) {
          chosen = null;
        } else {
          chosen = Reading(chosen.text, agreedAgainstTexts, letterScores: chosen.letterScores);
          others = [for (final r in others) Reading(r.text, r.share * (1 - agreedAgainstTexts))];
        }
      }
      if (chosen != null &&
          chosen.text != m[0] &&
          (!surer || chosen.share > word.share || word.share >= sure)) {
        final seen = {plain(chosen.text)};
        out.add(
          MarkedWord(m[0]!, chosen.text, Marking.modelled, [
            chosen,
            for (final r in others)
              if (seen.add(plain(r.text))) r,
            if (chosen.share < sure)
              for (final o in chosen.others)
                if (seen.add(plain(o))) Reading(o, 0),
          ]),
        );
      } else {
        out.add(word);
      }
    }
    if (at < text.length) out.add(_between(text.substring(at)));
    return out;
  }

  /// How often rules were right where they contradicted the likeliest reading of
  /// the texts, by whether the texts had theirs for the word. Measured on Rashi
  /// and the Jerusalem Talmud, see docs/DESIGN.md.
  static const listedByRules = 0.55, newByRules = 0.45;

  /// How often a reading was right that the texts, too, found likeliest, if not
  /// sure, by the share that the model gave its least certain letter; and how often
  /// one was that they did not. Measured on the same texts.
  static double agreedShare(double weakest) => weakest >= 0.95 ? 0.95 : 0.91;
  static const agreedAgainstTexts = 0.86;

  /// From which [Reading.weakest] on a model is right more often than texts that are
  /// sure. They may follow another tradition of writing than the text to be marked, as
  /// the Mishnah of the Kaufmann manuscript does.
  static const overTexts = 0.9;

  /// The share from which on a reading of what was learnt is right more often
  /// than rules that contradict it, for [texts] to be marked. The more of their
  /// words were never learnt, the less is known of how such texts are marked:
  /// it is 0.5 if all are known, and 0.9 if a tenth is not. Measured on Rashi, the
  /// Jerusalem Talmud, the Mishnah and modern Hebrew, after learning ten
  /// collections, see docs/DESIGN.md.
  double sureAgainstRules(Iterable<String> texts) {
    // Few words say little. They count as if they stood among 50 others.
    var words = 50, unknown = 5;
    for (final text in texts) {
      for (final word in restore(text)) {
        if (word.marking == null) continue;
        words++;
        if (word.marking == Marking.unknown) unknown++;
      }
      if (words > 5000) break;
    }
    return min(0.9, 0.5 + 4 * unknown / words);
  }

  MarkedWord _between(String text) => MarkedWord(text, text, null, const []);

  MarkedWord _restore(
    String original,
    List<_Letter> word,
    int id,
    int before,
    int after, {
    required bool noPause,
  }) {
    final marked = word.any((l) => l.marks.isNotEmpty);
    final readings = _readings[id];
    if (readings == null) {
      final inferred = switch (_family) {
        'hebrew' => _restoreByPrefix(original, word, marked),
        'arabic' => _derive(original, word, marked),
        _ => null,
      };
      return inferred ??
          MarkedWord(original, original, marked ? Marking.kept : Marking.unknown, const []);
    }
    int total(Iterable<int?> counts) => counts.fold(0, (sum, n) => sum + (n ?? 0));
    final all = total(readings.values.map((r) => r.times));
    final afterAll = total(readings.values.map((r) => _after[_pair(r.number, before)]));
    final beforeAll = total(readings.values.map((r) => _before[_pair(r.number, after)]));
    final scores = <String, double>{};
    for (final MapEntry(key: reading, value: count) in readings.entries) {
      if (!_agrees(word, reading.split(','))) continue;
      // The share of the reading, times how much likelier each neighbour makes
      // it, as if that neighbour had been seen once more with the usual share.
      final share = count.times / all;
      scores[reading] =
          ((_after[_pair(count.number, before)] ?? 0) + share) /
          (afterAll + 1) *
          ((_before[_pair(count.number, after)] ?? 0) + share) /
          (beforeAll + 1) /
          share;
    }
    if (scores.isEmpty) return MarkedWord(original, original, Marking.kept, const []);
    if (_family == 'arabic') _joinSukuns(scores);
    final sum = scores.values.reduce((a, b) => a + b) * (all + 0.5) / all;
    final sorted = scores.entries.toList()
      ..sort((a, b) {
        final byScore = b.value.compareTo(a.value);
        return byScore != 0 ? byScore : a.key.compareTo(b.key);
      });
    final grave = _turnsGrave(id, after, noPause: noPause);
    final found = [
      for (final e in sorted) Reading(_write(word, e.key.split(','), grave: grave), e.value / sum),
    ];
    final text = found.first.text;
    return MarkedWord(
      original,
      text,
      marked && text == original ? Marking.kept : Marking.added,
      found,
    );
  }

  /// A word that was seen only with other prefixes, or only without one.
  MarkedWord? _derive(String original, List<_Letter> word, bool marked) {
    final letters = _prefixLetters[_family];
    if (letters == null) return null;
    final scores = (_learntPrefixes ??= _LearntPrefixes(
      letters,
      _ids,
      _readings,
    )).readings(_keyOf(word))..removeWhere((reading, _) => !_agrees(word, reading.split(',')));
    if (scores.isEmpty) return null;
    if (_family == 'arabic') _joinSukuns(scores);
    final sorted = scores.entries.toList()
      ..sort((a, b) {
        final byScore = b.value.compareTo(a.value);
        return byScore != 0 ? byScore : a.key.compareTo(b.key);
      });
    final sum = scores.values.reduce((a, b) => a + b);
    final found = [
      for (final e in sorted.take(5))
        Reading(
          _write(word, e.key.split(','), grave: false),
          _trust * e.value / (sum < 1 ? 1 : sum),
        ),
    ];
    final text = found.first.text;
    return MarkedWord(
      original,
      text,
      marked && text == original ? Marking.kept : Marking.added,
      found,
    );
  }

  /// Such readings are right a little less often than the numbers say. This
  /// also keeps them out of the sure ones. Measured with tool/marks.dart.
  static const _trust = 0.8;

  /// Some Arabic editions leave out the sign for "no vowel" in places. That is
  /// no other reading: the one with the most signs stands for all of them.
  static void _joinSukuns(Map<String, double> scores) {
    final fullest = <String, String>{};
    for (final reading in scores.keys.toList()..sort((a, b) => b.length.compareTo(a.length))) {
      final first = fullest.putIfAbsent(reading.replaceAll('\u0652', ''), () => reading);
      if (first != reading) scores[first] = scores[first]! + scores.remove(reading)!;
    }
  }

  bool _turnsGrave(int word, int next, {required bool noPause}) =>
      noPause && !_staysAcute(_toneBefore[next]) && !_staysAcute(_toneIn[word]);

  static bool _staysAcute((int, int)? tones) => tones != null && tones.$2 > tones.$1;

  /// Whether [marks] has all that [word] has already.
  static bool _agrees(List<_Letter> word, List<String> marks) {
    var i = 0;
    for (final l in word) {
      if (l.key.isEmpty) continue;
      final there = marks[i++].runes;
      if (!l.marks.every((m) => there.contains(m == _grave ? _acute : m))) return false;
    }
    return true;
  }

  static String _write(
    List<_Letter> word,
    List<String> marks, {
    required bool grave,
    List<List<int>>? others,
  }) {
    final out = StringBuffer();
    final tone = grave ? _lastTone(word) : -1;
    var i = 0;
    for (final (at, l) in word.indexed) {
      final had = [for (final m in l.marks) m == _grave ? _acute : m];
      final added = [
        if (l.key.isNotEmpty)
          for (final m in marks[i].runes)
            if (!had.contains(m)) m == _acute && at == tone ? _grave : m,
        if (l.key.isNotEmpty && others != null && l.others.isEmpty) ...others[i],
      ];
      if (l.key.isNotEmpty) i++;
      out.write(added.isEmpty ? l.written : _add(l, added));
    }
    return out.toString();
  }

  /// The letter with all its marks in order.
  static String _add(_Letter l, List<int> added) => compose(
    String.fromCharCodes([
      for (final rune in decompose(l.written))
        if (!l.marks.contains(rune)) rune,
      ..._ordered([...l.marks, ...added]),
    ]),
  );

  static const _grave = 0x300, _acute = 0x301;
  static const _greekVowels = {'α', 'ε', 'η', 'ι', 'ο', 'υ', 'ω'};
  static const _elision = {'᾽', '’', 'ʼ', "'"};
}

/// A written form, marks included.
class _Form {
  _Form(
    this.id,
    this.reading, {
    required this.letters,
    required this.marked,
    required this.grave,
    required this.acute,
  });

  /// Number of the bare word.
  final int id;
  final String reading;

  /// Letters, those with marks, and the accents on the last syllable.
  final int letters, marked, grave, acute;
  _Count? count;
}

/// How often a reading was seen, and its number.
class _Count {
  _Count(this.number);

  final int number;
  int times = 0;
}
