import 'dart:convert';

import 'package:folio_core/folio_core.dart';

// Shared with CrispEmbed tools/arabic_morph and CrispOffice.
import 'classical_glossary.dart';

/// Use the chosen reading when present, otherwise the first proposed lemma.
/// Fall back to the spelling for texts without a morphology layer.
Iterable<String> arabicTermKeys(Pack pack, int token) sync* {
  final surface = pack.layer('text')!.value(token);
  final word = normalizeArabic(surface);
  yield word;
  final raw = pack.layer('camelCandidates')?.value(token);
  if (raw != null && raw.isNotEmpty) {
    final chosen = AddedMarks.of(pack, token)?.chosen == true ? shownWholeWord(pack, token) : null;
    try {
      final rows = jsonDecode(raw);
      if (rows is List) {
        final proposal = rows
            .whereType<Map<String, dynamic>>()
            .where((row) => chosen == null || sameArabicReading(row['diac'], chosen))
            .firstOrNull;
        if (proposal?['lex'] case final String lemma) yield normalizeArabic(lemma);
      }
    } on FormatException {
      // An optional annotation can be damaged independently of the text.
    }
  }
  final stem = word.replaceFirst(_article, '');
  if (stem != word) yield stem;
}

final _article = RegExp(r'^[وف]?[بك]?ال(?=.{3})');

Map<String, String> arabicTranslationHints(Pack pack, int passage, Map<String, String> glossary) {
  final hints = <String, String>{};
  final explicit = glossary.keys.map(normalizeArabic).toSet();
  for (var t = pack.start(passage); t < pack.end(passage) && hints.length < 20; t++) {
    final keys = arabicTermKeys(pack, t).toSet();
    if (keys.any(explicit.contains)) continue;
    for (final key in keys) {
      if (classicalArabicGloss(key) case final rendering?) {
        hints[pack.layer('text')!.value(t)] = rendering;
        break;
      }
    }
  }
  return hints;
}
