import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';

/// Letters that take up space: marks stand above or below others.
int widthOf(String s) => s.runes.where((r) => !isMark(r)).length;

/// Letters that are read from the right.
final _fromRight = RegExp('[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]');

/// [s] for a line that is read from the left. Without the marks, words from
/// the right that follow each other would be shown in the opposite order.
String _fenced(String s) => _fromRight.hasMatch(s) ? '\u200E$s\u200E' : s;

String _padded(String s, int width) => _fenced(s) + ' ' * math.max(0, width - widthOf(s));

/// Words with what stands below them, broken into lines like running text. Each
/// of [words] has the same number of rows; rows that are always empty are left
/// out. Terminals differ in how they turn right-to-left scripts, so those get
/// one word on each line.
List<String> wordColumns(List<List<String>> words, {required bool rightToLeft, int width = 100}) {
  if (words.isEmpty) return const [];
  final used = [
    for (var k = 0; k < words.first.length; k++)
      if (words.any((w) => w[k].isNotEmpty)) k,
  ];
  if (rightToLeft) {
    return [
      for (final w in words) [for (final k in used) w[k].isEmpty ? '–' : w[k]].join('  |  '),
    ];
  }
  final out = <String>[];
  for (final group in wordLines(words, width: width)) {
    if (out.isNotEmpty) out.add('');
    final widths = [
      for (final w in group) [for (final k in used) widthOf(w[k])].reduce(math.max),
    ];
    for (final k in used) {
      out.add(
        [for (final (i, w) in group.indexed) _padded(w[k], widths[i])].join('  ').trimRight(),
      );
    }
  }
  return out;
}

/// Divides [words] into lines of at most [width] letters.
Iterable<List<List<String>>> wordLines(List<List<String>> words, {int width = 100}) sync* {
  var line = <List<String>>[], length = 0;
  for (final w in words) {
    final wide = w.map(widthOf).fold(0, math.max) + 2;
    if (line.isNotEmpty && length + wide > width) {
      yield line;
      line = [];
      length = 0;
    }
    line.add(w);
    length += wide;
  }
  if (line.isNotEmpty) yield line;
}

/// Two texts in columns of [width] letters. Each pair begins on the same line.
List<String> textColumns(List<(String, String)> pairs, {int width = 48}) => [
  for (final (left, right) in pairs)
    ...() {
      final a = _wrap(left, width), b = _wrap(right, width);
      return [
        for (var i = 0; i < math.max(a.length, b.length); i++)
          '${_padded(i < a.length ? a[i] : '', width)}   ${i < b.length ? b[i] : ''}'.trimRight(),
      ];
    }(),
];

List<String> _wrap(String text, int width) {
  final out = <String>[];
  var line = '';
  for (final word in text.split(RegExp(r'\s+'))) {
    if (line.isNotEmpty && widthOf(line) + 1 + widthOf(word) > width) {
      out.add(line);
      line = '';
    }
    line = line.isEmpty ? word : '$line $word';
  }
  return out..add(line);
}
