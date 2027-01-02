import 'aligned.dart';
import 'links.dart';
import 'marks_layer.dart';
import 'morphology.dart';
import 'numbering.dart';
import 'pack.dart';
import 'transliterate.dart';

/// One column of an interlinear text: a word of the source, or a few that are
/// rendered together, with everything that stands below it.
class InterlinearUnit {
  InterlinearUnit._(this.from, this.to, this.words, this.again, this.sure);

  /// Tokens of the source; [to] is exclusive.
  final int from, to;

  /// Tokens of the translation that render it, in their order. Empty if the
  /// translation leaves it out.
  final List<int> words;

  /// Tokens of the translation that render it, too, but stand below an earlier
  /// column already. Empty where [words] is not.
  final List<int> again;

  /// False if a program linked them and was in doubt.
  final bool sure;

  /// The words of the source as printed, with punctuation.
  String text(Pack source) => source.text(from, to);

  /// What the source's own glosses say, part by part.
  String? gloss(Pack source) => _join(source, 'gloss', '-');

  String? lemma(Pack source) => _join(source, 'lemma', ' + ');

  /// Latin letters for the word, from the edition or by rule. With [marks], the
  /// rule sees the vowel signs or accents that were added. When [caseEndings]
  /// is false for Arabic, final case and mood vowels are left out.
  String? transliteration(Pack source, {bool marks = false, bool caseEndings = true}) {
    return _transliteration(source, from, to, marks: marks, caseEndings: caseEndings);
  }

  String? _join(Pack source, String name, String within) => _joined(source, from, to, name, within);

  /// The words of [translation], with `…` where others stand between them.
  /// [caseEndings] is as for [transliteration].
  String translationText(Pack translation, {bool caseEndings = true}) =>
      wordsAsText(translation, words, caseEndings: caseEndings);
}

/// [words] of [pack], with `…` where others stand between them.
String wordsAsText(Pack pack, List<int> words, {bool caseEndings = true}) {
  if (words.isEmpty) return '';
  if (words.length == 1) {
    return shownWord(pack, words.first, marks: false, caseEndings: caseEndings);
  }
  final out = StringBuffer(), after = pack.layer('after')!;
  for (final (i, w) in words.indexed) {
    if (i > 0) {
      final joined = words[i - 1] + 1 == w;
      out.write(joined ? (after.value(w - 1).isEmpty ? '' : ' ') : ' … ');
    }
    out.write(shownWord(pack, w, marks: false, caseEndings: caseEndings));
  }
  return out.toString();
}

/// What [name] says of tokens [from] to [to], with [within] between the parts
/// of a written word.
String? _joined(Pack source, int from, int to, String name, String within) {
  final layer = source.layer(name);
  if (layer == null) return null;
  if (to == from + 1) {
    final value = layer.value(from);
    return value.isEmpty ? null : value;
  }
  final after = source.layer('after')!;
  final out = StringBuffer();
  for (var t = from; t < to; t++) {
    final value = layer.value(t);
    if (value.isEmpty) continue;
    if (out.isNotEmpty) out.write(after.value(t - 1).isEmpty ? within : ' ');
    out.write(value);
  }
  return out.isEmpty ? null : out.toString();
}

final _trailingSigns = RegExp(r'[-:]+$');

String? _transliteration(
  Pack source,
  int from,
  int to, {
  required bool marks,
  required bool caseEndings,
}) {
  final given = _joined(source, from, to, 'translit', '');
  // An edition may write the signs between verses and words, too.
  if (given != null) return given.replaceFirst(_trailingSigns, '');
  if (to == from + 1) {
    return transliterate(
      shownWord(source, from, marks: marks, caseEndings: caseEndings),
      source.info.language,
      caseEndings: caseEndings,
    );
  }
  final after = source.layer('after')!;
  final out = StringBuffer();
  for (var t = from; t < to; t++) {
    out
      ..write(shownWord(source, t, marks: marks, caseEndings: caseEndings))
      ..write(after.value(t).isEmpty || t + 1 == to ? '' : ' ');
  }
  return transliterate(out.toString(), source.info.language, caseEndings: caseEndings);
}

