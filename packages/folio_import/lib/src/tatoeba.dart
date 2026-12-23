import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports linked sentence pairs from Tatoeba.
///
/// [source] and [translation] are the two languages' sentence files (id,
/// language, text), [links] the pairs of ids. Each pair becomes two passages,
/// the source sentence first, named `en:123` and `de:456` after their language
/// and id. At most [limit] pairs are taken, in the order of the links file,
/// because a whole language pair is larger than a phone can hold.
ImportResult importTatoeba(
  PackInfo info, {
  required String source,
  required String translation,
  required String links,
  required String sourceLanguage,
  required String translationLanguage,
  int limit = 20000,
}) {
  final one = _sentences(source), two = _sentences(translation);
  final pack = PackBuilder(info);
  final warnings = <String, int>{};
  void warn(String problem) => warnings.update(problem, (n) => n + 1, ifAbsent: () => 1);

  var taken = 0;
  for (final line in links.split('\n')) {
    if (taken >= limit) break;
    final ids = line.split('\t');
    if (ids.length < 2) continue;
    // The file is named for a pair, but its columns are not in a fixed order.
    final (from, to) = one.containsKey(ids[0]) && two.containsKey(ids[1])
        ? (ids[0], ids[1])
        : one.containsKey(ids[1]) && two.containsKey(ids[0])
        ? (ids[1], ids[0])
        : (null, null);
    if (from == null) {
      warn('link to a sentence that is not in the files');
      continue;
    }
    addPassage(pack, '$sourceLanguage:$from', one[from]!);
    addPassage(pack, '$translationLanguage:$to', two[to]!);
    taken++;
  }
  return ImportResult(pack, warnings);
}

/// Tatoeba's sentence file: id, language and text, one per line.
Map<String, String> _sentences(String source) {
  final out = <String, String>{};
  for (final line in source.split('\n')) {
    final columns = line.split('\t');
    if (columns.length < 3) continue;
    out[columns[0]] = columns.sublist(2).join('\t');
  }
  return out;
}
