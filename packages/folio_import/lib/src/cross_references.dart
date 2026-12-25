import 'package:folio_core/folio_core.dart';

import 'report.dart';

/// Reads the cross-references of OpenBible.info: [lines] with a verse, a verse or
/// range that belongs to it, and the votes of readers, such as
/// `John.1.1	Prov.8.22-Prov.8.31	108`. Those that most readers found wrong are
/// left out.
ImportResult importCrossReferences(Iterable<String> lines, PackInfo info) {
  final result = ImportResult(PackBuilder(info));
  final books = <String, String?>{}, places = <int, List<(String, int)>>{};
  String? verse(String osis) {
    final parts = osis.split('.');
    if (parts.length != 3) return null;
    final book = books[parts.first] ??= bookCode(parts.first);
    final ref = '$book.${parts[1]}.${parts[2]}';
    return book == null || verseCode(ref) == null ? null : ref;
  }

  for (final line in lines) {
    final cells = line.split('\t');
    if (cells.length < 3 || cells.first == 'From Verse' || line.trim().isEmpty) continue;
    final from = verse(cells.first), to = [for (final e in cells[1].split('-')) verse(e)];
    final votes = int.tryParse(cells[2].trim());
    if (from == null || votes == null || to.length > 2 || to.contains(null)) {
      result.warn('cross-reference that is not a verse left out');
      continue;
    }
    if (votes < 1) continue;
    (places[verseCode(from)!] ??= []).add((to.toSet().join('-'), votes));
  }
  for (final code in places.keys.toList()..sort()) {
    result.pack.passage(verseRef(code)!);
    // Equal votes keep the order of the source.
    final all = places[code]!.indexed.toList()
      ..sort((a, b) => a.$2.$2 == b.$2.$2 ? a.$1 - b.$1 : b.$2.$2 - a.$2.$2);
    for (final (_, (place, votes)) in all) {
      result.pack.token(place, after: ' ', layers: {votesLayer: '$votes'});
    }
  }
  return result;
}
