/// Measures loading and searching on an installed text, by default the largest.
///
///     dart run tool/benchmark.dart [id] [copies]
///
/// With [copies] the text is repeated, to see how search grows with size.
library;

import 'dart:io';

import 'package:folio_core/folio_core.dart';

void main(List<String> arguments) {
  final home = Platform.environment['FOLIO_HOME'] ?? '${Platform.environment['HOME']}/.crispfolio';
  final id = arguments.firstOrNull ?? 'lxx-swete';
  final copies = arguments.length > 1 ? int.parse(arguments[1]) : 1;
  final bytes = File('$home/$id.folio').readAsBytesSync();
  var pack = Pack.open(bytes);
  if (copies > 1) pack = _repeat(pack, copies);
  stdout.writeln('$id: ${pack.tokenCount} words, ${pack.passageCount} passages');

  const queries = [
    'θεος',
    'text=λόγος',
    'lemma:λεγω',
    'και θεος',
    '"εν αρχη"',
    '"και ο θεος"',
    '"lemma:λεγω ..3 lemma:κυριος"',
    'lemma:θεος NEAR/5 lemma:λογος',
    'κυρι*',
    '*ησεν',
    'morph:*S*&κυριος',
    'και -κυριος',
  ];
  for (final q in queries) {
    final first = Stopwatch()..start();
    var hits = Query.parse(q).run(pack).length;
    first.stop();
    final times = <int>[];
    for (var i = 0; i < 15; i++) {
      final watch = Stopwatch()..start();
      hits = Query.parse(q).run(pack).length;
      times.add(watch.elapsedMicroseconds);
    }
    times.sort();
    String ms(int us) => (us / 1000).toStringAsFixed(1).padLeft(7);
    stdout.writeln(
      '${q.padRight(34)} ${'$hits'.padLeft(8)} hits'
      ' ${ms(first.elapsedMicroseconds)} ms first ${ms(times[7])} ms median',
    );
  }
}

Pack _repeat(Pack pack, int copies) {
  final builder = PackBuilder(pack.info);
  final layers = [
    for (final n in pack.searchLayers)
      if (n != 'form' && n != 'text') pack.layer(n)!,
  ];
  final text = pack.layer('text')!, after = pack.layer('after')!;
  for (var c = 0; c < copies; c++) {
    for (var p = 0; p < pack.passageCount; p++) {
      builder.passage('$c.${pack.refs[p]}');
      for (var t = pack.start(p); t < pack.end(p); t++) {
        builder.token(
          text.value(t),
          after: after.value(t),
          layers: {for (final l in layers) l.name: l.value(t)},
        );
      }
    }
  }
  return Pack.open(builder.build());
}
