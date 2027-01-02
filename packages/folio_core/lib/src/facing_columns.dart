import 'dart:math' as math;
import 'dart:typed_data';

import 'editorial_alignment.dart';
import 'match_texts.dart';
import 'pack.dart';
import 'standoff_alignment.dart';
import 'word_pairs.dart';
import 'work_identity.dart' show basePackId;

/// The ids that the volume of the Patrologia Graeca with [id] can have in another language or reading: `pg.124` for
/// `migne-graeca.124`. For a single work, `pg46.vita-macrinae`, that is the volume that holds its Latin,
/// `migne-graeca.46.la`. None for other texts.
Set<String> sameVolume(String id) {
  if (_workId.firstMatch(id) case final m?) {
    return {'migne-graeca.${m[1]}${m[2] == null ? '' : '.${m[2]}'}.la'};
  }
  final volume = _volumeId.firstMatch(id)?[1];
  return volume == null
      ? const {}
      : ({
          for (final kind in const ['pg.', 'migne-graeca.']) '$kind$volume',
          for (final language in const ['grc', 'la']) 'migne-graeca.$volume.$language',
        }..remove(id));
}

final _volumeId = RegExp(r'^(?:pg|migne-graeca)\.(\d+(?:\.\d+)?)(?:\.(?:grc|la))?$');

/// A work by itself: `pg87-2.in-isaiam`.
final _workId = RegExp(r'^pg(\d+)(?:-(\d))?\.[a-z]');

/// Whether the two texts can stand side by side as they are.
bool standTogether(Pack a, Pack b) =>
    StandoffAlignment.of(a, b) != null ||
    registeredEditorialAlignment(a, b) != null ||
    FacingColumns.of(a, b) != null ||
    dividedAlike(a, b);

/// How the Greek columns of a volume of the Patrologia Graeca run beside the Latin ones that translate them, if
/// two texts have them apart. Migne printed both on each page, line by line at the same height, so that `124.501B`
/// stands beside `124.502B`; in most volumes of Chrysostom he printed them on pages of their own that face each other
/// and have the same numbers, so that `53.103` stands beside `53.103`.
class FacingColumns {
  FacingColumns._(this._stretches, this._here, this._there, this._linker)
    : _fine = List.filled(_stretches.length, null),
      _linked = List.filled(_stretches.length, null);

  /// Those of [pack] and [other], or null if these are not two languages of the same volume.
  static FacingColumns? of(Pack pack, Pack other) {
    final known = _known[pack] ??= Expando();
    return (known[other] ??= (_find(pack, other),)).$1;
  }

  static final _known = Expando<Expando<(FacingColumns?,)>>();

