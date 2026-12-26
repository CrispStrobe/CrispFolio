/// Printed primary breaks, independent of the scanner and Hypotactic.
/// F. C. Babbitt, A Grammar of Attic and Ionic Greek (1902), §701.2
/// C. E. Bennett, New Latin Grammar (1918), §368.3a–c
/// Public-domain examples, without foot separators, punctuation or stress
/// marks. For Bennett b the second-foot companion is not the primary cut.
library;

import 'dart:convert';
import 'dart:io';
import 'package:folio_core/folio_core.dart';

typedef Pause = ({String ref, String language, String line, int word, int foot, int offset});

// Word indices are zero-based. Foot and syllable offsets start at one.
const pauses = <Pause>[
  (
    ref: 'Babbitt 701.2.1',
    language: 'grc',
    line: 'μῆνιν ἄειδε θεὰ Πηληϊάδεω Ἀχιλῆος',
    word: 2,
    foot: 3,
    offset: 1,
  ),
  (
    ref: 'Babbitt 701.2.2',
    language: 'grc',
    line: 'ἄνδρα μοι ἔννεπε Μοῦσα πολύτροπον ὃς μάλα πολλά',
    word: 3,
    foot: 3,
    offset: 2,
  ),
  (
    ref: 'Babbitt 701.2.3',
    language: 'grc',
    line: 'τίπτ’ αὖτ’ αἰγιόχοιο Διὸς τέκος εἰλήλουθας',
    word: 2,
    foot: 3,
    offset: 2,
  ),
  (
    ref: 'Babbitt 701.2.4',
    language: 'grc',
    line: 'ἣ δ’ ἀέκουσ’ ἅμα τοῖσι γυνὴ κίεν αὐτὰρ Ἀχιλλεύς',
    word: 4,
    foot: 3,
    offset: 2,
  ),
  (
    ref: 'Bennett 368.3a',
    language: 'la',
    line: 'arma virumque cano Trojae qui primus ab oris',
    word: 2,
    foot: 3,
    offset: 1,
  ),
  (
    ref: 'Bennett 368.3b',
    language: 'la',
    line: 'inde toro pater Aeneas sic orsus ab alto est',
    word: 3,
    foot: 4,
    offset: 1,
  ),
  (
    ref: 'Bennett 368.3c',
    language: 'la',
    line: 'O passi graviora dabit deus his quoque finem',
    word: 2,
    foot: 3,
    offset: 2,
  ),
];

// Monro, A Grammar of the Homeric Dialect (1891), §367, and
// Encyclopaedia Britannica (1911), Caesura. Elision signs retained.
const additionalPauses = <Pause>[
  (
    ref: 'Monro 367.1',
    language: 'grc',
    line: 'ὅς κε θεοῖς ἐπιπείθηται μάλα τ’ ἔκλυον αὐτοῦ',
    word: 3,
    foot: 4,
    offset: 1,
  ),
  (
    ref: 'Monro 367.2',
    language: 'grc',
    line: 'Ἥρη τ’ ἠδὲ Ποσειδάων καὶ Παλλὰς Ἀθήνη',
    word: 3,
    foot: 4,
    offset: 1,
  ),
  (
    ref: 'Britannica Greek',
    language: 'grc',
    line: 'οἰωνοῖσί τε πᾶσι Διὸς δ’ ἐτελείετο βουλή',
    word: 2,
    foot: 3,
    offset: 2,
  ),
  (
    ref: 'Britannica Latin',
    language: 'la',
    line: 'Formosam resonare doces Amaryllida silvas',
    word: 2,
    foot: 4,
    offset: 1,
  ),
];

Map<String, Object> checkPause(Pause row, {bool mixed = false}) {
  final scan = row.language == 'grc'
      ? scanGreekHexameter(row.line, mixedText: mixed)
      : scanLatinHexameter(row.line, mixedText: mixed);
  bool correct(CaesuraPosition? cut) =>
      cut != null && cut.wordIndex == row.word && cut.foot == row.foot && cut.offset == row.offset;
  return {
    'ref': row.ref,
    'mixed': mixed,
    'resolved': scan.resolved,
    'candidate': scan.caesuraCandidates.any(correct),
    'foot': scan.suggestedCaesura?.foot == row.foot,
    'position':
        scan.suggestedCaesura?.foot == row.foot && scan.suggestedCaesura?.offset == row.offset,
    'standard': correct(scan.suggestedCaesura),
    'contextual': correct(scan.contextualCaesura),
  };
}

void main() {
  for (final row in const [...pauses, ...additionalPauses]) {
    for (final mixed in [false, true]) {
      stdout.writeln(jsonEncode(checkPause(row, mixed: mixed)));
    }
  }
}
