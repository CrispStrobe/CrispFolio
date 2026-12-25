import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'library.dart';

/// Fewer words than this in other texts say too little about which words there are.
const correctionWords = 100000;

/// Whether [info] says that a program read the text from pictures, as with all text that
/// the Internet Archive has for its scans.
bool isScanned(PackInfo info) =>
    info.notes.contains(misreadNote) ||
    '${info.edition} ${info.attribution}'.contains(
      RegExp(r'\bOCR\b|text recognition|archive\.org/details'),
    );

/// Whether misread words of a text have been corrected already.
bool isCorrected(PackInfo info) =>
    info.notes.any((n) => n.toLowerCase().contains('a program corrected'));

/// The texts whose words tell which ones of [text] are misread: those in its language
/// that are not themselves only read by a program.
List<PackInfo> correctionSources(Library library, PackInfo text) => [
  for (final p in library.packs)
    if (p.id != text.id &&
        p.language.split('-').first == text.language.split('-').first &&
        const {'bible', 'plain', 'numbers'}.contains(p.references) &&
        !isScanned(p))
      p,
];

/// The id of the corrected copy of a text.
String correctedId(PackInfo text) => '${text.id}-corrected';

/// A copy of [text] whose misread words are corrected by those of [sources].
Uint8List withCorrections(Uint8List text, List<Uint8List> sources) {
  final pack = Pack.open(text);
  return correctMisreadings(pack, sources.map(Pack.open), id: correctedId(pack.info));
}

/// How many words of [pack] were corrected.
int correctedWords(Pack pack) {
  final read = pack.layer(misreadLayer);
  if (read == null) return 0;
  return [
    for (var t = 0; t < pack.tokenCount; t++)
      if (read.value(t).isNotEmpty) t,
  ].length;
}
