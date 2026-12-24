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
    r'https?://(?:www\.)?archive\.org/details/|Original from )',
    caseSensitive: false,
  ),
  RegExp(
    r'^Google\b.*\b(?:digitized|books\.google\.com|part of an ongoing effort)',
    caseSensitive: false,
  ),
  RegExp(r'^Digitized by\b.*\b(?:Internet Archive|Google)\b', caseSensitive: false),
  RegExp(r'^Generated on\b', caseSensitive: false),
];

/// Imports an OCR transcription of an old book. Blank-line paragraphs become
/// passages, as with [importPlain], after removing the boilerplate that
/// digitisation projects put before and after the text. The printed OCR text
/// itself is not corrected.
ImportResult importOcr(String source, PackInfo info) {
  final blocks = <String>[];
  final split = source
      .replaceAll('\uFEFF', '')
      .replaceAll(RegExp(r'^[ \t]*\$\d+=[^\r\n]*$', multiLine: true), '\n\n');
  for (final block in split.split(RegExp(r'(?:\r?\n[ \t]*){2,}'))) {
    final text = block.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty || _ocrNoise.any((re) => re.hasMatch(text))) continue;
    blocks.add(text);
  }
  return importPlain(blocks.join('\n\n'), info);
}
