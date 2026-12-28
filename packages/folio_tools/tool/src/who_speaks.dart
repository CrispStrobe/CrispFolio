import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';

import 'speakers.dart';

/// A person of a dialogue: how the translation names them before what they say, `Sok`,
/// and in full.
typedef Person = ({String sign, String name});

/// The persons of each dialogue by its number, as tool/schleiermacher_works.json has them.
Map<String, Map<String, Person>> personsIn(File works) => {
  for (final w in (jsonDecode(works.readAsStringSync()) as Map)['works'] as List)
    if ((w as Map)['persons'] case final Map<String, Object?> persons)
      w['tlg'] as String: {
        for (final MapEntry(:key, :value) in persons.entries)
          if (value case {'sign': final String sign, 'name': final String name})
            key: (sign: sign, name: name),
      },
};

/// A place in the translation where somebody may begin to speak. It is [clear] if the name is
/// there just as it is printed, and it [begins] a sentence unless a stain or a comma is before it.
typedef _Sign = ({int at, String read, int section, bool clear, bool begins});

/// Somebody begins to speak [at] a word. [turn] is which turn of the original that is, if any.
typedef _Turn = ({int at, String speaker, int? turn});

/// The [translation] of a dialogue with the layer [speakerLayer]: who says what.
///
/// A scan has the names misread or not at all, and then the answer would count as part of the
/// question. So the names are set beside those of the [original], which has them right: both tell
/// the same persons in the same order, in the same sections or nearly so. [persons] are by their names
/// there. Whatever is between two names that follow each other in the original, too, is by the first.
/// Where one is missing only the first sentence is, and what is in the middle of a long speech by
/// one person. The rest has no speaker, which counts as anybody's.
///
/// A name that was misread, but has its place, is put right. Its reading stays in [misreadLayer].
Pack whoSpeaks(Pack translation, Pack original, Map<String, Person> persons) {
  final turns = _turnsOf(original, persons), signs = _signsOf(translation, original, persons);
  final found = _together(signs, turns, {for (final p in persons.values) p.sign});
  return _written(translation, original, persons, found, {
    for (final s in signs)
      if (!s.clear) s.at,
  });
}

/// The turns of the original with the signs of the translation, and the section of each.
List<({String sign, int section})> _turnsOf(Pack original, Map<String, Person> persons) {
  final names = original.layer(speakerLayer)!, out = <({String sign, int section})>[];
  var last = '';
  for (var p = 0; p < original.passageCount; p++) {
    for (var t = original.start(p); t < original.end(p); t++) {
      final name = names.value(t);
      if (name == last || name.isEmpty) continue;
      final person = persons[name];
      if (person == null) throw FormatException('${original.info.id}: who is $name?');
      out.add((sign: person.sign, section: p));
      last = name;
    }
  }
  return out;
}

final _capital = RegExp(r'^\p{Lu}', unicode: true), _ends = RegExp(r'[.?!:;—–-]\s*$');

List<_Sign> _signsOf(Pack translation, Pack original, Map<String, Person> persons) {
  final signs = {for (final p in persons.values) p.sign};
  final sections = {for (var i = 0; i < original.passageCount; i++) original.refs[i]: i};
  final text = translation.layer('text')!, after = translation.layer('after')!;
  // `Also.` and `Freilich.` are no names, and stand elsewhere in small letters.
  final words = {
    for (var t = 0; t < translation.tokenCount; t++)
      if (!_capital.hasMatch(text.value(t))) text.value(t),
  };
  final out = <_Sign>[];
  var section = 0;
  for (var p = 0; p < translation.passageCount; p++) {
    section = sections[translation.refs[p]] ?? section;
    for (var t = translation.start(p); t < translation.end(p); t++) {
      // `lon.` is Ion.
      final read = signs.contains('Ion')
          ? text.value(t).replaceFirst(RegExp('^l(?=on\$)'), 'I')
          : text.value(t);
      if (read.length > 9 || !_capital.hasMatch(read)) continue;
      // The younger Socrates is `D. j. Sok.`, and no Socrates.
      if (signs.contains('D') &&
          read != 'D' &&
          [for (var b = 1; b < 3 && t >= b; b++) text.value(t - b)].contains('D')) {
        continue;
      }
      final clear = signs.contains(text.value(t)) && after.value(t).startsWith('.');
      final could =
          RegExp('^[.,:;]').hasMatch(after.value(t)) && !words.contains(read.toLowerCase());
      if (!clear && !could) continue;
      final begins = t == translation.start(p) || _ends.hasMatch(after.value(t - 1));
      out.add((at: t, read: read, section: section, clear: clear, begins: begins));
    }
  }
  return out;
}

