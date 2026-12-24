import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// The stem fields of a dictionary line of Whitaker's WORDS.
const _stemWidth = 19;

/// Imports the dictionary of Whitaker's WORDS (`DICTLINE.GEN`).
///
/// The source only gives stems and the number of an inflection. The headword is
/// made from them, so that `am-` of the first conjugation is found as `amo`.
/// Each entry becomes a passage named by its headword and its word class.
ImportResult importWordsLexicon(String source, PackInfo info) {
  final pack = PackBuilder(info);
  final result = ImportResult(pack);
  for (final raw in source.split('\n')) {
    if (raw.trim().isEmpty) continue;
    final line = raw.padRight(110);
    final stems = [
      for (var i = 0; i < 4; i++) line.substring(i * _stemWidth, (i + 1) * _stemWidth).trim(),
    ];
    final codes = line.substring(4 * _stemWidth, 100).trim().split(RegExp(r'\s+'));
    final headword = headwordOf(stems, codes);
    if (headword.isEmpty) {
      result.warn('entry without a stem');
      continue;
    }
    final meaning = line.substring(110).trim();
    final pos = codes.first, inflected = const {'N', 'ADJ', 'V', 'PRON', 'NUM'}.contains(pos);
    final number = inflected ? codes.elementAtOrNull(1) ?? '' : '';
    // `N 1 F`: the variant of the inflection says nothing to a reader.
    final kind = codes.elementAtOrNull(inflected ? 3 : 1) ?? '';
    pack.passage('$headword#${pos.isEmpty ? 'x' : pos}$number');
    pack.annotations.add(
      Annotation('head', pack.tokenCount, pack.tokenCount, {
        'text': headword,
        'morph': [
          pos,
          number,
          if (!const {'X', 'POS'}.contains(kind)) kind,
        ].where((s) => s.isNotEmpty).join(' '),
        'gloss': meaning,
      }),
    );
    pack.token(headword, layers: {'lemma': headword, 'pos': pos, 'gloss': meaning});
    for (final m in RegExp(r'(\S+)(\s*)').allMatches(meaning)) {
      pack.token(m[1]!, after: m[2]!);
    }
  }
  return result;
}

/// The endings of the headword for each inflection and its variant. Where there
/// is none, the first stem is the headword already, as in `rex` and `puer`.
const _endings = {
  'N 1 1': 'a', 'N 1 6': 'e', 'N 1 7': 'es', 'N 1 8': 'as', //
  'N 2 1': 'us', 'N 2 2': 'um', 'N 2 4': 'us', 'N 2 5': 'us', 'N 2 6': 'os', 'N 2 7': 'os',
  'N 2 8': 'on', 'N 2 9': 'us', 'N 4 1': 'us', 'N 4 2': 'u', 'N 4 3': 'us', 'N 5 1': 'es',
  'ADJ 1 1': 'us', 'ADJ 1 3': 'us', 'ADJ 1 5': 'us', 'ADJ 2 6': 'os', 'ADJ 2 7': 'os',
  'ADJ 2 8': 'os', 'ADJ 3 2': 'is',
  'V 1 1': 'o', 'V 2 1': 'eo', 'V 3 1': 'o', 'V 3 2': 'o', 'V 3 3': 'o', 'V 3 4': 'o',
  'V 5 1': 'um', 'V 6 1': 'o', 'V 6 2': 'o', 'V 7 1': 'o', 'V 7 3': 'o',
};
const _impersonal = {'1': 'at', '2': 'et', '3': 'it', '6': 'it'};

/// The form under which a dictionary has the word, from its four [stems] and
/// the codes for its class, inflection, variant and kind: `N 1 1 F`.
String headwordOf(List<String> stems, List<String> codes) {
  final first = stems.where((s) => s.isNotEmpty && s != 'zzz').firstOrNull ?? '';
  if (first.isEmpty) return '';
  final kind = codes.elementAtOrNull(3) ?? '';
  final way = codes.take(3).join(' ');
  if (codes.first == 'ADJ' && kind == 'COMP') return '${first}or';
  if (codes.first == 'ADJ' && kind == 'SUPER') return '${first}mus';
  if (way == 'N 2 4' && kind == 'N') return '${first}um';
  if (way == 'NUM 1 4' && kind != 'ORD') return '${first}i';
  if (codes.first != 'V') return '$first${_endings[way] ?? ''}';
  // Memini and its like have only the perfect.
  if (kind == 'PERFDEF' || stems.first == 'zzz') {
    return stems.length > 2 && stems[2].isNotEmpty && stems[2] != 'zzz' ? '${stems[2]}i' : first;
  }
  if (kind == 'IMPERS') return '$first${_impersonal[codes[1]] ?? ''}';
  final ending = _endings[way] ?? '';
  return '$first$ending${kind == 'DEP' && ending.endsWith('o') ? 'r' : ''}';
}
