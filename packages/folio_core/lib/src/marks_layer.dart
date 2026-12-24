import 'marks.dart';
import 'pack.dart';
import 'unicode.dart';
import 'words.dart';

/// Layers of a text whose marks were added: each word with its marks, where
/// that is not how it stands in the text, and where the marks come from. The
/// text itself stays as it is.
const markedLayer = 'marked', marksLayer = 'marks';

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
  });

  /// How likely the reading is that a program chose, from 0 to 1. Null if the
  /// marks are those of an [edition], or if the word was never seen.
  final double? share;

  /// The text that has the same words, and the place in it.
  final String? edition, ref;

  /// What else the word may be, the likeliest first.
  final List<(String, double)> others;

  /// Whether a model chose the reading. The [others] are then those of the texts.
  final bool byModel;

  bool get unknown => share == null && edition == null;
  bool get doubtful => share != null && share! < sureShare;

  /// What [pack] says of the word [token], or null if nothing was added to it.
  static AddedMarks? of(Pack pack, int token) {
    final value = pack.layer(marksLayer)?.value(token) ?? '';
    if (value.isEmpty) return null;
    if (value == '?') return const AddedMarks._();
    if (value.startsWith('=')) {
      final space = value.indexOf(' ');
      return AddedMarks._(edition: value.substring(1, space), ref: value.substring(space + 1));
    }
    final byModel = value.startsWith('*');
    final [share, ...rest] = (byModel ? value.substring(1) : value).split(' ');
    final likely = int.parse(share) / 100;
    final others = [
      for (final o in rest)
        if (o.lastIndexOf(':') case final at)
          (o.substring(0, at), int.parse(o.substring(at + 1)) / 100),
    ];
    if (!pack.hidesAddedEndings) {
      return AddedMarks._(share: likely, others: others, byModel: byModel);
    }
    // Without their endings, some readings are the same.
    final after = pack.layer('after')!, last = pack.end(pack.passageOf(token)) - 1;
    var to = token;
    while (to < last && after.value(to).isEmpty) {
      to++;
    }
    String word({required bool marks}) =>
        [for (var t = token; t <= to; t++) shownWord(pack, t, marks: marks)].join();
    final [first, ...left] = withoutEndings(
      [
        Reading(word(marks: true), likely),
        for (final (text, share) in others) Reading(text, share),
      ],
      word(marks: false),
      byModel: byModel,
    );
    return AddedMarks._(
      share: first.share,
      others: [for (final r in left) (r.text, r.share)],
      byModel: byModel,
    );
  }

  static String _percent(double share) => '${(share * 100).round()}';

  static String _written(MarkedWord word) => switch (word.marking) {
    Marking.unknown => '?',
    Marking.quoted => '=${word.quoted!.pack.info.id} ${word.quoted!.ref}',
    Marking.added || Marking.modelled => [
      '${word.marking == Marking.modelled ? '*' : ''}${_percent(word.share)}',
      for (final r in word.readings.skip(1).take(4))
        if (r.share >= 0.005) '${r.text}:${_percent(r.share)}',
    ].join(' '),
    _ => '',
  };
}

/// The word [token] as it is shown: with the marks that were added, if [marks].
String shownWord(Pack pack, int token, {bool marks = true}) {
  final marked = marks ? pack.layer(markedLayer)?.value(token) ?? '' : '';
  return marked.isEmpty ? pack.layer('text')!.value(token) : marked;
}

/// The words [from] up to [to] with what stands between them, as [shownWord]
/// gives them.
String markedText(Pack pack, int from, int to) => [
  for (var t = from; t < to; t++) '${shownWord(pack, t)}${pack.layer('after')!.value(t)}',
].join();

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
/// [surer] only where it is surer. See [Marker.restore].
({List<String> marked, List<String> marks}) markWords(
  Pack pack,
  Marker marker,
  List<Pack> editions, {
  void Function(Pack edition)? onQuoted,
  List<List<Reading>>? model,
  bool surer = false,
}) {
  final marked = List.filled(pack.tokenCount, ''), marks = List.filled(pack.tokenCount, '');
  final words = pack.layer('text')!, after = pack.layer('after')!;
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
      sure: sureShare,
      surer: surer,
    );
    for (final word in restored) {
      final letters = _letters(word.original);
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
      final word = words.value(t), whole = StringBuffer();
      for (final end = at + word.length; at < end && i < given.length; i++) {
        whole.write(shown[i]);
        if (marks[t].isEmpty) marks[t] = origins[i];
        at += given[i].length;
      }
      if ('$whole' != word) marked[t] = '$whole';
    }
  }
  return (marked: marked, marks: marks);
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