  static FacingColumns? _find(Pack pack, Pack other) {
    if (pack.info.language == other.info.language) return null;
    final a = _parts(pack), b = a.isEmpty ? a : _parts(other);
    if (b.isEmpty) return null;
    final out = <_Stretch>[];
    // The two columns of a page are 501 and 502, never 502 and 503.
    int across(int column) => column.isOdd ? column + 1 : column - 1;
    int words(Map<String, (int, int)>? parts) =>
        parts?.values.fold(0, (sum, p) => sum! + p.$2 - p.$1) ?? 0;
    final mine = {for (final e in a.entries) e.key: words(e.value)},
        theirs = {for (final e in b.entries) e.key: words(e.value)};
    // In most volumes of Chrysostom whole pages face each other, both with the columns 501 and 502. Then as many
    // words stand in 501 as in 502, in both languages. Else there are a few at most, from notes or headings.
    int facing(String volume, int column) {
      var same = 0, beside = 0;
      for (var n = column - 6; n <= column + 6; n++) {
        final here = mine[(volume, n)] ?? 0;
        same += math.min(here, theirs[(volume, n)] ?? 0);
        beside += math.min(here, theirs[(volume, across(n))] ?? 0);
      }
      return same * 2 > beside ? column : across(column);
    }

    final faced = <(String, int)>{};
    for (final MapEntry(key: (volume, column), value: here) in a.entries) {
      final place = (volume, facing(volume, column)), there = b[place];
      if (there == null) continue;
      faced.add(place);
      final letters = [
        for (final l in here.keys)
          if (there.containsKey(l)) l,
      ]..sort();
      for (final (i, l) in letters.indexed) {
        // Where one of the two lacks a letter, the part before it goes on.
        final next = i + 1 < letters.length ? letters[i + 1] : null;
        (int, int) span(Map<String, (int, int)> parts) => (
          parts[l]!.$1,
          next != null && parts[next]!.$1 > parts[l]!.$1
              ? parts[next]!.$1
              : parts.entries
                    .where((e) => e.key.compareTo(l) >= 0)
                    .map((e) => e.value.$2)
                    .reduce((x, y) => x > y ? x : y),
        );
        final s = span(here), t = span(there);
        if (s.$2 > s.$1 && t.$2 > t.$1) {
          out.add((from: s.$1, to: s.$2, otherFrom: t.$1, otherTo: t.$2));
        }
      }
    }
    // A short work may be all there with fewer.
    if (out.length < 8 && out.length * 2 < a.length) return null;
    out.sort((x, y) => x.from - y.from);
    final here = _LikeWords(pack), there = _LikeWords(other), pairs = WordPairs.greekLatin;
    final first = pack.info.language == 'grc';
    if (pairs == null ||
        !(first && other.info.language == 'la' ||
            pack.info.language == 'la' && other.info.language == 'grc')) {
      return FacingColumns._(out, here, there, null);
    }
    // A few more, as the numbers of one of them can be wrong.
    for (final (volume, column) in faced.toList()) {
      for (var n = column - 4; n <= column + 4; n += 2) {
        if (b.containsKey((volume, n))) faced.add((volume, n));
      }
    }
    final linker = _Linker(pairs, here, there, first: first);
    final all = faced.toList()..sort((x, y) => x.$1 != y.$1 ? x.$1.compareTo(y.$1) : x.$2 - y.$2);
    final followed = linker.follow(out, [
      for (final place in all) ...b[place]!.values.toList()..sort((x, y) => x.$1 - y.$1),
    ]);
    return FacingColumns._(followed, here, there, linker);
  }

  /// So many words from its place, by the length of the lines, a translation is looked for.
  static const _reach = 70;

  /// Stretch [i], divided further at words that look alike in both languages, such as names, or `ἀπόστολος` and
  /// `apostolus`, if they stand once in each and not far from where they are expected.
  List<_Stretch> _divided(int i) {
    final s = _stretches[i], much = (s.otherTo - s.otherFrom) / (s.to - s.from);
    final there = _there.once(s.otherFrom, s.otherTo);
    final pairs = [
      for (final MapEntry(key: word, value: t) in _here.once(s.from, s.to).entries)
        if (there[word] case final u?)
          if ((s.otherFrom + (t - s.from) * much - u).abs() <= _reach) (t, u),
    ]..sort((x, y) => x.$1 - y.$1);
    // The longest row of them that has the same order in both.
    final longest = List.filled(pairs.length, 1), before = List.filled(pairs.length, -1);
    var last = -1;
    for (var i = 0; i < pairs.length; i++) {
      for (var j = 0; j < i; j++) {
        if (pairs[j].$2 < pairs[i].$2 && longest[j] >= longest[i]) {
          longest[i] = longest[j] + 1;
          before[i] = j;
        }
      }
      if (last < 0 || longest[i] > longest[last]) last = i;
    }
    final cuts = [(s.to, s.otherTo)];
    for (var i = last; i >= 0; i = before[i]) {
      if (pairs[i].$1 > s.from && pairs[i].$2 > s.otherFrom) cuts.add(pairs[i]);
    }
    cuts.add((s.from, s.otherFrom));
    return [
      for (var i = cuts.length - 1; i > 0; i--)
        (from: cuts[i].$1, to: cuts[i - 1].$1, otherFrom: cuts[i].$2, otherTo: cuts[i - 1].$2),
    ];
  }

