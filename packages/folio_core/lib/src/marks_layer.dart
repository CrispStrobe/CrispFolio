import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'marks.dart';
import 'pack.dart';
import 'unicode.dart';
import 'words.dart';

/// Layers of a text whose marks were added: each word with its marks, where
/// that is not how it stands in the text, and where the marks come from. The
/// text itself stays as it is.
const markedLayer = 'marked', marksLayer = 'marks';

const markScoreLayer = 'mark-score';

/// One score per newly marked letter cluster, including stacked signs together.
/// No score is assigned to unchanged source marks or a reader's correction.
List<(String, double)> addedLetterScores(Pack pack, int token, {bool caseEndings = true}) {
  final raw = pack.layer(markScoreLayer)?.value(token);
  if (raw == null || raw.isEmpty || !(AddedMarks.of(pack, token)?.byModel ?? false)) {
    return const [];
  }
  final original = _letters(pack.layer('text')!.value(token));
  final marked = _letters(shownWord(pack, token));
  final displayed = _letters(shownWord(pack, token, caseEndings: caseEndings));
  final values = raw.split(',').map(int.tryParse).toList();
  if (values.length != original.length ||
      marked.length != original.length ||
      displayed.length != marked.length) {
    return const [];
  }
  return [
    for (final (i, cluster) in displayed.indexed)
      if (cluster == marked[i] && cluster != original[i] && cluster.length > 1)
        if (values[i] case final n? when n >= 0 && n <= 1000) (cluster, n / 1000),
  ];
}

/// Below this share a reading is doubtful. On works like those learnt from,
/// more than 96 of 100 words above it were right.
const sureShare = 0.9;

/// Where the marks of a word come from.
class AddedMarks {
  const AddedMarks._({
    this.share,
    this.edition,
    this.ref,
    this.others = const [],
    this.byModel = false,
    this.chosen = false,
  });

  /// How likely the reading is that a program chose, from 0 to 1. Null if the
  /// marks are those of an [edition], or if the word was never seen.
  final double? share;

  /// The text that has the same words, and the place in it.
  final String? edition, ref;

  /// What else the word may be, the likeliest first. A share of 0 says that a
  /// model would read this next.
  final List<(String, double)> others;

  /// Whether a model chose the reading. Those of the [others] that have a share
  /// are then from the texts.
  final bool byModel;

  /// Whether a reader chose the reading among those that a program named.
  final bool chosen;

  bool get unknown => share == null && edition == null && !chosen;
  bool get doubtful => share != null && share! < sureShare;

  static final _parsed = Expando<List<AddedMarks?>>();

  static AddedMarks _parse(String value) {
    if (value == '?') return const AddedMarks._();
    if (value.startsWith('=')) {
      final space = value.indexOf(' ');
      return AddedMarks._(edition: value.substring(1, space), ref: value.substring(space + 1));
    }
    final byModel = value.startsWith('*'), chosen = value.startsWith('!');
    final [shareText, ...rawOthers] = (byModel || chosen ? value.substring(1) : value).split(' ');
    final share = chosen ? 1.0 : int.parse(shareText) / 100;
    final others = rawOthers.isEmpty
        ? const <(String, double)>[]
        : List<(String, double)>.unmodifiable([
            for (final o in rawOthers)
              if (o.lastIndexOf(':') case final at)
                (o.substring(0, at), int.parse(o.substring(at + 1)) / 100),
          ]);
    return AddedMarks._(
      byModel: byModel,
      share: chosen ? null : share,
      others: others,
      chosen: chosen,
    );
  }

  /// What [pack] says of the word [token], or null if nothing was added to it.
  ///
  /// When [caseEndings] is false on an Arabic text, readings that differ only
  /// in final case and mood vowels are merged so alternatives are not repeated
  /// and shares combine.
  static AddedMarks? of(Pack pack, int token, {bool caseEndings = true}) {
    final layer = pack.layer(marksLayer);
    if (layer == null) return null;
    final id = layer.id(token);
    final cache = _parsed[layer] ??= List<AddedMarks?>.filled(layer.terms.length, null);
    var parsed = cache[id];
    if (parsed == null) {
      final value = layer.terms[id];
      if (value.isEmpty) return null;
      parsed = cache[id] = _parse(value);
    }
    if (caseEndings ||
        parsed.others.isEmpty ||
        parsed.edition != null ||
        parsed.unknown ||
        !hasCaseEndings(pack.info.language)) {
      return parsed;
    }
    final primary = shownWord(pack, token, marks: true, caseEndings: true);
    final merged = readingsWithoutArabicCaseEndings(
      [
        Reading(primary, parsed.chosen ? 1.0 : parsed.share!),
        for (final (text, s) in parsed.others) Reading(text, s),
      ],
      byModel: parsed.byModel || parsed.chosen,
      keepPrimaryFirst: true,
    );
    return AddedMarks._(
      byModel: parsed.byModel,
      share: parsed.chosen ? null : merged.first.share,
      others: [for (final r in merged.skip(1)) (r.text, r.share)],
      chosen: parsed.chosen,
    );
  }

