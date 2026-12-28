import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'athenaeus_quotes.dart';
import 'gellius_quotes.dart';
import 'report.dart';
import 'tei.dart';

/// Whom an author quotes: the quotations of an edition by their number from 0, and all that there are
/// in the file. Those that are [setOff] as blocks are counted, or everything in quotation marks. The rest is
/// [by] the author himself.
typedef Quotations = ({String by, bool setOff, int count, Map<String, String> authors});

/// Imports a work that has much of what is lost otherwise, the *Deipnosophistae* of Athenaeus with some two
/// hundred poets or the *Noctes Atticae* of Gellius with the early Roman historians. The layer
/// [speakerLayer] has at each word of a quotation who wrote it, and the author of the work at all others,
/// those of quotations without a certain author among them. Null if nobody has told whom it quotes.
ImportResult? importQuotations(
  String source,
  PackInfo info, {
  Map<String, Quotations> quotes = const {...athenaeusQuotes, ...gelliusQuotes},
}) {
  final known = quotes[info.id];
  if (known == null) return null;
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
          if (known.setOff
              ? _isBlock(e) && !e.ancestorElements.any((a) => _isBlock(a) || a.localName == 'note')
              : e.localName == 'q' || e.localName == 'quote')
            e,
      ];
      // In another state of the file the numbers would name the wrong ones.
      if (!(fits = found.length == known.count)) return;
      for (final e in body.childElements) {
        if (e.localName == 'div') writers[e] = known.by;
      }
      known.authors.forEach((author, numbers) {
        for (final run in numbers.split(' ')) {
          final [first, ...last] = [for (final n in run.split('-')) int.parse(n)];
          for (var i = first; i <= (last.firstOrNull ?? first); i++) {
            writers[found[i]] = author;
            if (_introduction(found[i]) case final line?) writers[line] = known.by;
          }
        }
      });
    },
  );
  if (!fits) result.warn('quotations that are not those whose authors are known');
  return result;
}

/// The first line of a quotation if it only says where it is from: `Ἄμφις δ’ ἐν Πλάνῳ (II 244 K)·`.
XmlElement? _introduction(XmlElement quotation) {
  final lines = quotation.descendantElements.where((e) => e.localName == 'l');
  if (lines.length < 2) return null;
  final words = lines.first.innerText.trim();
  // A verse of Homer has its number behind it, too.
  return words.endsWith(')·') && !words.contains(RegExp(r'\((Il|Od)\.')) ? lines.first : null;
}

bool _isBlock(XmlElement e) =>
    e.localName == 'quote' && e.getAttribute('rend')?.trim() == 'blockquote';