  /// The parts of the columns: where the words of each letter begin and end.
  static Map<(String, int), Map<String, (int, int)>> _parts(Pack pack) {
    final out = <(String, int), Map<String, (int, int)>>{};
    // The passages of single works are numbered by the columns: `585.2` is the second in column 585.
    if (_workId.firstMatch(basePackId(pack.info.id))?[1] case final volume?) {
      for (var i = 0; i < pack.passageCount; i++) {
        final column = int.tryParse(pack.refs[i].split('.').first);
        if (column == null || column == 0) continue;
        out.update(
          (volume, column),
          (parts) => {'A': (parts['A']!.$1, pack.end(i))},
          ifAbsent: () => {'A': (pack.start(i), pack.end(i))},
        );
      }
      return out;
    }
    final marks = [
      for (final (i, a) in pack.annotations.indexed)
        if (a.type == 'milestone' && a.data['unit'] == 'PG' && a.data['n'] != null) (i, a),
    ]..sort((x, y) => x.$2.start != y.$2.start ? x.$2.start - y.$2.start : x.$1 - y.$1);
    for (final (i, (_, a)) in marks.indexed) {
      final m = _place.firstMatch(a.data['n']!);
      if (m == null) continue;
      final end = i + 1 < marks.length ? marks[i + 1].$2.start : pack.tokenCount;
      // A page of Greek can end with notes in Latin. Then its columns are there twice, and those of the page that
      // faces it are the longer ones.
      (out[(m[1]!, int.parse(m[2]!))] ??= {}).update(
        m[3] ?? 'A',
        (had) => end - a.start > had.$2 - had.$1 ? (a.start, end) : had,
        ifAbsent: () => (a.start, end),
      );
    }
    return out;
  }

  static final _place = RegExp(r'^([\d.]+)\.(\d+)([A-D])?$');

  final List<_Stretch> _stretches;
  final List<List<_Stretch>?> _fine;
  final List<_Linked?> _linked;
  final _LikeWords _here, _there;
  final _Linker? _linker;

  /// Whether the words themselves are linked, too.
  bool get linksWords => _linker != null;

  /// The words from [from] up to [to] of which it is known which one renders them, or which they render.
  Iterable<({int here, int there, double sure})> links(int from, int to) sync* {
    if (_linker == null) return;
    for (var i = _at(from); i < _stretches.length && _stretches[i].from < to; i++) {
      for (final l in _words(i).links) {
        if (l.here >= from && l.here < to) yield l;
      }
    }
  }