  static String _percent(double share) => '${(share * 100).round()}';

  static String _written(MarkedWord word) => switch (word.marking) {
    Marking.unknown => '?',
    Marking.quoted => '=${word.quoted!.pack.info.id} ${word.quoted!.ref}',
    Marking.added || Marking.modelled => [
      '${word.marking == Marking.modelled ? '*' : ''}${_percent(word.share)}',
      for (final r in otherReadings(word.readings)) '${r.text}:${_percent(r.share)}',
    ].join(' '),
    _ => '',
  };
}

/// Those of [readings] to name beside the first: four from texts that are not
/// quite unlikely, and all that only a model gives, which have a share of 0.
Iterable<Reading> otherReadings(List<Reading> readings) => readings
    .skip(1)
    .where((r) => r.share >= 0.005)
    .take(4)
    .followedBy(readings.skip(1).where((r) => r.share == 0));

/// Whether words of [language] end in vowels for case and mood. Persian, Urdu and
/// Ottoman do not: a final *i* there links a word to the next.
bool hasCaseEndings(String language) => const {'ar', 'ara'}.contains(language);

const _arabicCaseVowels = {0x64B, 0x64C, 0x64D, 0x64E, 0x64F, 0x650};
final _arabicWordRun = RegExp(r'[\p{Script=Arabic}\p{M}]+', unicode: true);

bool _isArabicLetter(int rune) =>
    rune != 0x640 && (rune >= 0x621 && rune <= 0x64A || rune >= 0x671 && rune <= 0x6D3);

/// Removes final Arabic case and mood vowels (*iʿrāb*: fatḥa, ḍamma, kasra,
/// and tanwīn) from each Arabic word of at least two letters in [text],
/// keeping shadda (`ّ`) and sukūn (`ْ`).
String withoutArabicCaseEndings(String text) {
  var hasVowel = false;
  for (var i = 0; i < text.length; i++) {
    final c = text.codeUnitAt(i);
    if (c >= 0x64B && c <= 0x650) {
      hasVowel = true;
      break;
    }
  }
  if (!hasVowel) return text;
  return text.replaceAllMapped(_arabicWordRun, (match) => _stripWordCaseEnding(match[0]!));
}

/// Strips Arabic case endings from [readings] and merges readings that become
/// identical, summing their shares (capped at 1.0).
///
/// When [byModel] is true, the first reading's share comes from a model while
/// the remaining readings come from reference texts (a separate distribution):
/// the remaining readings are merged among themselves and any that match the
/// chosen reading (ignoring sukūn) are omitted without summing across
/// distributions. When [keepPrimaryFirst] is true, the merged entry of
/// `readings.first` stays at index 0.
List<Reading> readingsWithoutArabicCaseEndings(
  List<Reading> readings, {
  bool byModel = false,
  bool keepPrimaryFirst = false,
}) {
  if (readings.isEmpty) return const [];
  String keyOf(String text, {bool dropSukun = false}) {
    final composed = compose(text);
    return dropSukun ? composed.replaceAll('\u0652', '') : composed;
  }

  if (byModel) {
    final chosenText = withoutArabicCaseEndings(readings.first.text);
    final chosenKey = keyOf(chosenText, dropSukun: true);
    final merged = <String, ({String text, double share})>{};
    for (final r in readings.skip(1)) {
      final stripped = withoutArabicCaseEndings(r.text);
      final k = keyOf(stripped, dropSukun: true);
      if (k == chosenKey) continue;
      final prev = merged[k];
      merged[k] = (
        text: prev?.text ?? stripped,
        share: ((prev?.share ?? 0) + r.share).clamp(0.0, 1.0),
      );
    }
    final others = [for (final e in merged.values) Reading(e.text, e.share)]
      ..sort((a, b) => b.share.compareTo(a.share));
    return [Reading(chosenText, readings.first.share), ...others];
  }

  final merged = <String, ({String text, double share})>{};
  String? primaryKey;
  for (final r in readings) {
    final stripped = withoutArabicCaseEndings(r.text);
    final k = keyOf(stripped);
    primaryKey ??= k;
    final prev = merged[k];
    merged[k] = (
      text: prev?.text ?? stripped,
      share: ((prev?.share ?? 0) + r.share).clamp(0.0, 1.0),
    );
  }
  if (keepPrimaryFirst && primaryKey != null) {
    final primary = merged.remove(primaryKey)!;
    final rest = [for (final e in merged.values) Reading(e.text, e.share)]
      ..sort((a, b) => b.share.compareTo(a.share));
    return [Reading(primary.text, primary.share), ...rest];
  }
  return [for (final e in merged.values) Reading(e.text, e.share)]
    ..sort((a, b) => b.share.compareTo(a.share));
}

