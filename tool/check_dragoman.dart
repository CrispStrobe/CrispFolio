/// Compare the Dart alignment engine with CrispEmbed's pinned SimAlign dump.
/// Use the F32 or all-Q8_0 GGUF. The mixed Q4_K embedding table needs native code.
library;

import 'dart:io';
import 'package:folio_core/folio_core.dart' show Sentence;
import 'package:folio_translate/folio_translate.dart';
import 'package:folio_translate/native.dart' show NativeMatcher;

Future<void> main(List<String> args) async {
  if (args.length != 2 && args.length != 3) {
    stderr.writeln('Usage: dart run tool/check_dragoman.dart <GGUF> <refs.gguf> [libcrispembed]');
    exitCode = 64;
    return;
  }
  final refs = GgufFile(File(args[1]).readAsBytesSync());
  if (refs.values['general.architecture'] != 'dragoman-reference' || refs.values['count'] != '4') {
    throw const FormatException('Expected four Dragoman reference pairs');
  }
  final native = args.length == 3 ? NativeMatcher(args[2], args[0], threads: 2) : null;
  final matcher = native == null ? WordMatcher.ofFile(File(args[0]).readAsBytesSync()) : null;
  Sentence sentence(String key) {
    final words = (refs.values[key] as String).split(' ');
    return (words: words, gaps: List.filled(words.length, ' '));
  }

  var links = 0;
  try {
    for (var i = 0; i < 4; i++) {
      final src = sentence('$i.src'), tgt = sentence('$i.tgt');
      final scores = native == null
          ? matcher!.judge(src, tgt, matching: WordMatching.inter).last!
          : await native.judge([(source: src, target: tgt)], matching: WordMatching.inter).single;
      final actual = {
        for (final (at, score) in scores.indexed)
          if (score > 0) (at ~/ tgt.words.length, at % tgt.words.length),
      };
      final gold = refs.matrices['$i.links']!.toList();
      final expected = {
        for (var j = 0; j < gold.length; j += 2) (gold[j].toInt(), gold[j + 1].toInt()),
      };
      if (expected.isEmpty || actual.length != expected.length || !actual.containsAll(expected)) {
        throw StateError(
          'Pair $i missing ${expected.difference(actual)}, extra ${actual.difference(expected)}',
        );
      }
      links += actual.length;
    }
  } finally {
    await native?.close();
  }
  stdout.writeln('Matched $links links across four Dragoman pairs.');
}