  /// The first stretch that ends after [token].
  int _at(int token) {
    var low = 0, high = _stretches.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      _stretches[mid].to <= token ? low = mid + 1 : high = mid;
    }
    return low;
  }

  /// Whether the next stretch begins where stretch [i] ends, in both texts.
  bool _follows(int i) =>
      i + 1 < _stretches.length &&
      _stretches[i + 1].from == _stretches[i].to &&
      _stretches[i + 1].otherFrom == _stretches[i].otherTo;

  /// The linked words of stretch [i], and the places that they show.
  _Linked _words(int i) => _linked[i] ??= () {
    final s = _stretches[i];
    // What goes before and after helps at the edges.
    final near = [
      if (i > 0 && _follows(i - 1)) ..._divided(i - 1),
      ..._divided(i),
      if (_follows(i)) ..._divided(i + 1),
    ];
    return _linker!.link(s, near);
  }();

  /// Stretch [i], divided at the places that the linked words show.
  List<_Stretch> _refined(int i) => _fine[i] ??= () {
    if (_linker == null) return _divided(i);
    final s = _stretches[i], places = _words(i).places;
    int start(int k) => _words(k).places[0] ?? _stretches[k].otherFrom;
    // The next stretch begins where this one ends, also in the other text.
    final from = i > 0 && _follows(i - 1) ? start(i) : s.otherFrom;
    final to = math.max(from + 1, _follows(i) ? start(i + 1) : s.otherTo);
    final out = <_Stretch>[];
    var t = s.from, u = from;
    for (final MapEntry(key: at, value: place) in places.entries) {
      if (at == 0 || place == null || place <= u || place >= to) continue;
      out.add((from: t, to: s.from + at, otherFrom: u, otherTo: place));
      t = s.from + at;
      u = place;
    }
    return out..add((from: t, to: s.to, otherFrom: u, otherTo: to));
  }();

  /// What stands beside the words [from] up to [to]: a stretch of the other text for each column, none if nothing
  /// does.
  List<({int from, int to})> beside(int from, int to) {
    final out = <({int from, int to})>[];
    for (var i = _at(from); i < _stretches.length && _stretches[i].from < to; i++) {
      for (final s in _refined(i)) {
        if (s.to <= from || s.from >= to) continue;
        final much = (s.otherTo - s.otherFrom) / (s.to - s.from);
        int at(int t) => s.otherFrom + ((t.clamp(s.from, s.to) - s.from) * much).round();
        final a = at(from), b = at(to);
        if (b <= a) continue;
        if (out.isNotEmpty && out.last.to == a) {
          out.last = (from: out.last.from, to: b);
        } else {
          out.add((from: a, to: b));
        }
      }
    }
    return out;
  }
}

/// The words of a text as they look in any language, see [likeKey].
class _LikeWords {
  _LikeWords(this._pack) : _text = _pack.layer('text')!;

  final Pack _pack;
  final Layer _text;
  final _known = <int, String?>{};

  String? key(int token) =>
      _known.putIfAbsent(_text.id(token), () => likeKey(_text.value(token), _pack.info.language));

  /// Where the words stand that occur once from [from] up to [to].
  Map<String, int> once(int from, int to) {
    final out = <String, int>{}, twice = <String>{};
    for (var t = from; t < to; t++) {
      final word = key(t);
      if (word == null) continue;
      if (out.containsKey(word)) twice.add(word);
      out[word] = t;
    }
    return out..removeWhere((word, _) => twice.contains(word));
  }
}

/// The words of a stretch that are linked, and where some of its words stand in the other text, by their distance
/// from its beginning.
typedef _Linked = ({List<({int here, int there, double sure})> links, Map<int, int?> places});

/// Links the words of two columns by what [WordPairs] knows. Each word is explained by those near its place in the
/// other text; two words are linked if each explains the other best. The links then correct the places, and it
/// starts over.
class _Linker {
  _Linker(this._pairs, this._here, this._there, {required this._first});

  final WordPairs _pairs;
  final _LikeWords _here, _there;

  /// Whether the text is in the language that the pairs begin with.
  final bool _first;

  late final _Words _mine = _Words(_here, (f) => _pairs.number(f, first: _first)),
      _other = _Words(_there, (f) => _pairs.number(f, first: !_first));

  /// How much it says if words look alike, and how much a link has to have.
  static const _alike = 0.3, _least = 0.15;

  /// So many words lie between the places that are kept.
  static const _step = 12;

  /// So many words are looked at together for where they stand in the other text, which is told in steps of
  /// [_stride] words, up to [_strides] of them before or after the place that the columns show.
  static const _block = 40, _stride = 20, _strides = 45;

  /// A word that has more translations than these within that reach says nothing about its place.
  static const _often = 12;

  /// What it takes to change the place by a step, and to change it by any number of them, in words that are linked.
  static const _drift = .5, _jump = 5.0;