/// "He" and "she", also behind a particle. Their last vowel belongs to the word.
/// The vowel of the first letter tells them from the noun *lahw*, "play".
final _heOrShe = RegExp(
  '^([وفلكأ]\u064E)?ه(\u064Fو|\u0650ي)\u064E\$|^[وف]\u064Eه\u0652[وي]\u064E\$',
);

String _stripWordCaseEnding(String word) {
  if (_heOrShe.hasMatch(word)) return word;
  final clusters = <(int, List<int>)>[];
  for (final rune in word.runes) {
    if (isMark(rune) && clusters.isNotEmpty) {
      clusters.last.$2.add(rune);
    } else {
      clusters.add((rune, <int>[]));
    }
  }
  final letters = [
    for (var i = 0; i < clusters.length; i++)
      if (_isArabicLetter(clusters[i].$1)) i,
  ];
  // Keep single-letter particles/prepositions (e.g. وَ, بِ, لِ) untouched.
  if (letters.length < 2) return word;
  final last = clusters[letters.last];
  final hadLastVowel = last.$2.any(_arabicCaseVowels.contains);
  last.$2.removeWhere(_arabicCaseVowels.contains);
  // Accusative tanwīn (`ً`) often stands on the letter before a final bare alif
  // or alif maqṣūra (e.g. كِتَابًا, هُدًى).
  if (!hadLastVowel && (last.$1 == 0x627 || last.$1 == 0x649) && last.$2.isEmpty) {
    clusters[letters[letters.length - 2]].$2.remove(0x64B);
  }
  final out = StringBuffer();
  for (final (base, marks) in clusters) {
    out.writeCharCode(base);
    for (final m in marks) {
      out.writeCharCode(m);
    }
  }
  return out.toString();
}

/// The word [token] as it is shown: with the marks that were added, if [marks].
/// When [caseEndings] is false on an Arabic text, final case and mood vowels
/// are left out.
String shownWord(Pack pack, int token, {bool marks = true, bool caseEndings = true}) {
  final marked = marks ? pack.layer(markedLayer)?.value(token) ?? '' : '';
  final word = marked.isEmpty ? pack.layer('text')!.value(token) : marked;
  if (!caseEndings && hasCaseEndings(pack.info.language)) {
    return withoutArabicCaseEndings(word);
  }
  return word;
}

/// The words [from] up to [to] with what stands between them, as [shownWord]
/// gives them.
String markedText(Pack pack, int from, int to, {bool marks = true, bool caseEndings = true}) {
  if (from >= to) return '';
  final text = pack.layer('text')!;
  final marked = marks ? pack.layer(markedLayer) : null;
  final after = pack.layer('after')!;
  final stripCaseEndings = !caseEndings && hasCaseEndings(pack.info.language);
  final out = StringBuffer();
  for (var t = from; t < to; t++) {
    final m = marked?.value(t) ?? '';
    final word = m.isEmpty ? text.value(t) : m;
    out
      ..write(stripCaseEndings ? withoutArabicCaseEndings(word) : word)
      ..write(after.value(t));
  }
  return out.toString();
}

