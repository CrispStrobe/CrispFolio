import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

/// Learns which Latin words render which Greek ones from volumes of the Patrologia Graeca, in which Migne printed both
/// side by side, and writes them to `greek_latin.g.dart` of `folio_core` for [WordPairs].
///
///     dart run tool/word_pairs.dart greek.folio latin.folio [greek latin …]
///
/// It is the first model of IBM (Brown and others 1993) in both directions: every word is rendered by one near its
/// place, at first by any, then by those that often stand there. The places come from [FacingColumns] and are
/// corrected by the links as soon as there are some, and before that by the words that are known already ([WordPairs.load]).
/// The first [_first] volumes learn each by itself, which finds the first words, and then all go through with what these
/// know together. 147 volumes take an hour. A volume whose columns do not fit is left out, and named.
Future<void> main(List<String> files) async {
  if (files.isEmpty || files.length.isOdd) {
    stderr.writeln('dart run tool/word_pairs.dart greek latin [greek latin …]');
    exit(64);
  }
  final volumes = [for (var i = 0; i < files.length; i += 2) (files[i], files[i + 1])];
  var counts = (await _all(volumes.take(_first).toList(), null)).without(.6, .003);
  counts = await _all(volumes, counts);
  final lines = counts.lines().toList();
  File('../folio_core/lib/src/greek_latin.g.dart').writeAsStringSync(
    '// Made by packages/folio_tools/tool/word_pairs.dart. Whose texts were counted: see the file NOTICE.\n\n'
    '/// See WordPairs.\n'
    "const greekLatinWords = r'''\n${lines.join('\n')}\n''';\n",
  );
  print('${lines.length} Greek words');
}

/// Enough volumes for the frequent words. More take their time and find hardly any others alone.
const _first = 36;

Future<_Counts> _all(List<(String, String)> volumes, _Counts? known) async {
  final sum = _Counts(), left = [...volumes];
  Future<void> work() async {
    while (left.isNotEmpty) {
      final (greek, latin) = left.removeLast();
      try {
        sum.add(
          await Isolate.run(() async {
            await WordPairs.load();
            return _learn(greek, latin, known);
          }),
        );
        stderr.writeln(greek);
      } on Object catch (e) {
        stderr.writeln('$greek left out: $e');
      }
    }
  }

  await [for (var i = 0; i < math.max(1, Platform.numberOfProcessors - 1); i++) work()].wait;
  return sum;
}

/// How often words stand for each other: by the Greek and the Latin word, once how often the Greek one was rendered by
/// it, and once how often the Latin one renders it.
class _Counts {
  final greek = <String, Map<String, double>>{}, latin = <String, Map<String, double>>{};
  final greekWords = <String, double>{}, latinWords = <String, double>{};

  void add(_Counts other) {
    void put(Map<String, double> to, Map<String, double> from) =>
        from.forEach((k, v) => to.update(k, (n) => n + v, ifAbsent: () => v));
    other.greek.forEach((k, v) => put(greek[k] ??= {}, v));
    other.latin.forEach((k, v) => put(latin[k] ??= {}, v));
    put(greekWords, other.greekWords);
    put(latinWords, other.latinWords);
  }

  /// Without the pairs that stand for each other fewer than [least] times, or in less than [part] of all cases.
  _Counts without(double least, double part) {
    Map<String, Map<String, double>> few(
      Map<String, Map<String, double>> all,
      Map<String, double> words,
    ) => {
      for (final MapEntry(key: word, value: others) in all.entries)
        word: {
          for (final MapEntry(:key, :value) in others.entries)
            if (value > least && value > part * words[word]!) key: value,
        },
    };
    return _Counts()
      ..greek.addAll(few(greek, greekWords))
      ..latin.addAll(few(latin, latinWords))
      ..greekWords.addAll(greekWords)
      ..latinWords.addAll(latinWords);
  }

