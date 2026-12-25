/// Measures how well a translation is divided like its source, on works whose
/// passages are numbered in both.
///
///     dart run packages/folio_tools/tool/alignment_benchmark.dart [--only=<trial>] [--semantic=<model>] [--anchors] [--keep=<folder>] <text+translation> …
///
/// The numbers of the translation are hidden: it becomes pieces of 400 words, as
/// if they were pages. [TextMatcher] divides it anew, and each word is looked
/// up: is it back in its own passage? If the translation has no mark for some
/// passages, their words belong to the last one marked before. The trials:
///
/// - `plain`: nothing else is changed.
/// - `scan`: one letter in 25 is misread, and each page has a heading with its
///   number.
/// - `gaps`: every tenth passage is missing in the translation, and every tenth
///   other one in the source.
/// - `margin`: like `gaps`, but the translation has the pages of the source in
///   its text, and also the numbers of its own.
/// - `volume`: the translation stands in a volume, between those of the work
///   named before and after it.
/// - `wrong`: the translation is that of the next work. No word can be right,
///   and the result must not be called reliable.
///
/// With `--semantic=meaning`, a model that is installed says which sentences mean
/// the same. What it finds is kept in the folder `--keep`, for the next run.
/// With `--anchors`, numbers that the translation has in common with the source
/// are used, if the words agree. The texts are in `$FOLIO_HOME`.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_translate/folio_translate.dart';

const _trials = ['plain', 'scan', 'gaps', 'margin', 'volume', 'wrong'];

/// A translation without its numbers, and for each word the passage of the
/// source it belongs to, or -1.
typedef Hidden = ({Pack source, Pack translation, Int32List truth, Int32List ends});

Future<void> main(List<String> arguments) async {
  final home = Platform.environment['FOLIO_HOME'] ?? '${Platform.environment['HOME']}/.crispfolio';
  final only = [
    for (final a in arguments)
      if (a.startsWith('--only=')) ...a.substring(7).split(','),
  ];
  Pack open(String id) => Pack.open(File('$home/$id.folio').readAsBytesSync());
  final works = [
    for (final ids in arguments.where((a) => !a.startsWith('--')))
      (name: ids, source: open(ids.split('+').first), translation: open(ids.split('+').last)),
  ];
  String? option(String name) => arguments
      .where((a) => a.startsWith('--$name='))
      .map((a) => a.substring(name.length + 3))
      .firstOrNull;
  final model = switch (option('semantic')) {
    final id? => meaningModel(id),
    null => null,
  };
  final encoder = model == null
      ? null
      : _Kept(await FolderLibrary.standard().encoder(model), option('keep'));
  for (final trial in only.isEmpty ? _trials : only) {
    for (final (i, w) in works.indexed) {
      final before = works[(i + works.length - 1) % works.length].translation;
      final after = works[(i + 1) % works.length].translation;
      if (works.length < 3 && trial == 'volume' || works.length < 2 && trial == 'wrong') continue;
      final hidden = hide(w.source, w.translation, trial, before: before, after: after);
      final watch = Stopwatch()..start();
      var matcher = TextMatcher(hidden.source, hidden.translation);
      if (encoder != null) {
        matcher.similarity = await alignmentSemantics(encoder, model!, matcher);
        watch.reset();
      }
      matcher.run().forEach((_) {});
      var used = '';
      if (arguments.contains('--anchors')) {
        final anchors = suggestAnchors(hidden.source, hidden.translation);
        final other = TextMatcher(
          hidden.source,
          hidden.translation,
          similarity: matcher.similarity,
          anchors: anchors,
        )..run().forEach((_) {});
        used = '${anchors.length} anchors';
        if (other.proof > matcher.proof) (matcher, used) = (other, '$used used');
      }
      final done = Pack.open(matcher.build(id: 'done'));
      stdout.writeln(
        '${trial.padRight(7)} ${judge(hidden, done, matcher.part)}  '
        'found ${_share(matcher.covered)}  proof ${matcher.proof.toStringAsFixed(3)}  '
        '${matcher.doubtful.length} weak  ${matcher.trust.name.padRight(11)}  '
        '${(watch.elapsedMilliseconds / 1000).toStringAsFixed(1).padLeft(5)} s  ${w.name}  $used',
      );
    }
  }
  exit(0);
}

/// Keeps what an encoder has found.
class _Kept implements Encoder {
  _Kept(this._encoder, this._folder);

  final Encoder _encoder;
  final String? _folder;
  final _known = <String, Float32List>{};

  File? _file(String text) => _folder == null
      ? null
      : File('$_folder/${sha1.convert(utf8.encode(text)).toString().substring(0, 20)}.f32');