/// Whether [pack] is written without the marks that its language can have, so
/// that adding them helps. A few words with marks do not count: they are there
/// to tell two words apart.
bool lacksMarks(Pack pack) => _lacking[pack] ??= _lacksMarks(pack);

final _lacking = Expando<bool>();

bool _lacksMarks(Pack pack) {
  final language = pack.info.language;
  if (!hasOptionalMarks(language)) return false;
  final text = pack.layer('text')!;
  final step = pack.tokenCount ~/ 2000 + 1;
  var words = 0, marked = 0;
  for (var t = 0; t < pack.tokenCount; t += step) {
    final word = text.value(t);
    if (withoutMarks(word, language) != word) {
      words++;
      marked++;
    } else if (word.length > 1 && wordPattern.hasMatch(word)) {
      words++;
    }
  }
  return words > 0 && marked < words * 0.3;
}

/// The values of [markedLayer] and [marksLayer] for a whole text. The marks
/// come from [editions] where they have the same words, and else from what
/// [marker] has learnt. [onQuoted] hears of each edition that gave some.
///
/// Words that are still doubtful get what a [model] reads in each passage, with
/// [surer] only where it is surer. [rules] do not say how sure they are. One that
/// [overrules] may read words that are not doubtful. See [Marker.restore].
({List<String> marked, List<String> marks}) markWords(
  Pack pack,
  Marker marker,
  List<Pack> editions, {
  void Function(Pack edition)? onQuoted,
  void Function(int token, String scores)? onScored,
  List<List<Reading>>? model,
  bool surer = false,
  bool rules = false,
  bool overrules = false,
}) {
  final marked = List.filled(pack.tokenCount, ''), marks = List.filled(pack.tokenCount, '');
  final words = pack.layer('text')!, after = pack.layer('after')!;
  // Passages from all parts of the text.
  final step = max(1, pack.tokenCount ~/ 5000);
  final sure = rules
      ? marker.sureAgainstRules([
          for (var p = 0; p < pack.passageCount; p += step) pack.text(pack.start(p), pack.end(p)),
        ])
      : sureShare;
  for (var p = 0; p < pack.passageCount; p++) {
    final text = StringBuffer(), starts = <int>[];
    for (var t = pack.start(p); t < pack.end(p); t++) {
      starts.add(text.length);
      text
        ..write(words.value(t))
        ..write(after.value(t));
    }
    if (starts.isEmpty) continue;
    final quoted = quotedIn(editions, '$text');
    for (final q in quoted) {
      onQuoted?.call(q.pack);
    }
    // Words and tokens differ: some editions write "and" as a token of its own.
    // The letters are the same in both, so they tell what belongs together.
    final given = <String>[], shown = <String>[], origins = <String>[];
    final restored = marker.restore(
      '$text',
      quoted: quoted,
      model: model?[p] ?? const [],
      sure: sure,
      surer: surer,
      rules: rules,
      overrules: overrules,
    );
    final scored = <int, String>{};
    for (final word in restored) {
      final letters = _letters(word.original);
      if (onScored != null &&
          hasCaseEndings(pack.info.language) &&
          word.marking == Marking.modelled) {
        final values = word.readings.first.letterScores;
        if (values.isNotEmpty &&
            values.length == letters.length &&
            values.every((v) => v >= 0 && v <= 1) &&
            sameArabicLetters(word.original, word.text)) {
          scored[given.length] = values.map((v) => (v * 1000).round()).join(',');
        }
      }
      given.addAll(letters);
      shown.addAll(_letters(word.text));
      origins.addAll(List.filled(letters.length, AddedMarks._written(word)));
      if (given.length != shown.length) throw StateError('Marks changed the letters');
    }
    var at = 0, i = 0;
    for (var t = pack.start(p); t < pack.end(p); t++) {
      while (at < starts[t - pack.start(p)]) {
        at += given[i++].length;
      }
      final evidence = scored[i];
      final word = words.value(t), whole = StringBuffer();
      for (final end = at + word.length; at < end && i < given.length; i++) {
        whole.write(shown[i]);
        if (marks[t].isEmpty) marks[t] = origins[i];
        at += given[i].length;
      }
      if ('$whole' != word) marked[t] = '$whole';
      if (evidence != null && evidence.split(',').length == _letters(word).length) {
        onScored?.call(t, evidence);
      }
    }
  }
  return (marked: marked, marks: marks);
}

