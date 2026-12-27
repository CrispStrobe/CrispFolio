import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'athenaeus_quotes.dart';
import 'report.dart';
import 'tei.dart';

/// Imports the *Deipnosophistae* of Athenaeus, who quotes some two hundred poets, most of them lost
/// otherwise. The layer [speakerLayer] has at each word of a quotation who wrote it ([athenaeusQuotes]),
/// and `Athenaeus` at all others, those of quotations without a certain author among them.
ImportResult importAthenaeus(
  String source,
  PackInfo info, {
  Map<String, ({int count, Map<String, String> authors})> quotes = athenaeusQuotes,
}) {
  final known = quotes[info.id];
  if (known == null) return importTei(source, info, cited: true);
  var fits = false;
  final writers = <XmlElement, String>{};
  final result = importTei(
    source,
    info,
    cited: true,
    writers: writers,
    prepare: (text) {
      final body = text.descendantElements.firstWhere((e) => e.localName == 'body');
      final found = [
        for (final e in body.descendantElements)
          if (_isBlock(e) && !e.ancestorElements.any((a) => _isBlock(a) || a.localName == 'note'))
            e,
      ];
      // In another state of the file the numbers would name the wrong ones.
      if (!(fits = found.length == known.count)) return;
      for (final e in body.childElements) {
        if (e.localName == 'div') writers[e] = 'Athenaeus';
      }
      known.authors.forEach((author, numbers) {
        for (final run in numbers.split(' ')) {
          final [first, ...last] = [for (final n in run.split('-')) int.parse(n)];
          for (var i = first; i <= (last.firstOrNull ?? first); i++) {
            writers[found[i]] = author;
          }
        }
      });
    },
  );
  if (!fits) result.warn('quotations that are not those whose authors are known');
  return result;
}

bool _isBlock(XmlElement e) =>
    e.localName == 'quote' && e.getAttribute('rend')?.trim() == 'blockquote';