  @override
  Stream<Float32List> encode(List<String> texts) async* {
    for (final t in texts) {
      final file = _file(t);
      if (!_known.containsKey(t) && file != null && file.existsSync()) {
        _known[t] = Float32List.sublistView(file.readAsBytesSync());
      }
    }
    final rest = {...texts.where((t) => !_known.containsKey(t))}.toList();
    var i = 0;
    await for (final d in _encoder.encode(rest)) {
      _known[rest[i]] = d;
      _file(rest[i++])?.writeAsBytesSync(Uint8List.sublistView(d));
    }
    yield* Stream.fromIterable([for (final t in texts) _known[t]!]);
  }
}

String _share(double v) => '${(100 * v).toStringAsFixed(1).padLeft(5)} %';

/// Words in their own passage, words at most one passage away, and how many of
/// the words that belong nowhere were put into a passage with others.
String judge(Hidden hidden, Pack done, ({int from, int to}) part) {
  var words = 0, right = 0, near = 0;
  final places = _places(hidden.source);
  for (var t = 0; t < hidden.truth.length; t++) {
    final wanted = hidden.truth[t];
    if (wanted < 0) continue;
    words++;
    if (t < part.from || t >= part.to) continue;
    final found = places[done.refs[done.passageOf(t - part.from)].split('~').first]!;
    final last = hidden.ends[wanted];
    if (found >= wanted && found <= last) right++;
    if (found >= wanted - 1 && found <= last + 1) near++;
  }
  if (words == 0) return 'no word belongs here       ';
  return 'right ${_share(right / words)}  near ${_share(near / words)}';
}

Hidden hide(
  Pack source,
  Pack translation,
  String trial, {
  required Pack before,
  required Pack after,
}) {
  final random = math.Random(1);
  final info = translation.info;
  final out = PackBuilder(PackInfo.fromJson({...info.toJson(), 'references': 'plain'}));
  final truth = <int>[];
  var page = 0, onPage = _page;
  void word(String text, String after, int place) {
    if (onPage == _page) {
      out.passage('${++page}');
      onPage = 0;
      if (trial == 'scan' || trial == 'margin') {
        for (final (w, gap) in [
          ('$page', ' '),
          (info.title.split(' ').first.toUpperCase(), '. '),
        ]) {
          out.token(w, after: gap);
          truth.add(-1);
        }
      }
    }
    out.token(trial == 'scan' ? _misread(text, random) : text, after: after);
    truth.add(place);
    onPage++;
  }

  void add(Pack pack, int Function(int passage) place) {
    final text = pack.layer('text')!, gaps = pack.layer('after')!;
    for (var p = 0; p < pack.passageCount; p++) {
      final at = place(p);
      if (at == _missing) continue;
      final number = pack.refs[p].replaceAll(RegExp(r'\D'), '');
      if (trial == 'margin' &&
          (p == 0 || number != pack.refs[p - 1].replaceAll(RegExp(r'\D'), ''))) {
        word(number, ' ', -1);
      }
      for (var t = pack.start(p); t < pack.end(p); t++) {
        final gap = gaps.value(t);
        word(text.value(t), t + 1 == pack.end(p) && gap.trim() == gap ? '$gap ' : gap, at);
      }
    }
  }

  final gaps = trial == 'gaps' || trial == 'margin';
  final from = gaps ? _without(source, (p) => p % 10 == 7) : source;
  if (trial == 'volume') add(before, (_) => -1);
  if (trial == 'wrong') {
    add(after, (_) => -1);
  } else {
    final places = _places(from);
    add(translation, (p) => gaps && p % 10 == 2 ? _missing : places[translation.refs[p]] ?? -1);
  }
  if (trial == 'volume') add(after, (_) => -1);
  return (
    source: from,
    translation: Pack.open(out.build()),
    truth: Int32List.fromList(truth),
    ends: _ends(from, translation),
  );
}

/// The last passage of [source] that the words of each may belong to. Where
/// [translation] has no mark for a passage, its words are under the one before.
Int32List _ends(Pack source, Pack translation) {
  final marked = _places(translation), out = Int32List(source.passageCount);
  for (var p = out.length - 1, last = p; p >= 0; p--) {
    out[p] = last;
    if (marked.containsKey(source.refs[p])) last = p - 1;
  }
  return out;
}

Map<String, int> _places(Pack pack) => {
  for (var p = 0; p < pack.passageCount; p++) pack.refs[p]: p,
};

const _page = 400, _missing = -2;

Pack _without(Pack pack, bool Function(int passage) leftOut) {
  final out = PackBuilder(pack.info);
  final text = pack.layer('text')!, after = pack.layer('after')!;
  for (var p = 0; p < pack.passageCount; p++) {
    if (leftOut(p)) continue;
    out.passage(pack.refs[p], lead: pack.lead(p));
    for (var t = pack.start(p); t < pack.end(p); t++) {
      out.token(text.value(t), after: after.value(t));
    }
  }
  return Pack.open(out.build());
}

String _misread(String word, math.Random random) => String.fromCharCodes([
  for (final c in word.codeUnits)
    random.nextInt(25) == 0 && c >= 0x61 && c <= 0x7A ? 0x61 + random.nextInt(26) : c,
]);