/// The tokens of the word that [token] belongs to. The word can have several:
/// some texts have "and" as one of its own.
(int, int) _wholeWord(Pack pack, int token) {
  final after = pack.layer('after')!, origins = pack.layer(marksLayer);
  if (origins == null) return (token, token + 1);
  final value = origins.value(token), passage = pack.passageOf(token);
  bool joined(int t) => after.value(t).isEmpty && origins.value(t) == origins.value(t + 1);
  var from = token, to = token + 1;
  if (value.isEmpty) return (from, to);
  while (from > pack.start(passage) && joined(from - 1)) {
    from--;
  }
  while (to < pack.end(passage) && joined(to - 1)) {
    to++;
  }
  return (from, to);
}

String _shownIn(Pack pack, (int, int) tokens) =>
    [for (var t = tokens.$1; t < tokens.$2; t++) shownWord(pack, t)].join();

/// The first tokens of the words of [passage] to which marks were added.
Iterable<int> wordStarts(Pack pack, int passage) sync* {
  for (var t = pack.start(passage); t < pack.end(passage); t++) {
    if (pack.layer(marksLayer)!.value(t).isNotEmpty && _wholeWord(pack, t).$1 == t) yield t;
  }
}

/// The whole word that [token] belongs to, as it is shown.
String shownWholeWord(Pack pack, int token) => _shownIn(pack, _wholeWord(pack, token));

/// The next doubtful word after that of [token], from the start again after the
/// last one, and how many others there are in the same chapter or section.
({int? next, int near}) doubtsAfter(Pack pack, int token, {bool caseEndings = true}) {
  final (from, to) = _wholeWord(pack, token);
  final ref = pack.refs[pack.passageOf(token)];
  bool doubtful(int t) =>
      (AddedMarks.of(pack, t, caseEndings: caseEndings)?.doubtful ?? false) &&
      _wholeWord(pack, t).$1 == t;
  int? next;
  for (var t = to; t < pack.tokenCount && next == null; t++) {
    if (doubtful(t)) next = t;
  }
  for (var t = 0; t < from && next == null; t++) {
    if (doubtful(t)) next = t;
  }
  final dot = ref.lastIndexOf('.');
  final section = dot < 0
      ? [for (var p = 0; p < pack.passageCount; p++) p]
      : pack.find(ref.substring(0, dot));
  var near = 0;
  for (final p in section) {
    for (var t = pack.start(p); t < pack.end(p); t++) {
      if ((t < from || t >= to) && doubtful(t)) near++;
    }
  }
  return (next: next, near: near);
}

/// Teaches [marker] the readings that a reader chose in [pack], with the words
/// around them. Returns how many.
int teachChosen(Marker marker, Pack pack) {
  final origins = pack.layer(marksLayer);
  if (origins == null) return 0;
  final words = pack.layer('text')!, after = pack.layer('after')!;
  var taught = 0;
  for (var p = 0; p < pack.passageCount; p++) {
    final chosen = [
      for (var t = pack.start(p); t < pack.end(p); t++)
        if (origins.value(t).startsWith('!') && _wholeWord(pack, t).$1 == t) t,
    ];
    if (chosen.isEmpty) continue;
    final text = StringBuffer(), places = <int, int>{};
    for (var t = pack.start(p); t < pack.end(p); t++) {
      places[text.length] = t;
      text.write('${words.value(t)}${after.value(t)}');
    }
    final found = wordPattern.allMatches('$text').toList();
    for (final (i, m) in found.indexed) {
      if (!chosen.contains(places[m.start])) continue;
      final word = shownWholeWord(pack, places[m.start]!);
      if (withoutMarks(word, marker.language) != withoutMarks(m[0]!, marker.language)) continue;
      marker.teach(
        word,
        before: i == 0 ? null : found[i - 1][0],
        after: i + 1 == found.length ? null : found[i + 1][0],
      );
      taught++;
    }
  }
  return taught;
}

