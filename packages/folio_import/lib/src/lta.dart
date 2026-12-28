import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tei.dart';

/// LTA analytical editions encode Frankfurt Latin Lexicon links as
/// `info="lemma@POS"` and a status. Only a source-declared single-lemma link
/// is suitable as the ordinary search lemma; ambiguity remains in the raw TEI.
/// These are automatic annotations, not manually verified morphological tags.
ImportResult importLta(String source, PackInfo info) {
  final link = RegExp(r'^([^@\s]+)@([^@\s]+)$');
  const singleLemma = {'lta-unique-wf', 'lta-multiple-wfs-unique-lemma'};
  var document = 0;
  return importTei(
    source,
    info,
    paragraphs: true,
    prepare: (text) {
      document++;
      if (text.getAttribute('n') == null) text.setAttribute('n', '$document');
      for (final word in text.descendantElements.where((e) => e.localName == 'w')) {
        if (!singleLemma.contains(word.getAttribute('status'))) continue;
        final match = link.firstMatch(word.getAttribute('info') ?? '');
        if (match == null) continue;
        // Never replace an explicitly supplied TEI analysis.
        if (word.getAttribute('lemma') == null) word.setAttribute('lemma', match[1]);
        if (word.getAttribute('pos') == null) word.setAttribute('pos', match[2]);
      }
    },
  );
}
