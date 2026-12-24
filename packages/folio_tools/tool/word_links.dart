/// Measures how well the words of translations are linked to their source,
/// against links that people have made.
///
///     dart run packages/folio_tools/tool/word_links.dart <gold.json> <from> <to> [--alone] [--model=links] <text+translation> …
///
/// The gold standards are those of Ugarit for Ancient Greek, with English or
/// Latin (github.com/UgaritAlignment/Alignment-Gold-Standards, CC BY-SA 4.0):
/// `grc-eng-goldstandards.json grc eng`. They link sentences of the Iliad,
/// Plato's Crito and Xenophon's Cyropaedia. Each pair of texts is linked as
/// the app does it, and judged by the sentences found in it. The texts are in
/// `$FOLIO_HOME`; others there with a translation are learnt from as well,
/// unless `--alone` is given. `--model` takes the help of an installed model.
library;

import 'dart:convert';
import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/src/folder.dart';

typedef _Gold = ({List<String> source, List<String> target, String links});

Future<void> main(List<String> arguments) async {
  final [path, from, to, ...named] = arguments;
  final home = Platform.environment['FOLIO_HOME'] ?? '${Platform.environment['HOME']}/.crispfolio';
  Pack open(String id) => Pack.open(File('$home/$id.folio').readAsBytesSync());
  TextPair pair(String ids) {
    final [a, b] = ids.split('+');
    return (source: open(a), translation: open(b));
  }

  final gold = <_Gold>[
    for (final g
        in (jsonDecode(File(path).readAsStringSync()) as List).cast<Map<String, Object?>>())
      (
        source: (g[from]! as String).split(' '),
        target: (g[to]! as String).split(' '),
        links: g['alignment']! as String,
      ),
  ];
  final alone = named.contains('--alone'), library = FolderLibrary(Directory(home));
  final wanted = named.where((n) => n.startsWith('--model=')).firstOrNull?.substring(8);
  final model = wanted == null ? null : linkModels.singleWhere((m) => m.id == wanted);
  final all = _Score();
  for (final ids in named.where((n) => !n.startsWith('--'))) {
    final (:source, :translation) = pair(ids);
    final helpers = alone
        ? const <TextPair>[]
        : await alignmentHelpers(library, source, translation);
    final watch = Stopwatch()..start();
    final work = TranslationLinks(source, translation, helpers: helpers)..learn().forEach((_) {});
    if (model == null) {
      work.finish();
    } else {
      work.finish(model, await library.judge(model, work.sentences).toList());
    }
    watch.stop();
    final score = _judge(source, Pack.open(work.pack), gold);
    if (score.sentences == 0) continue;
    all.add(score);
    stdout.writeln('$ids: $score, ${watch.elapsed.inSeconds} s');
  }
  stdout.writeln('all: $all');
}

class _Score {
  int sentences = 0, made = 0, sure = 0, foundSure = 0, right = 0;

  void add(_Score other) {
    sentences += other.sentences;
    made += other.made;
    sure += other.sure;
    foundSure += other.foundSure;
    right += other.right;
  }

  static String _share(num a, num b) => b == 0 ? '-' : (100 * a / b).toStringAsFixed(1);

  @override
  String toString() =>
      '$sentences sentences, $made links, ${_share(right, made)} % right, '
      '${_share(foundSure, sure)} % of the sure ones found, '
      'error rate ${_share(made + sure - right - foundSure, made + sure)} %';
}

_Score _judge(Pack source, Pack translation, List<_Gold> gold) {
  final score = _Score(), here = _Letters(source), there = _Letters(translation);
  for (final g in gold) {
    final words = here.places(g.source), rendered = there.places(g.target);
    if (words == null || rendered == null) continue;
    final sure = <(int, int)>{}, possible = <(int, int)>{};
    for (final l in RegExp(r'(\d+)-(\d+)([SP])').allMatches(g.links)) {
      final link = (int.parse(l[1]!), int.parse(l[2]!));
      possible.add(link);
      if (l[3] == 'S') sure.add(link);
    }
    final ours = {
      for (final p in {for (final t in words.keys) source.passageOf(t)})
        for (final l in linksOf(source, p, translation))
          if ((words[l.source], rendered[l.word]) case (final a?, final b?)) (a, b),
    };
    score
      ..sentences += 1
      ..made += ours.length
      ..sure += sure.length
      ..foundSure += ours.intersection(sure).length
      ..right += ours.intersection(possible).length;
  }
  return score;
}

/// The letters of a text in a row, to find sentences whatever their spaces and
/// punctuation.
class _Letters {
  _Letters(this.pack) {
    final all = StringBuffer();
    for (var t = 0; t < pack.tokenCount; t++) {
      _starts.add(all.length);
      all.write(_plain(pack.text(t, t + 1)));
    }
    _all = '$all';
  }

  final Pack pack;
  final _starts = <int>[];
  late final String _all;

  String _plain(String word) => fold(word, pack.info.language).replaceAll(_other, '');
  static final _other = RegExp(r'[^\p{L}\p{N}]', unicode: true);

  /// For each token of the text that belongs to the sentence [words], the
  /// number of its word there. Null if the text does not have the sentence.
  Map<int, int>? places(List<String> words) {
    final plain = [for (final w in words) _plain(w)];
    final sentence = plain.join();
    final at = _all.indexOf(sentence);
    if (sentence.length < 8 || at < 0) return null;
    final out = <int, int>{};
    var token = _starts.indexWhere((s) => s >= at), end = at;
    for (final (i, w) in plain.indexed) {
      end += w.length;
      for (; token < _starts.length && _starts[token] < end; token++) {
        out[token] = i;
      }
    }
    return out;
  }
}