  /// The lines that [WordPairs.parse] reads: pairs of which one stands for the other in a fifth of all cases, and at
  /// least five times.
  Iterable<String> lines() sync* {
    double share(
      Map<String, Map<String, double>> all,
      Map<String, double> words,
      String a,
      String b,
    ) => math.max(0, _share(all[a]?[b] ?? 0, words[a] ?? 0));
    final pairs = <String, Set<String>>{
      for (final MapEntry(:key, :value) in greek.entries) key: {...value.keys},
    };
    latin.forEach((l, greek) {
      for (final g in greek.keys) {
        (pairs[g] ??= {}).add(l);
      }
    });
    String two(double share) => '${(share * 99).round()}'.padLeft(2, '0');
    for (final g in pairs.keys.toList()..sort()) {
      final line = <String>[];
      for (final l in pairs[g]!.toList()..sort()) {
        // What was there a few times only may be misread, and helps hardly anywhere.
        if (math.max(greek[g]?[l] ?? 0, latin[l]?[g] ?? 0) < 5) continue;
        final a = share(greek, greekWords, g, l), b = share(latin, latinWords, l, g);
        if (math.max(a, b) >= .2) line.add('$l${two(a)}${two(b)}');
      }
      if (line.isNotEmpty) yield '$g ${line.join(' ')}';
    }
  }
}

/// How likely one word stands for another that did so [count] times of [all]. Rare ones count less.
double _share(double count, double all) => (count - .15) / (all + 1);

typedef _Table = Map<int, double>;
const _most = 1 << 21;

/// One of the two texts: its words as numbers, how they look, how often each is there, and where they stand in the other.
class _Side {
  _Side(Pack pack, Pack other, Map<String, int> looks) {
    final form = pack.layer('form')!,
        text = pack.layer('text')!,
        by = [
          for (var t = 0; t < form.terms.length; t++)
            names.putIfAbsent(pairStem(form.terms[t], pack.info.language), () => names.length),
        ];
    words = [for (var i = 0; i < pack.tokenCount; i++) by[form.id(i)]];
    alike = [
      for (var i = 0; i < pack.tokenCount; i++)
        switch (likeKey(text.value(i), pack.info.language)) {
          null => -1,
          final key => looks.putIfAbsent(key, () => looks.length),
        },
    ];
    often = List.filled(names.length, 0);
    for (final w in words) {
      often[w] += 1 / words.length;
    }
    final columns = FacingColumns.of(pack, other);
    if (columns == null) {
      throw ArgumentError('${pack.info.id} does not stand beside ${other.info.id}');
    }
    places = [for (var i = 0; i < pack.tokenCount; i++) _place(columns, i)];
  }

  static double? _place(FacingColumns columns, int i) {
    var beside = columns.beside(i, i + 1);
    if (beside.isEmpty) beside = columns.beside(math.max(0, i - 2), i + 3);
    return beside.isEmpty ? null : (beside.first.from + beside.last.to) / 2;
  }

  final names = <String, int>{};
  late final List<int> words, alike;
  late final List<double> often;
  late List<double?> places;

  /// The word of [other] that explains each word best, how sure that is, and how often which words do so.
  _Explained explained(_Side other, _Table? table, double reach, {bool count = true}) {
    final out = _Explained(words.length), wide = (reach * 3.5).ceil();
    final near = [for (var k = 0; k <= wide + 1; k++) math.exp(-k / reach)],
        likely = List.filled(2 * wide + 4, 0.0);
    for (final (i, place) in places.indexed) {
      if (place == null) continue;
      final from = math.max(0, (place - wide).floor()),
          to = math.min(other.words.length, (place + wide).ceil());
      var sum = table == null ? 0.0 : often[words[i]], best = 0.0;
      for (var j = from; j < to; j++) {
        var p = table == null ? .001 : table[other.words[j] * _most + words[i]] ?? 0;
        if (alike[i] >= 0 && alike[i] == other.alike[j]) p += .3;
        p *= near[math.min(wide + 1, (j - place).abs().round())];
        likely[j - from] = p;
        sum += p;
        if (p > best) {
          best = p;
          out.by[i] = j;
        }
      }
      if (sum <= 0) continue;
      out.sure[i] = best / sum;
      if (!count) continue;
      for (var j = from; j < to; j++) {
        final p = likely[j - from] / sum;
        if (p <= .01) continue;
        out.pairs.update(other.words[j] * _most + words[i], (n) => n + p, ifAbsent: () => p);
        out.words.update(other.words[j], (n) => n + p, ifAbsent: () => p);
      }
    }
    return out;
  }