/// Where else the word of [token] is shown as it was here before a reader chose
/// another reading, with that reading among the others: where a program is not
/// sure, and where a reader chose it. Empty if nobody chose here.
({List<int> doubtful, List<int> chosen}) placesLikeChosen(Pack pack, int token) {
  final found = (doubtful: <int>[], chosen: <int>[]);
  final here = AddedMarks.of(pack, token);
  if (here == null || !here.chosen || here.others.isEmpty) return found;
  final words = pack.layer('text')!, word = words.value(token), own = _wholeWord(pack, token);
  final chosen = _shownIn(pack, own), before = here.others.first.$1;
  for (var t = 0; t < pack.tokenCount; t++) {
    if (words.value(t) != word || t >= own.$1 && t < own.$2) continue;
    final there = AddedMarks.of(pack, t);
    if (there == null || !there.others.any((o) => o.$1 == chosen)) continue;
    if (shownWholeWord(pack, t) != before) continue;
    if (there.chosen) {
      found.chosen.add(t);
    } else if (there.doubtful) {
      found.doubtful.add(t);
    }
  }
  return found;
}

/// [pack] with [reading] for the word that each of [tokens] belongs to. It is one
/// of the [AddedMarks.others] there, with or without its case ending. What was
/// shown before becomes the first of these.
Uint8List withReading(Pack pack, List<int> tokens, String reading) {
  final endings = hasCaseEndings(pack.info.language);
  String named(int token) {
    if (_canChooseArabicReading(pack, token, reading)) return reading;
    final others = [...?AddedMarks.of(pack, token)?.others.map((o) => o.$1)];
    return others.where((o) => o == reading).firstOrNull ??
        others.where((o) => endings && withoutArabicCaseEndings(o) == reading).firstOrNull ??
        (throw ArgumentError('${pack.layer('text')!.value(token)} has no reading $reading'));
  }

  return _withReadings(pack, [for (final token in tokens) (token, named(token))]);
}

/// A reading that a reader chose for the word with the letters [word] in the
/// passage [ref], the [nth] one there with these letters, from 0.
typedef ChosenReading = ({String ref, String word, int nth, String reading});

/// The words of [passage] to which marks were added, with their letters and
/// which one with these letters each is.
Iterable<(int token, String word, int nth)> _numbered(Pack pack, int passage) sync* {
  final words = pack.layer('text')!, seen = <String, int>{};
  // In an analyzed edition any occurrence can be chosen, including one
  // with no earlier marks. Count all occurrences consistently on restore.
  final candidates = pack.layer('camelCandidates');
  final starts = candidates == null
      ? wordStarts(pack, passage)
      : Iterable<int>.generate(
          pack.end(passage) - pack.start(passage),
          (i) => pack.start(passage) + i,
        );
  for (final t in starts) {
    final (from, to) = _wholeWord(pack, t);
    if (from != t) continue;
    final word = [for (var i = from; i < to; i++) words.value(i)].join();
    yield (t, word, seen.update(word, (n) => n + 1, ifAbsent: () => 0));
  }
}

/// What a reader chose in [pack], to be kept apart from it.
List<ChosenReading> chosenReadings(Pack pack) {
  final origins = pack.layer(marksLayer);
  if (origins == null) return const [];
  bool chosen(int t) => origins.value(t).startsWith('!');
  return [
    for (var p = 0; p < pack.passageCount; p++)
      if ([for (var t = pack.start(p); t < pack.end(p); t++) t].any(chosen))
        for (final (t, word, nth) in _numbered(pack, p))
          if (chosen(t))
            (ref: pack.refs[p], word: word, nth: nth, reading: shownWholeWord(pack, t)),
  ];
}

/// [pack], to which marks were added anew, with what a reader chose before.
/// Null if that is there already, or none of these words.
Uint8List? withChosenReadings(Pack pack, List<ChosenReading> chosen) {
  if (pack.layer(marksLayer) == null && pack.layer('camelCandidates') == null) return null;
  final byRef = <String, List<ChosenReading>>{};
  for (final c in chosen) {
    (byRef[c.ref] ??= []).add(c);
  }
  final changes = [
    for (final MapEntry(key: ref, value: list) in byRef.entries)
      for (final p in pack.find(ref).take(1))
        if (pack.refs[p] == ref)
          for (final (t, word, nth) in _numbered(pack, p))
            for (final c in list)
              if (c.word == word && c.nth == nth && !(AddedMarks.of(pack, t)?.chosen ?? false))
                (t, c.reading),
  ];
  return changes.isEmpty ? null : _withReadings(pack, changes);
}

