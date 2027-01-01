/// Reversible reading companions for Latin OCR packs with physical line anchors.
library;

import 'dart:typed_data';

import 'package:crisp_language/classical.dart' show lookupLatin;
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'src/tokenise.dart';

const duxPrints = {
  'maimonides-dux-1520-bamberg': (6, 226),
  'maimonides-dux-1520-munich': (8, 228),
  'maimonides-dux-1520-regensburg': (10, 230),
  'maimonides-dux-1520-paris': (1, 264),
};

final _ref = RegExp(r'^(\d+)([a-z]*)\.(\d+)$');
final _left = RegExp(r'(\p{L}[\p{L}\p{M}]*)([¬⸗‐\u00ad-]?)$', unicode: true);
final _right = RegExp(r'^(\p{Ll}[\p{L}\p{M}]*)', unicode: true);
final _word = RegExp(r'\p{L}[\p{L}\p{M}]*', unicode: true);
final _heading = RegExp(r'(^¶|^cap[it]*\.?\s+[ivxlcdm0-9]+\b|\bcapitulum\b)', caseSensitive: false);

String _key(String s) =>
    s.toLowerCase().replaceAll('ſ', 's').replaceAll('æ', 'ae').replaceAll('œ', 'oe');

/// Only remove a single printed sign, never amend letters or expand abbreviations.
enum LatinBoundary { space, division, hyphen, inferred }

class LatinEvidence {
  LatinEvidence(Iterable<String> lines) {
    for (final line in lines) {
      for (final m in _word.allMatches(line)) {
        // Only count internal tokens, independent of the breaks being decided.
        if (m.start == 0 || m.end == line.length) continue;
        final key = _key(m[0]!);
        _counts[key] = (_counts[key] ?? 0) + 1;
      }
    }
  }

  final _counts = <String, int>{};
  final _known = <String, bool>{};

  bool _wordForm(String s) => _known.putIfAbsent(s, () => lookupLatin(s).isNotEmpty);

  LatinBoundary decide(String previous, String next) {
    final a = _left.firstMatch(previous);
    final b = _right.firstMatch(next);
    if (a == null || b == null) return LatinBoundary.space;
    final sign = a[2]!;
    if (sign == '¬' || sign == '⸗' || sign == '\u00ad') return LatinBoundary.division;
    final x = _key(a[1]!);
    final y = _key(b[1]!);
    final joined = '$x$y';
    final count = _counts[joined] ?? 0;
    if (sign.isNotEmpty) {
      return count > 0 || _wordForm(joined) ? LatinBoundary.hyphen : LatinBoundary.space;
    }
    if (x.length < 2 || y.length < 2 || joined.length < 5 || joined.length > 32) {
      return LatinBoundary.space;
    }
    final nx = _counts[x] ?? 0;
    final ny = _counts[y] ?? 0;
    // A word that is technically a Latin form may be absent from this author.
    // Require stronger evidence if both halves have morphological readings.
    // Even OCR fragments recur. Strong intact evidence must dominate the
    // rarer fragment, and cannot override two frequent words.
    final rare = nx < ny ? nx : ny;
    if (rare >= 2 && (rare > 10 || count < 10 * rare)) return LatinBoundary.space;
    if (count == 0 && (nx > 0 || ny > 0)) return LatinBoundary.space;
    if (count < 4 && !_wordForm(joined)) return LatinBoundary.space;
    if ((nx >= 2 || _wordForm(x)) && (ny >= 2 || _wordForm(y))) {
      if (count < 2 || (rare > 0 && count < 10 * rare)) return LatinBoundary.space;
      if (const {'in', 'et', 'ad', 'de', 'ex', 'ab', 'per', 'cum', 'non'}.contains(x)) {
        return LatinBoundary.space;
      }
    }
    return LatinBoundary.inferred;
  }
}

Uint8List latinReadingFromBytes(Uint8List bytes) => buildLatinReading(Pack.open(bytes));

bool hasLatinLines(Pack source) =>
    source.info.language == 'la' &&
    source.annotations.any((a) => a.type == 'line' && a.data['region'] == 'MainZone');

