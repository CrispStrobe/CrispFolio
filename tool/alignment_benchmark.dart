import 'dart:math';

import 'package:folio_core/folio_core.dart';

/// Synthetic regression benchmark for the generic passage aligner.
///
///     dart run tool/alignment_benchmark.dart
///
/// Each scenario makes a source with one ref per passage and a translation
/// divided differently, with reordered words, a different invented lexicon,
/// missing passages, extra unrelated passages and noisy tokens. It prints the
/// share of translation tokens put into the right source passage and the share
/// of exact passage boundaries, with and without anchors.
void main() {
  final random = Random(20261225);
  final scenarios = [for (var i = 0; i < 6; i++) _scenario(random, anchors: i.isOdd)];
  for (final (i, result) in scenarios.indexed) {
    final anchorText = i.isOdd ? 'with anchors' : 'no anchors';
    print(
      'scenario ${i + 1} ($anchorText): ${result.right}/${result.total} tokens right '
      '(${(100 * result.right / result.total).toStringAsFixed(1)}%), '
      '${result.boundaries}/${result.exact} passages exact, '
      'matched ${(100 * result.matched).toStringAsFixed(1)}%, '
      'reliable ${result.reliable}',
    );
  }
}

typedef _Score = ({int right, int total, int boundaries, int exact, double matched, bool reliable});

Pack _pack(String id, String language, List<String> passages, List<int>? refOf) {
  final b = PackBuilder(
    PackInfo(
      id: id,
      title: id,
      language: language,
      licence: Licence.parse('CC0-1.0'),
      attribution: 'synthetic',
      source: 'synthetic',
      references: 'plain',
    ),
  );
  for (var p = 0; p < passages.length; p++) {
    b.passage(refOf == null ? '${p + 1}' : '${refOf[p] + 1}');
    final words = passages[p].split(' ').where((w) => w.isNotEmpty).toList();
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      final stop = w.endsWith('.');
      b.token(
        stop ? w.substring(0, w.length - 1) : w,
        after: '${stop ? '.' : ''}${i + 1 == words.length ? '' : ' '}',
      );
    }
  }
  return Pack.open(b.build());
}

_Score _scenario(Random random, {required bool anchors}) {
  const n = 120;
  final lexicon = [for (var i = 0; i < 160; i++) 'w$i'];
  final translated = [for (var i = 0; i < 160; i++) 't${(i * 37) % 160}'];
  final source = <String>[];
  for (var p = 0; p < n; p++) {
    final count = 4 + random.nextInt(9);
    source.add([for (var k = 0; k < count; k++) lexicon[random.nextInt(lexicon.length)]].join(' '));
  }
  // The translation is reversed word by word, with a different invented
  // lexicon; every tenth word gets a typo; some passages are missing.
  final target = <String>[];
  final targetTruth = <List<int>>[];
  for (var p = 0; p < n; p++) {
    if (p % 23 == 11) continue;
    final words = source[p].split(' ').reversed.map((w) {
      final id = int.parse(w.substring(1));
      return random.nextInt(10) == 0 ? translated[id].replaceRange(1, 2, 'x') : translated[id];
    }).toList();
    target.add('${words.join(' ')}.');
    targetTruth.add(List.filled(words.length, p + 1));
    if (p % 17 == 5) {
      final extra = List.generate(5, (_) => 't${random.nextInt(160)}').join(' ');
      target.add('$extra.');
      targetTruth.add(List.filled(5, -1));
    }
  }
  // Uneven translation passages of three pieces, so passages are not 1:1.
  final merged = <String>[];
  final mergedTruth = <int>[];
  for (var i = 0; i < target.length; i += 3) {
    final end = min(i + 3, target.length);
    merged.add(target.sublist(i, end).join(' '));
    for (final row in targetTruth.sublist(i, end)) {
      mergedTruth.addAll(row);
    }
  }
  final s = _pack('synthetic-source', 'la', source, null);
  final t = _pack('synthetic-translation', 'de', merged, null);
  final anchorList = <MatchAnchor>[];
  if (anchors) {
    for (var p = 0; p < n; p += 25) {
      final at = mergedTruth.indexOf(p + 1);
      if (at >= 0) anchorList.add(MatchAnchor(s.start(p), at));
    }
  }
  final matcher = TextMatcher(s, t, anchors: anchorList)..run().forEach((_) {});
  final made = Pack.open(matcher.build(id: 'aligned'));
  var right = 0, boundaries = 0, exact = 0;
  var last = -1;
  for (var token = 0; token < made.tokenCount; token++) {
    final ref = int.tryParse(made.refs[made.passageOf(token)]) ?? 0;
    final want = token < mergedTruth.length ? mergedTruth[token] : -1;
    if (ref == want) right++;
    if (ref != last) {
      boundaries++;
      if (ref == want) exact++;
      last = ref;
    }
  }
  return (
    right: right,
    total: made.tokenCount,
    boundaries: boundaries,
    exact: exact,
    matched: matcher.matched,
    reliable: matcher.reliable,
  );
}
