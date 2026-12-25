import 'dart:io';
import 'dart:math' as math;

import 'package:folio_core/folio_core.dart';

/// Compares a scan whose misread words were corrected with the same work as people typed
/// or proofread it, word by word, and says how many words were right before and after.
///
///     folio get migne-latina.122 migne-carolingian.eriugena-de-divisione-naturae …
///     folio correct migne-latina.122 --from=<texts without the one to compare with>
///     dart run tool/correction_benchmark.dart migne-latina.122-corrected \
///       migne-carolingian.eriugena-de-divisione-naturae
///
/// The scan may hold more than that work. Only stretches are compared where three words
/// that both have once stand in the same order; so what is quite illegible does not count.
void main(List<String> arguments) {
  final home = Platform.environment['FOLIO_HOME'] ?? '${Platform.environment['HOME']}/.crispfolio';
  final [scan, clean] = [
    for (final id in arguments) _words(Pack.open(File('$home/$id.folio').readAsBytesSync())),
  ];
  final counts = <String, int>{}, samples = <String, List<String>>{};
  final seen = <int>{};
  void compare(int i, int j) {
    if (!seen.add(i)) return;
    final (:text, :read) = scan[i];
    final right = _plain(clean[j].text);
    final now = _plain(text) == right;
    final what = switch (read) {
      '' => now ? 'right' : 'missed',
      _ when now => 'corrected',
      _ when _plain(read) == right => 'spoilt',
      _ => 'changed, but still wrong',
    };
    counts.update(what, (n) => n + 1, ifAbsent: () => 1);
    if (!now) {
      (samples[what] ??= []).add('${read.isEmpty ? '' : '$read → '}$text [${clean[j].text}]');
    }
  }

  final common = _common(_threes(scan), _threes(clean));
  for (var k = 0; k + 1 < common.length; k++) {
    final (i, j) = common[k];
    final (nextI, nextJ) = common[k + 1];
    final same = nextI - i == nextJ - j && nextI - i < 14 ? nextI - i : 0;
    for (var d = 0; d < math.max(3, same); d++) {
      compare(i + d, j + d);
    }
  }
  int n(String what) => counts[what] ?? 0;
  final all = counts.values.fold(0, (a, b) => a + b);
  final changed = n('corrected') + n('spoilt') + n('changed, but still wrong');
  String share(int part, int of) => '${(100 * part / math.max(1, of)).toStringAsFixed(1)} %';
  stdout
    ..writeln('$all words compared: $counts')
    ..writeln(
      'right before ${share(n('right') + n('spoilt'), all)}, after '
      '${share(n('right') + n('corrected'), all)}; ${share(n('corrected'), changed)} '
      'of the corrections are right',
    );
  samples.forEach((what, list) {
    list.shuffle(math.Random(4));
    stdout.writeln('$what: ${list.take(15).join('; ')}');
  });
}

typedef _Word = ({String text, String read});

List<_Word> _words(Pack pack) {
  final text = pack.layer('text')!, read = pack.layer(misreadLayer);
  return [
    for (var t = 0; t < pack.tokenCount; t++)
      if (_plain(text.value(t)).isNotEmpty) (text: text.value(t), read: read?.value(t) ?? ''),
  ];
}

/// Editions differ in how they write these, and it is no mistake.
String _plain(String word) => word
    .toLowerCase()
    .replaceAll('æ', 'ae')
    .replaceAll('œ', 'oe')
    .replaceAll('j', 'i')
    .replaceAll('v', 'u')
    .replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

/// Where each three words begin that [words] have only once.
Map<String, int> _threes(List<_Word> words) {
  final at = <String, int>{};
  for (var i = 0; i + 3 <= words.length; i++) {
    final three = [for (var k = i; k < i + 3; k++) _plain(words[k].text)].join(' ');
    at.update(three, (_) => -1, ifAbsent: () => i);
  }
  return at..removeWhere((_, i) => i < 0);
}

/// The places that both have, as many as there are in the same order.
List<(int, int)> _common(Map<String, int> a, Map<String, int> b) {
  final pairs = [
    for (final MapEntry(key: three, value: i) in a.entries)
      if (b[three] case final j?) (i, j),
  ]..sort((x, y) => x.$1 - y.$1);
  final ends = <int>[], before = List.filled(pairs.length, -1);
  for (var k = 0; k < pairs.length; k++) {
    var low = 0, high = ends.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (pairs[ends[middle]].$2 < pairs[k].$2) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    if (low > 0) before[k] = ends[low - 1];
    low == ends.length ? ends.add(k) : ends[low] = k;
  }
  final out = <(int, int)>[];
  for (var k = ends.isEmpty ? -1 : ends.last; k >= 0; k = before[k]) {
    out.add(pairs[k]);
  }
  return out.reversed.toList();
}