  /// The [stretches], moved to where most of their words have one that translates them. Pages that face each other
  /// do not always end with the same word, and one of the texts may have wrong numbers for its columns. [parts] are
  /// those of the other text one after the other.
  List<_Stretch> follow(List<_Stretch> stretches, List<(int, int)> parts) {
    // The place of each part, if the other text had nothing but them.
    final begins = <int>[];
    var length = 0;
    final order = <int>[];
    for (final (i, (from, to)) in parts.indexed) {
      begins.add(length);
      length += to - from;
      order.add(i);
    }
    order.sort((x, y) => parts[x].$1 - parts[y].$1);
    int? placeOf(int token) {
      var low = 0, high = order.length;
      while (low < high) {
        final middle = (low + high) >> 1;
        parts[order[middle]].$1 <= token ? low = middle + 1 : high = middle;
      }
      if (low == 0) return null;
      final (from, to) = parts[order[low - 1]];
      return token <= to ? begins[order[low - 1]] + token - from : null;
    }

    final where = <int, List<int>>{};
    for (final (i, (from, to)) in parts.indexed) {
      for (var u = from; u < to; u++) {
        final number = _other.number(u);
        if (number >= 0) (where[number] ??= []).add(begins[i] + u - from);
      }
    }
    const width = (2 * _strides + .8) * _stride;
    // Where the words stand that translate one. Those that are everywhere tell nothing.
    final telling = <int, List<int>>{};
    List<int> translating(int number) => telling[number] ??= () {
      final all = [for (final n in _pairs.partners(number, first: _first).keys) ...?where[n]];
      return all.length * width > _often * length ? const <int>[] : (all..sort());
    }();

    // The blocks: the words `from` up to `to` of a stretch, and where these two stand by the columns.
    final blocks = <({int stretch, int from, int to, double at, double end})>[];
    for (final (i, s) in stretches.indexed) {
      final start = placeOf(s.otherFrom);
      if (start == null) continue;
      final n = math.max(1, ((s.to - s.from) / _block).round());
      final much = (s.otherTo - s.otherFrom) / (s.to - s.from);
      int at(int k) => s.from + (s.to - s.from) * k ~/ n;
      for (var k = 0; k < n; k++) {
        blocks.add((
          stretch: i,
          from: at(k),
          to: at(k + 1),
          at: start + (at(k) - s.from) * much,
          end: start + (at(k + 1) - s.from) * much,
        ));
      }
    }

    const states = 2 * _strides + 1;
    var score = [for (var s = 0; s < states; s++) s == _strides ? 0.0 : -_jump];
    final before = <Uint8List>[];
    for (final b in blocks) {
      final found = List.filled(states + 2, 0.0);
      for (var t = b.from; t < b.to; t++) {
        final place = b.at + (t - b.from) * (b.end - b.at) / (b.to - b.from);
        final all = translating(_mine.number(t));
        if (all.isEmpty) continue;
        var low = 0, high = all.length;
        while (low < high) {
          final middle = (low + high) >> 1;
          all[middle] < place - width / 2 ? low = middle + 1 : high = middle;
        }
        final hits = [
          for (; low < all.length && all[low] < place + width / 2; low++)
            ((all[low] - place) / _stride).round() + _strides,
        ];
        if (hits.length > _often) continue;
        for (final h in hits) {
          found[h + 1] += .6 / hits.length;
          found[h] += .2 / hits.length;
          found[h + 2] += .2 / hits.length;
        }
      }
      // From the best state, or from one beside it.
      var top = 0;
      for (var s = 1; s < states; s++) {
        if (score[s] > score[top]) top = s;
      }
      final next = List.filled(states, 0.0), from = Uint8List(states);
      for (var s = 0; s < states; s++) {
        var best = score[top] - _jump, by = top;
        for (var o = math.max(0, s - 3); o <= math.min(states - 1, s + 3); o++) {
          final way = score[o] - _drift * (s - o).abs();
          if (way > best || way == best && o == s) (best, by) = (way, o);
        }
        next[s] = best + found[s + 1];
        from[s] = by;
      }
      score = next;
      before.add(from);
    }
    var state = _strides;
    for (var s = 0; s < states; s++) {
      if (score[s] > score[state]) state = s;
    }
    final moved = List.filled(blocks.length, 0);
    for (var i = blocks.length - 1; i >= 0; i--) {
      moved[i] = (state - _strides) * _stride;
      state = before[i][state];
    }

    final out = <_Stretch>[];
    var next = 0;
    for (final (i, s) in stretches.indexed) {
      final first = next;
      while (next < blocks.length && blocks[next].stretch == i) {
        next++;
      }
      final own = [for (var k = first; k < next; k++) k];
      if (own.every((k) => moved[k] == 0)) {
        out.add(s);
        continue;
      }
      // Blocks that are moved alike stay together.
      for (var k = first; k < next;) {
        var last = k;
        while (last + 1 < next && moved[last + 1] == moved[k]) {
          last++;
        }
        final (from, to) = (blocks[k].from, blocks[last].to);
        var a = (blocks[k].at + moved[k]).round(), b = (blocks[last].end + moved[k]).round();
        // The next one begins where this one ends.
        if (last + 1 < next) b = (blocks[last + 1].at + moved[last + 1]).round();
        a = a.clamp(0, length);
        b = b.clamp(0, length);
        k = last + 1;
        if (b <= a) continue;
        // The parts of the other text that this goes through.
        for (var j = _partAt(begins, a); j < parts.length && begins[j] < b; j++) {
          final (start, stop) = parts[j];
          final c = math.max(a, begins[j]), d = math.min(b, begins[j] + stop - start);
          int here(int place) => from + ((place - a) * (to - from) / (b - a)).round();
          if (d <= c || here(d) <= here(c)) continue;
          out.add((
            from: here(c),
            to: here(d),
            otherFrom: start + c - begins[j],
            otherTo: start + d - begins[j],
          ));
        }
      }
    }
    return out;
  }