/// The [signs] beside the [turns], so that as much as can be fits in the same order. A clear one that
/// fits none is a turn all the same: the original does not always say so where answers are quick.
List<_Turn> _together(
  List<_Sign> signs,
  List<({String sign, int section})> turns,
  Set<String> known,
) {
  const lost = .6, left = 1.0, far = 3;
  final n = turns.length;
  final best = [for (var i = 0; i <= signs.length; i++) List.filled(n + 1, 0.0)];
  // 1: the sign is left over, 2: the turn has none, 3: they are one.
  final way = [for (var i = 0; i <= signs.length; i++) List.filled(n + 1, i == 0 ? 2 : 1)];
  for (var j = 1; j <= n; j++) {
    best[0][j] = -lost * j;
  }
  for (final (k, s) in signs.indexed) {
    final i = k + 1, skipped = s.clear ? left : 0.0;
    final likeness = {
      for (final sign in known)
        sign: s.clear
            ? (s.read == sign ? 1.0 : 0.0)
            : .9 * (1 - misreadDistance(s.read.toLowerCase(), sign.toLowerCase()) / sign.length),
    };
    best[i][0] = best[k][0] - skipped;
    for (var j = 1; j <= n; j++) {
      var most = best[k][j] - skipped, by = 1;
      if (best[i][j - 1] - lost > most) (most, by) = (best[i][j - 1] - lost, 2);
      final turn = turns[j - 1], like = likeness[turn.sign]!;
      final off = (s.section - turn.section).abs();
      if (like >= (s.clear || s.begins ? .45 : .75) && off <= far) {
        final both = best[k][j - 1] + 3 * like - .5 * off - (s.clear ? 0 : .5);
        if (both > most) (most, by) = (both, 3);
      }
      best[i][j] = most;
      way[i][j] = by;
    }
  }
  final out = <_Turn>[];
  for (var i = signs.length, j = n; i > 0 || j > 0;) {
    switch (way[i][j]) {
      case 3:
        out.add((at: signs[--i].at, speaker: turns[--j].sign, turn: j));
      case 2 when j > 0:
        j--;
      default:
        final s = signs[--i];
        if (s.clear) out.add((at: s.at, speaker: s.read, turn: null));
    }
  }
  return out.reversed.toList();
}

Pack _written(
  Pack translation,
  Pack original,
  Map<String, Person> persons,
  List<_Turn> found,
  Set<int> unclear,
) {
  final names = {for (final p in persons.values) p.sign: p.name};
  final out = PackBuilder.from(translation), count = translation.tokenCount;
  final text = translation.layer('text')!, after = translation.layer('after')!;
  final speaker = List.filled(count, ''), words = [for (var t = 0; t < count; t++) text.value(t)];
  final read = translation.layer(misreadLayer);
  final was = [for (var t = 0; t < count; t++) read?.value(t) ?? ''];
  final stops = [for (var t = 0; t < count; t++) after.value(t)];
  void right(int t, String word) {
    if (words[t] != word && was[t].isEmpty) was[t] = words[t];
    words[t] = word;
    stops[t] = stops[t].replaceFirst(RegExp('^[,:;]'), '.');
  }

  final alone = _speaksAlone(translation, original, persons);
  for (final (i, turn) in found.indexed) {
    if (unclear.contains(turn.at)) right(turn.at, turn.speaker);
    var begin = turn.at + 1;
    if (turn.speaker == 'D') {
      final end = [
        for (var t = begin; t < begin + 2 && t < count; t++) t,
      ].where((t) => words[t].startsWith('So')).firstOrNull;
      if (end != null) {
        if (end == begin + 1) right(begin, 'j');
        begin = end + 1;
      }
    }
    final next = i + 1 < found.length ? found[i + 1] : null, to = next?.at ?? count;
    final whole =
        next == null ||
        next.speaker != turn.speaker &&
            (turn.turn == null || next.turn == null || next.turn == turn.turn! + 1);
    var sure = true;
    for (var t = turn.at; t < to; t++) {
      speaker[t] = names[sure ? turn.speaker : alone[t]] ?? '';
      if (!whole && t >= begin && RegExp('^[.?!:;]').hasMatch(after.value(t))) sure = false;
    }
  }
  out.layer('text', words);
  out.layer('after', stops);
  if (was.any((w) => w.isNotEmpty)) out.layer(misreadLayer, was);
  out.layer(speakerLayer, speaker);
  return Pack.open(out.build());
}

/// For each word of the translation who alone speaks in its section of the original, and in those
/// before and after it, since the sections of a translation begin a little sooner or later.
List<String> _speaksAlone(Pack translation, Pack original, Map<String, Person> persons) {
  final names = original.layer(speakerLayer)!, sections = <String, int>{};
  final who = <Set<String>>[];
  for (var p = 0; p < original.passageCount; p++) {
    sections[original.refs[p]] = p;
    who.add({for (var t = original.start(p); t < original.end(p); t++) names.value(t)});
  }
  final out = List.filled(translation.tokenCount, '');
  for (var p = 0; p < translation.passageCount; p++) {
    final at = sections[translation.refs[p]];
    if (at == null) continue;
    final near = {
      for (var s = at - 1; s <= at + 1; s++)
        if (s >= 0 && s < who.length) ...who[s],
    };
    final person = near.length == 1 ? persons[near.single] : null;
    if (person != null) out.fillRange(translation.start(p), translation.end(p), person.sign);
  }
  return out;
}