Uint8List _withReadings(Pack pack, List<(int, String)> changes) {
  final words = pack.layer('text')!, origins = pack.layer(marksLayer);
  final shown = pack.layer(markedLayer);
  final marked = [for (var t = 0; t < pack.tokenCount; t++) shown?.value(t) ?? ''];
  final marks = [for (var t = 0; t < pack.tokenCount; t++) origins?.value(t) ?? ''];
  for (final (token, reading) in changes) {
    final before = AddedMarks.of(pack, token) ?? const AddedMarks._(), letters = _letters(reading);
    final (from, to) = _wholeWord(pack, token);
    final own = [for (var t = from; t < to; t++) ..._letters(words.value(t))];
    final arabic = hasCaseEndings(pack.info.language);
    String bare(List<String> letters) =>
        String.fromCharCodes(letters.map((l) => (arabic ? _composeSeats(l) : l).runes.first));
    if (bare(own) != bare(letters)) throw StateError('Marks changed the letters');
    // A model's share does not compare with those of the texts.
    final share = before.byModel ? 0.0 : before.share ?? 0.0;
    final named = [
      for (final (text, share) in [
        if (!before.unknown) (_shownIn(pack, (from, to)), share),
        ...before.others,
      ])
        if (arabic ? !sameArabicReading(text, reading) : text != reading)
          '$text:${AddedMarks._percent(share)}',
    ].join(' ');
    var at = 0;
    for (var t = from; t < to; t++) {
      final next = at + _letters(words.value(t)).length, word = letters.sublist(at, next).join();
      marked[t] = word == words.value(t) ? '' : word;
      marks[t] = '!0 $named'.trim();
      at = next;
    }
  }
  return (PackBuilder.from(pack)
        ..layer(markedLayer, marked)
        ..layer(marksLayer, marks))
      .build();
}

/// The letters of [text], each with its marks.
List<String> _letters(String text) {
  final out = <String>[];
  for (final rune in text.runes) {
    final c = String.fromCharCode(rune);
    isMark(rune) && out.isNotEmpty ? out.last += c : out.add(c);
  }
  return out;
}

/// A proposed vocalization may only change marks on this exact source token.
bool _canChooseArabicReading(Pack pack, int token, String reading) {
  final raw = pack.layer('camelCandidates')?.value(token);
  if (raw == null || raw.isEmpty || reading.isEmpty || reading.contains(RegExp(r'[\s:]'))) {
    return false;
  }
  final source = pack.layer('text')!.value(token);
  if (!sameArabicLetters(source, reading) || _wholeWord(pack, token) != (token, token + 1)) {
    return false;
  }
  try {
    final values = jsonDecode(raw);
    return values is List && values.any((v) => v is Map && sameArabicReading(v['diac'], reading));
  } on FormatException {
    return false;
  }
}

/// Exact reading identity across Unicode encodings. Missing annotations
/// never match. Vowels, shadda, hamza and case endings remain significant.
bool sameArabicReading(Object? form, String? chosen) =>
    form is String &&
    chosen != null &&
    chosen.isNotEmpty &&
    (form == chosen || compose(form) == compose(chosen));

// Compose decomposed hamza and madda before stripping optional marks.
// Ordinary Arabic tokens need no normalization for letter comparison.
final _seatMarks = RegExp(r'[\u0653-\u0655]');
String _composeSeats(String word) => _seatMarks.hasMatch(word) ? compose(word) : word;

/// Whether a vocalization keeps every source letter, including hamza.
bool sameArabicLetters(String source, String reading) {
  String letters(String word) => String.fromCharCodes(word.runes.where((r) => !isMark(r)));
  return reading.isNotEmpty &&
      !reading.contains(RegExp(r'[\s:]')) &&
      letters(_composeSeats(source)) == letters(_composeSeats(reading));
}

/// Suggestions may fill gaps but must respect marks already in the edition.
/// Compare each letter separately so shadda and vowel order is immaterial.
bool compatibleArabicReading(String source, String reading) {
  if (!sameArabicLetters(source, reading)) return false;
  if (!source.runes.any(isMark)) return true;
  final original = _letters(_composeSeats(source)), proposal = _letters(_composeSeats(reading));
  if (original.length != proposal.length) return false;
  for (var i = 0; i < original.length; i++) {
    for (final mark in original[i].runes.where(isMark)) {
      if (!proposal[i].runes.contains(mark)) return false;
    }
  }
  return true;
}
