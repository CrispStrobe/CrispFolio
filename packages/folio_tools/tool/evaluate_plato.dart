/// Offline non-biblical controls from the CC0 Greek Plato Reader texts.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'evaluate_prose.dart' show windows;

const revisions = {
  'euthyphro': 'cd08584de990f06534005a4fa22f67fc76e42202a6a406c9b5e9dedfb7af2959',
  'apology': '9513ccd67800039fce7d3bdbea38007e4ddd9cac9dc8d7b411a92fc1ec8d9716',
  'crito': '8e8698b603de87fd2780194c5c4f9765fe05357a56e9cce799186d91d6f4a158',
  'phaedo': 'eda61093b53305a8e5a0090c08059ad39dd98f67a06d5f6146007638342ebaa6',
  'symposium': '45d8ed035c607a85aba9c92f6d31ccbaae56032f63a4795f2a82ad587e1de98a',
  'republic': 'e8680efa69a40e962e10e89359ebef140366a86b1bae48ab515ac235bf052565',
};

/// Do not count speaker sigla as Greek words or join different speeches.
Iterable<List<String>> turns(String file) sync* {
  final marker = RegExp(r'(?<!\p{L})[Α-Ω]{2,5}\.', unicode: true);
  final word = RegExp(r'\p{L}[\p{L}\p{M}]*', unicode: true);
  final greek = RegExp(r'^[\p{Script=Greek}\p{M}]+$', unicode: true);
  for (final row in jsonDecode(file) as List<dynamic>) {
    final text = (row as Map<String, dynamic>)['text'] as String;
    for (final turn in text.split(marker)) {
      final tokens = [
        for (final m in word.allMatches(turn))
          if (greek.hasMatch(m[0]!)) m[0]!,
      ];
      if (tokens.isNotEmpty) yield tokens;
    }
  }
}

Future<void> main(List<String> args) async {
  final seen = <String>{};
  for (final entry in revisions.entries) {
    final data = await File('${args.single}/${entry.key}.json').readAsBytes();
    if (sha256.convert(data).toString() != entry.value) {
      throw FormatException('Unexpected revision of ${entry.key}');
    }
    final sections = turns(utf8.decode(data)).toList();
    for (var width = 6; width <= 9; width++) {
      var total = 0, duplicates = 0, ordinary = 0, mixed = 0;
      for (final line in windows(sections, width)) {
        if (!seen.add(fold(line, 'grc'))) {
          duplicates++;
          continue;
        }
        total++;
        if (scanGreekHexameter(line).resolved) ordinary++;
        if (scanGreekHexameter(line, mixedText: true).resolved) mixed++;
      }
      stdout.writeln(
        jsonEncode({
          'work': entry.key,
          'revision': entry.value,
          'width': width,
          'windows': total,
          'duplicates': duplicates,
          'ordinary': ordinary,
          'mixed': mixed,
        }),
      );
    }
  }
}
