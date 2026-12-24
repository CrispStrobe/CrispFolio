/// Measures how well sentences of a text and its translation are put side by
/// side, on works whose sections are numbered in both.
///
///     dart run packages/folio_tools/tool/sentence_lines.dart [--group=<n>] [--drop=<n>] [--link] [--show=<n>] <text+translation> …
///
/// The numbers of the sections are hidden: those of a chapter, or [group]
/// sections in a row, become one passage. Then the passages are divided into
/// lines as the reader does it, and each word is looked up: does it stand
/// beside its own section? Long lines make that easy, so their length is given
/// as well. With `--link` the words are linked first, which the app offers.
/// Sections that only one of the two has are left out. With `--drop`, every
/// [drop]th section is taken out of the text, so that its translation should
/// stand beside nothing. The texts are in `$FOLIO_HOME`.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

void main(List<String> arguments) {
  final home = Platform.environment['FOLIO_HOME'] ?? '${Platform.environment['HOME']}/.crispfolio';
  int? option(String name) => arguments
      .where((a) => a.startsWith('--$name='))
      .map((a) => int.parse(a.split('=').last))
      .firstOrNull;
  final group = option('group'), drop = option('drop'), show = option('show') ?? 0;
  for (final ids in arguments.where((a) => !a.startsWith('--'))) {
    final [a, b] = [
      for (final id in ids.split('+')) Pack.open(File('$home/$id.folio').readAsBytesSync()),
    ];
    final hidden = _hide(a, b, group, drop);
    var other = hidden.b;
    final watch = Stopwatch()..start();
    if (arguments.contains('--link')) {
      final work = TranslationLinks(hidden.a, other)..run().forEach((_) {});
      other = Pack.open(work.pack);
    }
    final linking = watch.elapsedMilliseconds;
    watch.reset();
    final score = _judge(hidden.a, other, hidden.sectionsA, hidden.sectionsB, show);
    stdout.writeln(
      '$ids: $score, ${hidden.a.passageCount} passages of '
      '${hidden.a.tokenCount ~/ hidden.a.passageCount} words, '
      '${linking ~/ 1000} s to link, ${watch.elapsedMilliseconds} ms to divide',
    );
  }
}

typedef _Hidden = ({Pack a, Pack b, List<int> sectionsA, List<int> sectionsB});

/// Both texts without the numbers of their sections, and the section of each word.
_Hidden _hide(Pack a, Pack b, int? group, int? drop) {
  final coarse = a.passageCount < b.passageCount ? a : b;
  final builders = [
    for (final p in [a, b])
      PackBuilder(PackInfo.fromJson({...p.info.toJson(), 'references': 'plain'})),
  ];
  final sections = [<int>[], <int>[]];
  String? chapter;
  var inGroup = 0, passages = 0, n = 0;
  for (var p = 0; p < coarse.passageCount; p++) {
    final ref = coarse.refs[p];
    if (ref.contains('head')) continue;
    final places = [a.find(ref), b.find(ref)];
    if (places.any((l) => l.isEmpty)) continue;
    final dot = ref.lastIndexOf('.'), parent = dot < 0 ? '' : ref.substring(0, dot);
    if (parent != chapter || group != null && inGroup == group) {
      chapter = parent;
      inGroup = 0;
      passages++;
      for (final builder in builders) {
        builder.passage('$passages');
      }
    }
    inGroup++;
    n++;
    for (final (i, pack) in [a, b].indexed) {
      if (i == 0 && drop != null && n % drop == drop - 1) continue;
      final text = pack.layer('text')!, after = pack.layer('after')!;
      for (final q in places[i]) {
        for (var t = pack.start(q); t < pack.end(q); t++) {
          final gap = after.value(t).replaceAll(RegExp(r'\s+'), ' ');
          builders[i].token(
            text.value(t),
            after: t + 1 == pack.end(q) && !gap.endsWith(' ') ? '$gap ' : gap,
          );
          sections[i].add(n);
        }
      }
    }
  }
  return (
    a: Pack.open(builders[0].build()),
    b: Pack.open(builders[1].build()),
    sectionsA: sections[0],
    sectionsB: sections[1],
  );
}

String _judge(Pack a, Pack b, List<int> sectionsA, List<int> sectionsB, int show) {
  final has = sectionsA.toSet();
  var right = 0, all = 0, lines = 0, alone = 0, extra = 0, found = 0, whole = 0, shown = 0;
  final lengths = <int>[];
  for (var p = 0; p < a.passageCount; p++) {
    final divided = alignedLines(a, p, b);
    if (divided.length == 1) whole++;
    lines += divided.length;
    for (final line in divided) {
      final source = [
        if (line.source case final s?)
          for (var t = s.from; t < s.to; t++) t,
      ];
      final other = [
        for (final s in line.other)
          for (var t = s.from; t < s.to; t++) t,
      ];
      final added = other.where((t) => !has.contains(sectionsB[t])).length;
      extra += added;
      all += source.length + other.length - added;
      if (source.isEmpty || other.isEmpty) {
        alone += source.length + other.length - added;
        found += added;
        continue;
      }
      lengths.addAll([for (final _ in source) source.length]);
      final here = {for (final t in source) sectionsA[t]};
      final there = {for (final t in other) sectionsB[t]};
      final good =
          source.where((t) => there.contains(sectionsA[t])).length +
          other.where((t) => here.contains(sectionsB[t])).length;
      right += good;
      if (good == 0 && shown++ < show) {
        stdout.writeln(
          '  ${a.refs[p]}: ${stretchText(a, line.source!)}\n'
          '     | ${[for (final s in line.other) stretchText(b, s)].join(' ')}',
        );
      }
    }
  }
  lengths.sort();
  String share(int n, int of) => '${(100 * n / math.max(1, of)).toStringAsFixed(1)} %';
  return '${share(right, all)} of ${all ~/ 1000}k words beside their section, '
      '${share(alone, all)} beside nothing, '
      '${extra == 0 ? '' : '${share(found, extra)} of ${extra ~/ 1000}k added words found, '}'
      'half of the words in lines up to '
      '${lengths[lengths.length ~/ 2]} words, 90 % up to ${lengths[lengths.length * 9 ~/ 10]}, '
      '$lines lines, $whole passages left whole';
}
