import 'package:folio_core/folio_core.dart';

import 'report.dart';
import 'tokenise.dart';

/// Imports linked sentence pairs from Tatoeba.
///
/// [source] and [translation] are the two languages' sentence files (id,
/// language, text), [links] the pairs of ids. Each sentence is followed by its
/// translations, under its own id: `123.en`, `123.de`, `123.de~2`. At most [limit] pairs are taken, in the order of the links file,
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

  final translations = <String, List<String>>{};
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
    translations.putIfAbsent(from, () => []).add(two[to]!);
    taken++;
  }
  translations.forEach((id, sentences) {
    addPassage(pack, '$id.$sourceLanguage', one[id]!);
    for (final s in sentences) {
      addPassage(pack, '$id.$translationLanguage', s);
    }
  });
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