/// Whether [text] is a translation whose words are linked to those of
/// [original], and not the other way round. Then its interlinear text is a
/// reverse one: in the order of the translation.
bool rendersWordsOf(Pack text, Pack original) => switch (linkLayerBetween(original, text)) {
  null => false,
  // Both have the numbers. The original is the one that explains its words.
  'strong' => original.hasLayer('lemma') && !text.hasLayer('lemma'),
  _ => true,
};

/// What can stand below a word of a translation about the original.
enum OriginalLine {
  transliteration('Transliteration'),
  lemma('Dictionary form'),
  grammar('Grammar'),
  strong('Strong’s number');

  const OriginalLine(this.title);

  final String title;
}

/// The words of [original] below those of a translation of it. Each has its
/// number in the verse, because they stand in the order of the translation.
class OriginalWords {
  OriginalWords(Pack translation, int passage, this.original) : _morph = original.layer('morph') {
    final after = original.layer('after')!;
    var number = 0;
    for (final p in alongside(translation, passage, original)) {
      final end = original.end(p);
      for (var t = original.start(p); t < end;) {
        final to = _writtenWordEnd(after, t, end);
        number++;
        for (; t < to; t++) {
          _numbers[t] = number;
        }
      }
    }
  }

  final Pack original;
  final Layer? _morph;

  /// For each token the number of its written word.
  final _numbers = <int, int>{};

  /// [tokens] that follow each other within a written word.
  Iterable<Stretch> _parts(List<int> tokens) sync* {
    for (var i = 0; i < tokens.length;) {
      final from = i++;
      while (i < tokens.length &&
          tokens[i] == tokens[i - 1] + 1 &&
          _numbers[tokens[i]] == _numbers[tokens[from]]) {
        i++;
      }
      yield (from: tokens[from], to: tokens[i - 1] + 1);
    }
  }

  /// The words that [unit] renders: `θεὸν⁵`. If they stand below an earlier
  /// word of the translation, only the number.
  String text(InterlinearUnit unit, {bool caseEndings = true}) => unit.words.isEmpty
      ? {for (final t in unit.again) _raised(_numbers[t])}.join(' ')
      : [
          for (final s in _parts(unit.words))
            [
              for (var t = s.from; t < s.to; t++)
                shownWord(original, t, marks: false, caseEndings: caseEndings),
              _raised(_numbers[s.from]),
            ].join(),
        ].join(' ');

  /// What the edition says of these words, or an empty text.
  String line(InterlinearUnit unit, OriginalLine line, {bool caseEndings = true}) => [
    for (final (:from, :to) in _parts(unit.words))
      switch (line) {
            OriginalLine.transliteration => _transliteration(
              original,
              from,
              to,
              marks: false,
              caseEndings: caseEndings,
            ),
            OriginalLine.lemma => _joined(original, from, to, 'lemma', ' + '),
            OriginalLine.grammar => [
              for (var t = from; t < to; t++)
                if (_code(t) case final c when c.isNotEmpty) shortMorphology(c),
            ].join('/'),
            OriginalLine.strong => _joined(original, from, to, 'strong', '/'),
          } ??
          '',
  ].where((s) => s.isNotEmpty).join(line == OriginalLine.transliteration ? ' ' : ' · ');

  String _code(int token) => _morph?.value(token) ?? '';

  /// The abbreviations that [OriginalLine.grammar] has for this verse, and what
  /// they mean.
  Map<String, String> get grammar => {
    for (final t in _numbers.keys)
      if (_code(t) case final c when c.isNotEmpty)
        shortMorphology(c): ?explainMorphology(c, original.info.language),
  };
}