  static int _partAt(List<int> begins, int place) {
    var low = 0, high = begins.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      begins[middle] <= place ? low = middle + 1 : high = middle;
    }
    return math.max(0, low - 1);
  }

  _Linked link(_Stretch s, List<_Stretch> near) {
    final a = math.max(near.first.from, s.from - 60), b = math.min(near.last.to, s.to + 60);
    final c = near.map((n) => n.otherFrom).reduce(math.min),
        d = near.map((n) => n.otherTo).reduce(math.max);
    final here = List<double?>.filled(b - a, null), there = List<double?>.filled(d - c, null);
    for (final n in near) {
      final much = (n.otherTo - n.otherFrom) / (n.to - n.from);
      for (var t = math.max(a, n.from); t < math.min(b, n.to); t++) {
        here[t - a] = n.otherFrom + (t + .5 - n.from) * much - c;
      }
      for (var u = n.otherFrom; u < n.otherTo; u++) {
        there[u - c] = n.from + (u + .5 - n.otherFrom) / much - a;
      }
    }
    final mine = _mine.part(a, b), other = _other.part(c, d);
    // What each word can be linked to, and how likely each of the two is where the other stands.
    final forth = [for (final _ in mine) <(int, double)>[]],
        back = [for (final _ in other) <(int, double)>[]];
    final places = <int, List<int>>{}, looks = <String, List<int>>{};
    for (final (j, y) in other.indexed) {
      if (y.number >= 0) (places[y.number] ??= []).add(j);
      if (y.like case final like?) (looks[like] ??= []).add(j);
    }
    for (final (i, x) in mine.indexed) {
      final partners = _pairs.partners(x.number, first: _first), alike = looks[x.like] ?? const [];
      void add(int j, int share) {
        final more = alike.contains(j) ? _alike : 0.0;
        forth[i].add((j, share % 100 / 99 + more));
        back[j].add((i, share ~/ 100 / 99 + more));
      }

      final found = <int>{};
      for (final y in partners.length < places.length ? partners.keys : places.keys) {
        if ((partners[y], places[y]) case (final share?, final there?)) {
          for (final j in there) {
            found.add(j);
            add(j, share);
          }
        }
      }
      for (final j in alike) {
        if (!found.contains(j)) add(j, 0);
      }
    }
    var links = const <(int, int, double)>[];
    for (var round = 0; round < 3; round++) {
      final reach = round == 0 ? 14.0 : 9.0;
      final to = _explain(mine, here, forth, reach), fro = _explain(other, there, back, reach);
      links = [
        for (final (i, (j, sure)) in to.indexed)
          if (j >= 0 && fro[j].$1 == i && sure * fro[j].$2 > _least) (i, j, sure * fro[j].$2),
      ];
      final telling = [
        for (final (i, j, _) in links)
          if (mine[i].share < .005) (i, j),
      ];
      _move(here, telling);
      _move(there, [for (final (i, j) in telling) (j, i)]..sort((x, y) => x.$1 - y.$1));
    }
    links = _opposite(
      _between(links, mine, other, forth, back),
      a,
      c,
      length: mine.length,
      otherLength: other.length,
    );
    return (
      links: [
        for (final (i, j, sure) in links)
          if (a + i >= s.from && a + i < s.to) (here: a + i, there: c + j, sure: sure),
      ],
      places: {
        for (var t = s.from; t < s.to; t += _step)
          t - s.from: switch (here[t - a]) {
            final p? => (p + c).round().clamp(c, d),
            null => null,
          },
      },
    );
  }

  /// How far a word may be from where the linked words around it say, and how much a link between them has to have.
  static const _beside = 2.0, _enough = .15;

  /// The [links], and more between them: words that are everywhere, such as καί, are linked if they stand where the
  /// linked words around them say.
  static List<(int, int, double)> _between(
    List<(int, int, double)> links,
    List<_Word> mine,
    List<_Word> other,
    List<List<(int, double)>> forth,
    List<List<(int, double)>> back,
  ) {
    List<(int, double)> best(
      List<(int, int)> known,
      List<_Word> words,
      List<List<(int, double)>> can,
    ) {
      final out = List.filled(words.length, (-1, 0.0)), taken = {for (final (_, j) in known) j};
      var next = 0;
      for (var i = 0; i < words.length; i++) {
        while (next < known.length && known[next].$1 < i) {
          next++;
        }
        if (next < known.length && known[next].$1 == i) continue;
        final around = known.sublist(math.max(0, next - 2), math.min(known.length, next + 2));
        var sum = words[i].share, most = 0.0, which = -1;
        for (final (j, likely) in can[i]) {
          if (taken.contains(j)) continue;
          var p = 0.0;
          for (final (x, y) in around) {
            p += math.exp(-((j - y) - (i - x)).abs() / _beside - (i - x).abs() / _step);
          }
          p *= likely / around.length;
          sum += p;
          if (p > most) {
            most = p;
            which = j;
          }
        }
        if (which >= 0) out[i] = (which, most / sum);
      }
      return out;
    }

    if (links.isEmpty) return links;
    final to = best([for (final (i, j, _) in links) (i, j)], mine, forth);
    final fro = best(
      [for (final (i, j, _) in links) (j, i)]..sort((x, y) => x.$1 - y.$1),
      other,
      back,
    );
    return [
      ...links,
      for (final (i, (j, sure)) in to.indexed)
        if (j >= 0 && fro[j].$1 == i && sure * fro[j].$2 > _enough) (i, j, sure * fro[j].$2),
    ]..sort((x, y) => x.$1 - y.$1);
  }

  /// How sure a link is that only its place tells.
  static const _placed = .1;

  /// The [links], and one for each Greek word that stands alone between two linked ones, if a single word stands between
  /// those that they are linked to. Latin has no articles, so these do not count. [here] and [there] are the first
  /// words of the two parts, the second of which has [length] words.
  List<(int, int, double)> _opposite(
    List<(int, int, double)> links,
    int here,
    int there, {
    required int length,
    required int otherLength,
  }) {
    final greek = _first ? _mine : _other, first = _first ? here : there;
    final words = _first ? length : otherLength;
    final to = {for (final (i, j, _) in links) _first ? i : j: _first ? j : i};
    final linked = {...to.values}, out = [...links];
    bool article(int i) => !to.containsKey(i) && _articles.contains(greek.form(first + i));
    int? beside(int i, int step) {
      var k = i + step;
      while (k >= 0 && k < words && article(k)) {
        k += step;
      }
      return to[k];
    }

    for (var i = 0; i < words; i++) {
      if (to.containsKey(i) || article(i)) continue;
      if ((beside(i, -1), beside(i, 1)) case (
        final before?,
        final after?,
      ) when (after - before).abs() == 2) {
        final j = (before + after) ~/ 2;
        if (!linked.contains(j)) out.add(_first ? (i, j, _placed) : (j, i, _placed));
      }
    }
    return out..sort((x, y) => x.$1 - y.$1);
  }

  static const _articles = {
    ...{'ο', 'η', 'το', 'οι', 'αι', 'τα', 'του', 'τησ', 'των'},
    ...{'τω', 'τη', 'τοισ', 'ταισ', 'τον', 'την', 'τουσ', 'τασ'},
  };

  /// For each of [words], which has its place in [places], which of the words that it [can] be linked to explains it
  /// best, or -1, and how sure that is.
  static List<(int, double)> _explain(
    List<_Word> words,
    List<double?> places,
    List<List<(int, double)>> can,
    double reach,
  ) {
    final out = List.filled(words.length, (-1, 0.0));
    for (final (i, place) in places.indexed) {
      if (place == null) continue;
      var sum = words[i].share, best = 0.0, which = -1;
      for (final (j, likely) in can[i]) {
        final far = (j - place).abs();
        if (far > reach * 3.5) continue;
        final p = likely * math.exp(-far / reach);
        sum += p;
        if (p > best) {
          best = p;
          which = j;
        }
      }
      if (which >= 0) out[i] = (which, best / sum);
    }
    return out;
  }

  /// Moves each of the [places] as far as most of the [links] around it are off.
  static void _move(List<double?> places, List<(int, int)> links) {
    final before = List.of(places);
    var first = 0;
    for (final (i, place) in before.indexed) {
      if (place == null) continue;
      while (first < links.length && links[first].$1 < i - 15) {
        first++;
      }
      final off = [
        for (var k = first; k < links.length && links[k].$1 <= i + 15; k++)
          if (before[links[k].$1] case final p?) links[k].$2 - p,
      ]..sort();
      if (off.length >= 4) places[i] = place + off[off.length ~/ 2];
    }
  }
}

/// The words of a text as [WordPairs] numbers them.
class _Words {
  _Words(this._like, this._number) : _form = _like._pack.layer('form')! {
    for (var t = 0; t < _like._pack.tokenCount; t++) {
      _count.update(number(t), (n) => n + 1, ifAbsent: () => 1);
    }
  }

  final _LikeWords _like;
  final Layer _form;
  final int Function(String form) _number;
  final _numbers = <int, int>{}, _count = <int, int>{};

  String form(int token) => _form.value(token);

  int number(int token) => _numbers[_form.id(token)] ??= _number(_form.value(token));

  /// The words from [from] up to [to].
  List<_Word> part(int from, int to) => [
    for (var t = from; t < to; t++)
      (
        number: number(t),
        like: _like.key(t),
        share: (number(t) < 0 ? 1 : _count[number(t)]!) / _like._pack.tokenCount,
      ),
  ];
}

/// The number of a word, how it looks in any language, and how much of its text it is.
typedef _Word = ({int number, String? like, double share});

typedef _Stretch = ({int from, int to, int otherFrom, int otherTo});
