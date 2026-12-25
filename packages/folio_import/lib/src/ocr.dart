import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tustep.dart' show importPlain;

/// Lines and blocks that Archive.org and Google put around digitised books.
/// They are removed from the reading text; the raw file keeps them.
final _ocrNoise = [
  RegExp(
    r'^(?:This is a (?:reproduction|digital copy) of a (?:library )?book|Dies ist eine digitale Kopie|'
    r'Google books|Google$|https?://books\.google\.com/?$|À propos de ce livre|'
    r'Ceci est une copie numérique|Google est fier|Usage guidelines|Google is proud|'
    r'Nutzungsrichtlinien|Digitized by Google|Digitized by the Internet Archive|'
    r'https?://(?:www\.)?archive\.org/details/|Original from |'
    // The French terms of use, a paragraph each.
    r'Ce livre étant relativement ancien|Les notes de bas de page et autres annotations|'
    r'Consignes d.utilisation|Nous vous demandons également|\+ Ne pas |'
    r'\+ Rester dans la légalité|En favorisant la recherche et l.accès)',
    caseSensitive: false,
  ),
  RegExp(
    r'^Google\b.*\b(?:digitized|books\.google\.com|part of an ongoing effort)',
    caseSensitive: false,
  ),
  RegExp(r'^Digiti[sz]ed by\b.*\b(?:Internet Archive|Google)\b', caseSensitive: false),
  RegExp(r'^Generated on\b', caseSensitive: false),
];

/// The stamp that Google puts on each page, which its own program reads as
/// "Digitized by LjOOQ le".
final _stamp = RegExp(
  r'^[ \t]*Digiti[sz]ed by\b.{0,24}(?:\r?\n|$)',
  multiLine: true,
  caseSensitive: false,
);

/// Imports an OCR transcription of an old book. Blank-line paragraphs become
/// passages, as with [importPlain], after removing the boilerplate that
/// digitisation projects put before and after the text. The printed OCR text
/// itself is not corrected.
ImportResult importOcr(String source, PackInfo info) {
  final blocks = <String>[];
  var text = source
      .replaceAll('\uFEFF', '')
      .replaceAll(_stamp, '')
      .replaceAll(RegExp(r'^[ \t]*\$\d+=[^\r\n]*$', multiLine: true), '\n\n');
  // Our files of the Bibliothek der Kirchenväter have a paragraph on each line.
  if (text.startsWith('Source: Bibliothek der Kirchenväter')) text = text.replaceAll('\n', '\n\n');
  for (final block in text.split(RegExp(r'(?:\r?\n[ \t]*){2,}'))) {
    final written = block.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (written.isEmpty || _ocrNoise.any((re) => re.hasMatch(written))) continue;
    blocks.add(written);
  }
  return importPlain(blocks.join('\n\n'), info);
}
