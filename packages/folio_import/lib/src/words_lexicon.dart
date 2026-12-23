import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// The stem fields of a dictionary line of Whitaker's WORDS.
const _stemWidth = 19;

/// Imports the dictionary of Whitaker's WORDS (`DICTLINE.GEN`).
///
/// Each entry becomes a passage named by its stem and its part of speech. The
/// inflections of WORDS are a program of their own and are not here yet, so
/// the headword is the stem the source gives, not the form a dictionary would
/// print; the meaning is complete.
ImportResult importWordsLexicon(String source, PackInfo info) {
  final pack = PackBuilder(info);
  final warnings = <String, int>{};
  void warn(String problem) => warnings.update(problem, (n) => n + 1, ifAbsent: () => 1);

  for (final raw in source.split('\n')) {
    if (raw.trim().isEmpty) continue;
    final line = raw.padRight(110);
    final stems = [
      for (var i = 0; i < 4; i++) line.substring(i * _stemWidth, (i + 1) * _stemWidth).trim(),
    ];
    final stem = stems.firstWhere((s) => s.isNotEmpty && s != 'zzz', orElse: () => '');
    if (stem.isEmpty) {
      warn('entry without a stem');
      continue;
    }
    final pos = line.substring(76, 80).trim();
    final declension = line.substring(81, 84).trim();
    final gender = line.substring(86, 88).trim();
    final meaning = line.substring(110).trim();
    final morph = [pos, declension, gender].where((s) => s.isNotEmpty).join(' ');
    pack.passage('$stem#${pos.isEmpty ? 'x' : pos}${declension.replaceAll(' ', '')}');
    pack.annotations.add(
      Annotation('head', pack.tokenCount, pack.tokenCount, {
        'text': stem,
        'morph': morph,
        'gloss': meaning,
      }),
    );
    pack.token(stem, layers: {'lemma': stem, 'pos': pos, 'gloss': meaning});
    for (final m in RegExp(r'(\S+)(\s*)').allMatches(meaning)) {
      pack.token(m[1]!, after: m[2]!);
    }
  }
  return ImportResult(pack, warnings);
}
