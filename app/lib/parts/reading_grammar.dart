import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';

import '../words/words.dart';

/// UD stores word class separately. Biblical codes often include it in
/// the parse. Keep the edition language of each individual segment.
String readingGrammar(String language, String? pos, String? morph, {bool withCode = false}) {
  final kind = pos == null || wordClassOf(pos).isEmpty ? '' : explainWordClass(pos);
  final code = morph?.trim() ?? '';
  final meaning = code.isEmpty ? null : explainMorphology(code, language);
  final showClass =
      kind.isNotEmpty &&
      (meaning == null ||
          meaning.isEmpty ||
          code.contains('=') ||
          !(meaning == kind || meaning.startsWith('$kind,') || meaning.startsWith('$kind ')));
  final parts = <String>[
    if (showClass) trGrammar(kind),
    if (meaning != null && meaning.isNotEmpty)
      trGrammar(meaning)
    else if (code.isNotEmpty && code != pos)
      code,
  ];
  final label = parts.join(', ');
  if (withCode && meaning != null && !code.contains('=') && code.length <= 12 && label != code) {
    return '$label ($code)';
  }
  return label;
}

/// Return features from a single ranked reading, including the reader's
/// saved choice. Never combine one candidate's voice with another's root.
String camelFeatures(Json candidate, {List<Json>? alternatives}) {
  final gender = alternatives == null
      ? candidate['gen']
      : arabicPreviewGender(candidate, alternatives);
  final verb = candidate['pos'] == 'verb';
  final diac = candidate['diac'];
  final lex = candidate['lex'];
  // Older packs lack per/asp. Require a fully marked indicative ending,
  // a distinct lemma and CAMeL's agreement before interpreting yāʾ.
  final third =
      verb &&
      candidate['asp'] == null &&
      candidate['per'] == null &&
      gender == 'm' &&
      candidate['num'] == 's' &&
      candidate['mod'] == 'i' &&
      diac is String &&
      (diac.startsWith('يَ') || diac.startsWith('يُ')) &&
      diac.endsWith('ُ') &&
      lex is String &&
      lex.isNotEmpty &&
      !lex.startsWith('ي');
  final past =
      verb &&
      candidate['asp'] == null &&
      candidate['per'] == null &&
      gender == 'm' &&
      candidate['num'] == 's' &&
      candidate['vox'] == 'a' &&
      diac is String &&
      lex is String &&
      lex.isNotEmpty &&
      diac == '$lexَ';
  return [
    if (candidate['pos'] case final String pos) trGrammar(explainWordClass(wordClassOf(pos))),
    if (verb)
      switch (candidate['asp']) {
        'i' => trGrammar('imperfective'),
        'p' => trGrammar('perfective'),
        'c' => trGrammar('imperative'),
        _ when third => trGrammar('imperfective'),
        _ when past => trGrammar('perfective'),
        _ => '',
      },
    if (third || (candidate['asp'] == 'i' && candidate['mod'] == 'i')) trGrammar('indicative'),
    if (verb && (third || past))
      trGrammar('3rd person')
    else if (verb && const {'1', '2', '3'}.contains(candidate['per']))
      trGrammar(explainFeatures("Person=${candidate['per']}")),
    if (arabicVerbMood(candidate) case final mood?) trGrammar(mood),
    if (candidate['pos'] == 'verb' && candidate['vox'] == 'a') trGrammar('active'),
    if (candidate['pos'] == 'verb' && candidate['vox'] == 'p') trGrammar('passive'),
    if (gender == 'm') trGrammar('masculine'),
    if (gender == 'f') trGrammar('feminine'),
    if (candidate['num'] == 's') trGrammar('singular'),
    if (candidate['num'] == 'd') trGrammar('dual'),
    if (candidate['num'] == 'p') trGrammar('plural'),
    if (candidate['cas'] == 'n') trGrammar('nominative'),
    if (candidate['cas'] == 'a') trGrammar('accusative'),
    if (candidate['cas'] == 'g') trGrammar('genitive'),
  ].where((part) => part.isNotEmpty).join(' · ');
}