String latinReadingId(Pack source) =>
    '${source.info.id}-reading-v1-${sha256.convert(source.bytes).toString().substring(0, 16)}';

/// A distinct edition. References are the first source line of each reading block.
/// Each line annotation stores its UTF-16 offset, removal and source reference.
Uint8List buildLatinReading(Pack source) {
  if (!hasLatinLines(source)) throw ArgumentError('Expected Latin OCR line annotations');
  final info = source.info;
  final pack = PackBuilder(
    PackInfo.fromJson({
      ...info.toJson(),
      'id': latinReadingId(source),
      'title': '${info.title} (continuous OCR)',
      'notes': [
        ...info.notes,
        'Inferred reading blocks from ${info.id}. Consult original for scans and annotations.',
      ],
    }),
  );
  final lines = List.generate(source.passageCount, (i) => source.passageText(i).trim());
  final evidence = LatinEvidence(lines);
  final main = <int, Annotation>{};
  for (final a in source.annotations) {
    if (a.type != 'line' || a.start >= a.end || a.data['region'] != 'MainZone') continue;
    final p = source.passageOf(a.start);
    if (source.start(p) == a.start && source.end(p) == a.end) main[p] = a;
  }
  final range = duxPrints[info.id];
  bool explicitJoin(int i) {
    final word = main[i - 1]?.data['joinAfter'];
    if (word == null || word.isEmpty || main[i]?.data['joinBefore'] != word) return false;
    final a = _left.firstMatch(lines[i - 1]);
    final b = _right.firstMatch(lines[i]);
    return a != null && b != null && a[1]! + b[1]! == word;
  }

  bool follows(int i) {
    if (!main.containsKey(i - 1) || !main.containsKey(i)) return false;
    final a = _ref.firstMatch(source.refs[i - 1]);
    final b = _ref.firstMatch(source.refs[i]);
    if (a == null ||
        b == null ||
        a[1] != b[1] ||
        a[2] != b[2] ||
        int.parse(a[3]!) + 1 != int.parse(b[3]!)) {
      return false;
    }
    final page = int.parse(b[1]!);
    if (range != null && (page < range.$1 || page > range.$2)) return false;
    if (explicitJoin(i)) return true;
    final left = lines[i - 1];
    final right = lines[i];
    if (left.length < 35 ||
        right.length < 10 ||
        _heading.hasMatch(left) ||
        _heading.hasMatch(right)) {
      return false;
    }
    return true;
  }

  for (var start = 0; start < lines.length;) {
    var end = start + 1;
    var text = lines[start];
    final offsets = [0];
    final decisions = [LatinBoundary.space];
    while (end < lines.length && follows(end)) {
      final decision = explicitJoin(end)
          ? (_left.firstMatch(lines[end - 1])![2]!.isEmpty
                ? LatinBoundary.inferred
                : LatinBoundary.division)
          : evidence.decide(lines[end - 1], lines[end]);
      if (decision == LatinBoundary.space) {
        text += ' ';
      } else if (decision != LatinBoundary.inferred) {
        text = text.substring(0, text.length - 1);
      }
      decisions.add(decision);
      offsets.add(text.length);
      text += lines[end++];
    }
    final tokens = addPassage(pack, source.refs[start], text, marks: offsets);
    for (var j = 0; j < tokens.length; j++) {
      final p = start + j;
      final decision = decisions[j];
      final cut = decision == LatinBoundary.division || decision == LatinBoundary.hyphen;
      final next = j + 1 < tokens.length ? tokens[j + 1] : pack.tokenCount;
      pack.annotations.add(
        Annotation(
          'source-line',
          tokens[j],
          j + 1 < tokens.length && decisions[j + 1] != LatinBoundary.space && next < pack.tokenCount
              ? next + 1
              : next,
          {
            'source': info.id,
            if (j > 0 && explicitJoin(p)) 'evidence': 'ALTO',
            'ref': source.refs[p],
            'offset': '${offsets[j]}',
            'boundary': j == 0 ? 'block' : decision.name,
            if (cut) 'removed': lines[p - 1].substring(lines[p - 1].length - 1),
          },
        ),
      );
    }
    start = end;
  }
  return pack.build();
}