  /// Moves the places as far as most [links] around them are off.
  void move(List<(int, int)> links) {
    final before = places;
    var first = 0;
    places = [
      for (final (i, place) in before.indexed)
        () {
          if (place == null) return null;
          while (first < links.length && links[first].$1 < i - 15) {
            first++;
          }
          final off = [
            for (var k = first; k < links.length && links[k].$1 <= i + 15; k++)
              if (before[links[k].$1] case final p?) links[k].$2 - p,
          ]..sort();
          return off.length < 4 ? place : place + off[off.length ~/ 2];
        }(),
    ];
  }
}

class _Explained {
  _Explained(int words) : by = List.filled(words, -1), sure = List.filled(words, 0);

  final List<int> by;
  final List<double> sure;

  /// How often the first of two words, a number of the other text, explained the second, and how often it did any.
  final _Table pairs = {};
  final words = <int, double>{};

  _Table table() => {
    for (final MapEntry(:key, :value) in pairs.entries)
      if (value > .15) key: _share(value, words[key ~/ _most]!),
  };
}

_Counts _learn(String greekFile, String latinFile, _Counts? known) {
  Pack open(String file) {
    final bytes = File(file).readAsBytesSync();
    return Pack.open(file.endsWith('.gz') ? Uint8List.fromList(gzip.decode(bytes)) : bytes);
  }

  final one = open(greekFile), two = open(latinFile), looks = <String, int>{};
  final greek = _Side(one, two, looks), latin = _Side(two, one, looks);
  _Table numbered(
    Map<String, Map<String, double>> all,
    Map<String, double> words,
    _Side a,
    _Side b,
  ) => {
    for (final MapEntry(key: word, value: others) in all.entries)
      if (a.names[word] case final i?)
        for (final MapEntry(:key, :value) in others.entries)
          if (b.names[key] case final j?) i * _most + j: _share(value, words[word]!),
  };
  var ofGreek = known == null ? null : numbered(known.greek, known.greekWords, greek, latin);
  var ofLatin = known == null ? null : numbered(known.latin, known.latinWords, latin, greek);
  final rounds = known == null ? 6 : 3;
  for (var round = 1; ; round++) {
    final last = round == rounds, count = known == null || last;
    final reach = round <= (known == null ? 4 : 1) ? 14.0 : 9.0;
    final l = latin.explained(greek, ofGreek, reach, count: count);
    final g = greek.explained(latin, ofLatin, reach, count: count);
    if (last) {
      Map<String, Map<String, double>> named(_Table pairs, _Side a, _Side b) {
        final first = a.names.keys.toList(), second = b.names.keys.toList();
        final out = <String, Map<String, double>>{};
        pairs.forEach((key, n) {
          if (n > .4) (out[first[key ~/ _most]] ??= {})[second[key % _most]] = n;
        });
        return out;
      }

      Map<String, double> all(_Explained e, _Side a) {
        final names = a.names.keys.toList();
        return e.words.map((k, v) => MapEntry(names[k], v));
      }

      return _Counts()
        ..greek.addAll(named(l.pairs, greek, latin))
        ..latin.addAll(named(g.pairs, latin, greek))
        ..greekWords.addAll(all(l, greek))
        ..latinWords.addAll(all(g, latin));
    }
    if (known == null) {
      ofGreek = l.table();
      ofLatin = g.table();
      if (round < 3) continue;
    }
    // Words that each explain the other best, and are not everywhere.
    final links = [
      for (final (i, j) in g.by.indexed)
        if (j >= 0 &&
            l.by[j] == i &&
            l.sure[j] * g.sure[i] > .15 &&
            greek.often[greek.words[i]] < .005)
          (i, j),
    ];
    greek.move(links);
    latin.move([for (final (i, j) in links) (j, i)]..sort((a, b) => a.$1 - b.$1));
  }
}