const _superscripts = '⁰¹²³⁴⁵⁶⁷⁸⁹';

String _raised(int? number) {
  if (number == null) return '';
  if (number >= 0 && number < 10) return _superscripts[number];
  final digits = '$number';
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final d = digits.codeUnitAt(i) - 0x30;
    if (d >= 0 && d <= 9) out.write(_superscripts[d]);
  }
  return out.toString();
}

int _writtenWordEnd(Layer after, int start, int passageEnd) {
  var to = start + 1;
  while (to < passageEnd && after.value(to - 1).isEmpty) {
    to++;
  }
  return to;
}

/// Divides [passage] of [source] into columns. With a [translation] whose
/// words are linked to the source, words that are rendered together share one.
List<InterlinearUnit> interlinear(Pack source, int passage, [Pack? translation]) {
  final passageEnd = source.end(passage);
  final after = source.layer('after')!;
  if (translation == null) {
    final units = <InterlinearUnit>[];
    for (var t = source.start(passage); t < passageEnd;) {
      final to = _writtenWordEnd(after, t, passageEnd);
      units.add(InterlinearUnit._(t, to, const [], const [], true));
      t = to;
    }
    return units;
  }
  final byToken = <int, Set<int>>{};
  final doubtful = <int>{};
  for (final l in linksOf(source, passage, translation)) {
    byToken.putIfAbsent(l.source, () => {}).add(l.word);
    if (!l.sure) doubtful.add(l.word);
  }
  final units = <InterlinearUnit>[];
  final shown = <int>{};
  for (var t = source.start(passage); t < passageEnd;) {
    var to = _writtenWordEnd(after, t, passageEnd);
    final Set<int>? words;
    if (to == t + 1) {
      words = byToken[t];
    } else {
      Set<int>? merged;
      for (var i = t; i < to; i++) {
        final ws = byToken[i];
        if (ws != null) (merged ??= <int>{}).addAll(ws);
      }
      words = merged;
    }
    if (words == null || words.isEmpty) {
      units.add(InterlinearUnit._(t, to, const [], const [], true));
      t = to;
      continue;
    }
    while (to < passageEnd) {
      final next = _writtenWordEnd(after, to, passageEnd);
      final Set<int>? more;
      if (next == to + 1) {
        more = byToken[to];
      } else {
        Set<int>? merged;
        for (var i = to; i < next; i++) {
          final ws = byToken[i];
          if (ws != null) (merged ??= <int>{}).addAll(ws);
        }
        more = merged;
      }
      if (more == null || more.length != words.length || !more.containsAll(words)) break;
      to = next;
    }
    // A word that renders several words of the source stands below the first.
    if (words.length == 1) {
      final w = words.first;
      if (shown.add(w)) {
        units.add(InterlinearUnit._(t, to, [w], const [], !doubtful.contains(w)));
      } else {
        units.add(InterlinearUnit._(t, to, const [], [w], true));
      }
    } else {
      final mine = <int>[];
      var sure = true;
      for (final w in words) {
        if (shown.add(w)) {
          mine.add(w);
          if (doubtful.contains(w)) sure = false;
        }
      }
      if (mine.isNotEmpty) {
        if (mine.length > 1) mine.sort();
        units.add(InterlinearUnit._(t, to, mine, const [], sure));
      } else {
        final again = words.toList()..sort();
        units.add(InterlinearUnit._(t, to, const [], again, true));
      }
    }
    t = to;
  }
  return units;
}

/// Words of [translation] in the passages alongside [passage] that no word of
/// the source accounts for.
List<int> unlinkedWords(Pack source, int passage, Pack translation) {
  final linked = {for (final l in linksOf(source, passage, translation)) l.word};
  return [
    for (final s in partBeside(source, passage, translation))
      for (var t = s.from; t < s.to; t++)
        if (!linked.contains(t)) t,
  ];
}
