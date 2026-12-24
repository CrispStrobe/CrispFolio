import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports an author of the Fragmenta Historicorum Graecorum as published by
/// the DFHG project. A fragment is cited by its number. The witness and the
/// title of the work stand above it, Müller's comments are notes.
///
/// With [translation], gives his Latin translation, with the same numbers.
ImportResult importDfhg(String source, PackInfo info, {bool translation = false}) {
  final result = ImportResult(PackBuilder(info)), pack = result.pack;
  final seen = <String, int>{};
  var work = '';
  for (final f in XmlDocument.parse(source).findAllElements('fragment')) {
    String part(String name) =>
        f.getElement(name)?.innerText.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
    // Counted before anything is left out, so that both languages agree.
    final cited = '${part('fragment_number')}${part('fragment_letter')}'.replaceAll(
      RegExp(r'[\s.,]+'),
      '_',
    );
    final number = cited.isEmpty ? 'sine_numero' : cited;
    final count = seen.update(number, (n) => n + 1, ifAbsent: () => 1);
    final text = part(translation ? 'translation' : 'text');
    if (text.isEmpty) {
      if (!translation) result.warn('entry without a text left out');
      continue;
    }
    final from = pack.tokenCount;
    addPassage(
      pack,
      count == 1 ? number : '$number~$count',
      compose(text.replaceAll(RegExp(r' ̓ ?| ᾽ '), '᾽ ')),
    );
    final place = [part('work'), part('book')].where((s) => s.isNotEmpty).join(', ');
    final head = [if (place != work) place, part('witness')].where((s) => s.isNotEmpty).join(' · ');
    work = place;
    if (head.isNotEmpty) pack.annotations.add(Annotation('head', from, from, {'text': head}));
    if (translation) continue;
    for (final name in ['commentary', 'note']) {
      if (part(name) case final comment when comment.isNotEmpty) {
        pack.annotations.add(
          Annotation('note', pack.tokenCount - 1, pack.tokenCount, {'text': comment}),
        );
      }
    }
  }
  return result;
}
