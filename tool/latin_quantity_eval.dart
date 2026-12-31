import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

/// Compare macrons against explicit observations. Unmarked textbook vowels
/// may reflect editorial omissions, so count discrepancies separately.
void main(List<String> args) {
  final predicted = args.contains('--predict');
  args = args.where((a) => a != '--predict').toList();
  final cache = <String, String>{};
  var total = 0, long = 0, marked = 0, agree = 0;
  final differences = <String, int>{};
  void check(String word, int i, String mark) {
    final display = cache.putIfAbsent(
      word,
      () => predicted
          ? latinQuantityPrediction(word, latinReadings(word))
          : latinQuantityConsensus(word, latinReadings(word)),
    );
    if (display.length != word.length || fold(display, 'la') != fold(word, 'la')) {
      throw StateError('Changed spelling of $word');
    }
    total++;
    if ('āēīōūȳ'.contains(mark)) long++;
    if (display[i] == word[i]) return;
    marked++;
    if (display[i] == mark) {
      agree++;
    } else {
      differences.update('$word/$display/$i', (n) => n + 1, ifAbsent: () => 1);
    }
  }

  void report(String label) {
    print('$label: $total observations, $long long, $marked marked, $agree agree');
    print(differences.entries.take(24).join(', '));
    total = long = marked = agree = 0;
    differences.clear();
  }

  void sample(String path, String label) {
    for (final line in File(path).readAsLinesSync()) {
      final row = jsonDecode(line) as Map<String, dynamic>;
      check(row['form'] as String, row['index'] as int, row['mark'] as String);
    }
    report(label);
  }

  sample(args[0], 'Verse');
  final bytes = File(args[1]).readAsBytesSync();
  if (sha256.convert(bytes).toString() !=
      '4502c4abc390948867b32fbd1257e0f609fc8a9b1eda65bbdde824ee8a11bf12') {
    throw FormatException('Expected the pinned Gutenberg 18251 text');
  }
  final prose = utf8
      .decode(bytes)
      .replaceAll('\r', '')
      .split('LIII.[1] THE INFANT HERCULES')
      .last
      .split('P. CORNELIUS LENTULUS: THE STORY')
      .first;
  const marks = 'āēīōūȳ', vowels = 'aeiouy';
  for (final p in prose.split(RegExp(r'\n\n+'))) {
    if (p.startsWith(' ') || p == p.toUpperCase()) continue;
    for (final m in RegExp(r'[a-zāēīōūȳ]+').allMatches(p.toLowerCase())) {
      final gold = m[0]!;
      final plain = gold
          .split('')
          .map((c) => marks.contains(c) ? vowels[marks.indexOf(c)] : c)
          .join();
      for (var i = 0; i < plain.length; i++) {
        if (vowels.contains(plain[i])) check(plain, i, gold[i]);
      }
    }
  }
  report('Prose');
  for (final path in args.skip(2)) {
    sample(path, path);
  }
}
